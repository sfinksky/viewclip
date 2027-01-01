#!/bin/sh
# Builds LevelUp.rbxl. Needs rojo (https://github.com/rojo-rbx/rojo) and lune (https://github.com/lune-org/lune) in PATH.
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
rojo build default.project.json -o "$tmp/raw.rbxlx"
lune run tools/bake "$tmp/raw.rbxlx" LevelUp.rbxl "$@"
echo "LevelUp.rbxl is ready"
