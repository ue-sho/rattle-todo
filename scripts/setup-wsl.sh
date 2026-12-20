#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -m) == x86_64 && $(uname -r) == *WSL2* ]] || { echo 'Run inside x86-64 WSL2 Ubuntu' >&2; exit 1; }
[[ $(stat -f -c %T .) == ext2/ext3 ]] || { echo 'Use the WSL Linux filesystem, e.g. ~/develop' >&2; exit 1; }
packages=(build-essential ca-certificates coreutils curl file git make procps python3 time tmux unzip util-linux xz-utils zip)
missing=()
for pkg in "${packages[@]}"; do
    if ! dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -qx 'install ok installed'; then missing+=("$pkg"); fi
done
if ((${#missing[@]})); then
    printf 'Missing packages: %s\n' "${missing[*]}"
    sudo apt-get update
    sudo apt-get install --no-install-recommends -y "${missing[@]}"
fi
make setup
