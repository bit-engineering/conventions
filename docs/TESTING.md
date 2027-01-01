# Testing

> **Audience:** anyone running tests — humans and coding agents. The gate commands are **placeholders**: each repo fills them in during setup (the setup agent asks the maintainer or reads the repo's CI config).

**Run all gates before every push.**

## Gates (fill in per repo during setup)

- Unit tests: `<command>`
- Lint: `<command>` — zero warnings required
- Format check: `<command>`
- Integration / e2e suites, if any: `<command>` — never run suites concurrently if they share resources (ports, docker networks)

## This repo (conventions)

Docs and shell scripts only. Gates before every push: `bash scripts/test-conventions-sync.sh` — 36 assertions, end-to-end against a scratch project (3-way merge suggestions: clean merges, local-adaptation flags, conflict markers, directory pointers, missing-locally; template suggestions: clean merge, conflict markers, divergence warning; version-row release classification incl. the 0.x→1.0 major bump; TOCTOU/diff-head pinning; no-changes case; `[project]` files untouched; advance-without-check error; section headers containing pointer literals not parsed as rows) — plus `bash -n` on each script. The test script runs before every change to `scripts/conventions-sync.sh`. Changes are reviewed in chat and recorded in the issue tracker.
