#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
cd "$upstream/rattle"
[[ $(git rev-parse HEAD) == "$revision" ]]
if [[ -x build/rattle ]]; then
    sha256sum build/rattle
    exit 0
fi
export JOBS=${JOBS:-2}
log=$root/logs/bootstrap-$(date +%s)
(
    while true; do
        date -u
        df -h .
        free -h
        cat /sys/fs/cgroup/{memory.current,cpu.stat} 2>/dev/null || true
        sleep 60
    done
) >"$log.resources" &
monitor=$!
trap 'kill "$monitor" 2>/dev/null || true' EXIT

# Upstream bootstrap.sh clears all stages at startup. For the pinned
# revision its tail can continue from a completed stage 1.
resume() {
    source bootstrap/steps.sh
    export ANTT_CACHE_DIR=$PWD/build/stage1/antt-cache
    if [[ ! -x build/stage1/bootstrap ]]; then
        compile_with_antt build/stage1/bootstrap
    fi
    for stage in 2 3 4 5; do
        dir=build/stage$stage
        if [[ -d $dir ]]; then mv "$dir" "$dir.interrupted-$(date +%s)"; fi
        mkdir "$dir"
    done
    source <(sed -n '/^echo "Stage 2"/,$p' bootstrap.sh)
}
{
    time if [[ -d build/stage1/bootstrap.work && -x build/cargo/release/antt ]]; then
        resume
    else
        ./bootstrap.sh
    fi
    test -x build/rattle
} 2>&1 | tee "$log.log"
