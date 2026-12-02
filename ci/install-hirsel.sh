#!/usr/bin/env bash
# Builds the Hirsel toolchain at the commit in HIRSEL-PIN with Hirsel's Cargo installer
# and puts `hirsel` on PATH.
set -euo pipefail

pin=$(tr -d '[:space:]' < HIRSEL-PIN)
src="$RUNNER_TEMP/hirsel-src"
prefix="$RUNNER_TEMP/hirsel"
git init -q "$src"
git -C "$src" fetch -q --depth 1 https://github.com/hirsel-lang/hirsel "$pin"
git -C "$src" checkout -q FETCH_HEAD
(cd "$src" && tools/install-cargo-toolchain.sh --prefix "$prefix")
test -x "$prefix/hirsel"
printf '%s\n' "$prefix" >> "$GITHUB_PATH"
