#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
check_compiler
exec > >(tee logs/verify.log) 2>&1
scripts/model.sh
scripts/build.sh
# Keep the real sources and proof files unchanged, including during verification.
pkg=$(mktemp -d "$root/negativeXXXXXX")
trap 'rm -rf -- "$pkg"' EXIT
cp -R BUILD.bazel proofs specs src "$pkg/"
target="//${pkg##*/}:todo"
build_copy() {
    bazel build --jobs="$bazel_jobs" --color=no --curses=no "$target"
}
build_copy
negative() {
    local module=$1 fn=$2 clause=$3 replacement=$4 log="$root/logs/rattle-negative-$2.log"
    local source="src/$module.rt"
    sed "$replacement" "$source" >"$pkg/$source"
    if cmp -s "$source" "$pkg/$source"; then
        echo "Mutation did not change $fn" >&2; exit 1
    fi
    local rc=0
    build_copy >"$log" 2>&1 || rc=$?
    # A proof skeleton is printed only for the first open goal. Match the actual
    # diagnostic block, including the function and the named postcondition.
    if [[ $rc != 1 ]] || ! awk -v fn="$module-$fn" -v goal="returns-clause-$clause," '
        /^error:/ {
            errors++
            relevant = ($2 == "`" fn "`" && /has goals that its tactic doesn/)
        }
        relevant && $1 == "goal" && $2 == goal { found=1; print }
        END { exit !(found && errors == 1) }
    ' "$log"; then
        echo "Missing expected postcondition failure for $fn (exit $rc)" >&2
        tail -60 "$log" >&2
        exit 1
    fi
    cp "$source" "$pkg/$source"
    build_copy
}
negative domain set_done status 's/item.done = value;/item.done = !value;/'
negative domain edit identity 's/item.title = title;/item.title = title; item.id = 0;/'
negative domain advance fresh 's/Some(next + 1)/Some(next)/'
negative store decode valid 's/Ok(TodoList { next, items })/Ok(TodoList { next: previous, items })/'
grep -F '    goal returns-clause-inverse,' logs/rattle-negative-decode.log
negative store status flag 's/"1" => Ok(true)/"1" => Ok(false)/'
negative store round_trip restored 's/decode(&encode(list))/decode("1\\n")/'
diff -qr src "$pkg/src"
bazel build --jobs="$bazel_jobs" :todo
cmp bazel-bin/todo.verdict todo
echo "Restored Rattle build passed."
