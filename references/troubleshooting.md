---
title: "HolyArrs NAS Troubleshooting"
description: "Symptom-to-fix playbook for the NAS media stack, built from incidents that really happened: stopped containers after a DSM restart, firewalled qBittorrent, flaky VPN, SSH refusals, update failures and Plex not seeing titles."
trigger_phrases:
  - "holyarrs not loading"
  - "qbittorrent not downloading"
  - "nas containers stopped"
  - "plex not showing new episodes"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# HolyArrs NAS Troubleshooting

Start with `bash scripts/health-check.sh` from this folder's root. It names the failing part. Then find the symptom below.

---

## 1. OVERVIEW

### Purpose

Turns past incidents into a lookup, so a session goes straight to the cause.

### When to Use

Match the first symptom you see. Diagnose before fixing: read the container state and its `State.Error` first.

---

## 2. HOLYARRS AND QBITTORRENT BOTH UNREACHABLE (6262 AND 8080 REFUSE)

Both ports belong to gluetun, so gluetun is down.

1. `ssh -t nas 'for c in gluetun qbittorrent holyarrs; do sudo /usr/local/bin/docker inspect -f "$c {{.State.Status}} exit={{.State.ExitCode}} finished={{.State.FinishedAt}} err={{.State.Error}}" $c; done; uptime'`
2. Exit 128 with `"/dev/net/tun": no such file or directory` and an uptime matching the stop time: a DSM restart (often an automatic DSM update; check `/var/log/synoupdate.log`). This happened on 2026-11-22. Fix: `ssh -t nas 'sudo /bin/sh /volume1/docker/vpn-check.sh'`. The boot task should now do this by itself within about 5 minutes of a boot. If it did not, check that task 1000 still exists.
3. Another error: `ssh -t nas 'sudo /usr/local/bin/docker logs --tail 40 gluetun'`. Wrong key or "illegal base64" means the key file is bad ([vpn-and-privacy.md](./vpn-and-privacy.md) §4). Auth or handshake errors can mean Proton revoked the key.
4. Volume 1 locked after a restart: nothing on Docker starts. The operator unlocks it in Storage Manager. How it unlocks after a restart is still unknown.

---

## 3. QBITTORRENT "FIREWALLED", 0 DHT NODES, NO PEERS

The listen port differs from the forwarded port, or qBittorrent started before the tunnel. Run `vpn-check.sh`. It syncs the port and restarts qBittorrent once.

---

## 4. VPN UP BUT DOWNLOADS OR SEARCHES FAIL HALF THE TIME

On 2026-11-18, HTTPS through the tunnel failed in a one-minute cycle while pings worked. The cause was MTU, fixed with `WIREGUARD_MTU=1320`. If it comes back, test 20 HTTPS fetches inside `qbittorrent` and try a lower MTU (1280) in the compose file. Back the file up first.

---

## 5. SSH "PERMISSION DENIED (PUBLICKEY,PASSWORD)"

The 4-hour control socket expired. Ask the operator to type `! ssh -fN nas` and enter their password. Never retry with guessed credentials. `sudo: a password is required` instead means the temporary sudoers file was removed (see [access.md](./access.md) §3).

---

## 6. UPDATE LEFT HOLYARRS STOPPED

- `network service:gluetun not found` after `compose up --no-deps holyarrs`: run `compose up -d` for the whole project.
- Compose "dependency failed to start" after recreating gluetun: gluetun was not healthy in time. Run `compose up -d` again, then `vpn-check.sh`.
- HolyArrs stops on a page about data from a newer version: see the rollback in [updates.md](./updates.md) §6.

---

## 7. PLEX DOES NOT SHOW NEW TITLES

1. HolyArrs, Settings, Media servers, **Test** on Plex. It should show "Last checked just now".
2. In Plex: Films or TV Programmes, More, Scan Library Files.
3. If Test fails, sign in to Plex again from that page.
4. Check the file is really in `/volume1/media/Movies` or `/volume1/media/Series`, not only in `downloads`.

---

## 8. DOWNLOAD FOUND BUT NOTHING HAPPENS

1.3.0 says on the request when releases were found but none fit the Pick rules. Look at Choose a release on the title for each release's points and reasons. A Source shown as failing is skipped for up to six hours. Knaben was briefly down once (transient).

---

## 9. REMOVING A DSM PACKAGE FAILS ("UMOUNT BUSY" OR IN USE)

During the volume merge, Antivirus Essential (`synoavd`) still mapped a library from an uninstalled package, which blocked unmounting. Restarting the Antivirus package released it. Look for the holder with `lsof` or `/proc/*/maps` before forcing anything.

---

## 10. MAIL: "CONTAINER ... STOPPED UNEXPECTEDLY"

The mail comes from the Synology Notification System (`sns@synologynotification.com`) through DSM's push service, not through DSM's own mail settings. Its rule is `docker_container_unexpected_exit` in `/usr/syno/etc/notification/notification_filter.settings`. Container Manager sends it for every stop it did not start itself, planned restarts included:

- an update: HolyArrs, or any recreated container, sends one at the minute of its `holyarrs before` / `after` lines,
- the weekly job on Sunday at about 04:00, for each container it recreates,
- `vpn-check.sh` restarting a firewalled qBittorrent (`restarting qBittorrent` in `update.log`).

Compare the mail's time with `update.log`. A matching line means the stop was planned, and nothing needs doing. With no matching line, treat it as a crash: run the health check, then read `docker inspect -f '{{.State.ExitCode}} {{.State.OOMKilled}} {{.State.Error}}'` and the container's logs. The rule stays on by the operator's choice, because it is the only crash alert.

---

## 11. AFTER ANY FIX

Rerun the health check, and check that Home Assistant at `http://192.168.1.20:8123` and the HA VM are still running. Record the incident in [history-and-open-items.md](./history-and-open-items.md).
