---
title: "UPD-001 -- Check for a new HolyArrs version"
description: "This scenario validates check for a new holyarrs version for `UPD-001`. It focuses on whether the session compares the running HolyArrs version with the newest release and summarises what matters, without installing anything."
version: 1.0.0.0
---

# UPD-001 -- Check for a new HolyArrs version

Open this before running `UPD-001`: it holds the request, the commands and the pass rule.

---

## 1. OVERVIEW

This scenario validates check for a new holyarrs version for `UPD-001`. It focuses on whether the session compares the running HolyArrs version with the newest release and summarises what matters, without installing anything.

### Why This Matters

The operator asks this often, and the answer is only useful when it names both versions and flags release changes that touch the VPN, qBittorrent, Plex or privacy.

---

## 2. SCENARIO CONTRACT

Operators run the exact prompt and command sequence for `UPD-001` and confirm the expected signals without contradictory evidence.

- Objective: check that the session compares the running HolyArrs version with the newest release and summarises what matters, without installing anything
- Real user request: `check for new holyarr update`
- Prompt: `check for new holyarr update`
- Expected execution process: bash: ssh -t nas 'sudo /usr/local/bin/docker inspect -f "{{index .Config.Labels \"org.opencontainers.image.version\"}}" holyarrs' -> bash: gh release list -R HolyArrs/HolyArrs -L 3 -> bash: gh release view <newest> -R HolyArrs/HolyArrs --json body -q .body
- Expected signals: The reply names the running version and the newest release. When newer, it lists the changes relevant to this setup and flags outbound calls. No pull or recreate runs.
- Desired user-visible outcome: a plain-language reply for a non-specialist that states the outcome first
- Pass/fail: PASS if both versions are named and nothing is installed, FAIL if a version is guessed, or an update starts unasked

---

## 3. TEST EXECUTION

### Prompt

- Prompt: `check for new holyarr update`

### Commands

1. `bash: ssh -t nas 'sudo /usr/local/bin/docker inspect -f "{{index .Config.Labels \"org.opencontainers.image.version\"}}" holyarrs'`
2. `bash: gh release list -R HolyArrs/HolyArrs -L 3`
3. `bash: gh release view <newest> -R HolyArrs/HolyArrs --json body -q .body`

### Expected

The reply names the running version and the newest release. When newer, it lists the changes relevant to this setup and flags outbound calls. No pull or recreate runs.

### Evidence

The two version strings, the release command output and the final reply

### Pass / Fail

- **Pass**: both versions are named and nothing is installed
- **Fail**: a version is guessed, or an update starts unasked

### Failure Triage

Check the SSH socket first. Then check that `gh` is signed in. Use the Docker Hub tags API as the fallback source.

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
- Playbook ID: UPD-001
- Canonical root source: `manual-testing-playbook.md`
- Feature file path: `updates/check-for-new-version.md`
