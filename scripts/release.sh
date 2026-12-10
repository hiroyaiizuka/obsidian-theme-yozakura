#!/usr/bin/env bash
# release.sh: one-command publish preparation for an Obsidian community theme.
# Checks naming rules + lint, builds screenshots/screenshot.png (512x288) plus README/LICENSE,
# bumps versions and pushes the tag, waits for the GitHub Release and un-drafts it, then prints
# the 4-line submission sheet. `--dry-run` stops before any commit/push/tag/release change.
# Usage: bash scripts/release.sh [--dry-run] [--screenshot-from <png>] [X.Y.Z]   (npm run release)
# shellcheck disable=SC2016  # single-quoted backticks (Markdown) and inline node code are intentional
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$REPO_ROOT"

log() { printf '[release] %s %s\n' "$(date '+%H:%M:%S')" "$*"; }
warn() { log "WARN: $*" >&2; }
die() { log "ERROR: $*" >&2; exit 1; }
stage() { printf '\n[release] ===== %s =====\n' "$*"; }

usage() {
	cat <<'EOF'
Usage: bash scripts/release.sh [--dry-run] [--screenshot-from <png>] [X.Y.Z]

Stages:
  1. checks     manifest name/author rules, duplicate name in the official list, npm run lint
  2. files      screenshots/screenshot.png (512x288 via sips), README.md, LICENSE
  3. version    manifest.json + package.json + versions.json -> commit -> push -> tag -> push tag
  4. release    wait for the GitHub Release (created by release.yml) and publish it (--draft=false)
  5. sheet      print the 4 submission fields for obsidian-releases

Options:
  --dry-run                 run stages 1-2 for real (files are written, nothing committed),
                            only print what stages 3-4 would do
  --screenshot-from <png>   use this image instead of running `obsidian dev:screenshot`
  X.Y.Z                     version to release (default: manifest.json version; no "v" prefix)
  -h, --help                show this help

Environment:
  OBSIDIAN_CLI_BIN, OBSIDIAN_VAULT, OBSIDIAN_SCREENSHOT_LOCK_DIR, LOCK_TIMEOUT  (see verify.sh)
  RELEASE_WAIT_SECONDS      how long to wait for the GitHub Release (default: 300)
EOF
}

DRY_RUN=0
SCREENSHOT_FROM=""
VERSION=""
while [ $# -gt 0 ]; do
	case "$1" in
		-h|--help) usage; exit 0 ;;
		--dry-run) DRY_RUN=1 ;;
		--screenshot-from)
			shift
			[ $# -gt 0 ] || die "--screenshot-from needs a path"
			SCREENSHOT_FROM="$1"
			;;
		--screenshot-from=*) SCREENSHOT_FROM="${1#*=}" ;;
		-*) die "unknown option: $1 (see --help)" ;;
		*)
			[ -z "$VERSION" ] || die "only one version argument is allowed (got '$VERSION' and '$1')"
			VERSION="$1"
			;;
	esac
	shift
done

RELEASE_WAIT_SECONDS="${RELEASE_WAIT_SECONDS:-300}"
LIST_URL="https://raw.githubusercontent.com/obsidianmd/obsidian-releases/HEAD/community-css-themes.json"
TARGET_SHOT="screenshots/screenshot.png"

LOCK_LOG_PREFIX="[release]"
# shellcheck source=scripts/lib/lock.sh
. "$SCRIPT_DIR/lib/lock.sh"

if [ -z "$SCREENSHOT_FROM" ]; then
	guard_vault || exit 1
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/theme-release.XXXXXX")"
cleanup() {
	release_lock
	rm -rf "$WORK_DIR"
}
trap 'cleanup' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# run <cmd...>: execute, or only print in --dry-run.
run() {
	if [ "$DRY_RUN" = 1 ]; then
		log "DRY-RUN would run: $*"
	else
		log "run: $*"
		"$@"
	fi
}

json_get() {
	node -e '
		const [file, key] = process.argv.slice(1);
		const v = JSON.parse(require("fs").readFileSync(file, "utf8"))[key];
		process.stdout.write(v == null ? "" : String(v));
	' "$1" "$2"
}

img_dim() {
	sips -g "$2" "$1" 2>/dev/null | awk -v key="$2:" '$1 == key { print $2 }'
}

lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# Resolve the GitHub repo (URL + owner) once; used by the duplicate check and the sheet.
REPO_URL=""
REPO_OWNER=""
REPO_SLUG=""
resolve_repo() {
	local json remote path
	if command -v gh >/dev/null 2>&1 && json="$(gh repo view --json url,owner 2>/dev/null)"; then
		REPO_URL="$(printf '%s' "$json" | node -e 'const j=JSON.parse(require("fs").readFileSync(0,"utf8"));process.stdout.write(j.url||"")')"
		REPO_OWNER="$(printf '%s' "$json" | node -e 'const j=JSON.parse(require("fs").readFileSync(0,"utf8"));process.stdout.write((j.owner&&j.owner.login)||"")')"
	fi
	if [ -z "$REPO_URL" ]; then
		remote="$(git remote get-url origin 2>/dev/null || true)"
		[ -n "$remote" ] || die "cannot determine the GitHub repository (gh failed and no 'origin' remote)"
		case "$remote" in
			git@github.com:*) path="${remote#git@github.com:}" ;;
			ssh://git@github.com/*) path="${remote#ssh://git@github.com/}" ;;
			https://github.com/*) path="${remote#https://github.com/}" ;;
			*) die "unsupported remote URL: $remote" ;;
		esac
		path="${path%.git}"
		REPO_URL="https://github.com/$path"
		REPO_OWNER="${path%%/*}"
		log "gh unavailable; repository inferred from origin: $REPO_URL"
	fi
	REPO_SLUG="${REPO_URL#https://github.com/}"
}

# ---------------------------------------------------------------------------
stage "1/5 checks: name rules, official list, lint"

[ -f manifest.json ] || die "manifest.json not found"
NAME="$(json_get manifest.json name)"
AUTHOR="$(json_get manifest.json author)"
AUTHOR_URL="$(json_get manifest.json authorUrl)"
MIN_APP="$(json_get manifest.json minAppVersion)"
MANIFEST_VERSION="$(json_get manifest.json version)"
VERSION="${VERSION:-$MANIFEST_VERSION}"

[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version must look like X.Y.Z without a 'v' prefix, got '$VERSION'"
[ -n "$MIN_APP" ] || die "manifest.json minAppVersion is empty"
[ -n "$NAME" ] || die "manifest.json name is empty. Set your theme name (see SPEC.md) and retry."
[ "$NAME" != "Sample Theme" ] || die "manifest.json name is still the template default 'Sample Theme'. Set your theme name (see SPEC.md) and retry."
[ -n "$AUTHOR" ] || die "manifest.json author is empty."
[ "$AUTHOR" != "Obsidian" ] || die "manifest.json author is still the template default 'Obsidian'. Put your own name there."
NAME_LC="$(lower "$NAME")"
case "$NAME_LC" in
	*obsidian*) die "theme name must not contain 'Obsidian' (community guideline): '$NAME'" ;;
esac
case "$NAME_LC" in
	*theme*) die "theme name must not contain 'Theme' (community guideline): '$NAME'" ;;
esac
log "name OK: '$NAME' by '$AUTHOR' (version $VERSION, minAppVersion $MIN_APP)"

resolve_repo
log "repository: $REPO_URL (owner: $REPO_OWNER)"

LIST_FILE="$WORK_DIR/community-css-themes.json"
if curl -fsSL --max-time 30 "$LIST_URL" -o "$LIST_FILE"; then
	DUP_REPO="$(node -e '
		const [file, name] = process.argv.slice(1);
		const list = JSON.parse(require("fs").readFileSync(file, "utf8"));
		const hit = list.find(t => String(t.name || "").toLowerCase() === name.toLowerCase());
		process.stdout.write(hit ? String(hit.repo || "?") : "");
	' "$LIST_FILE" "$NAME")"
	if [ -z "$DUP_REPO" ]; then
		log "official list OK: no theme named '$NAME' (checked $(node -e 'process.stdout.write(String(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).length))' "$LIST_FILE") entries)"
	elif [ "$(lower "$DUP_REPO")" = "$(lower "$REPO_SLUG")" ]; then
		log "official list: '$NAME' is already listed for this repository ($DUP_REPO); releasing an update is fine"
	else
		die "a theme named '$NAME' already exists in the official list (repo: $DUP_REPO). Pick another name."
	fi
