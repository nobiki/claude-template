# requirements.md — 何を作るか

## 背景
README は、Boundary を「コードやツールで強制する制限」と定義している。
現在の Boundary は、`.claude/settings.json`（allow / ask / deny、sandbox）、`.claude/hooks/guard.sh`（正規表現）、`Makefile` の `security`、GitHub の保護に、分散している。
README の「Boundary」節に概要はあるが、「何を、なぜ、どの仕組みで制限しているか」を、一か所で、自然言語で読める場所がない。

そこで、Boundary を自然言語で記述するファイル `boundary/<分野>.md` を設ける。
- `boundary/` を、Boundary の正本にする。プロジェクトの制約も、すべてここに書く。
- 機械的に強制できるルールは、ここから `settings.json` の権限設定と `guard.sh` のパターンを生成して強制する。
- 判断が必要なルールは、AI による検査で補う。完全な強制ではない。
- 各ルールの強制の種類（生成で強制 / 検査で強制 / AI への指示のみ）は、書かれた項目から自動で判定し、強制されないものを、見分けられるようにする。

`docs/steering/` は未記入のため、プロダクトの目的や技術スタックは未定。

## ユーザーストーリー
- 開発者として、何が許可・確認・禁止されているかを、一か所で把握するために、Boundary を自然言語で読めるファイルがほしい
- 開発者として、Boundary の変更が、設定に確実に反映されるように、自然言語の記述から設定を生成したい
- 雛形の利用者として、自分のプロジェクトの制約を、同じ形式で書き足せるように、記述の型がほしい

## 受け入れ条件
<!-- 「〜のとき、〜なら、〜する」形式で、テストに落とせる粒度で書く -->
1. WHEN リポジトリを開く THEN `boundary/<分野>.md` が、1つ以上ある
2. WHEN ルールを読む THEN 各ルールに理由があり、強制の種類（生成で強制 / 検査で強制 / AI への指示のみ）は、書かれた項目から自動で判定され、`make boundary-check` で確認できる
3. WHEN 生成を実行する THEN 「生成で強制」のルールから、`.claude/settings.json` の権限設定（allow / ask / deny）と、`guard.sh` のパターンが、生成される
4. WHEN 初回の生成を実行する THEN 現在の `settings.json` の権限設定と `guard.sh` のパターンと、同等の結果になる（挙動を変えない）
5. WHEN `boundary/` と、コミット済みの生成物が食い違う THEN `make check` が失敗し、食い違いの箇所が表示される
6. WHEN 「検査で強制」のルールに違反する変更がある THEN `/code-review` などの AI 検査が、違反を指摘する（結果は毎回同じとは限らない）
7. WHEN AI が `boundary/` を `Edit` しようとする THEN deny され、編集できない
8. WHEN AI がタスクを始める THEN `AGENTS.md` から `boundary/` をたどれて、配下を従うべき制約として読む
9. WHEN 利用者が、自分のプロジェクトの制約を足す THEN `boundary/<分野>.md` に、同じ型で書き足せる

## スコープ外
- 既存 Boundary の挙動の変更
- 次の生成（今回は、`settings.json` の権限設定と `guard.sh` のパターンのみ）
  - `sandbox.*` の設定
  - Makefile
  - GitHub の保護
  - CI
- README の「Boundary」節の書き換え（残す）

## 決定事項
- 配置: `boundary/<分野>.md`（複数ファイル）
- 役割: 人間が読む説明、AI への指示、記述から設定の生成
- 食い違いの検査: `make check` に含める
- `boundary/` への `Edit`: deny（`.claude/` と同様に、AI は編集できない。人間が編集する）
- 強制できないルールの扱い: 強制の種類を明記し（区分）、AI による検査で補う
- README の「Boundary」節: 残す

## 質問（設計の段階で決める）
1. 生成できるように、ルールをどんな書式で書くか。自由な文章から LLM で生成すると、結果が毎回変わり、`make check` の食い違い検査が不安定になる。見出しと定型句などの、構造化した書式のほうが、決定的に生成できる。
2. 生成の実行方法（`make` のターゲット名など）と、生成物の置き場所。
