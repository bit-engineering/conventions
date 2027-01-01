# conventions

> **Audience:** everyone — setup and sync model for adopting projects; start here.

How we work in this org: process, style and tooling agreements — branching and merging, releases, issue workflow, commit style, documentation rules, per-language style docs, and the shared Vibe skills.

**Every repo is free to adopt these conventions, adapt them in its own copy, and propose global changes here.** Adoption is always deliberate.

## Setting up a new project

Tell your coding agent: **"Read the conventions repo (bit-engineering/conventions) README and apply it to this repo."**

The agent then:
1. Copies the core docs, the shared skills (`.vibe/skills/`) and the sync script (`scripts/conventions-sync.sh`) into the project.
2. Asks which workflow (`docs/workflows/`) and language docs (`docs/lang/`) the project uses, and copies those.
3. Writes the project's `AGENTS.md`: `[sync]` pointers to the copied conventions files, `[project]` pointers to project-owned files, the sync line `<!-- conventions-sync: <sha> -->` pinning the conventions commit used, and the version row `<!-- conventions-version: vX.Y.Z -->` pinning the conventions release in use, and optionally a `[template]` row (`docs/AGENTS.template.md → AGENTS.md`) enabling merge suggestions for the project `AGENTS.md` itself.
4. Puts project-specific content (build commands, layout, architecture) in project files pointed to by `[project]` pointers — prefer these. Local modifications of synced files are allowed when they stay diff-friendly (additive; no rewrites of upstream lines) — the sync script flags patches that no longer apply cleanly for hand-merging.

Every project is self-explorable from a fresh clone — no global setup on any laptop or PC (one Vibe trust prompt for project-local `.vibe/`).

## Keeping in sync

`scripts/conventions-sync.sh` (copied into the project during setup) reads the sync line and `[sync]` pointers from AGENTS.md, diffs the conventions repo since the pinned SHA for exactly those paths, and suggests a patch — it never applies anything. Adopting a patch is a deliberate decision, discussed in chat and posted as an issue comment in the project repo. `[project]` pointers and project files are never touched. `[template]` rows additionally produce 3-way merge suggestions (base = template at the pinned SHA) for the target file, with a divergence warning when it has drifted too far — suggest-only, and adopting them requires explicit maintainer review since `AGENTS.md` binds agent behavior.

## Changes here

Changes to these conventions happen through issues and pull requests in this repo; each repo then decides for itself whether to adopt. Development happens on `dev`, `main` moves only at tags.

## Contents

- `AGENTS.md` — this repo's router; `docs/AGENTS.template.md` — the template for project `AGENTS.md` files
- `docs/` — process rules (CODING-STYLE, TESTING, RELEASE), router, `lang/` per-language style docs, `workflows/` named branching workflows
- `.vibe/skills/` — shared Vibe skills (`audit-and-fix`, `maintain-and-fix`, `conventions-sync`; copy-source only, they execute in the project repos)
- `scripts/` — the sync helper
