# rattle-todo

[Rattle](https://github.com/anthropics/rattle) の契約と AnTT の証明を、永続化する TODO CLI に適用する実験です。Rattle は Rust に似た依存型言語で、関数の契約から中間表現 MIR に対する証明義務を生成します。

**開発中です。** 独立した AnTT モデルは検査済みです。公式コンパイラの Stage 2 で実行環境が停止したため、CLI のコンパイル、実行、テスト、メモリ安全性、機能契約はいずれも未確認です。実データでの使用は避けてください。

## 構成

- [src/main.rt](src/main.rt) が引数を解釈し、一覧表示とコマンドの適用を担当します。
- [src/domain.rt](src/domain.rt) が Rattle の契約付きで追加・更新・削除・採番を扱います。
- [src/store.rt](src/store.rt) が UTF-8 TSV の検査、ロック、保存を担当します。
- [model/src/Lib.antt](model/src/Lib.antt) は ID からタスクへの写像を使った独立モデルです。
- Bash は CLI の操作と期待値の比較に使います。アプリの代替起動経路はありません。

## ビルド手順

AVX2 対応 x86-64 Linux とネットワークが必要です。公式の構築目安は 12 コア・32 GiB で 4〜6 時間です。ディスクは作業領域とキャッシュ込みで 30 GiB 以上を推奨します。Git、GCC、GNU coreutils、Bash 4.4 以上、curl、Make、GNU time、util-linux を用意してください。

```sh
make setup
export PATH="$HOME/.cargo/bin:$PATH"
make bootstrap
make samples
make build
make test
make verify
make run
```

隣のディレクトリに公式リポジトリを取得します。公式 SHA、再開方法、Docker の使い方は [開発手順](docs/development.md) を参照してください。先にモデルだけを検査するには setup 後に `make model` を実行します。

## CLI 使用例（未実行）

```sh
export TODO_FILE="$(mktemp -d)/tasks.tsv"
./todo add "英語を勉強する"
./todo add "5km走る"
./todo list
./todo done 1
./todo list --completed
./todo undo 1
./todo edit 1 "英語を30分勉強する"
./todo delete 2
./todo list --pending
```

既定の保存先は `$HOME/.local/share/rattle-todo/tasks.tsv` です。TODO_FILE を設定する場合は親ディレクトリを先に作ります。タイトルは Unicode スカラー値 1〜240 個で、空白のみの文字列と制御文字を拒否する設計です。絞り込み時も末尾の件数は全体を示します。

## 検証状況

AnTT は追加先の空きと初期状態、対象外のキーの保存、完了・未完了の効果と冪等性、削除後の不在、直後の追加で削除 ID を再利用しないことをモデル上で受理しました。故意に状態更新を無効にすると 2 宣言を拒否しました。

このモデルと TSV・ベクタ実装の対応は未証明です。アプリの件数、編集、オーバーフロー、エラー時の保存内容の保証には Rattle の検査と実行試験が残っています。

[設計](docs/architecture.md) · [証明範囲](docs/formal-verification.md) · [実行記録](docs/run-log.md) · [考察](docs/findings.md)
