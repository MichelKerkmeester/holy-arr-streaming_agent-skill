---
title: "HolyArrs NAS Automation"
description: "The scheduled jobs that keep the NAS healthy without a session: the weekly update, the daily and boot-time VPN check, what each step does, where they log and how to run or change them."
trigger_phrases:
  - "vpn-check.sh"
  - "update.sh"
  - "dsm task scheduler holyarrs"
  - "what runs automatically on the nas"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# HolyArrs NAS Automation

Two root scripts on the NAS and three DSM tasks run them. Copies of the scripts are in [`../assets/nas-snapshot/`](../assets/nas-snapshot/), but the NAS copies are the ones that run.

---

## 1. OVERVIEW

### Purpose

Tells a session what already self-heals, so it does not rebuild a fix that exists, and how to change a job safely.

### When to Use

Read for any "it stopped working", "make this automatic" or "what runs at night" question.

---

## 2. DSM TASKS

| Id | Task | Type | When | Runs |
|---|---|---|---|---|
| 7 | `holyarrs-weekly-update` | Scheduled, root | Sunday 04:00 | `sh /volume1/docker/update.sh` |
| 9 | `holyarrs-daily-vpn-check` | Scheduled, root | Daily 05:30 | `/bin/sh /volume1/docker/vpn-check.sh` |
| 1000 | `holyarrs-vpn-check-at-boot` | Triggered, Boot-up, root | Every boot | `sleep 180; /bin/sh /volume1/docker/vpn-check.sh` |
| 3, 4 | Quick SMART, Extended SMART | DSM's own | Next runs 2026-11-29 and 2027-08-29 | Disk tests |
| 8 | Empty Recycle Bins | DSM's own | Next run 2026-12-01 | |
| 5 | `Index` | Leftover | Daily 00:00 | A Synology Drive rescan. Drive was uninstalled on 2026-11-17, so this task fails every night. Removing it is an open item |

Run one now: `ssh -t nas 'sudo /usr/syno/bin/synowebapi --exec api=SYNO.Core.TaskScheduler method=run version=2 tasks="[{\"id\":9,\"real_owner\":\"root\"}]"'`. The boot task runs with `api=SYNO.Core.EventScheduler method=run version=1 task_name='"holyarrs-vpn-check-at-boot"'`.

---

## 3. VPN-CHECK.SH

`/volume1/docker/vpn-check.sh`, root 755. It runs daily at 05:30, at the end of each weekly update and three minutes after each boot. Steps:

1. **VPN running.** If gluetun is not running (after a DSM restart, for example), it waits up to 5 minutes for `/dev/net/tun`, loads `/lib/modules/tun.ko` if it is still missing, and runs `docker compose up -d` for the project.
2. **VPN healthy.** It waits up to 5 minutes for gluetun's health check. If gluetun stays unhealthy, it logs that and exits 0. The kill switch keeps everything cut off, so nothing can leak.
3. **Apps running.** If qBittorrent or HolyArrs is stopped, it starts the project and waits 60 seconds.
4. **Port.** If qBittorrent's listen port differs from gluetun's forwarded port, it sets it through the API.
5. **Connected.** If qBittorrent is not "connected" after 3 minutes, it restarts qBittorrent once and waits up to 4 minutes.
6. **Leak.** If qBittorrent's public IP equals the home IP, it stops qBittorrent, logs `ALERT` and exits 1.
7. Logs `ok: qBittorrent <status> <dht>, port <port>, public IP is the VPN's`.

Tested on 2026-11-18 (normal run, a wrong port, a stopped qBittorrent) and 2026-11-24 (all three stopped after a DSM restart). Each test ended in an `ok` line. Earlier versions are kept beside it: `vpn-check.sh.pre-bootfix`.

---

## 4. UPDATE.SH

The weekly job. Its steps are in [updates.md](./updates.md) §4. Earlier versions are kept beside it: `update.sh.pre-tunnel`, `update.sh.pre-vpncheck` and `update.sh.pre-separate-pulls`. To go back to one, install it over `update.sh` as section 6 describes.

---

## 5. LOGS

Both scripts write to `/volume1/docker/update.log`:
- `===== weekly update start` / `end` frame a Sunday run, with `before:` and `after:` image lines.
- `VPN check:` comes from update.sh's own IP check, and `vpn-check:` comes from vpn-check.sh.
- `pull <service>:` lines appear only when a download failed. `ERROR not updated this week` means that service kept its version.
- `backup:` gives the weekly archive and its size.

Read the latest lines: `ssh -t nas 'sudo tail -20 /volume1/docker/update.log'`.

---

## 6. CHANGING A SCRIPT SAFELY

1. Copy the live file down. Do not trust the asset copy.
2. Edit a local copy, run `sh -n` on it, and keep the NAS's `/bin/sh` (ash) syntax: no bash arrays.
3. Back it up on the NAS as `<name>.pre-<reason>`, then `sudo install -o root -g root -m 755`.
4. Run it once through DSM or by hand and read the new `update.log` lines.
5. Refresh [`../assets/nas-snapshot/`](../assets/nas-snapshot/) and record the change in the history file.
