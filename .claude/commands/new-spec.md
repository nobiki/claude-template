---
description: 新しい機能の Spec を作り始める（requirements.md だけ）
argument-hint: <名前> <機能の説明>
---
引数: $ARGUMENTS

引数の最初の語を名前、残りを機能の説明として、次の手順で進めてください。

1. `date +%Y%m%d` で今日の日付を取得し、ディレクトリ名を `<日付>-<名前>` とする
   docs/specs/_template-feature/ を docs/specs/<ディレクトリ名>/ にコピーする
   同名のディレクトリが既にある場合は、上書きせず止まって報告する
2. 機能の説明と docs/steering/ をもとに requirements.md だけを埋める
3. 受け入れ条件は「WHEN 〜 THEN 〜」形式で、テストに落とせる粒度にする
4. 不明点は推測で埋めず、質問として末尾に列挙する
5. design.md と tasks.md にはまだ手を付けず、ここで止まる
