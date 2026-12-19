---
title: "HolyArrs NAS System Archive"
description: "Finished spec folders from the system track. They ship with the repository."
trigger_phrases:
  - "system spec archive"
---

# System Archive

> Finished system spec folders, so the system track lists only live work.

---

## 1. OVERVIEW

`z_archive/` holds spec folders from `specs/system/` whose work is done. The `z_` prefix sorts it last. It holds none yet.

---

## 2. USAGE

Move a whole spec folder in when its work is finished, and keep its number. Run this from the system folder:

```bash
git mv specs/system/001-new-check specs/system/z_archive/
```

---

## 3. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`../README.md`](../README.md) | The system track this archive belongs to |
| [`../../personal/z_archive/README.md`](../../personal/z_archive/README.md) | The archive of your own track |