else
	if [ "$DRY_RUN" = 1 ]; then
		warn "could not download the official theme list ($LIST_URL); duplicate-name check skipped in dry-run"
	else
		die "could not download the official theme list ($LIST_URL); check your network and retry"
	fi
fi

log "lint: npm run lint"
npm run lint
log "lint OK: 0 errors, 0 warnings"

if [ "$DRY_RUN" = 0 ]; then
	command -v gh >/dev/null 2>&1 || die "gh (GitHub CLI) is required for a real release"
	gh auth status >/dev/null 2>&1 || die "gh is not authenticated (run: gh auth login)"
	if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
		die "working tree has uncommitted changes to tracked files. Commit them first, then release."
	fi
fi

# ---------------------------------------------------------------------------
stage "2/5 files: screenshot 512x288, README.md, LICENSE"

if [ -n "$SCREENSHOT_FROM" ]; then
	[ -f "$SCREENSHOT_FROM" ] || die "--screenshot-from file not found: $SCREENSHOT_FROM"
	SRC_SHOT="$SCREENSHOT_FROM"
	log "screenshot source: $SRC_SHOT (--screenshot-from)"
else
	acquire_lock
	take_screenshot "$WORK_DIR/raw-screenshot.png"
	release_lock
	SRC_SHOT="$SCREENSHOT_PATH"
	log "screenshot source: $SRC_SHOT (obsidian dev:screenshot)"
fi

SRC_W="$(img_dim "$SRC_SHOT" pixelWidth)"
SRC_H="$(img_dim "$SRC_SHOT" pixelHeight)"
[ -n "$SRC_W" ] && [ -n "$SRC_H" ] || die "sips could not read the image size of $SRC_SHOT"
log "source image: ${SRC_W}x${SRC_H}"

mkdir -p screenshots
# Scale so the 16:9 frame is fully covered, then center-crop. No stretching either way.
if [ $((SRC_W * 9)) -gt $((SRC_H * 16)) ]; then
	log "wider than 16:9 -> resampleHeight 288, then center-crop width to 512"
	sips -s format png --resampleHeight 288 "$SRC_SHOT" --out "$TARGET_SHOT" >/dev/null
else
	log "16:9 or taller -> resampleWidth 512, then center-crop height to 288"
	sips -s format png --resampleWidth 512 "$SRC_SHOT" --out "$TARGET_SHOT" >/dev/null
fi
sips --cropToHeightWidth 288 512 "$TARGET_SHOT" >/dev/null
OUT_W="$(img_dim "$TARGET_SHOT" pixelWidth)"
OUT_H="$(img_dim "$TARGET_SHOT" pixelHeight)"
if [ "$OUT_W" != "512" ] || [ "$OUT_H" != "288" ]; then
	die "screenshot verification failed: $TARGET_SHOT is ${OUT_W}x${OUT_H}, expected 512x288"
fi
log "screenshot OK: $TARGET_SHOT is ${OUT_W}x${OUT_H} (verified with sips)"

if grep -q '\.theme-dark' theme.css; then HAS_DARK=1; else HAS_DARK=0; fi
if grep -q '\.theme-light' theme.css; then HAS_LIGHT=1; else HAS_LIGHT=0; fi
if [ "$HAS_DARK" = 1 ] && [ "$HAS_LIGHT" = 1 ]; then
	MODES="dark and light"; MODES_WHY="theme.css has both .theme-dark and .theme-light rules"
elif [ "$HAS_DARK" = 1 ]; then
	MODES="dark"; MODES_WHY="theme.css has .theme-dark rules only"
elif [ "$HAS_LIGHT" = 1 ]; then
	MODES="light"; MODES_WHY="theme.css has .theme-light rules only"
else
	MODES="dark and light"; MODES_WHY="theme.css has neither .theme-dark nor .theme-light, so body-level variables apply to both (default)"
fi

DESCRIPTION=""
if [ -f SPEC.md ]; then
	DESCRIPTION="$(grep -m1 '^| *用途・世界観' SPEC.md | awk -F'|' '{ print $3 }' | sed -e 's/<!--.*-->//g' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
fi
[ -n "$DESCRIPTION" ] || DESCRIPTION="A community theme for Obsidian."

