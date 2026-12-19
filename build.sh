#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
case "${1:-rattle}" in
  rattle)
    cd "${RATTLE_DIR:?Set RATTLE_DIR to the rattle/ folder containing build/rattle}"
    crates=(core os access heap global alloc std)
    bazel build --output_groups=code //library/{core,os,access,heap,global,alloc,std}
    libs=()
    for c in "${crates[@]}"; do libs+=("$c=bazel-bin/library/$c/$c.rti"); done
    build/rattle build --unproved --crate-name todo --output "$root/todo-rattle" \
      --library-crates core,os,access,heap,global,alloc,std "${libs[@]}" \
      "todo=$root/src/main.rt,core,std"
    ;;
  rust)
    sed '1d' "$root/src/main.rt" | rustc --edition=2021 -o "$root/todo-rust" -
    ;;
  *) exit 2 ;;
esac
