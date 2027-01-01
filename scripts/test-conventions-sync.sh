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
assert_file_contains() { # <file> <needle> <case name>
	if [[ -f "$1" ]] && grep -qF -- "$2" "$1"; then ok "$3"; else bad "$3 — missing in $1: $2"; fi
}

# --- fake upstream: commits A..E ---------------------------------------------
# README.md has 8 lines so merge regions stay separated by untouched lines
# (git merge-file conflicts on adjacent-line changes too):
#   A: l1..l8 (tag v0.1.0)     B: l2->L2b (v0.1.1)   C: l6->L6c (v0.2.0)
#   D: L2b->L2d + guide-v2 (v1.0.0)   E: L6c->L6e (pushed later, untagged)
# Cumulative upstream change vs A: README lines 2 and 6, docs/synced/guide.md.
# Each sed targets the line's CURRENT value (a no-op sed would abort the
# suite at the next git commit under set -e).
UP_WORK="$WORK/upstream-work"
UP_BARE="$WORK/upstream.git"
git init -q "$UP_WORK"
git -C "$UP_WORK" config user.email test@example.com
git -C "$UP_WORK" config user.name Test
cd "$UP_WORK"
git checkout -q -b dev
mkdir -p docs/synced
printf 'l1\nl2\nl3\nl4\nl5\nl6\nl7\nl8\n' > README.md
printf 'guide-v1\n' > docs/synced/guide.md
printf 't1\nt2\nt3\nt4\nt5\nt6\nt7\nt8\n' > docs/AGENTS.template.md
printf 'pointer-file\n' > pointers   # probe: makes a bogus [sync] header pointer observable (case 12)
git add -A; git commit -qm "upstream: A"; git tag v0.1.0
A=$(git rev-parse HEAD)
sed -i 's/^l2$/L2b/' README.md
git add -A; git commit -qm "upstream: B"; git tag v0.1.1
B=$(git rev-parse HEAD)
sed -i 's/^l6$/L6c/' README.md
git add -A; git commit -qm "upstream: C"; git tag v0.2.0
C=$(git rev-parse HEAD)
sed -i 's/^L2b$/L2d/' README.md
printf 'guide-v2\n' > docs/synced/guide.md
sed -i 's/^t2$/T2d/' docs/AGENTS.template.md
git add -A; git commit -qm "upstream: D"; git tag v1.0.0
D=$(git rev-parse HEAD)
git clone -q --bare "$UP_WORK" "$UP_BARE"

# --- scratch project -------------------------------------------------------
PROJ="$WORK/project"
mkdir -p "$PROJ/scripts" "$PROJ/docs/synced"
cd "$PROJ"
git init -q
git config user.email test@example.com; git config user.name Test
cp "$SCRIPT" scripts/
git -C "$UP_WORK" show "$A:README.md" > README.md
git -C "$UP_WORK" show "$A:docs/synced/guide.md" > docs/synced/guide.md
echo "project notes" > docs/NOTES.md
git -C "$UP_WORK" show "$A:docs/AGENTS.template.md" > AGENTS.md
cat >> AGENTS.md <<EOF
<!-- conventions-sync: $A -->
<!-- conventions-version: v0.1.0 -->
- [sync] README.md
- [sync] docs/synced/
- [template] docs/AGENTS.template.md → AGENTS.md
- [project] docs/NOTES.md
EOF
git add -A; git commit -qm "scratch project"

run_check() { # captures check output into $OUT
	OUT="$(CONVENTIONS_REPO="$UP_BARE" CONVENTIONS_REF=dev bash scripts/conventions-sync.sh check 2>&1)" || true
}
run_advance() { # captures advance output into $OUT_ADV
	OUT_ADV="$(CONVENTIONS_REPO="$UP_BARE" CONVENTIONS_REF=dev bash scripts/conventions-sync.sh advance "${1:-}" 2>&1)" || true
}
SUGGEST=".git/conventions-sync/suggested"

# --- case 1: clean merges, no local adaptations (pin A, upstream D) ---------
run_check
assert_contains "$OUT" "clean merge: README.md" "case 1: README clean merge"
assert_file_contains "$SUGGEST/README.md" "L2d" "case 1: suggestion has upstream l2 change"
assert_file_contains "$SUGGEST/README.md" "L6c" "case 1: suggestion has upstream l6 change"
assert_file_contains "$SUGGEST/README.md" "l1" "case 1: suggestion preserves untouched lines"
assert_contains "$OUT" "clean merge: docs/synced/guide.md" "case 1: directory pointer merged"
assert_file_contains "$SUGGEST/docs/synced/guide.md" "guide-v2" "case 1: directory suggestion written"
assert_contains "$OUT" "summary: 2 clean merges, 0 with conflicts, 0 with local adaptations" "case 1: summary counts"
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

