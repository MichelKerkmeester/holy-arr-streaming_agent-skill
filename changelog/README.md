---
title: "HolyArrs NAS Changelog"
description: "Release notes for the sk-holyarrs-nas skill, one file per version."
trigger_phrases:
  - "holyarrs nas changelog"
  - "sk-holyarrs-nas release notes"
---

# Changelog

> Release notes for the `sk-holyarrs-nas` skill, one file per version.

---

## 1. OVERVIEW

Each release gets one file named after its version, such as `v1.0.0.0.md`. The files follow the compact format of `sk-create-changelog` in the Skilled repository: a short summary, a list of changes and an upgrade note.

---

## 2. CONTENTS

| File | Release |
| --- | --- |
| [`v1.0.2.0.md`](./v1.0.2.0.md) | Weekly updates that no longer block each other |
| [`v1.0.1.0.md`](./v1.0.1.0.md) | A plain opening for `AGENTS.md` |
| [`v1.0.0.0.md`](./v1.0.0.0.md) | The first release: references, health check, snapshot and playbook |

---

## 3. USAGE

Add a file for each release. Keep the frontmatter block, a short summary, `What's New at a Glance` and `Upgrade`. Check the shape from the Skilled repository root:

```bash
python3 .skilled/skills/sk-doc/sk-create-changelog/scripts/check_changelog_shape.py "<path to this folder>/v1.0.0.0.md"
```

Expected output: `PASS` and `SUMMARY files=1 pass=1 fail=0`.

---

## 4. RELATED RESOURCES

| Resource | What it is |
| --- | --- |
| [`../README.md`](../README.md) | The front page, which links the newest release |
| [Skilled](https://github.com/MichelKerkmeester/skilled-agent-harness_spec-driven-loops) | The framework whose changelog standard these files follow |
