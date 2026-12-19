# 初回実行記録

クラウド環境停止前に取得したログの抜粋です。元の /workspace/bootstrap.log、/workspace/monitor.log、/workspace/rattle-todo/logs/ の全体は停止後に取得できませんでした。GitHub の変更は作業記録から復元したため、停止前のローカルコミットとのバイト単位の一致は未確認です。

- Linux x86_64、AVX2、nproc 5、cpu.max は 400000 100000、memory.max は 17179869184、swap なし。開始時の空き約 30 GiB、Stage 2 開始時約 22 GiB。
- ulimit -t は unlimited。クラウド環境の寿命、停止後のキャッシュ維持は未確認。
- GitHub、Rust、Cargo、Bazel への通信成功。Bazel の --nobuild で :todo と :todo_test を解析。アクション実行数は 0。
- 16:27 UTC 頃に公式 ./bootstrap.sh を開始。23:27 UTC 頃に Stage 2 の core 処理を確認。最後の監視で oom_kill は 0。停止の原因をメモリ不足と断定できない。

```text
Stage 0
    Finished `release` profile [optimized] target(s) in 28m 40s
Stage 1
syntax: 509 batches
MIR: 2679 batches
11 functions aren't compiled, and overflow if they are called; /workspace/rattle/rattle/build/stage1/bootstrap.work/stubs lists them
code: 418 pieces
Stage 2
  core
```

初期コンパイラ build/stage1/bootstrap は 106 MiB。build/rattle は未確認。Stage 4 と 5 の比較にも到達していません。

```text
src/Lib.antt: 18 declaration(s) admitted, 0 rejected, 0 with holes
antt-project.json: 1 library checked together: 1 module(s), 18 declaration(s) admitted, 0 not, in 2.74 s
```

状態を変更しない負例は終了コード 1 でした。

```text
src/Lib.antt:38:70: TypeMismatch: in `completed`: expected type `status true (task t old) ≡ task t true`, but this has type `status true (task t old) ≡ status true (task t old)`
src/Lib.antt:42:70: TypeMismatch: in `reopened`: expected type `status false (task t old) ≡ task t false`, but this has type `status false (task t old) ≡ status false (task t old)`
src/Lib.antt: 16 declaration(s) admitted, 2 rejected, 0 with holes
```

停止後の再接続結果です。

```text
exec-server transport disconnected; failed to resume exec-server session: recovery timed out after 45s
409 Conflict, environment_offline
connectivity: offline
observed_phase: stopped
```
