# structure.md — フォルダ構成と命名

```
.
├── AGENTS.md / CLAUDE.md   # Steering（AIへの指示）
├── docs/
│   ├── steering/          # Steering（前提知識）
│   ├── specs/             # Spec（機能ごとの仕様）
│   ├── decisions/         # ADR（設計判断の記録）
│   └── boundary/          # Boundary の正本（自然言語で書く）
├── .claude/                # Boundary（権限・hooks・サンドボックス）。permissions は docs/boundary/ から生成
├── scripts/                # スクリプト
├── src/                    # ソースコード
└── tests/                  # テスト
```

## 命名ルール
<!-- 例: ファイル名は kebab-case、テストは <対象>.test.<拡張子> -->
-

## 配置ルール
<!-- 例: src/ 配下のディレクトリ分けの方針 -->
-