NEED_README=0
if [ ! -f README.md ]; then
	NEED_README=1
	log "README.md missing -> generating"
elif grep -q 'Sample Theme' README.md || grep -q 'This is a sample theme for Obsidian' README.md; then
	NEED_README=1
	log "README.md still has the template text -> regenerating (git checkout README.md to restore the old one)"
else
	log "README.md OK: already customized, left untouched"
fi
if [ "$NEED_README" = 1 ]; then
	{
		printf '# %s\n\n' "$NAME"
		printf '%s\n\n' "$DESCRIPTION"
		printf -- '- Supported modes: %s\n' "$MODES"
		printf -- '- Author: [%s](%s)\n\n' "$AUTHOR" "$AUTHOR_URL"
		printf '![%s screenshot](screenshots/screenshot.png)\n\n' "$NAME"
		printf '## Install\n\n'
		printf '1. Obsidian: Settings -> Appearance -> Themes -> Manage, search for "%s" and install.\n' "$NAME"
		printf '2. Manual: download `theme.css` and `manifest.json` from the latest release into `<vault>/.obsidian/themes/%s/`.\n\n' "$NAME"
		printf '## Development\n\n'
		printf '`npm install`, then `npm run lint`, `npm run check` (lint + screenshot) and `npm run release` (publish preparation). See `AGENTS.md` and `SPEC.md`.\n\n'
		printf '## License\n\nMIT. See `LICENSE`.\n'
	} > README.md
	log "README.md written for '$NAME'"
fi

if [ -f LICENSE ]; then
	log "LICENSE OK: exists, left untouched"
else
	YEAR="$(date +%Y)"
	{
		printf 'MIT License\n\nCopyright (c) %s %s\n\n' "$YEAR" "$AUTHOR"
		printf 'Permission is hereby granted, free of charge, to any person obtaining a copy\n'
		printf 'of this software and associated documentation files (the "Software"), to deal\n'
		printf 'in the Software without restriction, including without limitation the rights\n'
		printf 'to use, copy, modify, merge, publish, distribute, sublicense, and/or sell\n'
		printf 'copies of the Software, and to permit persons to whom the Software is\n'
		printf 'furnished to do so, subject to the following conditions:\n\n'
		printf 'The above copyright notice and this permission notice shall be included in all\n'
		printf 'copies or substantial portions of the Software.\n\n'
		printf 'THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR\n'
		printf 'IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,\n'
		printf 'FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE\n'
		printf 'AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER\n'
		printf 'LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,\n'
		printf 'OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE\n'
		printf 'SOFTWARE.\n'
	} > LICENSE
	log "LICENSE written (MIT, $YEAR, $AUTHOR)"
fi

# ---------------------------------------------------------------------------
stage "3/5 version: $VERSION -> manifest.json, package.json, versions.json, tag"

if git rev-parse -q --verify "refs/tags/$VERSION" >/dev/null; then
	TAG_EXISTS="local"
elif [ -n "$(git ls-remote --tags origin "refs/tags/$VERSION" 2>/dev/null)" ]; then
	TAG_EXISTS="remote"
else
	TAG_EXISTS=""
fi
if [ -n "$TAG_EXISTS" ]; then
	if [ "$DRY_RUN" = 1 ]; then
		warn "tag '$VERSION' already exists ($TAG_EXISTS); a real release with this version would fail. Pass a new X.Y.Z."
	else
		die "tag '$VERSION' already exists ($TAG_EXISTS). Pass a new version: npm run release -- X.Y.Z"
	fi
fi

if [ "$DRY_RUN" = 1 ]; then
	log "DRY-RUN would set manifest.json version=$VERSION, package.json version=$VERSION, versions.json[\"$VERSION\"]=\"$MIN_APP\""
