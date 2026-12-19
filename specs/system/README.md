---
title: "HolyArrs NAS System Spec Track"
description: "Spec folders that build and maintain the HolyArrs NAS system itself. They ship with the repository."
trigger_phrases:
  - "system spec track"
  - "holyarrs nas system specs"
---

# System

> The system's own spec track, shipped with the repository.

---

## 1. OVERVIEW

`system/` is for spec folders about the HolyArrs NAS system itself, such as a change to the skill or its checks. It holds none yet. The work so far was planned in the operator's personal track.

| Path | Tracked by git | Purpose |
| --- | --- | --- |
| `README.md` | ✅ Yes | Explains the track |
| `.gitkeep` | ✅ Yes | Keeps the empty track in the repository |
| `z_archive/` | ✅ Yes | Finished system spec folders |
| A numbered spec folder | ✅ Yes | One piece of work on the system |

---

## 2. USAGE

Create one numbered folder per piece of work, for example `specs/system/001-new-check/`. Move it into `z_archive/` when the work is finished, so the track lists only live work.

---

## 3. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`z_archive/README.md`](./z_archive/README.md) | Where finished system spec folders go |
| [`../personal/README.md`](../personal/README.md) | Your own track |
