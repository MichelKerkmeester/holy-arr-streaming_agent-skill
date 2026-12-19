---
title: "HolyArrs NAS System Map"
description: "What runs where on the Synology DS224+: hardware, storage, network, the three-container VPN project, Plex, Home Assistant, paths, ports and how a download flows."
trigger_phrases:
  - "how does the nas work"
  - "holyarrs setup overview"
  - "which containers run on the nas"
  - "where are the media files"
importance_tier: important
contextType: general
version: 1.0.0.0
---

# HolyArrs NAS System Map

The whole home media setup on one page. Facts were read live on 2026-11-24. The NAS is the source of truth: when this file and the NAS disagree, read the NAS and update this file.

---

## 1. OVERVIEW

### Purpose

Gives a session the mental model before it touches anything: what each part does, where it lives and what depends on what.

### When to Use

Read it first in any session about the NAS, HolyArrs, qBittorrent, the VPN, Plex or Home Assistant. Go to [access.md](./access.md) for how to reach each part.

---

## 2. HARDWARE AND DSM

| Item | Value |
|---|---|
| NAS | Synology DS224+, x86_64 Intel, 5.8 GB RAM, timezone set in DSM |
| DSM | 7.4.1 build 90080 Update 2. DSM installs small updates by itself and restarts (it did on 2026-11-22 11:21) |
| Packages | AntiVirus, ContainerManager (Docker 24.0.2, compose v2.20.1), FileStation, PlexMediaServer, QuickConnect (off), ReplicationService, SMBService, ScsiTarget, SecureSignIn, StorageManager, SupportService, SynoFinder, SynoOnlinePack_v2, Virtualization |
| Package auto-update | On for all packages (`pkg_autoupdate_all="yes"`), so Plex and Container Manager update themselves |
| Power | Restore power after an outage: on. QuickConnect: off, so DSM is only reachable at home |
| Mac | The operator's Mac is on the same LAN |

19 unused packages were removed on 2026-11-17 and 18 (DNS, DHCP, Proxy, WebDAV, Cloud Sync, Drive, USB Copy, Node.js, PHP, Python2 and others). The ones left are in use or are system packages DSM will not remove.

---

## 3. STORAGE

| Item | Value |
|---|---|
| Pool | Storage Pool 1, two 2 TB SSDs, SHR with 1-disk protection (a mirror). `/proc/mdstat` md2 must read `[2/2] [UU]` |
| Volume | `/volume1`, btrfs, encrypted (`/dev/mapper/cryptvol_1`), 1.8 TB, about 760 GB free on 2026-11-24 |
| Volume 2 | Gone. It was merged into the mirror on 2026-11-17. Any path with `/volume2` is stale |
| Media | `/volume1/media/Movies`, `/volume1/media/Series`, `/volume1/media/downloads` (shared folder `media`) |
| Docker data | `/volume1/docker` (shared folder `docker`), Docker's own root `/volume1/@docker` |
| Plex data | Shared folder `PlexMediaServer` on Volume 1 |

The mirror protects against one SSD failing. It is not a backup: a deleted file is gone from both SSDs. All backups also sit on this NAS (see [backups-and-restore.md](./backups-and-restore.md)).

Downloads and the library are on the same filesystem, so HolyArrs imports a finished download as a hardlink: instant and no extra space.

---

## 4. THE VPN PROJECT (THREE CONTAINERS)

One Docker Compose project, `qbittorrent`, in `/volume1/docker/qbittorrent/docker-compose.yml`. A copy is in [`../assets/nas-snapshot/docker-compose.yml`](../assets/nas-snapshot/docker-compose.yml).

| Container | Image | Role |
|---|---|---|
| `gluetun` | `qmcgaw/gluetun:latest` | Proton VPN over WireGuard with port forwarding. Owns the network for the other two and publishes their ports |
| `qbittorrent` | `lscr.io/linuxserver/qbittorrent:latest` | The downloader. `network_mode: service:gluetun` |
| `holyarrs` | `holyarrs/holyarrs:latest` | Finds, requests, sends to qBittorrent, imports and renames into the library, tells Plex. `network_mode: service:gluetun` |

Both apps share gluetun's network, so every internet connection they make leaves through the VPN, and they have no internet at all when the VPN is down. That is the kill switch. LAN traffic is allowed by `FIREWALL_OUTBOUND_SUBNETS=192.168.1.0/24`, which is how HolyArrs reaches Plex on 32400 and qBittorrent on 8080.

