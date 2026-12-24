#!/usr/bin/env bash
# Build the components in components/ from their sources, with Docker.
#
#   scripts/build_components.sh          write components/*.wasm
#   scripts/build_components.sh --check  build them somewhere else, and fail when the files
#                                        in components/ are not the same
set -euo pipefail

cd "$(dirname "$0")/../components"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
docker build --output "$work" .

if [ "${1:-}" = --check ]; then
  status=0
  for file in "$work"/*.wasm; do
    if cmp "$file" "$(basename "$file")"; then
      echo "$(basename "$file") is what its sources give"
    else
      status=1
    fi
  done
  exit $status
fi

cp "$work"/*.wasm .
shasum -a 256 ./*.wasm
