#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
scripts/build.sh
{
    date -Is
    bazel test --jobs="$bazel_jobs" --nocache_test_results --test_output=all :todo_test 2>&1 | tee logs/unit.log
    cmp bazel-bin/todo.verdict todo
    bash tests/test_cli.sh 2>&1 | tee logs/cli.log
    date -Is
} 2>&1 | tee logs/test.log
