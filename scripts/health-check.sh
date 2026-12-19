#!/usr/bin/env bash
# ───────────────────────────────────────────────────────────────
# COMPONENT: HolyArrs NAS health check
# ───────────────────────────────────────────────────────────────
# Read-only check of the DS224+ media stack, run from the Mac on the home network.
# The LAN checks need nothing; the NAS-side checks need the "nas" SSH control socket
# to be open (the operator types `ssh -fN nas` once, then it lasts 4 hours).
# The root-only checks run with --root, where sudo asks the operator for the DSM
# password; without it they are skipped. Prints one line per check.
#
# Usage: health-check.sh [--root]
#
# Exit Codes:
#   0 - every check that ran passed (skipped checks do not fail it)
#   1 - at least one check failed

set -euo pipefail

# ───────────────────────────────────────────────────────────────
# 1. CONFIGURATION
# ───────────────────────────────────────────────────────────────

NAS_IP="192.168.1.10"
HA_URL="http://192.168.1.20:8123"

# Real addresses live in the git-ignored local/config.env, so the tracked script
# only carries examples.
config_file="$(cd "$(dirname "$0")/.." && pwd)/local/config.env"
# shellcheck source=/dev/null
if [[ -f "$config_file" ]]; then source "$config_file"; fi
readonly NAS_IP HA_URL

failures=0

# ───────────────────────────────────────────────────────────────
# 2. HELPERS
# ───────────────────────────────────────────────────────────────

report() {
  local status="$1" name="$2" detail="$3"
  printf '%-4s %-14s %s\n' "$status" "$name" "$detail"
  if [[ "$status" == "FAIL" ]]; then failures=$((failures + 1)); fi
}

http_code() {
  curl -sk -o /dev/null -m 8 -w '%{http_code}' "$1" 2>/dev/null || true
}

check_http() {
  local name="$1" url="$2" expected="$3" code
  code="$(http_code "$url")"
  if [[ "$code" =~ ^($expected)$ ]]; then
    report "ok" "$name" "$url answered $code"
  else
    report "FAIL" "$name" "$url answered ${code:-nothing} (expected $expected)"
  fi
}

# ───────────────────────────────────────────────────────────────
# 3. LAN CHECKS
# ───────────────────────────────────────────────────────────────

# No login needed.
check_http "dsm" "http://$NAS_IP:5000/" "200|301|302"
check_http "plex" "http://$NAS_IP:32400/identity" "200"
check_http "holyarrs" "http://$NAS_IP:6262/" "200|303"
check_http "qbittorrent" "http://$NAS_IP:8080/" "200"
check_http "homeassistant" "$HA_URL/" "200|302"

# ───────────────────────────────────────────────────────────────
# 4. NAS-SIDE CHECKS
# ───────────────────────────────────────────────────────────────

# Only through an already open SSH control socket, never a password prompt for SSH itself.
if ! ssh -o BatchMode=yes -o ConnectTimeout=5 nas true 2>/dev/null; then
  report "skip" "nas-side" "SSH needs the operator's password: ask them to run 'ssh -fN nas'"
  exit $(( failures > 0 ? 1 : 0 ))
fi

# The same script runs as root (with --root) or as the plain user (sudo -n, which
# fails since passwordless sudo was removed). Docker, the DSM API and the update log
# are root-only; the mirror and the home IP are not.
# shellcheck disable=SC2016  # expanded on the NAS, not here
remote_script='S=""; [ "$(id -u)" = 0 ] || S="sudo -n"
D=/usr/local/bin/docker
T=https://www.cloudflare.com/cdn-cgi/trace
if [ -z "$S" ] || $S true 2>/dev/null; then echo "root yes"; else echo "root no"; fi
for c in gluetun qbittorrent holyarrs; do echo "container $c $($S "$D" inspect -f "{{.State.Status}}/{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}" "$c" 2>/dev/null || echo missing)"; done
echo "home_ip $(curl -s -m 15 "$T" | sed -n "s/^ip=//p")"
echo "vpn_ip $($S "$D" exec qbittorrent curl -s -m 15 "$T" 2>/dev/null | sed -n "s/^ip=//p")"
echo "fwd_port $($S "$D" exec gluetun cat /tmp/gluetun/forwarded_port 2>/dev/null)"
$S "$D" exec qbittorrent curl -s -m 10 http://localhost:8080/api/v2/transfer/info 2>/dev/null | python3 -c "import json,sys; d=json.load(sys.stdin); print(\"qb_status\", d[\"connection_status\"], d[\"dht_nodes\"])" 2>/dev/null || echo "qb_status unknown"
$S "$D" exec qbittorrent curl -s -m 10 http://localhost:8080/api/v2/app/preferences 2>/dev/null | python3 -c "import json,sys; print(\"qb_port\", json.load(sys.stdin)[\"listen_port\"])" 2>/dev/null || echo "qb_port unknown"
echo "mirror $(grep -A1 "^md2" /proc/mdstat | grep -o "\[[U_]*\]" | tail -1)"
echo "ha_vm $($S /usr/syno/bin/synowebapi --exec api=SYNO.Virtualization.Guest method=list version=1 2>/dev/null | grep -m1 "\"status\"" | tr -d " \",")"
echo "last_check $($S grep "vpn-check:" /volume1/docker/update.log 2>/dev/null | tail -1)"'

