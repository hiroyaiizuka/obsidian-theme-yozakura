#!/usr/bin/env bash
# lock.sh: shared screenshot lock + Obsidian CLI helpers for verify.sh and release.sh.
# Only one `obsidian dev:screenshot` may run at a time across parallel worktrees, so the
# screenshot step is serialized through an atomic `mkdir` lock. Lint stays outside the lock.
# Source this file (bash 3.2 compatible); set LOCK_LOG_PREFIX before sourcing to tag the log.
# shellcheck disable=SC2034  # SCREENSHOT_PATH is read by the sourcing script

LOCK_DIR="${OBSIDIAN_SCREENSHOT_LOCK_DIR:-/tmp/obsidian-theme-screenshot.lock}"
LOCK_TIMEOUT="${LOCK_TIMEOUT:-120}"
LOCK_LOG_PREFIX="${LOCK_LOG_PREFIX:-[lock]}"
LOCK_HELD=0
PRODUCTION_VAULTS="Evergreens 株式会社Levers"

lock_log() {
	printf '%s %s %s\n' "$LOCK_LOG_PREFIX" "$(date '+%H:%M:%S')" "$*" >&2
}

# Refuse to touch the owner's production vaults.
guard_vault() {
	local v
	for v in $PRODUCTION_VAULTS; do
		if [ "${OBSIDIAN_VAULT:-}" = "$v" ]; then
			lock_log "ERROR: OBSIDIAN_VAULT='$OBSIDIAN_VAULT' is a production vault. Use a development vault instead."
			return 1
		fi
	done
	return 0
}

# Acquire $LOCK_DIR. Stale locks (dead pid, or no pid written for several seconds) are reclaimed.
acquire_lock() {
	local waited=0 empty_seen=0 pid
	mkdir -p "$(dirname "$LOCK_DIR")"
	while :; do
		if mkdir "$LOCK_DIR" 2>/dev/null; then
			printf '%s\n' "$$" > "$LOCK_DIR/pid"
			LOCK_HELD=1
			lock_log "lock acquired: $LOCK_DIR (pid $$)"
			return 0
		fi
		pid="$(cat "$LOCK_DIR/pid" 2>/dev/null || true)"
		if [ -z "$pid" ]; then
			empty_seen=$((empty_seen + 1))
			if [ "$empty_seen" -ge 3 ]; then
				lock_log "stale lock without pid file, reclaiming $LOCK_DIR"
				rm -rf "$LOCK_DIR"
				empty_seen=0
				continue
			fi
		elif ! kill -0 "$pid" 2>/dev/null; then
			lock_log "stale lock held by dead pid $pid, reclaiming $LOCK_DIR"
			rm -rf "$LOCK_DIR"
			continue
		else
			empty_seen=0
			if [ $((waited % 10)) -eq 0 ]; then
				lock_log "waiting for lock held by pid $pid (${waited}s / ${LOCK_TIMEOUT}s)"
			fi
		fi
		if [ "$waited" -ge "$LOCK_TIMEOUT" ]; then
			lock_log "ERROR: gave up waiting for $LOCK_DIR after ${LOCK_TIMEOUT}s (set LOCK_TIMEOUT to wait longer)"
			return 1
		fi
		sleep 1
		waited=$((waited + 1))
	done
}

# Release the lock only if this process owns it. Safe to call repeatedly and from traps.
release_lock() {
	if [ "$LOCK_HELD" = 1 ] && [ "$(cat "$LOCK_DIR/pid" 2>/dev/null || true)" = "$$" ]; then
		rm -rf "$LOCK_DIR"
		LOCK_HELD=0
		lock_log "lock released: $LOCK_DIR"
	fi
}

abs_path() {
	case "$1" in
		/*) printf '%s\n' "$1" ;;
		*) printf '%s/%s\n' "$PWD" "$1" ;;
	esac
}

# take_screenshot <out.png>: run `$OBSIDIAN_CLI_BIN dev:screenshot` (vault=$OBSIDIAN_VAULT if set).
# On success SCREENSHOT_PATH holds the absolute path of the written file.
SCREENSHOT_PATH=""
take_screenshot() {
	local out cli
	cli="${OBSIDIAN_CLI_BIN:-obsidian}"
	guard_vault || return 1
	mkdir -p "$(dirname "$1")"
	out="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
	SCREENSHOT_PATH="$out"
	if [ -n "${OBSIDIAN_VAULT:-}" ]; then
		lock_log "running: $cli dev:screenshot path=$out vault=$OBSIDIAN_VAULT"
		"$cli" dev:screenshot path="$out" vault="$OBSIDIAN_VAULT"
	else
		lock_log "running: $cli dev:screenshot path=$out"
		"$cli" dev:screenshot path="$out"
	fi
	if [ ! -s "$out" ]; then
		lock_log "ERROR: screenshot was not written: $out"
		return 1
	fi
}
