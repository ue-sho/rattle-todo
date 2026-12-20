#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
check_sources
antt=$upstream/rattle/build/cargo/release/antt
if [[ ! -x $antt ]]; then
    if [[ -e $upstream/rattle/build/todo-bootstrap.lock ]] &&
       ! flock -n "$upstream/rattle/build/todo-bootstrap.lock" true; then
        echo "Stage 0 is still building AnTT. Retry after Stage 1 starts." >&2
        exit 1
    fi
    (cd "$upstream/antt" && cargo build --locked --release -p antt)
    antt=$upstream/antt/target/release/antt
fi
cd model
check_model() {
    "$antt" check --no-cache src 2>&1 | tee "$1"
    grep -Eq 'src/Lib.antt: [1-9][0-9]* declaration\(s\) admitted, 0 rejected, 0 with holes' "$1"
}
check_model "$root/logs/model.log"
mutant=$(mktemp -d "$root/logs/model-XXXXXX")
trap 'rm -rf -- "$mutant"' EXIT
mkdir "$mutant/src"
sed 's@../../rattle/@../../../rattle/@g' antt-project.json >"$mutant/antt-project.json"
sed 's/status b (task t old) = task t b/status b (task t old) = task t old/' \
    src/Lib.antt >"$mutant/src/Lib.antt"
! cmp -s src/Lib.antt "$mutant/src/Lib.antt" || exit 1
log=$root/logs/model-negative.log
rc=0
(cd "$mutant" && "$antt" check --no-cache src) >"$log" 2>&1 || rc=$?
[[ $rc == 1 ]] || { cat "$log" >&2; echo "Unexpected AnTT status $rc" >&2; exit 1; }
for lemma in completed reopened; do
    grep -F "TypeMismatch: in \`$lemma\`" "$log"
done
grep -E '2 rejected, 0 with holes' "$log"
check_model "$root/logs/model-restored.log"
