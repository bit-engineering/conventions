---
name: conventions-sync
description: Check this project for upstream conventions updates and adopt them deliberately. Load when the user asks to check or sync conventions, when bit-engineering/conventions has updates, or before adopting any conventions change.
---

# Conventions sync

This project follows bit-engineering/conventions. Upstream changes reach this
project only through deliberate adoption — never automatically.

## Procedure

1. **Run the mechanics** (read-only, from the project root):

   ```bash
   scripts/conventions-sync.sh check
   ```

   It reads the sync line and `[sync]` pointers from AGENTS.md, diffs the
   conventions repo since the pinned SHA for exactly those paths, writes a
   suggested patch under `.git/conventions-sync/`, and lists conflicts (local
   adaptations that block a clean apply) plus upstream files added or removed
   under tracked paths.

2. **Present the report and discuss adoption one item at a time** in plain
   chat. Never apply a patch without an explicit decision.

3. **Post each adoption decision as an issue comment** in this project's repo
   (what was adopted, what was declined and why).

4. **Apply only what was agreed**: `git apply .git/conventions-sync/suggested.patch`
   for clean items; hand-merge conflicts together with the user. Adding a new
   `[sync]` pointer (e.g. to start tracking a new upstream file) is an AGENTS.md
   edit made here in the conversation — the script stays read-only on AGENTS.md.

5. **Advance the pin** after adopting:

   ```bash
   scripts/conventions-sync.sh advance
   ```

   This is the script's only write — it updates the sync line in AGENTS.md.
   Commit AGENTS.md together with the adopted changes.

## Rules

- `[project]` pointers and project files are never touched — by the script or
  during adoption.
- The script never applies patches and never edits AGENTS.md except the sync
  line in `advance`.
- If the pinned SHA is unknown upstream or the report looks wrong, stop and ask
  the user — do not guess.
