#!/bin/sh
set -eu
if [ "$#" -ne 2 ] && [ "$#" -ne 3 ]; then
    echo "usage: build.sh HIRSEL_TOOLCHAIN IMAGE [ARTIFACT_DIR]" >&2
    exit 2
fi
toolchain=$(realpath "$1")
root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
revision=$(git -C "$root" rev-parse HEAD)
pin=$(git -C "$root" show "$revision:HIRSEL-PIN")
test -x "$toolchain/hirsel"
test -f "$toolchain/hirsel-core-toolchain.json"
stamp=$(sed -n 's/.*"commit": *"\([0-9a-f]*\)".*/\1/p' "$toolchain/hirsel-build.json")
if [ "$stamp" != "$pin" ]; then
    echo "The Hirsel toolchain is stamped ${stamp:-with no commit}; HIRSEL-PIN is $pin." >&2
    exit 2
fi
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
git -C "$root" archive "$revision" -o "$scratch/source.tar"
tar -xf "$scratch/source.tar" -C "$scratch"
rm "$scratch/source.tar"
docker build --platform linux/amd64 --build-context "hirsel-toolchain=$toolchain" \
    --label "org.opencontainers.image.revision=$revision" --tag "$2" "$scratch"
if [ "$#" -eq 3 ]; then
    mkdir "$3"
    container=$(docker create --platform linux/amd64 "$2")
    trap 'docker rm -f "$container" >/dev/null; rm -rf -- "$scratch"' EXIT
    docker cp "$container:/usr/local/bin/checkbox" "$3/checkbox"
    docker cp "$container:/app/web" "$3/web"
fi
