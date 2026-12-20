#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
cd "$upstream/rattle"
check_sources
mkdir -p build
exec 9>build/todo-bootstrap.lock
flock -n 9 || { echo 'Bootstrap already running' >&2; exit 1; }
export JOBS=${JOBS:-2} CARGO_BUILD_JOBS=${CARGO_BUILD_JOBS:-4}
stamp=$(date +%Y%m%d-%H%M%S)-$$
base="$root/logs/bootstrap-$stamp"
ln -sfn "${base##*/}.log" "$root/logs/bootstrap.log"
ln -sfn "${base##*/}.tsv" "$root/logs/resources.tsv"
"$root/scripts/monitor.sh" >"$base.tsv" 9>&- &
monitor=$!
start=$(date +%s)
finish() {
    rc=$?
    trap - EXIT
    kill "$monitor" 2>/dev/null || :
    wait "$monitor" 2>/dev/null || :
    INTERVAL=0 "$root/scripts/monitor.sh" | tail -1 >>"$base.tsv" || :
    printf '%s exit=%d elapsed=%ds\n' "$(date -Is)" "$rc" "$(($(date +%s)-start))" | tee -a "$base.log"
    printf '%s\n' "$rc" >"$base.exit"
    exit "$rc"
}
trap finish EXIT
printf '%s revision=%s JOBS=%s CPUs=%s\n' "$(date -Is)" "$revision" "$JOBS" "$(nproc)" | tee "$base.log"
# Only an empty build tree may be handed to the destructive upstream entry point.
if [[ -e build/rattle || -e build/stage1 || -e build/stage2 || -e build/stage3 || -e build/stage4 || -e build/stage5 ]]; then
    command=("$root/scripts/resume.sh" --locked)
else
    printf "%s\n" "$revision" >build/todo-revision
    command=(./bootstrap.sh)
fi
/usr/bin/time -v -o "$base.time" "${command[@]}" 2>&1 |
    while IFS= read -r line || [[ -n $line ]]; do
        printf '%s %s\n' "$(date -Is)" "$line"
    done | tee -a "$base.log"
test -x build/rattle
diff --recursive --brief build/stage4 build/stage5
cmp build/stage5/rattle build/rattle
sha256sum build/{stage4/rattle,stage5/rattle,rattle} | tee -a "$base.log"
