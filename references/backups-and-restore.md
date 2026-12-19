---
title: "HolyArrs NAS Backups and Restore"
description: "Every backup that exists for HolyArrs, qBittorrent, the VPN key, Plex and Home Assistant, where it lives, what it holds, how to restore it, and what is still not covered."
trigger_phrases:
  - "holyarrs backup"
  - "restore holyarrs"
  - "is my nas backed up"
  - "key kit"
importance_tier: normal
contextType: general
version: 1.0.0.0
---

# HolyArrs NAS Backups and Restore

Every backup below sits on this one NAS, apart from Home Assistant's. A fire, theft or a failed volume takes them all.

---

## 1. OVERVIEW

### Purpose

Lists what can be restored and from where, before anyone needs it in a hurry.

### When to Use

Read before any risky change, after data loss, and to answer "am I backed up".

---

## 2. WHAT EXISTS

| Backup | Where | Holds | Made by |
|---|---|---|---|
| HolyArrs automatic backups | `/volume1/docker/holyarrs/config/backups/` | Database copies (Balanced: 7 daily, 4 weekly) and a zip before each version change | HolyArrs |
| Weekly settings archive | `/volume1/docker/backups/settings-<date>.tgz`, root 600, newest 8 | HolyArrs backups and `holyarrs.key`, plus the whole qbittorrent folder: compose file, qBittorrent settings, VPN key | `update.sh` |
| Pre-update archives | `/volume1/docker/backups/settings-pre-<version>-<time>.tgz`, root 600 | The whole `holyarrs/config` folder, including HolyArrs's own `backups/` and `artwork/` | Made by hand before a manual update. Keep the newest one only; older ones were deleted on 2026-11-25 |
| Home Assistant | Home Assistant Cloud | Full automatic backups | Home Assistant |
| Media files | None | | The mirror is not a backup |

Archive sizes: the settings archive grew from 28 MB to about 845 MB on 2026-11-22, because HolyArrs's own backups inside it grew (the main database is about 330 MB). Pre-update archives grow faster: 220 MB before 1.2.0, 1.1 GB before 1.3.0, 2.2 GB before 1.3.1, 2.4 GB before 1.3.6, because they also hold `artwork/` (about 1 GB). On 2026-11-25 the operator had the two older pre-update archives and the one-off Plex data archive from 2026-11-17 deleted, which left 3.0 GB in `/volume1/docker/backups`. After the 1.3.6 update on 2026-11-28 it holds 5.4 GB, and `/volume1` has about 756 GB free.

---

## 3. THE MASTER KEY AND KEY KIT

HolyArrs encrypts stored passwords with `/config/holyarrs.key`. A backup without that key cannot read its saved passwords on a new machine. The weekly archive includes it. The operator should also download the **key kit** once (Settings, Backups, Download key kit) and keep it in Proton Pass. Whether that was done is an open item.

---

## 4. RESTORE HOLYARRS

From HolyArrs's own backups:
1. `ssh -t nas 'sudo /usr/local/bin/docker stop holyarrs'`
2. List: `ssh -t nas 'sudo /usr/local/bin/docker run --rm -e PUID=1026 -e PGID=100 -v /volume1/docker/holyarrs/config:/config holyarrs/holyarrs:latest restore --list'`
3. Restore: the same command with `restore <name>` instead of `restore --list`.
4. `ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose up -d'`

The data it replaces moves to `backups/before-restore-<time>`, so a restore can be undone. To undo a version update, use [updates.md](./updates.md) §6 instead.

From a settings archive (for example, the config folder itself is damaged): stop the project, move the damaged folder aside (do not delete it), extract the archive with `sudo tar -xzf <archive> -C /volume1/docker`, check that the owner is `1026:100`, and start the project.

---

## 5. NOT COVERED YET

- No copy off the NAS (Hyper Backup to USB or cloud). It is the operator's decision.
- No btrfs snapshot schedule was set up in these sessions (the Snapshot Replication package, `ReplicationService`, is installed). Snapshots are recommended and wait on the operator's yes.
- The media itself has no backup. Re-downloading through HolyArrs is the recovery.
