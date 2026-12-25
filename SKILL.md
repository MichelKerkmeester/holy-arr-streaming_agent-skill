---
name: sk-holyarrs-nas
description: Operate, update and troubleshoot the home Synology NAS running HolyArrs, qBittorrent, Proton VPN, Plex and Home Assistant.
allowed-tools: [Read, Write, Edit, Bash, Glob, Grep, WebFetch, WebSearch]
version: 1.0.2.0
---

<!-- Keywords: holyarrs, nas, synology, ds224+, genesis, qbittorrent, gluetun, proton vpn, wireguard, plex, home assistant, docker compose, update holyarrs, holyarrs update, vpn check, firewalled, port forwarding, dsm, task scheduler, media server, apple tv, downloads, seeding, backups -->

# HolyArrs NAS Operator

Runs the operator's home media NAS safely: a Synology DS224+, where HolyArrs finds and files movies and shows, qBittorrent downloads them through a Proton VPN, Plex plays them on the Apple TV, and a Home Assistant VM runs beside them.

The operator is not a Linux or NAS specialist and wants to do as little by hand as possible. A session does the work over SSH and the Aside browser, and asks only for decisions, passwords and clicks that only the operator can make.

---

## 1. WHEN TO USE

### Activation Triggers

Use this skill when the request:
- asks about the NAS, HolyArrs, qBittorrent, gluetun, the VPN, Plex, the media library or the Home Assistant VM on it,
- asks whether there is a new HolyArrs version, what is new in it, or to install it,
- asks for a status or health check, a to-do list, or why something stopped working,
- asks to change a HolyArrs, qBittorrent, VPN, DSM task or DSM package setting,
- mentions downloading, seeding, Usenet, SABnzbd, trackers, a new Proton config or a WireGuard key.

Representative phrases: "check for new holyarr update", "status", "is everything ok on the nas", "qbittorrent is firewalled", "I have a new vpn config", "send the to-do list again".

### When NOT to Use

- Home Assistant automations or devices: the VM is only checked for "running" here.
- The operator's router, Apple TV or Plex client settings: out of reach from the NAS.
- Building a new spec packet's documents: that is system-spec-kit's job, and this skill only says where the track lives.

---

## 2. SMART ROUTING

The request's topic selects one reference, and [`references/system-map.md`](./references/system-map.md) loads first in every session as the base model. Access questions, and any first NAS command, add [`references/access.md`](./references/access.md). Update, VPN, automation, settings, backup, incident and to-do requests each add their own reference.

A request that names only Home Assistant devices or automations, the router or the Apple TV matches nothing here. Say so instead of loading a near-miss reference.

The machine router, its intent signals and resource map live in [`ROUTER.md`](./ROUTER.md), which calls `discover_markdown_resources()` and `_guard_in_skill()` and returns `UNKNOWN_FALLBACK` on no match. Read it before loading a skill-local resource.

---

## 3. HOW IT WORKS

### Workflow

1. **Orient.** Read `local/site.md` first when it exists: the tracked references use example addresses and placeholders, and that git-ignored file maps them to this NAS's real values. Then read `references/system-map.md` and the routed reference. At the start of a session that will change something, read `local/history-and-open-items.md` (the real timeline and open items), or `references/history-and-open-items.md` when no local copy exists.
2. **Reach the NAS.** Test the SSH socket without prompting: `ssh -o BatchMode=yes -o ConnectTimeout=5 nas true`. If it fails, ask the operator to type `! ssh -fN nas`. LAN checks (curl to the ports) work without SSH.
3. **Check before acting.** Run `scripts/health-check.sh` (read-only, about 20 seconds). Without root it runs the LAN checks and the mirror and skips the rest; for the full check, hand the operator `bash scripts/health-check.sh --root` to run in Terminal. Root commands are `ssh -t nas 'sudo ...'` lines the operator runs ([`references/access.md`](./references/access.md) §3). For a fault, read the container's `State.Error` and logs before changing anything.
4. **Act with a rollback.** Back up any file before editing it (`<file>.pre-<reason>`). Name the rollback. Wait for the operator's yes before an install, a removal, a DSM-level change or anything irreversible. Routine container restarts and the proven update procedure need no extra yes once the operator asked for the update.
5. **Verify.** Rerun the health check and read the output. For HolyArrs changes, reload the settings page and read the value back.
6. **Record.** Append a dated line to `local/history-and-open-items.md` (timeline and open items; never to the tracked template) and to the current spec packet's log under `specs/personal/holyarrs/`. If a script, the compose file or a setting changed, update the matching reference and `assets/nas-snapshot/`.
7. **Report** in plain words: what was wrong, what changed, how it was proven, and the one thing that is the operator's to do.

