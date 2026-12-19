#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
test -x "$upstream/rattle/build/rattle" || { echo 'Run make bootstrap first' >&2; exit 1; }
{ time bazel build :todo; } 2>&1 | tee logs/build.log
install -m755 bazel-bin/todo todo
