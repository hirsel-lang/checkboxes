#!/usr/bin/env bash
# Installs the compiler and its Store and Runner packages at HIRSEL-PIN.
set -euo pipefail

prefix="$RUNNER_TEMP/hirsel"
if [[ ! -x "$prefix/hirsel" || ! -s "$prefix/core-packages/store-1.hpkg" ||
      ! -s "$prefix/core-packages/runner-1.hpkg" ]]; then
    pin=$(tr -d '[:space:]' < HIRSEL-PIN)
    src=$(mktemp -d "$RUNNER_TEMP/hirsel-src.XXXXXX")
    stage=$(mktemp -d "$RUNNER_TEMP/hirsel-install.XXXXXX")
    trap 'rm -rf -- "$src" "$stage"' EXIT

    git init -q "$src"
    git -C "$src" fetch -q --depth 1 https://github.com/hirsel-lang/hirsel "$pin"
    git -C "$src" checkout -q FETCH_HEAD
    (
        cd "$src"
        tools/install-cargo-toolchain.sh --prefix "$stage"
        # Pack with the build-tree compiler, as the release assembler does.
        target_dir=$(cargo metadata --locked --no-deps --format-version 1 | jq -er .target_directory)
        compiler="$target_dir/x86_64-unknown-linux-gnu/release/hirsel"
        export LD_LIBRARY_PATH="$stage/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        export HIRSEL_JOBS=2
        python3 -B tools/toolchain-dist/toolchain_programs.py pack \
            "$compiler" core/programs "$stage/core-packages" "$src/packs" store runner
    )
    rm -rf -- "$prefix"
    mv -- "$stage" "$prefix"
fi
printf '%s\n' "$prefix" >> "$GITHUB_PATH"
