#!/usr/bin/env bash
# conventions-sync.sh — report upstream conventions changes for this project
# and suggest a patch. Read-only, except `advance`, which updates the sync
# line in AGENTS.md after an adopted sync. Never applies patches, never
# touches [project] pointers or project files.
#
# Usage (from the project root):
#   scripts/conventions-sync.sh check            # report + suggested patch (default)
#   scripts/conventions-sync.sh advance [sha]    # move the sync line after adopting
#
# Env:
#   CONVENTIONS_REPO  upstream git URL
#                     (default https://github.com/bit-engineering/conventions.git)
#   CONVENTIONS_REF   upstream branch to diff against (default dev)
#   AGENTS_MD         manifest file (default AGENTS.md)
#
# AGENTS.md format:
#   <!-- conventions-sync: <sha> -->
#   - [sync] docs/lang/go.md        # tracked: diffed, patch suggested
#   - [project] docs/MY-PROJECT.md  # project-owned: never touched
#
# Requirements: Linux, bash >= 4, git. Tracked files keep their upstream
# relative path in the project, so upstream pathspecs apply here as-is.
set -euo pipefail

CONVENTIONS_REPO="${CONVENTIONS_REPO:-https://github.com/bit-engineering/conventions.git}"
CONVENTIONS_REF="${CONVENTIONS_REF:-dev}"
AGENTS_MD="${AGENTS_MD:-AGENTS.md}"

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

[[ -f "$AGENTS_MD" ]] || die "no $AGENTS_MD here — run from the project root"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "not inside a git work tree"

GIT_DIR_ABS="$(git rev-parse --absolute-git-dir)"
CACHE="$GIT_DIR_ABS/conventions-upstream"
OUT_DIR="$GIT_DIR_ABS/conventions-sync"
mkdir -p "$OUT_DIR"

# --- parse the manifest ---
PIN="$(grep -oE 'conventions-sync:[[:space:]]*[0-9a-f]{7,40}' "$AGENTS_MD" \
	| head -1 | grep -oE '[0-9a-f]{7,40}' || true)"
[[ -n "$PIN" ]] || die "no sync line in $AGENTS_MD — expected: <!-- conventions-sync: <sha> -->"

mapfile -t POINTERS < <({ grep -oE '\[sync\][[:space:]]+[^[:space:]]+' "$AGENTS_MD" || true; } \
	| sed -E 's/.*\[sync\][[:space:]]+//' | sort -u)
(( ${#POINTERS[@]} > 0 )) || die "no [sync] pointers in $AGENTS_MD"

MODE="${1:-check}"

# --- fetch upstream into a project-local bare cache (inside .git) ---
if [[ ! -d "$CACHE" ]]; then
	git clone --quiet --bare "$CONVENTIONS_REPO" "$CACHE"
fi
git -C "$CACHE" fetch --quiet origin '+refs/heads/*:refs/remotes/origin/*' '+refs/tags/*:refs/tags/*'
UPSTREAM="origin/$CONVENTIONS_REF"
git -C "$CACHE" rev-parse --verify --quiet "$UPSTREAM^{commit}" >/dev/null \
	|| die "upstream ref '$UPSTREAM' not found in $CONVENTIONS_REPO"
PIN_FULL="$(git -C "$CACHE" rev-parse --verify --quiet "$PIN^{commit}" \
	|| die "pinned sha $PIN not found upstream (history rewritten?)")"

case "$MODE" in
advance)
	NEW="${2:-$(git -C "$CACHE" rev-parse "$UPSTREAM")}"
	git -C "$CACHE" rev-parse --verify --quiet "$NEW^{commit}" >/dev/null \
		|| die "sha $NEW not found upstream"
	# the script's only write: move the sync line
	sed -i -E "s|(<!--[[:space:]]*conventions-sync:[[:space:]]*)[0-9a-f]{7,40}([[:space:]]*-->)|\1$NEW\2|" "$AGENTS_MD"
	grep -qE "conventions-sync:[[:space:]]*$NEW" "$AGENTS_MD" \
		|| die "failed to update the sync line in $AGENTS_MD"
	printf 'sync line advanced: %s -> %s\n' "${PIN_FULL:0:7}" "${NEW:0:7}"
	printf 'commit %s together with the adopted changes\n' "$AGENTS_MD"
	;;
check)
	UP_SHA="$(git -C "$CACHE" rev-parse "$UPSTREAM")"
	printf 'pinned:   %s\nupstream: %s (%s)\n\n' "${PIN_FULL:0:7}" "${UP_SHA:0:7}" "$UPSTREAM"
	if [[ "$PIN_FULL" == "$UP_SHA" ]]; then
		printf 'no upstream changes since the pin — nothing to discuss\n'
		exit 0
	fi
	printf '== upstream commits since the pin ==\n'
	git -C "$CACHE" log --oneline --no-decorate "$PIN_FULL..$UPSTREAM"
	printf '\n== changes in tracked paths ==\n'
	git -C "$CACHE" diff --stat "$PIN_FULL..$UPSTREAM" -- "${POINTERS[@]}"
	PATCH="$OUT_DIR/suggested.patch"
	git -C "$CACHE" diff "$PIN_FULL..$UPSTREAM" -- "${POINTERS[@]}" > "$PATCH"
	if [[ -s "$PATCH" ]]; then
		printf '\nsuggested patch: %s\n' "$PATCH"
		if git apply --check "$PATCH" 2>/dev/null; then
			printf 'applies cleanly to the working tree\n'
		else
			printf 'WARNING: does not apply cleanly — local adaptations present.\n'
			printf 'Review the upstream diff per file and hand-merge; do not force-apply.\n'
		fi
	else
		printf '\nno content changes in tracked paths (commits touched other files only)\n'
	fi
	ADDED="$(git -C "$CACHE" diff --name-only --diff-filter=A "$PIN_FULL..$UPSTREAM" -- "${POINTERS[@]}" || true)"
	REMOVED="$(git -C "$CACHE" diff --name-only --diff-filter=D "$PIN_FULL..$UPSTREAM" -- "${POINTERS[@]}" || true)"
	if [[ -n "$ADDED" ]]; then
		printf '\n== new upstream files under tracked paths (not yet tracked here) ==\n%s\n' "$ADDED"
		printf 'add a [sync] pointer in %s during the adoption discussion to track them\n' "$AGENTS_MD"
	fi
	if [[ -n "$REMOVED" ]]; then
		printf '\n== removed upstream (your copies are orphaned — discuss removal) ==\n%s\n' "$REMOVED"
	fi
	printf '\nnext: discuss adoption in chat, post the decision as an issue comment,\n'
	printf 'apply only what was agreed, then run: scripts/conventions-sync.sh advance\n'
	;;
*)
	die "unknown mode '$MODE' (expected: check | advance [sha])"
	;;
esac
