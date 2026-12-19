#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
root=$PWD
upstream=$(dirname "$root")/rattle
revision=3237c1496bb7566637d2bacf51c67d8c984d4e56
export PATH="$HOME/.cargo/bin:$PATH"
mkdir -p logs
