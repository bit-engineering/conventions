#!/usr/bin/env bash
# test-conventions-sync.sh — end-to-end tests for conventions-sync.sh.
# Builds a fake upstream (local bare repo with commits + tags) and a scratch
# project, then runs the cases. Run from the conventions root:
#   scripts/test-conventions-sync.sh
# Exit non-zero on any failure. Linux, bash >= 4, git. No network needed.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT/scripts/conventions-sync.sh"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/conventions-sync-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

PASS=0; FAIL=0
ok()  { printf 'ok   %s\n' "$1"; PASS=$((PASS+1)); }
bad() { printf 'FAIL %s\n' "$1"; FAIL=$((FAIL+1)); }
assert_contains() { # <text> <needle> <case name>
	if grep -qF -- "$2" <<< "$1"; then ok "$3"; else bad "$3 — missing: $2"; fi
}

# --- fake upstream: commits A..D, tags v0.1.0@A v0.1.1@B v0.2.0@C v1.0.0@D ---
UP_WORK="$WORK/upstream-work"
UP_BARE="$WORK/upstream.git"
git init -q "$UP_WORK"
git -C "$UP_WORK" config user.email test@example.com
git -C "$UP_WORK" config user.name Test
cd "$UP_WORK"
git checkout -q -b dev
echo "readme A" > README.md; git add -A; git commit -qm "upstream: A"; git tag v0.1.0
A=$(git rev-parse HEAD)
echo "readme B" > README.md; git add -A; git commit -qm "upstream: B"; git tag v0.1.1
B=$(git rev-parse HEAD)
echo "readme C" > README.md; git add -A; git commit -qm "upstream: C"; git tag v0.2.0
C=$(git rev-parse HEAD)
echo "readme D" > README.md; git add -A; git commit -qm "upstream: D"; git tag v1.0.0
D=$(git rev-parse HEAD)
git clone -q --bare "$UP_WORK" "$UP_BARE"

# --- scratch project -------------------------------------------------------
PROJ="$WORK/project"
mkdir -p "$PROJ/scripts" "$PROJ/docs"
cd "$PROJ"
git init -q
git config user.email test@example.com; git config user.name Test
cp "$SCRIPT" scripts/
git -C "$UP_WORK" show "$A:README.md" > README.md
echo "project notes" > docs/NOTES.md
cat > AGENTS.md <<EOF
# scratch project
<!-- conventions-sync: $A -->
<!-- conventions-version: v0.1.0 -->
- [sync] README.md
- [project] docs/NOTES.md
EOF
git add -A; git commit -qm "scratch project"

run_check() { # captures check output into $OUT
	OUT="$(CONVENTIONS_REPO="$UP_BARE" CONVENTIONS_REF=dev bash scripts/conventions-sync.sh check 2>&1)" || true
}
run_advance() { # captures advance output into $OUT_ADV
	OUT_ADV="$(CONVENTIONS_REPO="$UP_BARE" CONVENTIONS_REF=dev bash scripts/conventions-sync.sh advance "${1:-}" 2>&1)" || true
}

# --- case 1: clean check + release classification --------------------------
run_check
assert_contains "$OUT" "applies cleanly to the working tree" "case 1: clean apply"
assert_contains "$OUT" "version row: v0.1.0" "case 1: version row read"
assert_contains "$OUT" "v0.1.1  non-breaking" "case 1: v0.1.1 non-breaking"
assert_contains "$OUT" "v0.2.0  BREAKING" "case 1: v0.2.0 breaking (a-line bump)"
assert_contains "$OUT" "v1.0.0  BREAKING" "case 1: v1.0.0 breaking (0.x to 1.0 major bump)"
assert_contains "$OUT" "breaking release present" "case 1: breaking notice printed"
if [[ -f .git/conventions-sync/diff-head && "$(cat .git/conventions-sync/diff-head)" == "$D" ]]; then
	ok "case 1: diff-head recorded == D"
else
	bad "case 1: diff-head recorded == D"
fi

# --- case 2: TOCTOU — upstream moves between check and advance -------------
cd "$UP_WORK"
echo "readme E" > README.md; git add -A; git commit -qm "upstream: E"
E=$(git rev-parse HEAD)
git push -q "$UP_BARE" dev:dev
cd "$PROJ"
run_advance
if grep -qF "$D" AGENTS.md && ! grep -qF "$E" AGENTS.md; then
	ok "case 2: advance stopped at diff-head D, not live head E"
else
	bad "case 2: advance stopped at diff-head D, not live head E"
fi
run_check
assert_contains "$OUT" "upstream: E" "case 2: E resurfaced in the next check"

# --- case 3: local adaptation → conflict warning ---------------------------
echo "local adaptation" >> README.md
run_check
assert_contains "$OUT" "WARNING: does not apply cleanly" "case 3: conflict warning"
git checkout -q README.md

# --- case 4: advance after fresh check, then no-changes --------------------
run_check   # diff-head is now E
run_advance
grep -qF "$E" AGENTS.md && ok "case 4: advance moved pin to E" || bad "case 4: advance moved pin to E"
run_check
assert_contains "$OUT" "no upstream changes since the pin" "case 4: nothing to discuss after advance"

# --- case 5: [project] file untouched ---------------------------------------
if [[ "$(cat docs/NOTES.md)" == "project notes" ]]; then
	ok "case 5: [project] file untouched"
else
	bad "case 5: [project] file untouched"
fi

# --- case 6: advance without a prior check errors ---------------------------
rm -f .git/conventions-sync/diff-head
if CONVENTIONS_REPO="$UP_BARE" CONVENTIONS_REF=dev bash scripts/conventions-sync.sh advance >/dev/null 2>&1; then
	bad "case 6: advance without check errors"
else
	ok "case 6: advance without check errors"
fi

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
