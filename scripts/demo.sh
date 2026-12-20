#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
scripts/build.sh
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT
export TODO_FILE=$sandbox/tasks.tsv
run() {
    printf '$ ./todo %s\n' "$*"
    ./todo "$@"
}
{
    run add "英語を勉強する"
    run add "5km走る"
    run list
    run "done" 1
    run list --completed
    run undo 1
    run edit 1 "英語を30分勉強する"
    run delete 2
    run list --pending
    printf '3\n1\t0\t英語を30分勉強する\n' | cmp - "$TODO_FILE"
} 2>&1 | tee logs/demo.log
