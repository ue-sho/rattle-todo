# 実行記録

## 2026-12-20 Windows + WSL2（日本時間）

[PC と Ubuntu の構成](windows-setup.md)。前回のクラウドの成果物は使わず、公式の指定 SHA を新規取得した。

| 時刻 | 観測結果 |
| --- | --- |
| 09:14:32 | make setup 開始。nightly-2026-08-15、musl 標準ライブラリ、Bazelisk v1.27.0、Bazel 9.3.1。終了コード 0 |
| 09:15:34 | tmux で公式の Stage 0 を開始。JOBS=3、CARGO_BUILD_JOBS=5、taskset 0-7 |
| 09:25 | Bazel が :todo と :todo_test を解析。89.479 秒、アクション 0 |
| 09:28:22 | Cargo が AnTT の release ビルドを完了。12分47秒 |
| 09:28:39 | Stage 1 に移行。Stage 0 の経過時間は 13分05秒 |
| 09:29:22 | Stage 1 の構文処理 509 バッチ開始 |
| 09:30:55 | TodoModel を組み込んだ後の Bazel 解析に成功。2.102 秒、アクション 0 |

### AnTT の検査

`make model` は正常版の検査、一時コピーで状態の変更を無効にした検査、正常版の再検査を行う。すべて `check --no-cache`。比較試験は Bash に統一した。

| 対象 | 受理 | 拒否 | 穴 | 正常版の時間 |
| --- | ---: | ---: | ---: | ---: |
| 復元直後のモデル | 18 | 0 | 0 | 0.86 秒 |
| 元モデルの負例 | 16 | 2 | 0 | — |
| 元モデルの再検査 | 18 | 0 | 0 | 0.93 秒 |
| 拡張モデル | 52 | 0 | 0 | 0.95 秒 |
| 拡張モデルの負例 | 50 | 2 | 0 | — |
| 拡張モデルの再検査 | 52 | 0 | 0 | 0.94 秒 |

どちらの負例も `completed` と `reopened` が `TypeMismatch` で拒否された。実装の検査は別に判定する。

## 前回のクラウド記録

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
