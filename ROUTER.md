---
title: "HolyArrs NAS Router"
description: "Sibling router for sk-holyarrs-nas: the intent signals, the resource map and the no-match checklist a reader parses first."
trigger_phrases:
  - "sk-holyarrs-nas router"
  - "sk-holyarrs-nas routing"
importance_tier: normal
contextType: general
version: 1.0.0.0
router_state: active
skill_pointer: SKILL.md
---

# HolyArrs NAS Router

The machine router for [`SKILL.md`](./SKILL.md). `SKILL.md` keeps the short routing prose and the
link that points here. This file holds the declaration a reader parses to decide what loads.

---

## 1. OVERVIEW

### Purpose

Requests reach this skill when they are about the home NAS: its access, its containers, HolyArrs and its updates, the VPN, the scheduled jobs, settings, backups, a fault, or the operator's to-do list. Each request family maps to one reference under `references/`. The system map is the base model and always loads first.

The router answers one question: given a request, which skill-local resources load, in what order, and
what happens when nothing matches. Every path below stays inside `references/` and `assets/`, and no resource
other than `DEFAULT_RESOURCE` loads before an intent selects it.

### Usage

- Deciding which reference a NAS request loads.
- Checking what happens when no intent matches.

---

## 2. INTENT MODEL

- **`ACCESS`**: ssh, login, permission denied, sudo, synowebapi, aside, password. Loads `references/access.md`.
- **`UPDATES`**: update, new version, what's new, release, roll back, pin a version, DSM update. Loads `references/updates.md` and `references/access.md`.
- **`VPN`**: vpn, proton, wireguard, gluetun, key, config, firewalled, port forward, leak, privacy, calling home, MTU, speed. Loads `references/vpn-and-privacy.md`.
- **`AUTOMATION`**: vpn-check, update.sh, task scheduler, daily, weekly, boot, automatic, cron, log. Loads `references/automation.md`.
- **`SETTINGS`**: holyarrs setting, quality, pick rules, sources, downloader, seeding, delete, watchlist, naming, subtitles, alerts, sign-in. Loads `references/holyarrs-settings.md`.
- **`BACKUPS`**: backup, restore, key kit, snapshot, hyper backup, master key. Loads `references/backups-and-restore.md`.
- **`TROUBLESHOOT`**: not working, down, stopped, not loading, error, broken, plex not showing, failed, status, health. Loads `references/troubleshooting.md`.
- **`HISTORY`**: to-do, todo, open items, what's left, what changed, history, decided. Loads `references/history-and-open-items.md`.

Every route loads `references/system-map.md` first as `DEFAULT_RESOURCE`.

---

## 3. MACHINE ROUTER

The one machine-readable projection of the intent model above, written as `## MACHINE ROUTER` so every
reader finds it. This section is the last in the file, and it holds the only pseudocode.

```python
from pathlib import Path

SKILL_ROOT = Path(__file__).resolve().parent
RESOURCE_BASES = (SKILL_ROOT / "references", SKILL_ROOT / "assets")

DEFAULT_RESOURCE = "references/system-map.md"

INTENT_SIGNALS = {
    "ACCESS": {"weight": 4, "keywords": ["ssh", "login", "log in", "permission denied", "sudo", "synowebapi", "aside", "password"]},
    "UPDATES": {"weight": 4, "keywords": ["update", "new version", "what's new", "whats new", "release", "roll back", "rollback", "pin", "dsm update"]},
    "VPN": {"weight": 4, "keywords": ["vpn", "proton", "wireguard", "gluetun", "vpn key", "vpn config", "firewalled", "port forward", "leak", "privacy", "calling home", "mtu", "speed"]},
    "AUTOMATION": {"weight": 3, "keywords": ["vpn-check", "update.sh", "task scheduler", "daily", "weekly", "boot", "automatic", "cron", "update.log"]},
    "SETTINGS": {"weight": 3, "keywords": ["holyarrs setting", "quality", "pick rules", "sources", "downloader", "seeding", "delete", "watchlist", "naming", "subtitles", "alerts", "sign-in"]},
    "BACKUPS": {"weight": 3, "keywords": ["backup", "restore", "key kit", "snapshot", "hyper backup", "master key"]},
    "TROUBLESHOOT": {"weight": 3, "keywords": ["not working", "down", "stopped", "not loading", "error", "broken", "plex not showing", "failed", "status", "health"]},
    "HISTORY": {"weight": 3, "keywords": ["to-do", "todo", "to do list", "open items", "what's left", "what changed", "history", "decided"]},
}

RESOURCE_MAP = {
    "ACCESS": ["references/access.md"],
    "UPDATES": ["references/updates.md", "references/access.md"],
    "VPN": ["references/vpn-and-privacy.md"],
    "AUTOMATION": ["references/automation.md"],
    "SETTINGS": ["references/holyarrs-settings.md"],
    "BACKUPS": ["references/backups-and-restore.md"],
    "TROUBLESHOOT": ["references/troubleshooting.md"],
    "HISTORY": ["references/history-and-open-items.md"],
}

UNKNOWN_FALLBACK_CHECKLIST = [
    "Confirm the request is about the NAS, HolyArrs, qBittorrent, the VPN, Plex or the Home Assistant VM",
    "Name the part that misbehaves or the setting to change",
    "Confirm whether the SSH socket is open before NAS-side work",
]

def discover_markdown_resources() -> set[str]:
    docs = []
    for base in RESOURCE_BASES:
        if base.exists():
            docs.extend(path for path in base.rglob("*.md") if path.is_file())
    return {doc.relative_to(SKILL_ROOT).as_posix() for doc in docs}

def _guard_in_skill(relative_path: str) -> str:
    resolved = (SKILL_ROOT / relative_path).resolve()
    resolved.relative_to(SKILL_ROOT)
    if resolved.suffix.lower() != ".md":
        raise ValueError(f"Only skill-local markdown resources are routable: {relative_path}")
    return resolved.relative_to(SKILL_ROOT).as_posix()

def select_resources_for_request(request, inventory):
    text = request.lower()
    scores = {}
    for intent, spec in INTENT_SIGNALS.items():
        hits = sum(1 for keyword in spec["keywords"] if keyword in text)
        if hits:
            scores[intent] = hits * spec["weight"]
    if not scores:
        return []
    ranked = sorted(scores, key=scores.get, reverse=True)
    selected = [DEFAULT_RESOURCE]
    for intent in ranked[:2]:
        selected.extend(RESOURCE_MAP[intent])
    return selected

def route_resources(request):
    inventory = discover_markdown_resources()
    selected = select_resources_for_request(request, inventory)
    if not selected:
        return {"load_level": "UNKNOWN_FALLBACK", "needs_disambiguation": True, "resources": [], "checklist": UNKNOWN_FALLBACK_CHECKLIST}

    loaded = []
    for relative_path in selected:
        guarded = _guard_in_skill(relative_path)
        if guarded in inventory and guarded not in loaded:
            load(guarded)
            loaded.append(guarded)
    return {"resources": loaded}
```

A request that matches no intent returns `UNKNOWN_FALLBACK` with that checklist, never a silent default
and never an empty result. At most the two best-scoring intents load, after the system map.
