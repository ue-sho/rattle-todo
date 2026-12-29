#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
check_compiler
stamp=$(date +%Y%m%d-%H%M%S)-$$
log=logs/build-$stamp
ln -sfn "${log##*/}.log" logs/build.log
{
    date -Is
    /usr/bin/time -v -o "$log.time" bazel build --jobs="$bazel_jobs" :todo
    # RattlePublish copies this exact verified executable. --unproved has no verdict.
    cmp bazel-bin/todo.verdict bazel-bin/todo
    file bazel-bin/todo | grep -E 'ELF 64-bit .*x86-64'
    install -m 755 bazel-bin/todo "logs/todo-$stamp"
    mv -T "logs/todo-$stamp" todo
    sha256sum todo
    date -Is
} 2>&1 | tee "$log.log"
