---
title: "HolyArrs NAS References"
description: "The nine operating documents a session loads by topic to run the HolyArrs NAS media stack."
trigger_phrases:
  - "holyarrs nas references"
  - "nas operating docs"
---

# References

> The nine operating documents behind the `sk-holyarrs-nas` skill, one per topic.

---

## 1. OVERVIEW

Each file covers one part of running the NAS. `ROUTER.md` picks which ones a request loads. `system-map.md` loads in every session, and `history-and-open-items.md` loads before any change.

---

## 2. CONTENTS

| File | What it covers |
| --- | --- |
| [`system-map.md`](./system-map.md) | What runs where on the DS224+: hardware, storage, network, the three-container VPN project, Plex, Home Assistant, paths and ports |
| [`access.md`](./access.md) | How a session reaches each part: the SSH alias, root through the temporary sudoers file, the DSM API and the Aside browser |
| [`updates.md`](./updates.md) | Checking for and installing a new HolyArrs, qBittorrent or gluetun version, and rolling one back |
| [`vpn-and-privacy.md`](./vpn-and-privacy.md) | The Proton VPN in gluetun, port forwarding, swapping the WireGuard key, the MTU fix and leak checks |
| [`automation.md`](./automation.md) | The weekly update and the daily VPN check: what each step does, where it logs and how to change it |
| [`holyarrs-settings.md`](./holyarrs-settings.md) | The HolyArrs settings this install runs with, and the ones left off on purpose |
| [`backups-and-restore.md`](./backups-and-restore.md) | Every backup that exists, where it lives and how to restore it |
| [`troubleshooting.md`](./troubleshooting.md) | Symptom to fix, built from incidents that really happened |
| [`history-and-open-items.md`](./history-and-open-items.md) | The dated timeline, the operator's open items and the settled decisions |

---

## 3. USAGE

Change a reference in the same session that changes the NAS. Add a dated line to `history-and-open-items.md` for every change, as `SKILL.md` asks.

---

## 4. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`../ROUTER.md`](../ROUTER.md) | Maps each request to the references it loads |
| [`../SKILL.md`](../SKILL.md) | The workflow and rules these references serve |
| [`../assets/nas-snapshot/`](../assets/nas-snapshot/) | Copies of the scripts and compose file the references describe |
