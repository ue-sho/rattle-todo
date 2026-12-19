#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
[[ $(uname -sm) == "Linux x86_64" ]] && grep -qw avx2 /proc/cpuinfo || {
    echo 'Linux x86_64 with AVX2 required' >&2
    exit 1
}
for tool in bash git curl gcc make python3 sha256sum; do command -v "$tool"; done
if [[ ! -d $upstream/.git ]]; then
    git clone --no-checkout --depth 1 https://github.com/anthropics/rattle.git "$upstream"
    git -C "$upstream" fetch --depth 1 origin "$revision"
    git -C "$upstream" checkout --detach "$revision"
fi
[[ $(git -C "$upstream" rev-parse HEAD) == "$revision" ]] || {
    echo "Expected $revision in $upstream" >&2
    exit 1
}
if ! command -v rustup; then
    curl -fsSL https://sh.rustup.rs | sh -s -- -y --default-toolchain none
fi
(cd "$upstream/antt" && rustup target add x86_64-unknown-linux-musl && rustc -V && cargo -V)
if ! command -v bazel; then
    mkdir -p "$HOME/.cargo/bin"
    curl -fLsS https://github.com/bazelbuild/bazelisk/releases/download/v1.27.0/bazelisk-linux-amd64 -o logs/bazelisk
    echo 'e1508323f347ad1465a887bc5d2bfb91cffc232d11e8e997b623227c6b32fb76  logs/bazelisk' | sha256sum -c -
    install logs/bazelisk "$HOME/.cargo/bin/bazel"
fi
bazel version
