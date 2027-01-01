# AGENTS.md template (for project setup)

> **Audience:** the setup agent writing a project's `AGENTS.md` (see README, "Setting up a new project"). Copy this file, fill in the placeholders, replace the sync-line SHA with the conventions commit used and the version row with the conventions release in use.

<!-- conventions-sync: <sha-of-the-conventions-commit-used-at-setup> -->
<!-- conventions-version: vX.Y.Z -->

Binding: read [docs/CODING-STYLE.md](docs/CODING-STYLE.md) before writing or reviewing code or docs, before committing, before pushing, and before filing or closing issues. Not sure which doc you need? [docs/README.md](docs/README.md) is the router.

## External posting rule (standing)

Before posting, commenting, filing issues/PRs, or changing anything in any project or service outside the repository currently being worked in, always: 1. Ask first. 2. Display the FULL text to be posted or changed. 3. Wait for explicit confirmation. Reading, searching, and drafting need no confirmation.

workflow: dev-main

## Synced from conventions — [sync] pointers (diffed by scripts/conventions-sync.sh, patch suggested)

- [sync] docs/CODING-STYLE.md
- [sync] docs/TESTING.md
- [sync] docs/RELEASE.md
- [sync] docs/README.md
- [sync] docs/workflows/dev-main.md
- [sync] docs/lang/<lang>.md        <!-- one line per language this repo uses; delete unused -->
- [sync] .vibe/skills/              <!-- shared skills: audit-and-fix, maintain-and-fix, conventions-sync -->
- [sync] scripts/conventions-sync.sh

## Template sync — [template] pointers (3-way merge suggested into the target, never applied)

- [template] docs/AGENTS.template.md → AGENTS.md

## Project files — [project] pointers (never touched by the sync script)

- [project] docs/PROJECT.md         <!-- fill in: build commands, layout, architecture, CI gotchas -->
- [project] README.md

Project-specific content (build commands, layout, architecture) lives in the
[project] files above — prefer these. Local modifications of synced files are
allowed when they stay diff-friendly (additive; no rewrites of upstream lines);
the sync script flags patches that no longer apply cleanly for hand-merging.
