#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
scripts/model.sh
scripts/build.sh
# A fresh package shares the same dependencies but never edits live sources.
pkg=$(mktemp -d "$root/negativeXXXXXX")
trap 'rm -rf "$pkg"' EXIT
cp -R BUILD.bazel proofs src "$pkg/"
target="//${pkg##*/}:todo"
bazel build "$target"
sed -i 's/item.done = value;/item.done = !value;/' "$pkg/src/domain.rt"
if bazel build "$target" >logs/rattle-negative.log 2>&1; then
    echo 'Invalid Rattle transition accepted' >&2
    exit 1
fi
grep -i 'set_done' logs/rattle-negative.log
grep -Ei 'goal|ensures|unproved' logs/rattle-negative.log
bazel build :todo
