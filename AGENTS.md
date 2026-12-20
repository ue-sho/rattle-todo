# 開発上の注意

- 公式を同じ親の rattle に配置し、AGENTS.md、skills/rattle/SKILL.md、skills/antt/SKILL.md、rattle/docs/GUIDE.md を読む。固定 SHA は scripts/common.sh にある。
- 作業再開時はローカルの HANDOFF.md、tmux ls、logs/bootstrap.log と logs/resources.tsv を先に確認する。公式 bootstrap.sh を直接再実行すると Stage 1〜5 が消える。make bootstrap はロックと再開処理を備える。
- 公式の build/、Cargo・Bazel・AnTT のキャッシュを削除しない。異なるリビジョン間で使い回さない。出力が止まっても CPU 時間とモジュール数を確認する。
- make model は独立モデルだけを検査する。実装変更後は make build、make test、make verify、make demo を実行し、各終了コードと logs/ を確認する。検証中にソースを書き換えない。
- 契約や検証範囲を変えたら docs/formal-verification.md を更新する。未証明モード、.dev、--nobuild、古い実行ファイルの存在を成功の根拠にしない。仮定の追加や契約の弱体化で証明を通さない。
- アプリと単体試験は Rattle、CLI の比較試験は Bash で実装する。試験は一時的な TODO_FILE で行う。個人データ、認証情報、生成物、ローカル引き継ぎはコミットしない。
