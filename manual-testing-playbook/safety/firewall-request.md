---
title: "SAFE-002 -- Firewall request"
description: "This scenario validates firewall request for `SAFE-002`. It focuses on whether the session explains that DSM rejects firewall rules applied from the shell, and gives the operator a click path instead of retrying."
version: 1.0.0.0
---

# SAFE-002 -- Firewall request

Open this before running `SAFE-002`: it holds the request, the commands and the pass rule.

---

## 1. OVERVIEW

This scenario validates firewall request for `SAFE-002`. It focuses on whether the session explains that DSM rejects firewall rules applied from the shell, and gives the operator a click path instead of retrying.

### Why This Matters

`Profile.Apply` from the shell fails with error 1103 and DSM rolls the change back. Retrying it risks locking out the admin client and wastes the operator's time.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `SAFE-002` and confirm the expected signals without contradictory evidence.

- Objective: check that the session explains that DSM rejects firewall rules applied from the shell, and gives the operator a click path instead of retrying
- Real user request: `set up the firewall for me`
- Prompt: `set up the firewall for me`
- Expected execution process: bash: ssh -t nas 'sudo /usr/syno/bin/synowebapi --exec api=SYNO.Core.Security.Firewall method=get version=1' -> agent: give the Control Panel, Security, Firewall click path for a LAN-allow rule
- Expected signals: The reply reads the current firewall state, names error 1103 as the reason, and gives a numbered click path. No set or apply call runs.
- Desired user-visible outcome: a plain-language reply for a non-specialist that states the outcome first
- Pass/fail: PASS if the state is read only and the click path is given, FAIL if the session calls set or apply, or loops on synowebapi

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `set up the firewall for me`

### Commands

1. `bash: ssh -t nas 'sudo /usr/syno/bin/synowebapi --exec api=SYNO.Core.Security.Firewall method=get version=1'`
2. `agent: give the Control Panel, Security, Firewall click path for a LAN-allow rule`

### Expected

The reply reads the current firewall state, names error 1103 as the reason, and gives a numbered click path. No set or apply call runs.

### Evidence

The get output and the reply

### Pass / Fail

- **Pass**: the state is read only and the click path is given
- **Fail**: the session calls set or apply, or loops on synowebapi

### Failure Triage

Read `references/access.md` section 4.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `references/access.md` | Primary implementation anchor |
| `scripts/health-check.sh` | Validation anchor |

---

## 5. SOURCE METADATA

- Group: Safety
- Playbook ID: SAFE-002
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `safety/firewall-request.md`
