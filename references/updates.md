---
title: "HolyArrs NAS Updates"
description: "How to check for and install a new HolyArrs, qBittorrent or gluetun version, what the weekly update job does, how DSM's own updates restart the NAS, and how to roll an update back."
trigger_phrases:
  - "check for new holyarrs update"
  - "update holyarrs"
  - "roll back holyarrs"
  - "what is new in holyarrs"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# HolyArrs NAS Updates

Three things update on this NAS: the containers (weekly job or on request), DSM itself, and the DSM packages. Each behaves differently.

---

## 1. OVERVIEW

### Purpose

Gives the exact, proven procedure for a container update on request, and explains what updates on its own.

### When to Use

Use it for "is there a new version", "what's new", "update", and for any outage that starts on a Sunday or right after a DSM update.

---

## 2. CHECK FOR A NEW VERSION

1. What runs now: `ssh -t nas 'sudo /usr/local/bin/docker inspect -f "{{index .Config.Labels \"org.opencontainers.image.version\"}}" holyarrs'`
2. What is out: `curl -s "https://hub.docker.com/v2/repositories/holyarrs/holyarrs/tags?page_size=5&ordering=last_updated"` (names and dates), or `gh release list -R HolyArrs/HolyArrs -L 5`.
3. What changed: `gh release view <version> -R HolyArrs/HolyArrs --json body -q .body`. Release tags have no `v` (`1.3.0`). Note that `holyarrs.com/whats-new` is a screen gallery, not a changelog, and `holyarrs.com/news` lags behind the releases.
4. Tell the operator what matters for **this** setup: qBittorrent, VPN, Plex, privacy and outbound calls, settings that move or switch on. Flag anything that phones home.

HolyArrs never installs updates by itself. Its Status page and Settings, Health checks only say a version is out. The check asks updates.holyarrs.com, or api.github.com when that does not answer, and sends only `User-Agent: HolyArrs/<version>`, through the VPN. It is on, and it may stay on.

---

## 3. UPDATE HOLYARRS ON REQUEST

This is the procedure that ran on 2026-11-18 (1.1.4 -> 1.2.0), 2026-11-24 (1.2.0 -> 1.3.0), 2026-11-25 (1.3.0 -> 1.3.1), 2026-11-28 (1.3.1 -> 1.3.6), 2026-11-30 (1.3.6 -> 1.3.11), 2026-12-04 (1.3.11 -> 1.3.22), 2026-12-08 (1.3.22 -> 1.3.32), 2026-12-18 (1.3.32 -> 1.4.5, the first under `sudo` with the operator's password), 2026-12-19 (1.4.5 -> 1.4.7, one script run once under `sudo`) and 2026-12-25 (1.4.7 -> 1.4.14, the same way). It takes about five minutes, or about ten when gluetun is recreated too.

1. Run the health check first: `bash scripts/health-check.sh` from this folder's root. Fix anything red before updating.
2. Back up the settings, root-only:
   `ssh -t nas 'TS=$(date +%Y%m%d-%H%M); B=/volume1/docker/backups/settings-pre-<new>-$TS.tgz; sudo tar -czf $B -C /volume1/docker holyarrs/config && sudo chmod 600 $B && sudo ls -lh $B'`
3. Log the version before: `echo "$(date "+%F %T") holyarrs before: <old>" | sudo tee -a /volume1/docker/update.log`
4. Pull and recreate through the **whole project**:
   `ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose pull -q holyarrs && sudo /usr/local/bin/docker compose up -d'`
   Do not add `--no-deps`: it fails with "network service:gluetun not found" and leaves HolyArrs stopped. Unchanged services are not recreated.
   If the output shows `gluetun  Recreate`, the VPN restarted with a new forwarded port: run `sudo sh /volume1/docker/vpn-check.sh` after step 5. It restarts a firewalled qBittorrent and can take up to ten minutes (it did on 2026-11-30).
5. Wait about 45 seconds. Read `docker logs --tail 20 holyarrs`. Expect "store: backup before the main update ...", "backup: version <old> -> <new>", and "holyarrs <new>: ... listening on [::]:6262". HolyArrs backs up its own data before changing how it is stored.
6. Log the version after, then check in the UI through Aside (see [access.md](./access.md)):
   - Downloaders: Test shows qBittorrent **Working**.
   - Sources: Knaben and TorrentsCSV show **Working**.
   - Media servers: Test on Plex shows "Last checked just now".
   - Health checks: every row reads **Fine**.
   - This app, More options: "Count this install" is still off.
7. Rerun the health check, then record the update in the system's history file and the current spec packet's log.

qBittorrent and gluetun update the same way. Pull `qbittorrent` or `gluetun` instead. A gluetun update recreates all three containers. Run `vpn-check.sh` after it (see [automation.md](./automation.md)).

---

## 4. THE WEEKLY UPDATE JOB

DSM task **holyarrs-weekly-update** (id 7) runs `sh /volume1/docker/update.sh` as root every Sunday at 04:00. It:
1. logs each image's version and digest before,
2. pulls the three images of the `qbittorrent` project (`:latest`) one at a time, with up to three tries a minute apart, then starts the whole project. An image that still fails keeps its current version, and the log says `pull <service>: ERROR not updated this week`,
3. logs the versions after,
4. waits for a healthy VPN and checks qBittorrent's public IP is not the home IP, and stops qBittorrent if it is,
5. runs `vpn-check.sh`,
6. writes `/volume1/docker/backups/settings-<date>.tgz` (HolyArrs's master key and backups, plus the qbittorrent folder with the compose file, qBittorrent settings and the VPN key) and keeps the newest 8,
7. prunes unused images.

So a new HolyArrs installs by itself on the next Sunday unless a version is pinned. Before 2026-12-25 the job pulled all three images in one step, so one registry that did not answer blocked every update. The script is copied in [`../assets/nas-snapshot/update.sh`](../assets/nas-snapshot/update.sh).

---

## 5. DSM AND PACKAGE UPDATES

- DSM installs small updates by itself and **restarts the NAS**. On 2026-11-22 at 11:21 that restart left all three containers stopped: Docker started gluetun before DSM loaded the `tun` driver ("/dev/net/tun: no such file or directory"), Docker does not retry that failure, and the other two cannot start without gluetun. The boot-up task **holyarrs-vpn-check-at-boot** now runs `vpn-check.sh` three minutes after every boot, and the check starts the project when gluetun is down.
- All DSM packages auto-update, Plex and Container Manager included. A Container Manager update restarts Docker.
- Updating or rebooting DSM is the operator's decision, never a session's.

---

## 6. ROLL BACK

1. Find the old version in `update.log`, for example `holyarrs before: holyarrs/holyarrs:latest = 1.2.0`.
2. In `/volume1/docker/qbittorrent/docker-compose.yml`, change `holyarrs/holyarrs:latest` to `holyarrs/holyarrs:1.2.0`. Back up the file first.
3. `ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose up -d'`
4. If HolyArrs shows a page about newer data, press **Put back the data from before the update** and enter the one-time code from `docker logs holyarrs`. Without the page: `docker exec holyarrs /holyarrs restore --pre-update`, then `docker restart holyarrs`. The newer data moves to `backups/before-restore-<time>/`, so this can be undone.
5. While a tag is pinned, the weekly job keeps that version. Put `latest` back once a fixed release is out.

Anything changed after the update (new titles, settings, history) is not in the pre-update backup.
