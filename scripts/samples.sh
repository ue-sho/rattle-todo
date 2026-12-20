#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
check_compiler
cd "$upstream/rattle"
{
    date -Is
    bazel build --jobs="$bazel_jobs" //library/std
    printf 'hello\n' | bazel run --jobs="$bazel_jobs" //tests/programs/cat >"$root/logs/cat.stdout"
    printf 'hello\n' | cmp - "$root/logs/cat.stdout"
    cat "$root/logs/cat.stdout"
    bazel test --jobs="$bazel_jobs" --nocache_test_results --test_output=all //tests/runner/stack:stack_test
    date -Is
} 2>&1 | tee "$root/logs/samples.log"
