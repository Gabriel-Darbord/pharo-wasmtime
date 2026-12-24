#!/usr/bin/env bash
# Check that the image lives, that nothing leaks, and that values arrive as they
# are:
#
# - 100,000 calls that trap, mixed with errors, garbage collections, sockets and
#   timers
# - 10,000 modules made, called and dropped, half of them with an error
# - 100,000 resources of components for each way to make and drop them, half of the
#   ways with an error or with a process that is ended in the middle
# - 20,000 random values of all types of WIT, to a component and back
#
#   scripts/check_image.sh <vm> <image> [wasmtime]
#
# <image> is a Pharo image with the group 'Development' of the baseline, which
# finds Wasmtime. It is not saved. With the path of the command 'wasmtime', a
# component prints the random values in Pharo and there, and the texts are compared.
set -euo pipefail

if [ $# -lt 2 ]; then
  echo "usage: $0 <vm> <image> [wasmtime]" >&2
  exit 2
fi

vm=$1
image=$2
command=${3:-}
printer=$(cd "$(dirname "$0")/../components" && pwd)/printer.wasm

pharo() { "$vm" --headless "$image" --no-default-preferences eval "$1"; }

pharo "WasmStressCheck new run"
pharo "WasmLeakCheck new run"
pharo "WasmResourceCheck new run"
pharo "| check |
check := WasmValueCheck file: '$printer'.
'$command' ifNotEmpty: [ :path | check command: path ].
check run"
