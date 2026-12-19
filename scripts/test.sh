#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
scripts/build.sh
bazel test --test_output=errors :todo_test 2>&1 | tee logs/unit.log
python3 tests/test_cli.py -v 2>&1 | tee logs/cli.log