### Output Contract

A plain-language status for a non-specialist: the outcome first, then a short list of what changed and how it was checked, then open items. Every command the operator must type is one line.

### Verification

`bash scripts/health-check.sh --root`, run by the operator, exits 0 with every line `ok`. The plain run exits 0 when every check that ran passed: `skip nas-side` means SSH was closed, and `skip root-checks` means the root-only checks did not run.

---

## 4. RULES

### ✅ ALWAYS

- Treat the NAS as the source of truth. Re-read live state before relying on a reference, and fix the reference when they differ.
- Use full binary paths under sudo (`/usr/local/bin/docker`, `/usr/syno/bin/synowebapi`), and write root commands as `ssh -t nas 'sudo ...'` for the operator to run.
- Start or recreate the VPN project as a whole: `cd /volume1/docker/qbittorrent && docker compose up -d`.
- Keep qBittorrent and HolyArrs inside gluetun's network. After any VPN change, prove that the public IP is not the home IP.
- Back up a config file before editing it, and the HolyArrs config folder before an update.
- Check that Home Assistant is still up after NAS-level work.

### ❌ NEVER

- Never print, store or pass on a password, token or key: the WireGuard key, the Plex token or the qBittorrent login. Never type the DSM password for the operator.
- Never move, rename or delete media files in `/volume1/media/Movies` or `Series` by hand. HolyArrs owns them.
- Never reboot the NAS, update DSM, change storage, volumes, encryption, users or groups without an explicit yes.
- Never install or remove a DSM package without an explicit yes.
- Never run `compose up --no-deps` on one service of the VPN project.
- Never expose a port to the internet: no port forward, reverse proxy or QuickConnect rule.
- Never touch a browser tab outside `192.168.1.*` in Aside.
- Never make recursive permission or ACL changes.

### ⚠️ ESCALATE IF

- SSH is closed and the task needs the NAS side: ask for `! ssh -fN nas`.
- The VPN check shows the home IP. Stop qBittorrent first, then report.
- A fix would change the VPN design, the storage layout or a settled decision in `local/history-and-open-items.md`.
- The same symptom survives three fixes.

---

## 5. SUCCESS CRITERIA

The task is complete when:
- the requested outcome is observed live: health check, settings read back, or log lines,
- the health check passes, and Home Assistant is up,
- the history file, the spec packet log and any changed reference or snapshot match the new state,
- the reply names any open item that is the operator's.

---

## 6. INTEGRATION POINTS

### Inputs

- The operator's open SSH control socket (`nas` alias), the Aside browser signed in to HolyArrs, `gh` and `curl` for release checks.

### Outputs

- Changes on the NAS, dated lines in `local/history-and-open-items.md`, and spec packet logs under `specs/personal/holyarrs/`.

### Related Workflows

- `system-spec-kit` (in the Skilled repo) owns spec packet documents and their validation.
- The operator-facing guide is [`USER-GUIDE.md`](./USER-GUIDE.md). Keep it in step when a procedure the operator follows changes.

---

## 7. REFERENCES AND RELATED RESOURCES

### Core References

- [`references/system-map.md`](./references/system-map.md): what runs where.
- [`references/access.md`](./references/access.md): SSH, root, DSM API, Aside, secrets.
- [`references/updates.md`](./references/updates.md): checking, installing and rolling back updates.
- [`references/vpn-and-privacy.md`](./references/vpn-and-privacy.md): gluetun, the key, ports, leaks, outbound calls.
- [`references/automation.md`](./references/automation.md): the DSM tasks and the two scripts.
- [`references/holyarrs-settings.md`](./references/holyarrs-settings.md): current settings and their reasons.
- [`references/backups-and-restore.md`](./references/backups-and-restore.md): what is backed up and how to restore it.
- [`references/troubleshooting.md`](./references/troubleshooting.md): symptom to fix.
- [`references/history-and-open-items.md`](./references/history-and-open-items.md): timeline, open items, settled decisions.

### Templates and Assets

- `assets/nas-snapshot/`: copies of `docker-compose.yml`, `update.sh` and `vpn-check.sh` as of 2026-11-24, with `update.sh` refreshed on 2026-12-25.
- `scripts/health-check.sh`: the read-only health check.

### Loading Notes

- Load only the routed reference. `system-map.md` is the one that always loads.
