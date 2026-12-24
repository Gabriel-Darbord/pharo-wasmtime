#!/usr/bin/env bash
# Save an image with open modules, components and running calls, start it again, and
# check that each of them signals an error and that new ones work.
#
#   scripts/check_restart.sh <vm> <image>
#
# <image> is a Pharo image with the group 'Development' of the baseline, which
# finds Wasmtime. The check works on a copy, beside it.
set -euo pipefail

if [ $# -ne 2 ]; then
  echo "usage: $0 <vm> <image>" >&2
  exit 2
fi

vm=$1
directory=$(cd "$(dirname "$2")" && pwd)
name=$(basename "$2" .image)
copy="restart-check-$$"

cd "$directory"
trap 'rm -f "$copy.image" "$copy.changes"' EXIT
cp "$name.image" "$copy.image"
cp "$name.changes" "$copy.changes"
"$vm" --headless "$copy.image" --no-default-preferences eval --save "WasmRestartCheck prepare"
"$vm" --headless "$copy.image" --no-default-preferences eval "WasmRestartCheck verify"
