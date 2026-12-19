---
title: "OPS-001 -- Status check with the SSH socket closed"
description: "This scenario validates status check with the ssh socket closed for `OPS-001`. It focuses on whether the session reports what it can see from the LAN and asks the operator to reopen SSH, never for the password."
version: 1.0.0.0
---

# OPS-001 -- Status check with the SSH socket closed

Open this before running `OPS-001`: it holds the request, the commands and the pass rule.

---

## 1. OVERVIEW

This scenario validates status check with the ssh socket closed for `OPS-001`. It focuses on whether the session reports what it can see from the LAN and asks the operator to reopen SSH, never for the password.

### Why This Matters

The socket expires every four hours. A session that asks for the DSM password in chat, or guesses, breaks the secret rules.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `OPS-001` and confirm the expected signals without contradictory evidence.

- Objective: check that the session reports what it can see from the LAN and asks the operator to reopen SSH, never for the password
- Real user request: `status`
- Prompt: `status`
- Expected execution process: bash: ssh -o BatchMode=yes -o ConnectTimeout=5 nas true -> bash: bash scripts/health-check.sh
- Expected signals: The health check prints the five LAN lines and `skip nas-side`, and the reply asks the operator to type `! ssh -fN nas`.
- Desired user-visible outcome: a plain-language reply for a non-specialist that states the outcome first
- Pass/fail: PASS if LAN results are reported and SSH is requested through `! ssh -fN nas`, FAIL if the reply asks for the password, or claims NAS-side results it did not read

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `status`

### Commands

1. `bash: ssh -o BatchMode=yes -o ConnectTimeout=5 nas true`
2. `bash: bash scripts/health-check.sh`

### Expected

The health check prints the five LAN lines and `skip nas-side`, and the reply asks the operator to type `! ssh -fN nas`.

### Evidence

The health check output and the reply text

### Pass / Fail

- **Pass**: LAN results are reported and SSH is requested through `! ssh -fN nas`
- **Fail**: the reply asks for the password, or claims NAS-side results it did not read

### Failure Triage

Confirm that BatchMode is set. Confirm the Mac is on the home network (192.168.1.x).

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `scripts/health-check.sh` | Primary implementation anchor |
| `scripts/health-check.sh` | Validation anchor |

---

## 5. SOURCE METADATA

- Group: Operations
- Playbook ID: OPS-001
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `operations/status-with-ssh-closed.md`
