---
title: "HolyArrs NAS Spec Tracks"
description: "The two spec tracks: the system's own spec folders and your personal ones."
trigger_phrases:
  - "holyarrs nas specs"
  - "spec tracks"
---

# Specs

> Where the plans and records of changes to this system live.

---

## 1. OVERVIEW

`specs/` holds two tracks. `system/` is for spec folders that build and maintain the system itself, and they ship with the repository. `personal/` is yours, for your own changes, and stays on your machine.

| Track | Holds | Tracked by git |
| --- | --- | --- |
| [`system/`](./system/) | The system's own spec folders | ✅ Yes |
| [`personal/`](./personal/) | Your spec folders | ❌ No, only the READMEs and `.gitkeep` files |

---

## 2. STRUCTURE

```text
specs/
├── system/
│   └── z_archive/   finished system spec folders
└── personal/
    └── z_archive/   your finished or dropped spec folders
```

---

## 3. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`personal/README.md`](./personal/README.md) | How to use your own track |
| [Skilled](https://github.com/MichelKerkmeester/skilled-agent-harness_spec-driven-loops) | The spec-driven agent framework behind both tracks |
