#!/bin/sh
# Weekly update of the HolyArrs and qBittorrent (with gluetun VPN) Docker projects.
# Logs the exact image versions before and after, so a bad update can be rolled back
# by putting the previous version tag in the compose file. Re-checks that qBittorrent
# still reaches the internet only through the VPN, and stops it if it does not.
# Also keeps a weekly copy of the settings in /volume1/docker/backups (newest 8).

LOG=/volume1/docker/update.log
DOCKER=/usr/local/bin/docker
BACKUPS=/volume1/docker/backups

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

version_of() {
  "$DOCKER" image inspect "$1" --format '{{index .Config.Labels "org.opencontainers.image.version"}} {{index .RepoDigests 0}}' 2>/dev/null || echo "not present"
}

# One registry that does not answer must not hold back the other images, so each
# service is pulled on its own. Timeouts and rate limits pass, so it tries three times.
pull_service() {
  try=1
  while [ $try -le 3 ]; do
    "$DOCKER" compose pull -q "$1" >> "$LOG" 2>&1 && return 0
    log "pull $1: try $try of 3 failed"
    [ $try -lt 3 ] && sleep 60
    try=$((try + 1))
  done
  log "pull $1: ERROR not updated this week, it keeps its current version"
  return 1
}

update_project() {
  dir="$1"; shift
  for image in "$@"; do log "$dir before: $image = $(version_of "$image")"; done
  if cd "/volume1/docker/$dir"; then
    for service in $("$DOCKER" compose config --services 2>> "$LOG"); do pull_service "$service"; done
    "$DOCKER" compose up -d >> "$LOG" 2>&1 || log "$dir ERROR: start failed; check the lines above"
    cd / || return 1
  else
    log "$dir ERROR: project folder not found"
  fi
  for image in "$@"; do log "$dir after:  $image = $(version_of "$image")"; done
}

log "===== weekly update start"
# HolyArrs runs in the qbittorrent project, inside the VPN container like qBittorrent, so its searches never use the home IP.
update_project qbittorrent qmcgaw/gluetun:latest lscr.io/linuxserver/qbittorrent:latest holyarrs/holyarrs:latest

# Wait for the VPN container to report healthy, up to 3 minutes.
i=0
while [ $i -lt 18 ]; do
  [ "$("$DOCKER" inspect -f '{{.State.Health.Status}}' gluetun 2>/dev/null)" = "healthy" ] && break
  sleep 10; i=$((i + 1))
done

home_ip=$(curl -s -m 20 https://ifconfig.co)
qb_ip=$("$DOCKER" exec qbittorrent curl -s -m 20 https://ifconfig.co 2>/dev/null)
if [ -z "$qb_ip" ]; then
  log "VPN check: qBittorrent has no internet (VPN down or still connecting); nothing can leak"
elif [ -n "$home_ip" ] && [ "$qb_ip" = "$home_ip" ]; then
  "$DOCKER" stop qbittorrent >> "$LOG" 2>&1
  log "VPN check: ALERT qBittorrent used the home IP; qBittorrent was stopped"
else
  log "VPN check: ok, qBittorrent public IP is the VPN's, not the home IP"
fi

# Make sure qBittorrent and HolyArrs came back up behind the VPN and qBittorrent uses the forwarded port.
/bin/sh /volume1/docker/vpn-check.sh

# Settings backup: HolyArrs's own consistent backups, its master key (without it a restore cannot read the stored secrets), and the qbittorrent folder, which holds the one compose file for all three containers and the qBittorrent settings.
mkdir -p "$BACKUPS" && chmod 700 "$BACKUPS"
archive="$BACKUPS/settings-$(date +%Y%m%d).tgz"
if tar -czf "$archive" -C /volume1/docker holyarrs/config/holyarrs.key holyarrs/config/backups qbittorrent 2>> "$LOG"; then
  chmod 600 "$archive"
  log "backup: $archive ($(du -h "$archive" | cut -f1))"
else
  log "backup: ERROR writing $archive"
fi
ls -1t "$BACKUPS"/settings-*.tgz 2>/dev/null | tail -n +9 | while read -r old; do rm -f "$old"; done

"$DOCKER" image prune -f >> "$LOG" 2>&1
log "===== weekly update end"
