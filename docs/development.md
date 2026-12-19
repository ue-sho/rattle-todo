# 開発と再開

公式の固定リビジョンは [3237c1496bb7566637d2bacf51c67d8c984d4e56](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56) です。rattle-todo と同じ階層に rattle/ を置きます。公式の rust-toolchain.toml が nightly-2026-08-15 を選びます。Bazelisk は v1.27.0、Bazel は 9.3.1 です。

## 停止した環境からの再開

元環境では /workspace/rattle-todo にローカルコミットがあります。停止後に GitHub API 経由で作業を復元したため、ブランチ履歴は異なります。既存の作業ツリーを残し、別のディレクトリで最新の PR を取得してください。

```sh
cd /workspace
git clone -b feature/verified-rattle-todo https://github.com/ue-sho/rattle-todo.git todo-resume
cd todo-resume
export PATH="$HOME/.cargo/bin:$PATH"
make setup
ls -lh ../rattle/rattle/build/stage1/bootstrap
make model
make bootstrap
make samples
make build
make test
make verify
```

再開前に別の bootstrap が実行中でないこと、公式ソースと生成物の由来が同じであることを確認します。公式の ./bootstrap.sh は起動時に stage1〜5 を削除します。make bootstrap は実行可能な build/rattle があれば再利用し、stage1/bootstrap.work と AnTT が残っている場合は公式 steps.sh と bootstrap.sh 後半を利用します。中断された stage2〜5 は退避し、Stage 2 から再計算します。再開処理自体は未試験です。作業領域が失われていれば最初から実行します。新規環境では上記 ls は省略できます。

JOBS の既定値は 2 です。初回実測は公式の自動設定です。ログは logs/ に出力します。処理が静かでも CPU 時間、memory.events と build/stage1/bootstrap.work/src のファイル数を確認してください。Cargo、Bazel と公式 build/ を保持し、リビジョン間で成果物を混用しないでください。

## 反復開発

```sh
bazel run :todo.dev
bazel build :todo
bazel test --test_output=errors :todo_test
make test
make verify
```

.dev は証明義務の確認に使います。通常ビルドが終了コード 0 で完了してから実行テストに進みます。make test は ./todo を再生成し、Rattle のユニットテストと Python の CLI テストを起動します。ランダムテストのシードは 202612 です。

## Docker（未試験）

```sh
docker build -t rattle-todo .
docker run --rm -v todo-data:/data -e TODO_FILE=/data/tasks.tsv rattle-todo add 読書
docker run --rm -v todo-data:/data -e TODO_FILE=/data/tasks.tsv rattle-todo list
```

アプリソースより先にコンパイラを構築して Docker のレイヤーを再利用する構成です。イメージにビルドツールも含む開発用です。
