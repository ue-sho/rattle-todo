#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
if [[ $(uname -sm) != "Linux x86_64" ]] || ! grep -qw avx2 /proc/cpuinfo; then
    echo 'Linux x86_64 with AVX2 required' >&2
    exit 1
fi
if ((BASH_VERSINFO[0] < 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 4))); then
    echo 'Bash 4.4+ required' >&2
    exit 1
fi
for tool in bash git curl gcc make python3 sha256sum flock diff cmp file /usr/bin/time; do command -v "$tool"; done
if [[ ! -e $upstream ]]; then
    git clone --no-checkout --depth 1 https://github.com/anthropics/rattle.git "$upstream"
    git -C "$upstream" fetch --depth 1 origin "$revision"
    git -C "$upstream" checkout --detach "$revision"
fi
check_sources
cmp .bazelversion "$upstream/rattle/.bazelversion"
if ! command -v rustup; then
    curl -fsSL --retry 3 https://sh.rustup.rs | sh -s -- -y --default-toolchain none --no-modify-path
fi
(
    cd "$upstream/antt"
    channel=$(sed -n 's/^channel = "\(.*\)"/\1/p' rust-toolchain.toml)
    [[ -n $channel ]]
    if ! rustup toolchain list | grep -q "^$channel-x86_64-unknown-linux-gnu"; then
        rustup toolchain install "$channel" --profile minimal --component rustfmt,clippy --no-self-update
    fi
    rustup target add x86_64-unknown-linux-musl
    rustc -V
    cargo -V
)
if ! command -v bazel; then
    mkdir -p "$HOME/.cargo/bin"
    curl -fLsS --retry 3 https://github.com/bazelbuild/bazelisk/releases/download/v1.27.0/bazelisk-linux-amd64 -o logs/bazelisk
    echo 'e1508323f347ad1465a887bc5d2bfb91cffc232d11e8e997b623227c6b32fb76  logs/bazelisk' | sha256sum -c -
    install logs/bazelisk "$HOME/.cargo/bin/bazel"
fi
bazel --version | tee logs/bazel-version.log
grep -Fx "bazel $(cat .bazelversion)" logs/bazel-version.log