# --- case 2: clean merge WITH local adaptations (separated region) -----------
sed -i 's/^l8$/L8-local/' README.md
run_check
assert_contains "$OUT" "clean merge, LOCAL ADAPTATIONS present" "case 2: adapted file flagged"
assert_file_contains "$SUGGEST/README.md" "L8-local" "case 2: suggestion keeps local change"
assert_file_contains "$SUGGEST/README.md" "L2d" "case 2: suggestion keeps upstream change"
assert_contains "$OUT" "summary: 2 clean merges, 0 with conflicts, 1 with local adaptations" "case 2: summary counts adaptations"
git checkout -q README.md

# --- case 3: conflict where both sides changed the same line ------------------
sed -i 's/^l2$/L2-local/' README.md
run_check
assert_contains "$OUT" "CONFLICTS" "case 3: conflict reported"
assert_file_contains "$SUGGEST/README.md" "<<<<<<<" "case 3: conflict markers in suggestion"
git checkout -q README.md

# --- case 4: tracked file missing locally ------------------------------------
rm README.md
run_check
assert_contains "$OUT" "MISSING LOCALLY" "case 4: missing-locally reported"
git checkout -q README.md

# --- case 9: template clean merge (project rows preserved) --------------------
run_check
assert_contains "$OUT" "clean merge: docs/AGENTS.template.md -> AGENTS.md" "case 9: template clean merge"
assert_file_contains "$SUGGEST/AGENTS.md" "T2d" "case 9: template suggestion has upstream change"
assert_file_contains "$SUGGEST/AGENTS.md" "<!-- conventions-sync: $A -->" "case 9: suggestion preserves project rows"

# --- case 10: template conflict (project adapted the same template line) ------
sed -i 's/^t2$/t2-project/' AGENTS.md
run_check
assert_contains "$OUT" "CONFLICTS" "case 10: template conflict reported"
assert_file_contains "$SUGGEST/AGENTS.md" "<<<<<<<" "case 10: template conflict markers"
git checkout -q AGENTS.md

# --- case 11: template divergence warning (no markers dumped) -----------------
sed -i 's/^t[2-8]$/x&/' AGENTS.md
run_check
assert_contains "$OUT" "DIVERGED" "case 11: divergence warning"
if [[ ! -f "$SUGGEST/AGENTS.md" ]]; then
	ok "case 11: no markers dumped on divergence"
else
	bad "case 11: no markers dumped on divergence"
fi
git checkout -q AGENTS.md

# --- case 12: headers with pointer literals are not parsed as rows -----------
cat >> AGENTS.md <<'EOF'
## Synced from conventions — [sync] pointers (diffed by scripts/conventions-sync.sh, patch suggested)
## Template sync — [template] pointers (3-way merge suggested into the target, never applied)
EOF
run_check
if grep -qF "template source missing upstream: sync" <<< "$OUT"; then
	bad "case 12: [template] header parsed as a row (spurious warning)"
else
	ok "case 12: [template] header not parsed as a row"
fi
if grep -qF "MISSING LOCALLY (existed at pin): pointers" <<< "$OUT"; then
	bad "case 12: [sync] header parsed as a pointer (bogus missing-locally)"
else
	ok "case 12: [sync] header not parsed as a pointer"
fi
assert_contains "$OUT" "clean merge: docs/AGENTS.template.md -> AGENTS.md" "case 12: real template row still merges with headers present"
git checkout -q AGENTS.md

# --- case 5: TOCTOU — upstream moves between check and advance ---------------
cd "$UP_WORK"
sed -i 's/^L6c$/L6e/' README.md
git add -A; git commit -qm "upstream: E"
E=$(git rev-parse HEAD)
git push -q "$UP_BARE" dev:dev
cd "$PROJ"
run_advance
if grep -qF "$D" AGENTS.md && ! grep -qF "$E" AGENTS.md; then
	ok "case 5: advance stopped at diff-head D, not live head E"
else
	bad "case 5: advance stopped at diff-head D, not live head E"
fi
run_check
assert_contains "$OUT" "upstream: E" "case 5: E resurfaced in the next check"

# --- case 6: advance moves pin to E, then no-changes --------------------------
run_check   # diff-head is now E
run_advance
if grep -qF "$E" AGENTS.md; then
	ok "case 6: advance moved pin to E"
else
	bad "case 6: advance moved pin to E"
fi
run_check
assert_contains "$OUT" "no upstream changes since the pin" "case 6: nothing to discuss after advance"

# --- case 7: [project] file untouched -----------------------------------------
if [[ "$(cat docs/NOTES.md)" == "project notes" ]]; then
	ok "case 7: [project] file untouched"
else
	bad "case 7: [project] file untouched"
fi

# --- case 8: advance without a prior check errors -----------------------------
rm -f .git/conventions-sync/diff-head
if CONVENTIONS_REPO="$UP_BARE" CONVENTIONS_REF=dev bash scripts/conventions-sync.sh advance >/dev/null 2>&1; then
	bad "case 8: advance without check errors"
else
	ok "case 8: advance without check errors"
fi

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
