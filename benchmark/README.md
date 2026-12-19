---
title: "sk-holyarrs-nas Benchmark Artifacts"
description: "Benchmark inputs and run reports for sk-holyarrs-nas, kept beside the skill they measure."
trigger_phrases:
  - "sk-holyarrs-nas benchmark"
  - "sk-holyarrs-nas benchmark artifacts"
importance_tier: "important"
contextType: "general"
---

# sk-holyarrs-nas Benchmark Artifacts

> Inputs and reports for benchmarking `sk-holyarrs-nas`, kept beside the skill they measure.

---

## 1. OVERVIEW

This skill is measured against its manual testing playbook in [`../manual-testing-playbook/`](../manual-testing-playbook/): seven operator scenarios across updates, operations and safety. A run is recorded with `record-playbook-run.cjs`, which writes one dated folder under `reports/`. No run has been recorded yet.

---

## 2. LAYOUT

| Path | Contents |
|---|---|
| [`reports/`](./reports/) | One folder per run, indexed by `reports/README.md` |
