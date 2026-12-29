#!/usr/bin/env bash
# Every CLI call is a separate execution of the Rattle verdict.
set -euo pipefail
cd "$(dirname "$0")/.."
bin=$PWD/todo
cmp "$bin" bazel-bin/todo.verdict
file "$bin" | grep -E 'ELF 64-bit .*x86-64'
sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' EXIT
export LC_ALL=C.UTF-8
max=18446744073709551615

fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

call() {
    local rc=0
    timeout 15 "$bin" "$@" >out 2>err || rc=$?
    if [[ $rc != 0 || -s err ]]; then
        cat err >&2
        fail "status=$rc, args=$*"
    fi
}

expect() {
    local text=$1
    shift
    call "$@"
    printf '%s\n' "$text" | diff -u - out
}

reject() {
    local exists=no rc=0
    if [[ -f $TODO_FILE ]]; then cp "$TODO_FILE" before; exists=yes; fi
    timeout 15 "$bin" "$@" >out 2>err || rc=$?
    [[ $rc == 1 && -s err && ! -s out ]] || fail "expected status 1 and stderr, got $rc: $*"
    if [[ $exists == yes ]]; then
        cmp before "$TODO_FILE"
    else
        [[ ! -e $TODO_FILE ]] || fail 'failed command created a database'
    fi
}

sequence() {
    call add "英語を勉強する"
    call add "5km走る"
    expect $'[ ] #1 英語を勉強する\n[ ] #2 5km走る\n残り 2 / 2 件' list
    call "done" 1
    expect $'[x] #1 英語を勉強する\n残り 1 / 2 件' list --completed
    call undo 1
    call edit 1 "英語を30分勉強する"
    call delete 2
    expect $'[ ] #1 英語を30分勉強する\n残り 1 / 1 件' list --pending
    printf '3\n1\t0\t英語を30分勉強する\n' | cmp - "$TODO_FILE"
}

restart() {
    expect '残り 0 / 0 件' list
    call add '　日本語 🏃'
    call add '5km'
    call "done" 1
    call edit 1 $'🏃 e\u0301'
    expect $'[x] #1 🏃 e\u0301\n残り 1 / 2 件' list --completed
    call delete 2
    call add '  空白  '
    expect $'[x] #1 🏃 e\u0301\n[ ] #3   空白  \n残り 1 / 2 件' list
}

snapshot_round_trip() {
    # An idempotent update forces a complete decode, encode and atomic replacement.
    local high=18446744073709551614
    local title=$'  猫 🐈 e\u0301  '
    printf '%s\n7\t1\t%s\n%s\t0\t最後\n' "$max" "$title" "$high" >expected.tsv
    cp expected.tsv "$TODO_FILE"
    call "done" 7
    cmp expected.tsv "$TODO_FILE"
    call undo "$high"
    cmp expected.tsv "$TODO_FILE"
    expect "[x] #7 $title"$'\n'"[ ] #$high 最後"$'\n残り 1 / 2 件' list
    reject add exhausted
}

idempotence() {
    local cmd
    for title in A B C; do call add "$title"; done
    call delete 2
    for cmd in "done" undo; do
        call "$cmd" 3
        cp "$TODO_FILE" once
        call "$cmd" 3
        cmp once "$TODO_FILE"
        reject "$cmd" 2
    done
    call delete 3
    call delete 1
    call add D
    printf '5\n4\t0\tD\n' | cmp - "$TODO_FILE"
}

default_path() {
    unset TODO_FILE
    export HOME=$PWD
    call add '朝 🏃'
    local saved=$HOME/.local/share/rattle-todo/tasks.tsv
    printf '2\n1\t0\t朝 🏃\n' | cmp - "$saved"
    [[ $(stat -c %a "$saved") == 600 && $(stat -c %a "$saved.lock") == 600 ]]
}

bad_arguments() {
    call add 元
    reject
    reject show
    reject add
    reject edit 1
    reject delete 2
    reject list --all
    reject list --completed extra
    reject undo 0
    reject "done" +1
    reject "done" 01
    reject edit 0 x
    reject delete -1
    reject "done" 18446744073709551616
    reject edit 1 ''
    reject add '　'
    reject add $'a\nb'
    reject add $'a\tb'
    reject add $'\x7f'
    reject add $'\u0085'
    reject add $'\xff'
    grep -q UTF-8 err
}

title_length() {
    local name
    printf -v name '語%.0s' {1..240}
    call add "$name"
    expect "[ ] #1 $name"$'\n残り 1 / 1 件' list
    reject add "${name}語"
    printf -v name '　%.0s' {1..239}
    reject add "${name}　"
    call edit 1 "${name}🏃"
    call "done" 1
    printf '2\n1\t1\t%s🏃\n' "$name" | cmp - "$TODO_FILE"
}

corruption() {
    local data
    for data in '' '1' '0\n' '01\n' '1\r\n' '1\n\n' '18446744073709551616\n' \
        '2\n1\t0\t\n' '2\n1\t0\t \n' '2\n1\t0\t\xff\n' '2\n1\t1\ta' \
        '2\n1\t0\ta\n1\t0\tb\n' '1\n1\t0\ta\n' '2\n1\t2\ta\n' \
        '2\n1\t0\ta\r\n' '2\n1\t0\ta\rb\n' '2\n1\t0\ta\n\n' \
        '2\n1\n' '2\n1\t1\n' '3\n1\t1\n2\t0\tb\n' '2\n1\t\tb\n' \
        '3\n2\t0\ta\n1\t0\tb\n' '2\n1\t1\ta\tb\n' '3\n0\t1\ta\n'; do
        printf '%b' "$data" >"$TODO_FILE"
        reject list
        reject add new
    done
}

