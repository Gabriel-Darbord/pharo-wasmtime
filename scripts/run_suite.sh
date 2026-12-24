#!/usr/bin/env bash
# Run the official WebAssembly test suite through this library.
#
#   scripts/run_suite.sh <vm> <image> [wasmtime]
#
# <image> is a Pharo image with the group 'Development' of the baseline; only a
# copy of it is used. With the path of the command 'wasmtime', of the version that
# this library needs, the same files are run with it and the results are compared.
#
# The files come from https://github.com/WebAssembly/testsuite, at the commit that
# WasmSuite names. WASM_TESTSUITE can name a folder that already has them.
set -euo pipefail

if [ $# -lt 2 ]; then
  echo "usage: $0 <vm> <image> [wasmtime]" >&2
  exit 2
fi

# The programs run in another folder.
absolute() { echo "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; }
vm=$(absolute "$1")
image=$(absolute "$2")
command=${3:+$(absolute "$3")}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cp "$image" "$work/suite.image"
[ -f "${image%.image}.changes" ] && cp "${image%.image}.changes" "$work/suite.changes"
cp "$(dirname "$image")"/*.sources "$work/" 2>/dev/null || true
cp "$(dirname "$image")/pharo.version" "$work/" 2>/dev/null || true

pharo() { (cd "$work" && "$vm" --headless suite.image --no-default-preferences eval "$1"); }

suite=${WASM_TESTSUITE:-}
if [ -z "$suite" ]; then
  suite="$work/testsuite"
  commit=$(pharo "WasmSuite commit" | tr -d "'")
  git init -q "$suite"
  git -C "$suite" fetch -q --depth 1 https://github.com/WebAssembly/testsuite.git "$commit"
  git -C "$suite" checkout -q FETCH_HEAD
fi

pharo "[ WasmRuntime current ] on: WasmLibraryNotFoundError do: [ :error | WasmDownloader new download ].
WasmTools new file exists ifFalse: [ WasmTools new download ].
WasmSuite checkFolder: '$suite' command: '$command'"
