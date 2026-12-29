# Go style

> **Audience:** everyone writing or reviewing Go code in a repo that points to this file via a `[sync]` pointer. Seed draft from stackbelay's tooling — refine with each repo's maintainer.

**Format individual files only: `gofmt -w <file>`. Be fmt-clean before every push.**

## Gates (seed: stackbelay's CI — adapt per repo in docs/TESTING.md)

- `go test ./... -race` — all tests, race detector on.
- `go vet ./...`
- `golangci-lint run` — zero warnings required (repo config: `.golangci.yml`).
- `gofmt -l .` must print nothing.

## Conventions (seed — confirm with the repo maintainer)

- Errors are values: return them, wrap with context (`fmt.Errorf("…: %w", err)`); never panic in library code.
- Thread state through helper parameters rather than growing implicit context.
- Adding a struct field breaks test helpers using struct literals — the compiler finds them; update helpers in the same commit.
- Table-driven tests with `t.Run` subtests.
