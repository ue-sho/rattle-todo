#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
scripts/build.sh
{
    date -Is
    bazel test --jobs="$bazel_jobs" --nocache_test_results --test_output=all :todo_test 2>&1 | tee logs/unit.log
    cmp bazel-bin/todo.verdict todo
    python3 tests/test_cli.py -v 2>&1 | tee logs/cli.log
    date -Is
} 2>&1 | tee logs/test.log
