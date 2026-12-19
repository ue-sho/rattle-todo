#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
antt=$upstream/rattle/build/cargo/release/antt
if [[ ! -x $antt ]]; then
    (cd "$upstream/antt" && cargo build --release -p antt)
    antt=$upstream/antt/target/release/antt
fi
cd model
"$antt" check --no-cache src 2>&1 | tee "$root/logs/model.log"
mutant=$(mktemp -d "$root/logs/model-XXXXXX")
trap 'rm -rf "$mutant"' EXIT
mkdir "$mutant/src"
sed 's@../../rattle/@../../../rattle/@g' antt-project.json >"$mutant/antt-project.json"
sed 's/status b (task t old) = task t b/status b (task t old) = task t old/' \
    src/Lib.antt >"$mutant/src/Lib.antt"
cd "$mutant"
if "$antt" check --no-cache src >"$root/logs/model-negative.log" 2>&1; then
    echo 'Invalid status transition accepted' >&2
    exit 1
fi
grep 'TypeMismatch: in `completed`' "$root/logs/model-negative.log"
grep 'TypeMismatch: in `reopened`' "$root/logs/model-negative.log"
