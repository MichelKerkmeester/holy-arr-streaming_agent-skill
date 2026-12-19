#!/bin/sh
# Daily check of the VPN project (gluetun, qBittorrent, HolyArrs), also run after the weekly update.
# When gluetun is recreated, qBittorrent can start before the tunnel is up: it then misses the
# forwarded port and stays "firewalled" with no DHT until restarted. This puts that right, and
# stops qBittorrent if it ever reaches the internet from the home IP.

LOG=/volume1/docker/update.log
DOCKER=/usr/local/bin/docker
PROJECT=/volume1/docker/qbittorrent
HOME_IP_URL=https://www.cloudflare.com/cdn-cgi/trace

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') vpn-check: $*" >> "$LOG"; }

qb() { "$DOCKER" exec qbittorrent curl -s -m 15 "http://localhost:8080/api/v2/$1" 2>/dev/null; }

qb_status() {
  qb transfer/info | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["connection_status"], d["dht_nodes"])' 2>/dev/null
}

# 1. The VPN must be running and healthy first. After a NAS restart Docker can start gluetun before
#    DSM has loaded the tun driver; gluetun then fails once and Docker never retries it.
if [ "$("$DOCKER" inspect -f '{{.State.Running}}' gluetun 2>/dev/null)" != "true" ]; then
  i=0
  while [ ! -c /dev/net/tun ] && [ $i -lt 30 ]; do sleep 10; i=$((i + 1)); done
  [ -c /dev/net/tun ] || { mkdir -p /dev/net; insmod /lib/modules/tun.ko 2>/dev/null; }
  log "VPN was not running; starting the project"
  (cd "$PROJECT" && "$DOCKER" compose up -d) >> "$LOG" 2>&1
fi
i=0
while [ "$("$DOCKER" inspect -f '{{.State.Health.Status}}' gluetun 2>/dev/null)" != "healthy" ]; do
  i=$((i + 1))
  if [ $i -gt 30 ]; then log "VPN not healthy after 5 minutes; qBittorrent and HolyArrs stay cut off"; exit 0; fi
  sleep 10
done

# 2. qBittorrent and HolyArrs must be running; a failed dependency start leaves them stopped.
for c in qbittorrent holyarrs; do
  if [ "$("$DOCKER" inspect -f '{{.State.Running}}' "$c" 2>/dev/null)" != "true" ]; then
    log "$c was not running; starting the project"
    (cd "$PROJECT" && "$DOCKER" compose up -d) >> "$LOG" 2>&1
    sleep 60
    break
  fi
done

# 3. qBittorrent must listen on the port Proton forwarded.
fwd=$("$DOCKER" exec gluetun cat /tmp/gluetun/forwarded_port 2>/dev/null)
cur=$(qb app/preferences | python3 -c 'import json,sys; print(json.load(sys.stdin)["listen_port"])' 2>/dev/null)
if [ -n "$fwd" ] && [ "$fwd" != "$cur" ]; then
  "$DOCKER" exec gluetun wget -qO- --post-data "json={\"listen_port\":$fwd,\"current_network_interface\":\"tun0\",\"random_port\":false,\"upnp\":false}" \
    http://127.0.0.1:8080/api/v2/app/setPreferences >/dev/null 2>&1
  log "qBittorrent port was ${cur:-unknown}, set to forwarded port $fwd"
  sleep 60
fi

# 4. qBittorrent must be connected; give it three minutes, then restart it once.
st=$(qb_status)
i=0
while [ "${st%% *}" != "connected" ] && [ $i -lt 18 ]; do sleep 10; i=$((i + 1)); st=$(qb_status); done
if [ "${st%% *}" != "connected" ]; then
  log "qBittorrent ${st:-not answering}; restarting qBittorrent"
  "$DOCKER" restart qbittorrent >> "$LOG" 2>&1
  i=0; st=""
  while [ "${st%% *}" != "connected" ] && [ $i -lt 24 ]; do sleep 10; i=$((i + 1)); st=$(qb_status); done
  log "after restart: qBittorrent ${st:-not answering}"
fi

# 5. qBittorrent's public IP must never be the home IP.
home_ip=$(curl -s -m 20 "$HOME_IP_URL" | sed -n 's/^ip=//p')
qb_ip=$("$DOCKER" exec qbittorrent sh -c "curl -s -m 20 $HOME_IP_URL" 2>/dev/null | sed -n 's/^ip=//p')
if [ -n "$home_ip" ] && [ "$qb_ip" = "$home_ip" ]; then
  "$DOCKER" stop qbittorrent >> "$LOG" 2>&1
  log "ALERT qBittorrent used the home IP; qBittorrent was stopped"
  exit 1
fi

log "ok: qBittorrent ${st:-unknown status}, port ${fwd:-unknown}, public IP is the VPN's"
