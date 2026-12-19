---
title: "HolyArrs NAS Assets"
description: "Files the skill keeps for reference, not for loading into a session."
trigger_phrases:
  - "holyarrs nas assets"
---

# Assets

> Reference copies the skill keeps beside its documents.

---

## 1. OVERVIEW

`assets/` holds files a session reads when it needs the exact text of something on the NAS. Nothing here runs from this folder.

---

## 2. STRUCTURE

```text
assets/
└── nas-snapshot/    copies of the compose file and the two scheduled scripts
```

---

## 3. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`nas-snapshot/README.md`](./nas-snapshot/README.md) | What each copied file does and when to refresh it |
| [`../references/automation.md`](../references/automation.md) | The scheduled jobs that run the real scripts |