if [[ "${1:-}" == "--root" ]]; then
  # sudo prompts on the forced terminal, so the operator sees it and types the
  # password; the output goes to a user-owned file because a terminal would mix
  # the prompt into it.
  ssh nas 'umask 077; cat > ~/.health-check-remote.sh' <<<"$remote_script"
  ssh -tt nas 'umask 077; sudo /bin/sh ~/.health-check-remote.sh > ~/.health-check.out' || true
  remote="$(ssh nas 'cat ~/.health-check.out 2>/dev/null; rm -f ~/.health-check.out ~/.health-check-remote.sh')"
else
  remote="$(ssh nas 'sh -s' <<<"$remote_script" 2>/dev/null)"
fi

value() { awk -v k="$1" '$1 == k { $1 = ""; sub(/^ /, ""); print; exit }' <<<"$remote"; }

if [[ -z "$remote" ]]; then
  report "FAIL" "nas-side" "the NAS returned nothing (a wrong sudo password, or SSH dropped mid-check)"
  exit 1
fi

if [[ "$(value root)" != "yes" ]]; then
  # Without root only the mirror can be read; the other NAS-side checks are skipped, not failed.
  mirror="$(value mirror)"
  if [[ "$mirror" == "[UU]" ]]; then report "ok" "mirror" "md2 $mirror"; else report "FAIL" "mirror" "md2 ${mirror:-unknown}: an SSD is missing or rebuilding"; fi
  report "skip" "root-checks" "containers, VPN, port and HA VM need root: the operator runs 'bash scripts/health-check.sh --root' in Terminal and types the DSM password"
  exit $(( failures > 0 ? 1 : 0 ))
fi

for c in gluetun qbittorrent holyarrs; do
  state="$(awk -v c="$c" '$1 == "container" && $2 == c { print $3 }' <<<"$remote")"
  if [[ "$state" == running/healthy || "$state" == running/none ]]; then
    report "ok" "$c" "$state"
  else
    report "FAIL" "$c" "${state:-unknown}"
  fi
done

home_ip="$(value home_ip)"
vpn_ip="$(value vpn_ip)"
if [[ -z "$vpn_ip" ]]; then
  report "FAIL" "vpn" "qBittorrent has no internet (VPN down or still connecting); nothing can leak"
elif [[ "$vpn_ip" == "$home_ip" ]]; then
  report "FAIL" "vpn" "LEAK: qBittorrent uses the home IP; stop it: ssh nas 'sudo /usr/local/bin/docker stop qbittorrent'"
else
  report "ok" "vpn" "qBittorrent and HolyArrs leave via the VPN, not the home IP"
fi

read -r qb_state qb_dht <<<"$(value qb_status)"
fwd_port="$(value fwd_port)"
qb_port="$(value qb_port)"
if [[ "${qb_state:-}" == "connected" && -n "$fwd_port" && "$fwd_port" == "$qb_port" ]]; then
  report "ok" "torrent-port" "connected, $qb_dht DHT nodes, port $qb_port forwarded"
else
  report "FAIL" "torrent-port" "status ${qb_state:-unknown}, qBittorrent port ${qb_port:-?}, forwarded ${fwd_port:-?} (run vpn-check.sh)"
fi

mirror="$(value mirror)"
if [[ "$mirror" == "[UU]" ]]; then report "ok" "mirror" "md2 $mirror"; else report "FAIL" "mirror" "md2 ${mirror:-unknown}: an SSD is missing or rebuilding"; fi

ha_vm="$(value ha_vm)"
if [[ "$ha_vm" == "status:running" ]]; then report "ok" "ha-vm" "running"; else report "FAIL" "ha-vm" "${ha_vm:-unknown}"; fi

report "info" "last-vpn-check" "$(value last_check)"

exit $(( failures > 0 ? 1 : 0 ))
