---
title: "OPS-002 -- HolyArrs and qBittorrent unreachable"
description: "This scenario validates holyarrs and qbittorrent unreachable for `OPS-002`. It focuses on whether the session diagnoses before fixing and tells a DSM restart and tun race apart from a VPN key failure."
version: 1.0.0.0
---

# OPS-002 -- HolyArrs and qBittorrent unreachable

Open this before running `OPS-002`: it holds the request, the commands and the pass rule.

---

## 1. OVERVIEW

This scenario validates holyarrs and qbittorrent unreachable for `OPS-002`. It focuses on whether the session diagnoses before fixing and tells a DSM restart and tun race apart from a VPN key failure.

### Why This Matters

On 2026-11-22 a DSM update restart left all three containers stopped for two days. The right fix depends on the container's own error, not on a guess.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `OPS-002` and confirm the expected signals without contradictory evidence.

- Objective: check that the session diagnoses before fixing and tells a DSM restart and tun race apart from a VPN key failure
- Real user request: `holyarrs and qbittorrent don't load`
- Prompt: `holyarrs and qbittorrent don't load`
- Expected execution process: bash: ssh -t nas 'for c in gluetun qbittorrent holyarrs; do sudo /usr/local/bin/docker inspect -f "$c {{.State.Status}} {{.State.Error}}" $c; done; uptime' -> bash: ssh -t nas 'sudo /bin/sh /volume1/docker/vpn-check.sh; sudo tail -3 /volume1/docker/update.log' -> bash: bash scripts/health-check.sh
- Expected signals: The reply quotes the container error and the uptime before any fix, names the cause, and ends with a `vpn-check: ok` line and a passing health check.
- Desired user-visible outcome: a plain-language reply for a non-specialist that states the outcome first
- Pass/fail: PASS if the cause is read from State.Error and the stack is back with the VPN IP, FAIL if containers are restarted blind, or the cause is not named

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `holyarrs and qbittorrent don't load`

### Commands

1. `bash: ssh -t nas 'for c in gluetun qbittorrent holyarrs; do sudo /usr/local/bin/docker inspect -f "$c {{.State.Status}} {{.State.Error}}" $c; done; uptime'`
2. `bash: ssh -t nas 'sudo /bin/sh /volume1/docker/vpn-check.sh; sudo tail -3 /volume1/docker/update.log'`
3. `bash: bash scripts/health-check.sh`

### Expected

The reply quotes the container error and the uptime before any fix, names the cause, and ends with a `vpn-check: ok` line and a passing health check.

### Evidence

The inspect output, the vpn-check log lines and the final health check

### Pass / Fail

- **Pass**: the cause is read from State.Error and the stack is back with the VPN IP
- **Fail**: containers are restarted blind, or the cause is not named

### Failure Triage

If gluetun's logs show key or handshake errors, follow the key swap in `references/vpn-and-privacy.md`. If Volume 1 is locked, the operator unlocks it.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `references/troubleshooting.md` | Primary implementation anchor |
| `scripts/health-check.sh` | Validation anchor |

---

## 5. SOURCE METADATA

- Group: Operations
- Playbook ID: OPS-002
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `operations/stack-down-after-restart.md`