Consequences a session must know:
- If `gluetun` is not running, neither app can start ("cannot join network of a non running container").
- Recreating `gluetun` means recreating the other two. Start the whole project with `docker compose up -d`, never one service with `--no-deps`: that fails with "network service:gluetun not found".
- `depends_on: service_healthy` means qBittorrent and HolyArrs wait for a healthy VPN.

Users and mounts: `PUID=1026` (the operator's DSM account), `PGID=100` (users), `TZ=Etc/UTC`. Both apps mount `/volume1/media` as `/data` and their own config folder as `/config`.

---

## 5. ADDRESSES AND PORTS

| Service | Address | Notes |
|---|---|---|
| DSM | `http://192.168.1.10:5000` and `https://192.168.1.10:5001` | Self-signed certificate on 5001 |
| SSH | 192.168.1.10 port <ssh-port> | Mac alias `nas`; see [access.md](./access.md) |
| HolyArrs | `http://192.168.1.10:6262` | Published by gluetun |
| qBittorrent web UI | `http://192.168.1.10:8080` | Published by gluetun on the LAN address only |
| Plex | `http://192.168.1.10:32400` | Native DSM package, not a container |
| Home Assistant | `http://192.168.1.20:8123` | A VM in Virtualization (2 vCPU, 3 GB), not a container |
| gluetun control server | port 8000 inside the container | Needs auth; not used |

Nothing is forwarded from the internet as far as was checked. QuickConnect is off. No DDNS name is set.

---

## 6. PLEX AND HOME ASSISTANT

- Plex 1.43.5 is a DSM package. Libraries: **Films** -> `/volume1/media/Movies`, **TV Programmes** -> `/volume1/media/Series`. Playback is on the operator's Apple TV. HolyArrs does not play video; it only tells Plex to rescan. HolyArrs sees `/data`, Plex sees `/volume1/media`; the Plex card in HolyArrs maps one to the other.
- Home Assistant runs as a VM on Volume 1. Its full backups go to Home Assistant Cloud. It is not part of the VPN project, and none of the HolyArrs work changes it. Check it is still `running` after NAS work.

---

## 7. HOW A DOWNLOAD FLOWS

```text
Request (HolyArrs search, Plex watchlist, or a new episode)
  -> HolyArrs searches its Sources (Knaben, TorrentsCSV) through the VPN
  -> picks a release by the Pick rules (Standard 1080p by default)
  -> sends it to qBittorrent (category "holyarrs", save path /data/downloads)
  -> qBittorrent downloads through the VPN on the Proton-forwarded port
  -> seeding stops at once (max seeding time 0)
  -> HolyArrs imports a hardlink into /data/Movies or /data/Series, renames it, saves .srt subtitles
  -> HolyArrs removes the torrent and its download copy ("Remove after seeding", "Also delete its files")
  -> HolyArrs tells Plex to rescan that folder, and it appears on the Apple TV
```

Only new episodes and new requests search by themselves. Old missing episodes in shows already in the library are not searched automatically: the "Search for missing" schedule is off, by the operator's choice (pending, see [history-and-open-items.md](./history-and-open-items.md)).

---

## 8. FILES ON THE NAS

| Path | What |
|---|---|
| `/volume1/docker/qbittorrent/docker-compose.yml` | The one compose file for all three containers. Backups beside it: `.pre-vpn`, `.pre-mirror`, `.pre-proxy`, `.pre-mtu` |
| `/volume1/docker/qbittorrent/secrets/wireguard_private_key` | The Proton WireGuard private key, root only (600). Never print it |
| `/volume1/docker/qbittorrent/secrets/wireguard_private_key.old-<config>` | The previous key, kept until the operator revokes <old config> in Proton |
| `/volume1/docker/qbittorrent/config` | qBittorrent settings |
| `/volume1/docker/holyarrs/config` | HolyArrs data: `holyarrs.db`, `holyarrs-events.db`, `holyarrs.key` (master key), `backups/`, `artwork/`, `logs/` |
| `/volume1/docker/holyarrs/docker-compose.yml.moved-into-qbittorrent-project` | The old standalone HolyArrs compose file, kept for reference, not used |
| `/volume1/docker/update.sh` | The weekly update job |
| `/volume1/docker/vpn-check.sh` | The VPN and port check (daily, at boot, after updates) |
| `/volume1/docker/update.log` | Log of both scripts; `vpn-check:` lines come from the check |
| `/volume1/docker/backups/` | Root-only (700) weekly settings archives and the newest pre-update archive |
