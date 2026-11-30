#!/bin/sh
set -eu
if [ "$#" -ne 3 ]; then
    echo "usage: build.sh HIRSEL_SOURCE HIRSEL_TOOLCHAIN IMAGE" >&2
    exit 2
fi
hirsel_source=$(realpath "$1")
toolchain=$(realpath "$2")
root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
revision=$(git -C "$root" rev-parse HEAD)
pin=$(git -C "$root" show "$revision:HIRSEL-PIN")
if [ "$(git -C "$hirsel_source" rev-parse HEAD)" != "$pin" ]; then
    echo "Hirsel source must be at $pin." >&2
    exit 2
fi
test -x "$toolchain/hirsel"
test -f "$toolchain/hirsel-core-toolchain.json"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
git -C "$root" archive "$revision" -o "$scratch/source.tar"
tar -xf "$scratch/source.tar" -C "$scratch"
rm "$scratch/source.tar"
docker build --platform linux/amd64 --build-context "hirsel-toolchain=$toolchain" \
    --label "org.opencontainers.image.revision=$revision" --tag "$3" "$scratch"
