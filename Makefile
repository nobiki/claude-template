# 言語が決まったら fmt / lint / test の中身を差し替える
.PHONY: check fmt lint test security setup

check: fmt lint test security ## すべてのチェック（完了の定義）

fmt: ## フォーマット
	@echo "fmt: TODO（例: prettier --write . / ruff format / terraform fmt -recursive）"

lint: ## リンター・型チェック
	@echo "lint: TODO（例: eslint . / ruff check / tflint）"

test: ## テスト
	@echo "test: TODO（例: npm test / pytest）"

security: ## 秘密情報スキャン（Boundary）
	@command -v gitleaks >/dev/null 2>&1 || { echo "gitleaks が未インストールです（README 参照）"; exit 1; }
	gitleaks dir . --no-banner --redact

setup: ## 必要なツールの確認
	@for c in git make jq gitleaks bwrap socat claude; do \
	  if command -v $$c >/dev/null 2>&1; then echo "ok      $$c"; else echo "MISSING $$c"; fi; \
	done
