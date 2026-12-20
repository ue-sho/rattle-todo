#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
root=$PWD
upstream=$(dirname "$root")/rattle
revision=3237c1496bb7566637d2bacf51c67d8c984d4e56
export PATH="$HOME/.cargo/bin:$PATH"
mkdir -p logs

check_sources() {
    if [[ $(git -C "$upstream" rev-parse HEAD) != "$revision" ]] ||
       ! git -C "$upstream" diff --quiet HEAD -- antt rattle x86-model; then
        echo "Expected clean official sources at $revision" >&2
        exit 1
    fi
}

# Never install or test a stale output after a failed build.
check_compiler() {
    check_sources
    local build="$upstream/rattle/build"
    [[ -x $build/rattle ]] || { echo 'Run make bootstrap first' >&2; exit 1; }
    cmp "$build/stage4/rattle" "$build/stage5/rattle"
    cmp "$build/stage5/rattle" "$build/rattle"
}

bazel_jobs=${BAZEL_JOBS:-3}
export bazel_jobs
