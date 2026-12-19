# rattle-todo

[Rattle](https://github.com/anthropics/rattle) の Rust 方言でタスクの状態を更新する CLI。日本語に対応し、削除した ID は再利用しません。

## すぐに試す

Linux / WSL2 と Python 3.9 以上を使います。追加パッケージは不要です。
ビルド前は Python の参照実装で動きます。

```sh
python3 todo.py add "牛乳を買う"
python3 todo.py add "本を返す"
python3 todo.py done 1
python3 todo.py list
```

初回の表示例

```text
[x] #1 牛乳を買う
[ ] #2 本を返す
残り 1 / 2 件
```

`python3 todo.py undo 1` で未完了に戻し、`python3 todo.py delete 2` で削除します。
削除は取り消せません。タイトルは1〜240文字で、タブと改行は使えません。

## Rattle で動かす

1. このリポジトリの隣に [anthropics/rattle](https://github.com/anthropics/rattle/tree/main/rattle#building-from-source) を clone し、リンク先の手順でコンパイラを構築します。公式の目安は AVX2 対応 x86-64 Linux、メモリ32 GiB、12コアで4〜6時間です。
2. このリポジトリのルートで次を実行します。

```sh
RATTLE_DIR=../rattle/rattle bash build.sh rattle
TODO_ENGINE=rattle python3 -m unittest -v
TODO_ENGINE=rattle python3 todo.py list
```

`todo-rattle` が存在すると通常の実行でも自動的に選択します。明示的に指定したエンジンが起動できない場合はエラーで停止します。

### 検証範囲

- [src/main.rt](src/main.rt) が一覧の整形と状態更新を行います。[todo.py](todo.py) が引数とデータの検査、排他ロック、ファイルの置き換えを担当します。
- 上記のビルドは開発用の `--unproved` を使います。形式検証は未実施です。検証を試す場合は [公式の外部モジュール例](https://github.com/anthropics/rattle/tree/main/rattle/tests/outside) に沿った設定で `bazel build //:todo` を実行してください。成功しても業務仕様の正しさまでは保証しません。研究用のため信頼できるローカルデータのみで試してください。
- Rattle のコンパイルと Bazel の検証は未確認です。Rust 互換性の確認には `bash build.sh rust` と `TODO_ENGINE=rust python3 -m unittest -v` を使えます。先頭の方言指定だけを省いて rustc に渡します。
- `TODO_ENGINE=python python3 -m unittest -v` で参照実装をテストできます。テストは一時ファイル上で行います。

## 保存先

既定は `~/.local/share/rattle-todo/tasks.tsv` です。先頭行は次の ID、以降は ID、完了フラグ、タイトルのタブ区切りです。別のリストを使うには `export TODO_FILE="$HOME/work.tsv"` を指定します。データの同期や暗号化は行いません。
