#!/usr/bin/env bash
# Check that the image lives and that nothing leaks: 100,000 calls that trap,
# mixed with errors, garbage collections, sockets and timers, then 10,000
# modules made, called and dropped, half of them with an error.
#
#   scripts/check_image.sh <vm> <image>
#
# <image> is a Pharo image with the group 'Development' of the baseline, which
# finds Wasmtime. It is not saved.
set -euo pipefail

if [ $# -ne 2 ]; then
  echo "usage: $0 <vm> <image>" >&2
  exit 2
fi

pharo() { "$1" --headless "$2" --no-default-preferences eval "$3"; }

pharo "$1" "$2" "WasmStressCheck new run"
pharo "$1" "$2" "WasmLeakCheck new run"
