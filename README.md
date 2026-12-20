# rattle-todo

[Rattle](https://github.com/anthropics/rattle) の契約と AnTT の証明を、永続化する TODO CLI に適用する実験です。Rattle は Rust に似た依存型言語で、関数の契約から中間表現 MIR に対する証明義務を生成します。

**検証中です。** WSL2 で公式コンパイラをソースから構築しています。AnTT の独立モデルは 52 宣言が受理されました。CLI の通常ビルド、実行、メモリ安全性と実装の契約はまだ確認中です。実データでの使用は避けてください。

## 構成

- [src/main.rt](src/main.rt) が引数を解釈し、一覧表示とコマンドの適用を担当します。
- [src/domain.rt](src/domain.rt) が Rattle の契約付きで追加・更新・削除・採番を扱います。
- [src/store.rt](src/store.rt) が UTF-8 TSV の検査、ロック、保存を担当します。
- [model/src/Lib.antt](model/src/Lib.antt) は ID からタスクへの写像を使った独立モデルです。
- Bash は CLI の操作と期待値の比較に使います。アプリの代替起動経路はありません。

## ビルド手順

Windows では [WSL2 の手順](docs/windows-setup.md) に沿って Ubuntu の Linux ファイルシステムに配置します。

AVX2 対応 x86-64 Linux とネットワークが必要です。公式の構築目安は 12 コア・32 GiB で 4〜6 時間です。ディスクは作業領域とキャッシュ込みで 30 GiB 以上を推奨します。Git、GCC、GNU coreutils、Bash 4.4 以上、curl、Make、GNU time、util-linux を用意してください。

```sh
make setup
export PATH="$HOME/.cargo/bin:$PATH"
make bootstrap
make samples
make model
make build
make test
make verify
make demo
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

AnTT の独立モデルで、追加・削除による件数変化、編集時の状態保持、完了・未完了の効果と冪等性、対象外の行の保存、任意の有限操作列を通じた発番上限と削除 ID の非再利用を検査しました。状態変更を無効にした負例では 2 宣言が拒否され、正常版の再検査で 52 宣言が受理されました。

関数契約がこのモデルの定義を参照します。TSV の検査・ベクタの全遷移・I/O を含む実装との対応は未証明です。

[設計](docs/architecture.md) · [証明範囲](docs/formal-verification.md) · [実行記録](docs/run-log.md) · [考察](docs/findings.md)
