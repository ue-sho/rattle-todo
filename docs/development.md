# 開発と再開

## 初回の構築

公式は [3237c1496bb7566637d2bacf51c67d8c984d4e56](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56) に固定する。`rattle-todo` と同じ階層に `rattle` を配置する。別の SHA の既存ツリーは上書きしない。Windows では WSL2 の Ubuntu 内で `scripts/setup-wsl.sh` を実行して必要なパッケージを確認する。

```bash
cd ~/develop/rattle-todo
make setup
export PATH="$HOME/.cargo/bin:$PATH"
make bootstrap
make samples
make model
make build
make test
make verify
make demo
TODO_FILE="$(mktemp -d)/tasks.tsv" make run
```

セットアップは公式 rust-toolchain.toml の nightly-2026-08-15 と musl、Bazel 9.3.1 を確認する。Bazel 未導入時は Bazelisk v1.27.0 をチェックサム検査後に導入する。Bazel の既定ジョブ数は 3。メモリが逼迫する場合は `BAZEL_JOBS=1 make build` を試す。公式の検証器自体も複数スレッドを使う。

時間のかかる初回は `tmux new-session -d -s rattle-bootstrap -c "$PWD" 'make bootstrap'` で端末から切り離せる。Windows 側から `scripts/Keep-RattleAwake.ps1` を実行すると、そのセッションがある間だけ自動スリープを抑止する。再起動や手動スリープは防げない。

## 状態確認

```bash
tmux ls
tail -12 logs/bootstrap.log
tail -3 logs/resources.tsv
grep -E ' Stage [0-5]$|^.* exit=' logs/bootstrap.log
ls -lh ../rattle/rattle/build/{stage1/bootstrap,stage{2..5}/rattle,rattle}
ps -eo comm,etime,time,%cpu,rss --sort=-rss | head
grep oom_kill /proc/vmstat
df -h . /mnt/c
```

`logs/bootstrap.log` と `logs/resources.tsv` は直近の実行へのリンク。日時別に両ストリーム、開始終了時刻、終了コード（.exit）、GNU time（.time）を保存する。終了コードがまだないときは実行中または強制終了の可能性がある。経過時間は隣り合う Stage 開始時刻の差で計算する。TSV は 60 秒ごとの Linux 全体の CPU 使用率、メモリ、Swap、ディスク空き、OOM 回数、Stage 1 の生成モジュール数、各 Stage 直下のファイル数。メモリ使用量は MemTotal − MemAvailable で、プロセス単体の最大 RSS とは異なる。無出力の時間だけで中断しない。

## 中断後

1. tmux とプロセス表を確認し、重複実行しない。公式の `./bootstrap.sh` を直接再実行すると Stage 1〜5 を消す。
2. ソースの SHA、未変更の公式ツリー、`build/todo-revision`、空き容量、OOM 発生を確認する。出所が不明なキャッシュは使わない。別のリビジョンでは別ディレクトリを用意する。
3. 停止が確認できたら `make bootstrap` を同じ場所で実行する。直接 `scripts/resume.sh` を実行しても同じロックと監視を使う。
4. Stage 0 中断時は Cargo のキャッシュを再利用する。Stage 1 は公式の `compile_with_antt` と同じ `bootstrap.work` を使う。完了済みのバッチが残っていれば再評価を省く。Stage 2 以降はリンクの終わった連続するステージを残し、未完了のディレクトリは `.interrupted-日時-PID` に退避する。
5. 最後は Stage 4 と 5 のディレクトリ全体を比較し、`build/rattle` と Stage 5 のバイト一致も確認する。本番の構築中に意図的な強制終了は試していない。

## 反復開発

```bash
bazel run :todo.dev
bazel build :todo
bazel test --nocache_test_results --test_output=all :todo_test
make test
make verify
```

`.dev` は証明義務の調査用。通常ビルドの終了コードと `bazel-bin/todo.verdict` の一致を確認してから実行ファイルを置き換える。`make test` は Rattle の単体試験と Bash の CLI 比較試験を実行する。操作列は固定シード 202612。各ケースのデータは一時領域に隔離し、毎回プロセスを起動し直す。`make demo` も一時ファイルを使う。

## Docker（未実行）

```bash
docker build -t rattle-todo .
docker run --rm -v todo-data:/data rattle-todo add 読書
docker run --rm -v todo-data:/data rattle-todo list
```

Linux x86-64 と AVX2 が必要。コンパイラの構築層を再利用し、最終イメージには実行ファイルだけをコピーする。アプリの検証は WSL2 上で直接行う。
