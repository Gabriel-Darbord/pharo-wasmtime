#!/usr/bin/env bash
# Run the official test suites through this library: the one of WebAssembly, the
# one of the component model, and those that Wasmtime has for components.
#
#   scripts/run_suite.sh <vm> <image> [wasmtime]
#
# <image> is a Pharo image with the group 'Development' of the baseline; only a
# copy of it is used. With the path of the command 'wasmtime', of the version that
# this library needs, the same files are run with it and the results are compared.
#
# WasmSuite and its subclasses name the repositories of the files, and a commit of
# each. WASM_SUITES can name a folder that keeps the files for the next time.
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

suites=${WASM_SUITES:-$work/suites}
mkdir -p "$suites"
suites=$(cd "$suites" && pwd)

# Get only the folder of the tests, in a new folder for each commit.
fetch() {
  local address=$1 commit=$2 folder=$3 target=$4
  [ -d "$target" ] && return
  git init -q "$target.new"
  git -C "$target.new" remote add origin "$address"
  [ "$folder" = . ] || git -C "$target.new" sparse-checkout set --no-cone "/$folder/"
  git -C "$target.new" fetch -q --depth 1 --filter=blob:none origin "$commit"
  git -C "$target.new" checkout -q "$commit"
  mv "$target.new" "$target"
}

pharo "[ WasmRuntime current ] on: WasmLibraryNotFoundError do: [ :error | WasmDownloader new download ].
WasmTools new file exists ifFalse: [ WasmTools new download ]" > /dev/null

for class in WasmSuite WasmComponentSuite WasmComponentRegressionSuite; do
  read -r address commit folder < <(pharo "$class source" | tr -d "'")
  fetch "$address" "$commit" "$folder" "$suites/$class-$commit"
  echo "$address, $folder"
  pharo "$class checkFolder: '$suites/$class-$commit/$folder' command: '$command'"
done
