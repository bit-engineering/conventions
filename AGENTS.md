# AGENTS.md — conventions repo

Binding: read [docs/CODING-STYLE.md](docs/CODING-STYLE.md) before writing or reviewing docs, before committing, before pushing, and before filing or closing issues. Not sure which doc you need? [docs/README.md](docs/README.md) is the router.

workflow: dev-main

This repo is the **copy-source** for all other repos — its files are synced OUT, not in. No sync line here (decision 5). Development directly on `dev`; `main` moves only at tags (docs/workflows/dev-main.md).

- [project] README.md — setup and sync model for adopting projects
- [project] docs/ — all convention docs (router: docs/README.md)
- [project] docs/AGENTS.template.md — template for project AGENTS.md files
- [project] .vibe/skills/ — shared skills (execute here too): audit-and-fix, maintain-and-fix, conventions-sync
- [project] scripts/conventions-sync.sh — the sync tool projects copy

Operational: docs and shell scripts only; gates per docs/TESTING.md (test script + `bash -n`). Commits carry the Mistral Vibe trailer and reference their issue (decision 10).
