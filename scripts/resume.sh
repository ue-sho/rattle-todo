#!/usr/bin/env bash
# Use the exact functions of bootstrap/steps.sh at the pinned revision.
# This entry point may also be called directly, via the same lock and monitoring.
set -euo pipefail
if [[ ${1:-} != --locked ]]; then exec "$(dirname "$0")/bootstrap.sh"; fi
source "$(dirname "$0")/common.sh"
cd "$upstream/rattle"
[[ -e /proc/$$/fd/9 && /proc/$$/fd/9 -ef build/todo-bootstrap.lock ]]
[[ $(cat build/todo-revision) == "$revision" ]]
# shellcheck source=../rattle/rattle/bootstrap/steps.sh
source bootstrap/steps.sh
export ANTT_CACHE_DIR=$PWD/build/stage1/antt-cache
for dir in build/stage{1..5}; do
    [[ ! -L $dir ]] || { echo "Unexpected symlink: $dir" >&2; exit 1; }
done

# Upstream publishes these only after a successful link. Never trust build/rattle alone.
completed=0
for n in 1 2 3 4 5; do
    bin=build/stage$n/rattle
    if ((n == 1)); then bin=build/stage1/bootstrap; fi
    if [[ -x $bin ]]; then
        require_plain_files "$bin"
        [[ $((completed + 1)) == "$n" ]] || { echo "Non-contiguous stages at $bin" >&2; exit 1; }
        completed=$n
    fi
done
echo "Completed stages through $completed"
if ((completed == 0)); then
    mkdir -p build/stage1
    if [[ ! -x build/cargo/release/antt || ! -d build/stage1/bootstrap.work ]]; then
        echo "Stage 0"
        build_antt
        generate_sources
        bootstrap/mounts/generate.sh
    fi
    echo "Stage 1"
    # stage0.sh reuses completed batches in bootstrap.work. assemble.sh unconditionally
    # appends this line even on restart, so let it write exactly one copy again.
    modules=build/stage1/bootstrap.work/src/Lib.antt
    if [[ -f $modules ]] && grep -qx 'pub mod Compiled' "$modules"; then
        cp -p "$modules" "$modules.backup-$(date +%s)-$$"
        sed -i '/^pub mod Compiled$/d' "$modules"
    fi
    compile_with_antt build/stage1/bootstrap
    completed=1
fi
if ((completed >= 2 && completed < 5)) && [[ ! -s $image ]]; then build_image; fi
for ((n=completed+1; n<=5; ++n)); do
    echo "Stage $n"
    dir=build/stage$n
    if [[ -e $dir ]]; then
        mv -T "$dir" "$dir.interrupted-$(date +%s)-$$"
    fi
    mkdir "$dir"
    prev=build/stage$((n-1))/rattle
    case $n in
        2) prev=build/stage1/bootstrap
           compile_with_prover "$prev" "$dir"
           build_image ;;
        3) optimize "$prev" "$dir" ;;
        4|5) optimize "$prev" "$dir" -O3 --profile compiler/cli/rattle/profile.txt ;;
    esac
    link "$prev" "$dir" rattle --image "$image"
done
diff --recursive --brief build/stage4 build/stage5
if [[ -e build/rattle ]]; then
    require_plain_files build/rattle
    cmp build/rattle build/stage5/rattle
else
    install build/stage5/rattle build/rattle
fi
echo "Stages 4 and 5 are equal. The compiler is build/rattle, and no theorem covers it."
sha256sum build/rattle
