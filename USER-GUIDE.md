# HolyArrs NAS User Guide

> Ask Claude in this folder and it handles the work. This guide is for when you want to see, check or change something on the NAS yourself.

---

## 1. OVERVIEW

Everything here works on your home network only. Passwords live in Proton Pass, never in this file. Type each command on one line in the Mac Terminal. Commands with `sudo` ask for your DSM password once.

| Part | Address | Sign in |
|---|---|---|
| HolyArrs (finds and organises) | [192.168.1.10:6262](http://192.168.1.10:6262) | Continue with Plex, or your owner account |
| qBittorrent (downloads, through the VPN only) | [192.168.1.10:8080](http://192.168.1.10:8080) | admin, with the login in Proton Pass |
| Plex (plays on the Apple TV) | the Plex app | your Plex account |
| DSM (the NAS itself) | [192.168.1.10:5001](https://192.168.1.10:5001) | your DSM account |
| Home Assistant | [192.168.1.20:8123](http://192.168.1.20:8123) | your Home Assistant account |

---

## 2. THE EASIEST WAY: ASK CLAUDE

Open Claude Code in this folder (`AI Systems/HolyArrs NAS`) and say what you want, for example "status", "check for a new HolyArrs update", "update" or "send the to-do list". Claude reads this folder's instructions and knows the setup.

When Claude says SSH needs your password, type `! ssh -fN nas` in the prompt and enter your DSM password. That opens a connection for 4 hours.

---

## 3. USE HOLYARRS

1. Open [HolyArrs](http://192.168.1.10:6262) in Safari at home and sign in.
2. To add a movie or show, search for it and press **Add**, or add it to your Plex watchlist. Quality is Standard (1080p).
3. For one title in 4K, open its page, choose More actions, then Settings and set the quality to 4K.
4. **Downloads** shows what is downloading. A finished download lands in Movies or Series and stops seeding at once. It appears in Plex by itself.
5. Only new episodes download by themselves. For an old missing episode, open the show and search for that episode.
6. Deleting a title together with its files removes it from the NAS permanently. The mirror does not keep a copy.

---

## 4. WHAT RUNS BY ITSELF

| When | What |
|---|---|
| Every Sunday 04:00 | Updates HolyArrs, qBittorrent and the VPN, checks the VPN and saves your settings (DSM task `holyarrs-weekly-update`) |
| Every day 05:30 | Checks the VPN, puts qBittorrent on the right port, restarts what has stopped (`holyarrs-daily-vpn-check`) |
| 3 minutes after every NAS restart | The same check, because a DSM update restart can leave the VPN stopped (`holyarrs-vpn-check-at-boot`) |
| Every day | HolyArrs backs itself up (keeps 7 daily and 4 weekly copies) |

All of these are in DSM, Control Panel, Task Scheduler. The log is `/volume1/docker/update.log`. Read the last lines with: `ssh -t nas 'sudo tail -15 /volume1/docker/update.log'`

---

## 5. CHECK THAT EVERYTHING IS FINE

1. In HolyArrs, open Settings, Health checks. Every row should read **Fine**.
2. Containers: `ssh -t nas 'sudo /usr/local/bin/docker ps --format "{{.Names}} {{.Status}}"'` should show `holyarrs`, `gluetun` and `qbittorrent` as `Up`, with gluetun `healthy`.
3. VPN: `ssh -t nas 'sudo /usr/local/bin/docker exec qbittorrent curl -s https://ifconfig.co'` must print a Proton address, never your home address. No answer means the VPN is down, which is safe: downloads wait.
4. Everything at once, from the skill folder: `bash scripts/health-check.sh --root`. It asks for your DSM password once, and every line should read `ok`.

---

## 6. AFTER A RESTART OR POWER CUT

The NAS switches itself back on after a power cut. QuickConnect is off, so DSM is only reachable at home.

1. In DSM, open Storage Manager and check that Volume 1 is unlocked. Unlock it if DSM asks.
2. Wait 5 minutes. The startup check starts HolyArrs, qBittorrent and the VPN.
3. If HolyArrs or qBittorrent still does not open: `ssh -t nas 'sudo /bin/sh /volume1/docker/vpn-check.sh'`

---

## 7. NEW VPN KEY

Create a new WireGuard config in your Proton account (GNU/Linux, NAT-PMP on), save it to Downloads and ask Claude to swap it. Then delete the old config in Proton. Claude moves the key without showing it.

---

## 8. GO BACK TO AN EARLIER VERSION

1. Read the last update's `before:` line in the log, for example `holyarrs before: holyarrs/holyarrs:latest = 1.2.0`.
2. Ask Claude to pin that version, or change `holyarrs/holyarrs:latest` to `holyarrs/holyarrs:1.2.0` in `/volume1/docker/qbittorrent/docker-compose.yml`.
3. Start it again: `ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose up -d'`
4. If HolyArrs shows a page about newer data, press **Put back the data from before the update**.
5. While a version is pinned, the Sunday job keeps it. Switch back to `latest` once a fixed version is out.

---

## 9. BACKUPS

- HolyArrs backs itself up every day and before each update.
- The Sunday job also saves `/volume1/docker/backups/settings-<date>.tgz` (newest 8). It holds HolyArrs's backups and master key, the compose file, qBittorrent's settings and the VPN key.
- Download the **key kit** once (HolyArrs, Settings, Backups, Download key kit) and keep it in Proton Pass. Without it, a backup's saved passwords cannot be read on a new machine.
- All of these sit on the NAS itself. A copy elsewhere (Hyper Backup to a USB drive or the cloud) is still your decision.

---

## 10. ADD A LIBRARY FOLDER

1. Create the folder under `/volume1/media` in File Station, for example `/volume1/media/Documentaries`.
2. In HolyArrs, go to Settings, Library folders, Add and choose `/data/Documentaries`. HolyArrs sees `/volume1/media` as `/data`.
3. Add the same folder as a library in Plex.

---

## 11. REMOVE HOLYARRS COMPLETELY

Your Movies, Series and Plex are not touched by any of these steps.

1. `ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose down'`
2. `ssh -t nas 'sudo /usr/local/bin/docker image rm holyarrs/holyarrs:latest lscr.io/linuxserver/qbittorrent:latest qmcgaw/gluetun:latest'`
3. In DSM, Control Panel, Task Scheduler, delete `holyarrs-weekly-update`, `holyarrs-daily-vpn-check` and `holyarrs-vpn-check-at-boot`.
4. In File Station, delete `/volume1/docker/holyarrs`, `/volume1/docker/qbittorrent`, `/volume1/docker/backups`, `update.sh`, `vpn-check.sh`, `update.log` and the empty `/volume1/media/downloads`.

---

## 12. TROUBLESHOOTING

| What you see | Why | Fix |
| --- | --- | --- |
| Claude says SSH needs your password | The 4-hour connection expired | Type `! ssh -fN nas` in Claude Code and enter your DSM password |
| HolyArrs and qBittorrent both refuse to open | The VPN stopped, usually after a NAS restart | Wait 5 minutes after a restart, then run `ssh -t nas 'sudo /bin/sh /volume1/docker/vpn-check.sh'` |
| qBittorrent says "firewalled" | Its port no longer matches the VPN's | Run the same `vpn-check.sh` command. It fixes the port and restarts qBittorrent |
| Plex does not show new titles | Plex lost its link with HolyArrs, or missed a rescan | In HolyArrs, Settings, Linked apps, Media servers, press **Test** on Plex. Then in Plex, open Films or TV Programmes, More, Scan Library Files. If Test fails, sign in to Plex again from that page |
| The VPN check prints your home address | The VPN is not protecting downloads | Stop qBittorrent at once: `ssh -t nas 'sudo /usr/local/bin/docker stop qbittorrent'`, then ask Claude |
| An update left HolyArrs not opening | One part was started on its own | `ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose up -d'` |

---

## 13. RELATED RESOURCES

- [README.md](./README.md): what this system is and how a session works in it
- [AGENTS.md](./AGENTS.md): the rules every Claude session here follows
- [references/history-and-open-items.md](./references/history-and-open-items.md): your to-do list and what was decided
- [references/troubleshooting.md](./references/troubleshooting.md): the full symptom-to-fix list
- [HolyArrs docs](https://docs.holyarrs.com): the official documentation
