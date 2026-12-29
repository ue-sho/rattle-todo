# rattle-todo

[Rattle](https://github.com/anthropics/rattle) の契約と AnTT の証明を、永続化する TODO CLI に適用する実験です。Rattle は Rust に似た依存型言語で、関数の契約から中間表現 MIR に対する証明義務を生成します。

WSL2 上で公式コンパイラの Stage 0〜5 を構築し、通常の検証付きビルドで生成した x86-64 Linux 用 CLI を実行しました。Rattle 単体 8 件、CLI 統合 15 件が合格しました。追加・状態変更・編集・削除には、実際のベクタと独立モデルの全 ID が更新後も一致することを示す契約があります。

## 構成

- [src/main.rt](src/main.rt) が引数を解釈し、一覧表示とコマンドの適用を担当します。
- [src/domain.rt](src/domain.rt) が Rattle の契約付きで追加・更新・削除・採番を扱います。
- [src/store.rt](src/store.rt) が UTF-8 TSV の検査、ロック、保存を担当します。
- [model/src/Lib.antt](model/src/Lib.antt) は ID からタスクへの写像を使った独立モデルです。
- Bash は CLI の操作と期待値の比較に使います。アプリの代替起動経路はありません。

## ビルド手順

Windows では WSL2 の Ubuntu 内に配置します。`/mnt/c` は避け、`~/develop/rattle-todo` で次のコマンドを実行します。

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

## CLI 使用例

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

既定の保存先は `$HOME/.local/share/rattle-todo/tasks.tsv` です。TODO_FILE を設定する場合は親ディレクトリを先に作ります。タイトルは Unicode スカラー値 1〜240 個で、空白のみの文字列と制御文字を拒否します。絞り込み時も末尾の件数は全体を示します。

最後の `list --pending` の出力です。

```text
[ ] #1 英語を30分勉強する
残り 1 / 1 件
```

## 検証状況

AnTT の独立モデルで、追加・削除による件数変化、編集時の状態保持、完了・未完了の効果と冪等性、対象外の行の保存、任意の有限操作列を通じた発番上限と削除 ID の非再利用を検査しました。状態変更を無効にした負例では 2 宣言が拒否され、正常版の再検査で 52 宣言が受理されました。

通常ビルドはメモリ安全性と関数契約を検査します。生成した検証結果と実行バイナリをバイト比較してからテストします。`make verify` は、完了状態の反転、編集時の ID 破壊、カウンターの更新漏れ、読み込み時の発番値の取り違え、完了フラグの誤読、保存結果の無視について、想定した契約違反と復元後のビルド成功を確認します。

TSV の解析に成功した一覧について、ID の一意性と順序、次の発番値との大小関係、タイトルが空でないことを証明しました。[保存可能な一覧](specs/Codec.antt)については、`decode(encode(list))` が戻るときに `Ok list` と一致することも証明しました。欠番や行の順序、完了状態、タイトルの UTF-8 バイト列、次の発番値をすべて保ちます。ファイル入出力、排他制御、電源断時の耐久性は機能証明の範囲外です。信頼できるローカルディレクトリを使ってください。

[設計](docs/architecture.md) · [証明範囲](docs/formal-verification.md) · [考察](docs/findings.md)
