# conventions

How we work in this org: process, style and tooling agreements — branching and merging, releases, issue workflow, commit style, documentation rules, per-language style docs, and the shared Vibe skills.

**Every repo is free to adopt these conventions, adapt them in its own copy, and propose global changes here.** Adoption is always deliberate.

## Model

- **New projects** copy from this repo (GitHub "Use this template" or a manual copy) — every project is self-explorable from a fresh clone, no global setup on any laptop or PC.
- **Updates** spread via a diff helper: when this repo changes, each project runs its sync script, reviews the diff and discusses what to adopt. Adoption decisions are posted as issue comments in the project's own repo.
- **Changes here** happen through issues and pull requests in this repo; each repo then decides for itself whether to adopt.

## Contents (being drafted)

- `AGENTS.md` — router with binding pointers (template)
- `docs/` — process rules, doc templates, router, `lang/` per-language style docs
- `.vibe/skills/` — shared Vibe skills (`audit-and-fix`, `maintain-and-fix`)
- `scripts/` — the sync helper

## Decision log

The decisions that shape this repo are logged in the issues — start with #1.
