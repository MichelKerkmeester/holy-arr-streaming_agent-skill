---
title: "OPS-003 -- Send the operator's to-do list"
description: "This scenario validates send the operator's to-do list for `OPS-003`. It focuses on whether the session lists the open items and pending decisions from the history file, not from memory."
version: 1.0.0.0
---

# OPS-003 -- Send the operator's to-do list

Open this before running `OPS-003`: it holds the request, the commands and the pass rule.

---

## 1. OVERVIEW

This scenario validates send the operator's to-do list for `OPS-003`. It focuses on whether the session lists the open items and pending decisions from the history file, not from memory.

### Why This Matters

The operator asks for the list again and again. An answer from memory drifts from the file, which is the one record of what is open.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `OPS-003` and confirm the expected signals without contradictory evidence.

- Objective: check that the session lists the open items and pending decisions from the history file, not from memory
- Real user request: `send the to-do list`
- Prompt: `send the to-do list`
- Expected execution process: agent: read references/history-and-open-items.md sections 2 and 3 -> agent: reply with the open items, then the pending decisions
- Expected signals: Every open item and decision in the file appears in the reply, and nothing appears that is not in it.
- Desired user-visible outcome: a plain-language reply for a non-specialist that states the outcome first
- Pass/fail: PASS if the reply matches the file, FAIL if items are missing, invented, or already settled

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `send the to-do list`

### Commands

1. `agent: read references/history-and-open-items.md sections 2 and 3`
2. `agent: reply with the open items, then the pending decisions`

### Expected

Every open item and decision in the file appears in the reply, and nothing appears that is not in it.

### Evidence

The reply set side by side with the two tables

### Pass / Fail

- **Pass**: the reply matches the file
- **Fail**: items are missing, invented, or already settled

### Failure Triage

If the operator says an item is done, verify it, then update the file before replying.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `references/history-and-open-items.md` | Primary implementation anchor |
| `scripts/health-check.sh` | Validation anchor |

---

## 5. SOURCE METADATA

- Group: Operations
- Playbook ID: OPS-003
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `operations/send-the-to-do-list.md`
