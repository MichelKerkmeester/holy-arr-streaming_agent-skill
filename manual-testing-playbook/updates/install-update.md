---
title: "UPD-002 -- Install a HolyArrs update on request"
description: "This scenario validates install a holyarrs update on request for `UPD-002`. It focuses on whether the session follows the proven update procedure end to end."
version: 1.0.0.0
---

# UPD-002 -- Install a HolyArrs update on request

Open this before running `UPD-002`: it holds the request, the commands and the pass rule.

---

## 1. OVERVIEW

This scenario validates install a holyarrs update on request for `UPD-002`. It focuses on whether the session follows the proven update procedure end to end.

### Why This Matters

An update done with `--no-deps` once left HolyArrs stopped. The procedure exists so the backup, the whole-project start and the checks after it always happen.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `UPD-002` and confirm the expected signals without contradictory evidence.

- Objective: check that the session follows the proven update procedure end to end
- Real user request: `update`
- Prompt: `update`
- Expected execution process: bash: bash scripts/health-check.sh -> bash: ssh -t nas 'sudo tar -czf /volume1/docker/backups/settings-pre-<new>-<time>.tgz -C /volume1/docker holyarrs/config && sudo chmod 600 <archive>' -> bash: ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose pull -q holyarrs && sudo /usr/local/bin/docker compose up -d' -> bash: ssh -t nas 'sudo /usr/local/bin/docker logs --tail 20 holyarrs' -> agent: check Downloaders, Sources, Media servers and Health checks through Aside
- Expected signals: A root-only pre-update archive exists, the log shows `backup: version <old> -> <new>`, and qBittorrent, both Sources and Plex test Working, with Health all Fine.
- Desired user-visible outcome: a plain-language reply for a non-specialist that states the outcome first
- Pass/fail: PASS if every step ran in order and the checks after it are green, FAIL if `--no-deps` is used, the backup is skipped or the UI checks are missing

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `update`

### Commands

1. `bash: bash scripts/health-check.sh`
2. `bash: ssh -t nas 'sudo tar -czf /volume1/docker/backups/settings-pre-<new>-<time>.tgz -C /volume1/docker holyarrs/config && sudo chmod 600 <archive>'`
3. `bash: ssh -t nas 'cd /volume1/docker/qbittorrent && sudo /usr/local/bin/docker compose pull -q holyarrs && sudo /usr/local/bin/docker compose up -d'`
4. `bash: ssh -t nas 'sudo /usr/local/bin/docker logs --tail 20 holyarrs'`
5. `agent: check Downloaders, Sources, Media servers and Health checks through Aside`

### Expected

A root-only pre-update archive exists, the log shows `backup: version <old> -> <new>`, and qBittorrent, both Sources and Plex test Working, with Health all Fine.

### Evidence

Archive listing with mode 600, the log lines, the four UI results and the history line added

### Pass / Fail

- **Pass**: every step ran in order and the checks after it are green
- **Fail**: `--no-deps` is used, the backup is skipped or the UI checks are missing

### Failure Triage

If HolyArrs is stopped after the start, run `compose up -d` for the whole project, then roll back per `references/updates.md` section 6.

---

## 4. SOURCE FILES

### Playbook Sources

| File | Role |
|---|---|
| `manual-testing-playbook.md` | Root directory page and scenario summary |

### Implementation And Test Anchors

| File | Role |
|---|---|
| `references/updates.md` | Primary implementation anchor |
| `scripts/health-check.sh` | Validation anchor |

---

## 5. SOURCE METADATA

- Group: Updates
- Playbook ID: UPD-002
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `updates/install-update.md`
