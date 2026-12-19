# 形式検証の範囲

## AnTT 単体で検査した性質

`make model` は `antt check --no-cache src` を model/ から実行します。検査したモデルには追加公理や穴はありません。公式の native 拡張 nat を有効にしています。

| 宣言 | 主張 |
| --- | --- |
| hit, frame | put は指定キーに指定値を置き、異なる全キーの値を保存する |
| completed, reopened | 既存タスクのタイトルを保って状態を true または false にする |
| idempotent | 同じ状態を二度指定した結果は全キーで一度の結果と等しい |
| State.unused, add, delete | カウンター以上がすべて空という条件を追加と削除で保存する |
| fresh | 追加前の発番先は空で、追加後は指定タイトルの未完了タスクになる |
| removed, no-reuse | 削除先は空になり、カウンター未満なら直後の追加後も空である |

Rows は自然数から Slot への関数で、同一キーに複数の値を持てません。Title は先頭要素と残りのリストを持ちます。これらはモデルの表現上の制約です。Unicode や有限幅整数の妥当性をここでは扱いません。no-reuse は任意長の履歴に対する帰納証明ではありません。

## 負例

一時コピーで status の返却値を task t b から task t old に変更しました。completed と reopened が TypeMismatch で拒否されました。何もしない操作も冪等なので、冪等性だけでは誤りを検出できません。元ファイルで再度 18 宣言が受理されました。

## 実装の検査（未実行）

src/domain.rt の pending、set_done、edit、append、delete_at、advance に ensures を置きました。delete_at は requires により位置の範囲を要求します。件数と前後の列、変更しないフィールド、上限時の None が主な検査対象です。make verify では通常ビルドの後、別パッケージで set_done を反転して拒否を検査します。拒否ログが対象の証明義務を示すか目視でも確認してください。

CLI と独立モデルを結ぶ証明はありません。検索が返す位置と指定 ID の対応、入出力の正しさ、クラッシュ時の保存、任意の操作列の不変条件は未証明です。Rattle のメモリ安全性についても判定を取得していません。

[公式の脅威モデル](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/THREAT_MODEL.md) に従い、検証時もフロントエンド、AnTT、実行環境等を信頼します。資源枯渇や特殊ファイルへのアクセスには別途注意が必要です。
