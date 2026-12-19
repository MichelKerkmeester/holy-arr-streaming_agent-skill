---
title: "HolyArrs NAS Scripts"
description: "The read-only health check a session runs from the Mac before and after any change."
trigger_phrases:
  - "holyarrs nas scripts"
  - "nas health check script"
---

# Scripts

## 1. OVERVIEW

`scripts/` holds the one script a session runs from the Mac. It changes nothing on the NAS.

---

## 2. KEY FILES

| File | What it does |
| --- | --- |
| [`health-check.sh`](./health-check.sh) | Checks the five web pages on the LAN, then over SSH the three containers, the VPN's public IP, the forwarded port, the storage mirror and the Home Assistant VM |

---

## 3. ENTRYPOINTS

```bash
bash scripts/health-check.sh          # LAN checks and the mirror, no password
bash scripts/health-check.sh --root   # every check; sudo asks for the DSM password
```

It prints one line per check and takes about 20 seconds. The NAS-side checks need the `nas` SSH socket. Open it once with `ssh -fN nas`. Without it the script prints `skip nas-side`. Most NAS-side checks need root, and passwordless sudo is gone, so the plain run prints `skip root-checks` for them. Only `--root` asks for a password: run it in Terminal, where `sudo` can prompt.

| Exit code | Meaning |
| --- | --- |
| `0` | Every check passed, or the NAS-side checks were skipped |
| `1` | At least one check failed |

Your NAS and Home Assistant addresses are `NAS_IP` and `HA_URL` at the top of the script.

---

## 4. VALIDATION

Run from the system folder:

```bash
bash -n scripts/health-check.sh && shellcheck scripts/health-check.sh && echo ok
```

Expected output: `ok`.

---

## 5. RELATED

| Resource | What it is |
| --- | --- |
| [`../references/troubleshooting.md`](../references/troubleshooting.md) | What to do when a check fails |
| [`../SKILL.md`](../SKILL.md) | When a session runs the check |
