#!/usr/bin/env sh
# check.sh: every static check the code bar needs, in one command. run from the repo root, locally and in ci.
# exits non-zero on the first failing step. adjust paths to the project layout in tooling.md.
set -eu

echo "== format"
stylua --check src lune

echo "== lint"
selene src

echo "== sourcemap and types"
rojo sourcemap default.project.json -o sourcemap.json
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
