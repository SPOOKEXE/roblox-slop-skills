#!/usr/bin/env sh
# check.sh: every static check the code bar needs, in one command. run from the repo root, locally and in ci.
# exits non-zero on the first failing step. adjust paths to the project layout in tooling.md.
set -eu

# project settings for the structure checks. file names have no spaces (tooling.md), so plain word splitting is safe.
SRC=src
# the one folder allowed to write save fields directly (design.md, data ownership)
SAVE_OWNER="src/server/Systems/Data"
# what a direct save write looks like: profile.Data.Coins = ..., data.Data.Items.x += ...
SAVE_WRITE='\.Data\.[A-Za-z_][A-Za-z0-9_.]*[[:space:]]*([-+*/]|\.\.)?=[^=]'
# the one module allowed raw colours and fonts (Theme.luau or Theme/init.luau)
THEME_NAME="Theme"

echo "== format"
stylua --check src lune

echo "== lint"
selene src

echo "== structure"
failed=0
# flag LABEL MATCHES: prints the matches under the label and marks the run failed when there are any
flag() {
	if [ -n "$2" ]; then
		echo "-- $1"
		echo "$2"
		failed=1
	fi
}

# values copied between files and kept equal by hand: import from one home instead
flag "sync comments (import the value from one home)" \
	"$(grep -rEni --include='*.luau' -e '--.*(must match|keep (it |this |these )?in sync|keep .* in sync)' "$SRC")"

# comments that narrate history instead of current behaviour
flag "changelog comments (history lives in commits)" \
	"$(grep -rEni --include='*.luau' -e '--.*(previously|formerly|was:|no longer|changed from)' "$SRC")"

# file paths in the first lines of a file go stale when the file moves
flag "path header comments" \
	"$(find "$SRC" -name '*.luau' -exec awk 'FNR <= 5 && /^--.*(src\/|\.luau|ServerScriptService\.|ReplicatedStorage\.|StarterPlayer)/ { print FILENAME ":" FNR ": " $0 }' {} +)"

# raw colours and fonts belong in the theme module so the style changes in one place
flag "colours or fonts outside $THEME_NAME" \
	"$(grep -rEn --include='*.luau' 'Color3\.(fromRGB|fromHex)|Enum\.Font\.' "$SRC" | grep -vi "/$THEME_NAME[./]" || true)"

# save fields written outside their owner: call the owner's commands instead
flag "save writes outside $SAVE_OWNER" \
	"$(grep -rEn --include='*.luau' "$SAVE_WRITE" "$SRC" | grep -v "^$SAVE_OWNER" || true)"

# files too long to read in one sitting
flag "files over 800 lines" \
	"$(find "$SRC" -name '*.luau' -exec wc -l {} + | awk '$2 != "total" && $1 > 800')"

# dead code: empty files, graveyard, old, temp and copy files
flag "empty or leftover files (git is the graveyard)" \
	"$(find "$SRC" \( -name '*.luau' -empty \) -o -iname '*graveyard*' -o -iname '*legacy*' -o -iname '*_old*' -o -iname '*_temp*' -o -iname '*_copy*')"

# modules no other file names. systems directly under a Systems folder are skipped, the loader requires them by folder
unrequired=""
for file in $(find "$SRC" -name '*.luau' ! -name '*.server.luau' ! -name '*.client.luau' ! -name '*.spec.luau'); do
	name=$(basename "$file" .luau)
	if [ "$name" = init ]; then
		name=$(basename "$(dirname "$file")")
	fi
	case "$file" in
	*/Systems/"$name".luau | */Systems/"$name"/init.luau) continue ;;
	esac
	others=$(grep -rlw --include='*.luau' -e "$name" "$SRC" | grep -vx "$file" || true)
	if [ -z "$others" ]; then
		unrequired="$unrequired$file
"
	fi
done
flag "modules nothing requires" "$unrequired"

if [ "$failed" -ne 0 ]; then
	echo "structure checks failed"
	exit 1
fi

echo "== sourcemap and types"
rojo sourcemap default.project.json -o sourcemap.json
# the roblox api as types. analyze does not download it, so fetch it once (delete the file to refresh it)
[ -f globalTypes.d.luau ] ||
	curl -fsSL -o globalTypes.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
luau-lsp analyze --sourcemap sourcemap.json --definitions=globalTypes.d.luau src

echo "== lune tests"
for test in lune/tests/*.test.luau; do
	[ -e "$test" ] || continue
	lune run "$test"
done

echo "== rojo build"
rojo build default.project.json -o build.rbxl

echo "== whitespace"
git diff --check

echo "all checks passed"