else
	node -e '
		const fs = require("fs");
		const [version, minApp] = process.argv.slice(1);
		const manifest = JSON.parse(fs.readFileSync("manifest.json", "utf8"));
		manifest.version = version;
		fs.writeFileSync("manifest.json", JSON.stringify(manifest, null, "\t") + "\n");
		const versions = JSON.parse(fs.readFileSync("versions.json", "utf8"));
		versions[version] = minApp;
		fs.writeFileSync("versions.json", JSON.stringify(versions, null, "\t") + "\n");
		const pkg = fs.readFileSync("package.json", "utf8");
		const updated = pkg.replace(/("version"\s*:\s*")[^"]*(")/, `$1${version}$2`);
		if (updated === pkg && !pkg.includes(`"version": "${version}"`)) throw new Error("package.json has no version field");
		fs.writeFileSync("package.json", updated);
	' "$VERSION" "$MIN_APP"
	log "versions written: manifest.json, package.json, versions.json"
fi
run git add -A -- manifest.json package.json versions.json "$TARGET_SHOT" README.md LICENSE
run git commit -m "chore: release $VERSION"
run git push origin HEAD
run git tag -a "$VERSION" -m "$VERSION"
run git push origin "$VERSION"

# ---------------------------------------------------------------------------
stage "4/5 release: wait for the GitHub Release '$VERSION' and publish it"

release_ready() {
	local json
	json="$(gh release view "$VERSION" --json isDraft,assets,url 2>/dev/null)" || return 1
	printf '%s' "$json" | node -e '
		const j = JSON.parse(require("fs").readFileSync(0, "utf8"));
		const names = (j.assets || []).map(a => a.name);
		process.exit(names.includes("manifest.json") && names.includes("theme.css") ? 0 : 1);
	'
}

if [ "$DRY_RUN" = 1 ]; then
	log "DRY-RUN would poll: gh release view $VERSION --json isDraft,assets,url (every 10s, up to ${RELEASE_WAIT_SECONDS}s) until assets contain manifest.json and theme.css"
	log "DRY-RUN would run: gh release edit $VERSION --draft=false, then re-check isDraft=false"
else
	WAITED=0
	until release_ready; do
		if [ "$WAITED" -ge "$RELEASE_WAIT_SECONDS" ]; then
			die "GitHub Release '$VERSION' with manifest.json + theme.css did not appear within ${RELEASE_WAIT_SECONDS}s. Check the 'Release Obsidian theme' workflow run, then: gh release edit $VERSION --draft=false"
		fi
		log "waiting for the release workflow (${WAITED}s / ${RELEASE_WAIT_SECONDS}s)"
		sleep 10
		WAITED=$((WAITED + 10))
	done
	log "release draft found with manifest.json and theme.css"
	gh release edit "$VERSION" --draft=false >/dev/null
	IS_DRAFT="$(gh release view "$VERSION" --json isDraft | node -e 'process.stdout.write(String(JSON.parse(require("fs").readFileSync(0,"utf8")).isDraft))')"
	[ "$IS_DRAFT" = "false" ] || die "release '$VERSION' is still a draft after 'gh release edit --draft=false'"
	RELEASE_URL="$(gh release view "$VERSION" --json url | node -e 'process.stdout.write(String(JSON.parse(require("fs").readFileSync(0,"utf8")).url))')"
	log "release published: $RELEASE_URL"
fi

# ---------------------------------------------------------------------------
stage "5/5 submission sheet (paste into the obsidian-releases theme form)"

TITLE="Community theme submission: $NAME $VERSION"
COL=44
for v in "$REPO_URL" "$REPO_OWNER" "$TARGET_SHOT" "$MODES"; do
	[ "${#v}" -le "$COL" ] || COL="${#v}"
done
RULE="$(printf '%*s' $((COL + 26)) '' | tr ' ' '-')"
printf '\n+%s+\n' "$RULE"
printf '| %-*s |\n' $((COL + 24)) "$TITLE"
printf '+%s+\n' "$RULE"
printf '| GitHub repository URL : %-*s |\n' "$COL" "$REPO_URL"
printf '| Owner                 : %-*s |\n' "$COL" "$REPO_OWNER"
printf '| Screenshot path       : %-*s |\n' "$COL" "$TARGET_SHOT"
printf '| Supported modes       : %-*s |\n' "$COL" "$MODES"
printf '+%s+\n' "$RULE"
printf '  (modes reason: %s)\n\n' "$MODES_WHY"

if [ "$DRY_RUN" = 1 ]; then
	log "DRY-RUN complete. Files generated in stage 2 are left in the working tree (nothing committed):"
	git status --short
	log "to undo: git restore README.md LICENSE; git clean -f screenshots/screenshot.png (if newly created)"
else
	log "release complete: $NAME $VERSION"
fi
