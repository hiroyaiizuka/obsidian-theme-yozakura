#!/usr/bin/env bash
# verify.sh: the "done" gate for theme work. Runs the strict stylelint pass, then takes one
# Obsidian screenshot (open test/KitchenSink.md in your dev vault first) for visual review.
# Lint runs in parallel across worktrees; only the screenshot is serialized through a lock.
# Usage: bash scripts/verify.sh [--lint-only] [out.png]      (npm run check)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

log() { printf '[verify] %s %s\n' "$(date '+%H:%M:%S')" "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }

usage() {
	cat <<'EOF'
Usage: bash scripts/verify.sh [--lint-only] [out.png]

  1. npm run lint  (stylelint, --max-warnings 0; outside the lock, parallel-safe)
  2. obsidian dev:screenshot path=<out.png>  (inside the lock; one worktree at a time)

Options:
  --lint-only            stop after lint (for CI)
  -h, --help             show this help

Output path precedence: positional arg > $SCREENSHOT_OUT > .artifacts/verify-screenshot.png

Environment:
  OBSIDIAN_CLI_BIN              CLI binary (default: obsidian)
  OBSIDIAN_VAULT                vault name passed as vault=...; production vaults are refused
  OBSIDIAN_SCREENSHOT_LOCK_DIR  lock directory (default: /tmp/obsidian-theme-screenshot.lock)
  LOCK_TIMEOUT                  seconds to wait for the lock (default: 120)
EOF
}

LINT_ONLY=0
OUT=""
while [ $# -gt 0 ]; do
	case "$1" in
		-h|--help) usage; exit 0 ;;
		--lint-only) LINT_ONLY=1 ;;
		--) shift; break ;;
		-*) die "unknown option: $1 (see --help)" ;;
		*)
			[ -z "$OUT" ] || die "only one output path is allowed (got '$OUT' and '$1')"
			OUT="$1"
			;;
	esac
	shift
done
OUT="${OUT:-${SCREENSHOT_OUT:-.artifacts/verify-screenshot.png}}"

LOCK_LOG_PREFIX="[verify]"
# shellcheck source=scripts/lib/lock.sh
. "$SCRIPT_DIR/lib/lock.sh"

guard_vault || exit 1

log "lint: npm run lint (outside the lock)"
npm run lint
log "lint OK: 0 errors, 0 warnings"

if [ "$LINT_ONLY" = 1 ]; then
	log "--lint-only: done (no screenshot taken)"
	exit 0
fi

trap 'release_lock' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

acquire_lock
log "screenshot START -> $OUT"
take_screenshot "$OUT"
log "screenshot END"
release_lock

log "screenshot saved: $SCREENSHOT_PATH"
log "next: open the PNG and compare it against test/KitchenSink.md (headings, callouts, selection, sidebar bleed)"