exhaustion() {
    printf '18446744073709551614\n' >"$TODO_FILE"
    call add last
    reject add overflow
    call "done" 18446744073709551614
    call delete 18446744073709551614
    reject add overflow
    printf '%s\n' "$max" | cmp - "$TODO_FILE"
}

storage_error() {
    TODO_FILE=$PWD/missing/tasks.tsv reject add new
    mkdir "$TODO_FILE.lock"
    reject add new
}

stale_temp() {
    call add original
    # exec keeps the PID used to pre-create the colliding names.
    timeout 15 bash -c '
        set -eu
        printf "%s\n" "$BASHPID" >pid
        printf "interrupted\n" >"$TODO_FILE.$BASHPID.tmp"
        printf "interrupted\n" >"$TODO_FILE.$BASHPID.0.tmp"
        ln -s "$TODO_FILE.$BASHPID.tmp" "$TODO_FILE.$BASHPID.1.tmp"
        exec "$1" add recovered
    ' _ "$bin"
    local id
    read -r id <pid
    [[ $id =~ ^[0-9]+$ ]]
    printf 'interrupted\n' | cmp - "$TODO_FILE.$id.tmp"
    printf 'interrupted\n' | cmp - "$TODO_FILE.$id.0.tmp"
    [[ -L $TODO_FILE.$id.1.tmp ]]
    printf '3\n1\t0\toriginal\n2\t0\trecovered\n' | cmp - "$TODO_FILE"
}

links() {
    printf '1\n' >other
    ln -s other "$TODO_FILE"
    reject add new
    [[ -L $TODO_FILE ]]
    printf '1\n' | cmp - other
}

concurrent() {
    local i pid
    local -a pids=()
    for i in {1..20}; do
        timeout 20 "$bin" add "t$i" >"out$i" 2>"err$i" &
        pids+=("$!")
    done
    for pid in "${pids[@]}"; do wait "$pid"; done
    [[ $(head -1 "$TODO_FILE") == 21 ]]
    seq 20 | diff -u - <(tail -n +2 "$TODO_FILE" | cut -f1)
    printf '0\tt%d\n' {1..20} | sort | diff -u - <(tail -n +2 "$TODO_FILE" | cut -f2- | sort)
}

lock_wait() {
    # The child must not inherit our open file description.
    exec 8>"$TODO_FILE.lock"
    flock -x 8
    timeout 15 "$bin" add waiting 8>&- >out 2>err &
    local pid=$!
    sleep 0.3
    kill -0 "$pid"
    [[ ! -e $TODO_FILE ]] || fail 'write while another process holds the lock'
    flock -u 8
    wait "$pid"
    printf '2\n1\t0\twaiting\n' | cmp - "$TODO_FILE"
}

# A small independent oracle. Keys are never shifted after deletion.
differential() {
    local seed=202612 counter=1 count=0 step op name id index flag i left mark
    local -a state=() title=() ids=()
    for ((step=0; step<200; step++)); do
        seed=$(((1103515245 * seed + 12345) % 2147483648))
        op=$((seed % 5))
        name="仕事 🐈 $step"
        if ((count == 0 || op == 0)); then
            call add "$name"
            id=$counter
            state[id]=0 title[id]=$name
            counter=$((counter + 1))
            count=$((count + 1))
        else
            ids=("${!state[@]}")
            index=$(((seed / 5) % count))
            id=${ids[index]}
            case $op in
                1) call "done" "$id"; state[id]=1 ;;
                2) call undo "$id"; state[id]=0 ;;
                3) call edit "$id" "$name"; title[id]=$name ;;
                4) call delete "$id"; unset 'state[id]' 'title[id]'; count=$((count - 1)) ;;
            esac
        fi
        printf '%d\n' "$counter" >expected.tsv
        : >expected.txt
        left=0
        flag=$(((seed / 65536) % 3))
        for i in "${!state[@]}"; do
            printf '%d\t%d\t%s\n' "$i" "${state[i]}" "${title[i]}" >>expected.tsv
            if ((state[i])); then mark=x; else mark=' '; left=$((left + 1)); fi
            if ((flag == 0 || (flag == 1 && state[i]) || (flag == 2 && !state[i]))); then
                printf '[%s] #%d %s\n' "$mark" "$i" "${title[i]}" >>expected.txt
            fi
        done
        printf '残り %d / %d 件\n' "$left" "$count" >>expected.txt
        diff -u expected.tsv "$TODO_FILE" || fail "snapshot at step $step"
        case $flag in
            0) call list ;;
            1) call list --completed ;;
            2) call list --pending ;;
        esac
        diff -u expected.txt out || fail "list at step $step"
    done
}

passed=0 failed=0
for case_name in sequence restart snapshot_round_trip idempotence default_path bad_arguments title_length \
                 corruption exhaustion storage_error stale_temp links concurrent lock_wait differential; do
    mkdir "$sandbox/$case_name"
    set +e
    (
        set -e
        cd "$sandbox/$case_name"
        export TODO_FILE=$PWD/tasks.tsv
        "$case_name"
    )
    rc=$?
    set -e
    if ((rc == 0)); then
        echo "ok      $case_name"
        passed=$((passed + 1))
    else
        echo "FAILED  $case_name ($rc)"
        failed=$((failed + 1))
    fi
done
printf '%d passed, %d failed\n' "$passed" "$failed"
((failed == 0))
