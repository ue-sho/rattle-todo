# 開発上の注意

- 公式の ../rattle/AGENTS.md、skills/rattle/SKILL.md、skills/antt/SKILL.md、rattle/docs/GUIDE.md を参照する。
- 先に ../rattle/rattle/build/rattle と build/stage1/bootstrap の有無を調べる。公式 bootstrap.sh を直接再実行すると中間成果物が消える。
- make model は独立モデルだけを検査する。実装変更後は make build、make test、make verify を実行し、logs/ の結果を確認する。
- 契約や検証範囲を変えたら docs/formal-verification.md を更新する。未証明モードや .dev の結果を証明成功と記載しない。
- Python はテストのみに使用する。生成物と個人の TSV をコミットしない。
