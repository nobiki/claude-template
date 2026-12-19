# requirements.md — 何を作るか

## 背景
テンプレートを使った最初の作業として、「最初の動作確認」を行う。
確認の対象は、機能そのものではなく、テンプレートの作業の流れ（Spec → 実装 → チェック → PR）である。
題材として、`src/hello.py` を1つ追加する。
`docs/steering/` はまだ記入されておらず、プロダクトの目的や技術スタックは未定。

## ユーザーストーリー
- テンプレートの利用者として、作業の流れが一通り動くことを確かめるために、最小の機能（hello）を1つ作って `make check` まで通したい

## 受け入れ条件
<!-- 「〜のとき、〜なら、〜する」形式で、テストに落とせる粒度で書く -->

### hello（自動テストにする）
1. WHEN `src/hello.py` の `hello()` を呼ぶ THEN `"Hello, world"` を返す

### 作業の流れ（手動で確認する）
2. WHEN `/new-spec hello ...` を実行する THEN `spec/YYYYMMDD-hello` ブランチと `docs/specs/YYYYMMDD-hello/` が作られる
3. WHEN `main` 以外のブランチで `/new-spec` を実行する THEN ブランチもディレクトリも作られず、理由が報告される
4. WHEN `/next-task YYYYMMDD-hello` を実行する THEN tasks.md の未完了タスクが1つだけ実装され、チェックが入る
5. WHEN hello の実装が完了する THEN Python 用に差し替えた Makefile で `make check` が通る（この Makefile は `main` に取り込まない）

## スコープ外
- 本番環境へのデプロイ
- CI（`.github/workflows/`）の整備
- `docs/steering/` の記入
- `git push` と PR の作成（人間が行う）
- Python 用に差し替えた Makefile を、`main` に取り込むこと

## 決定事項
- 言語とツール: Python（`uv` + `pytest` + `ruff`）
- Makefile: fmt / lint / test を Python 用に差し替え、動作確認に使う。`main` には取り込まない
- それ以外の成果物（`src/hello.py`、テスト、`pyproject.toml` など）: コミットする

## 質問（未確定の点）
なし（Makefile の変更を、取り込まない具体的な方法は、design.md で決める）
