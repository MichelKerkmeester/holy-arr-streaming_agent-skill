---
title: "HolyArrs NAS Snapshot"
description: "Copies of the Docker compose file and the two scheduled scripts that run on the NAS, with update.sh as of 2026-12-25 and the others as of 2026-11-24."
trigger_phrases:
  - "holyarrs nas snapshot"
  - "nas compose file copy"
---

# NAS Snapshot

## 1. OVERVIEW

These are copies of three files on the NAS, taken on 2026-11-24, with `update.sh` refreshed on 2026-12-25. The NAS copies are the ones that run. A session reads these to see the exact settings without opening SSH.

The two scripts run on the NAS under `/bin/sh`, so they stay POSIX shell. They are kept byte for byte as the NAS holds them and are not restyled here, because a copy that differs from the running file would mislead.

---

## 2. KEY FILES

| File | What it does on the NAS |
| --- | --- |
| [`docker-compose.yml`](./docker-compose.yml) | The VPN project: `gluetun`, `qbittorrent` and `holyarrs`, with health checks, the port-sync command and restart rules |
| [`update.sh`](./update.sh) | The weekly update. Pulls each image on its own with three tries, logs image versions before and after, rechecks the VPN and keeps the newest 8 settings copies in `/volume1/docker/backups` |
| [`vpn-check.sh`](./vpn-check.sh) | The daily and boot-time VPN check. Restarts qBittorrent when it missed the forwarded port, and stops it if it ever uses the home IP |

---

## 3. USAGE

Refresh a copy whenever its NAS file changes, and record the change in [`../../references/history-and-open-items.md`](../../references/history-and-open-items.md). Before you use these on your own NAS, change the LAN subnet, bind address and volume paths, as the front page's Make It Yours section lists.

---

## 4. VALIDATION

Run from the system folder:

```bash
sh -n assets/nas-snapshot/update.sh && sh -n assets/nas-snapshot/vpn-check.sh && echo ok
```

Expected output: `ok`.

---

## 5. RELATED

| Resource | What it is |
| --- | --- |
| [`../../references/automation.md`](../../references/automation.md) | The DSM tasks that run both scripts and where they log |
| [`../../references/updates.md`](../../references/updates.md) | The update procedure `update.sh` automates |
| [`../../references/vpn-and-privacy.md`](../../references/vpn-and-privacy.md) | The VPN design `vpn-check.sh` guards |
