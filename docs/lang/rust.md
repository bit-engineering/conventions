# Rust style

> **Audience:** everyone writing or reviewing Rust code in a repo that points to this file via a `[sync]` pointer. Seed: jumar's rules.

**Format individual files only: `rustfmt --edition 2021 <file>`. Never workspace-wide `cargo fmt`.**

Workspace-wide fmt reformats unrelated code and obscures diffs. Be fmt-clean before every push; CI runs `cargo fmt --check`.

## Gates (seed: jumar)

- `cargo test --workspace`
- `cargo clippy --workspace --all-targets -- -D warnings` — zero warnings required.
- `cargo fmt --check`

## Conventions (seed: jumar)

- Adding a struct field breaks test helpers using struct literals — the compiler finds them; update helpers in the same commit.
- Thread new state through helper functions as parameters rather than growing implicit context.
