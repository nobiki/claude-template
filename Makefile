.DEFAULT_GOAL := help
.PHONY: check fmt lint test security boundary boundary-check boundary-test setup

check: fmt lint test security boundary-check boundary-test ## すべてのチェック（完了の定義）

fmt: ## フォーマット
	@echo "fmt: TODO（例: prettier --write . / ruff format / terraform fmt -recursive）"

lint: ## リンター・型チェック
	@echo "lint: TODO（例: eslint . / ruff check / tflint）"

test: ## テスト
	@echo "test: TODO（例: npm test / pytest）"

security: ## 秘密情報が含まれていないかスキャン（Boundary）
	@command -v gitleaks >/dev/null 2>&1 || { echo "gitleaks が未インストールです（README 参照）"; exit 1; }
	gitleaks dir . --no-banner --redact

boundary: ## docs/boundary/ から .claude/ の permissions と guard-patterns.txt を生成（人間が実行）
	@scripts/boundary/generate.sh

boundary-check: ## 生成物が docs/boundary/ と一致し、すべて import されているか検査
	@scripts/boundary/generate.sh --check
	@scripts/boundary/check-imports.sh

boundary-test: ## boundary の生成スクリプトと、guard.sh のテスト
	@tests/boundary/run.sh
	@tests/boundary/guard-test.sh

setup: ## 必要なツールの確認
	@missing=0; apt_pkgs=""; need_gitleaks=0; need_claude=0; \
	for c in git make jq gitleaks bwrap socat claude; do \
	  if command -v $$c >/dev/null 2>&1; then echo "ok      $$c"; continue; fi; \
	  echo "MISSING $$c"; missing=1; \
	  case $$c in \
	    git|make|jq|socat) apt_pkgs="$$apt_pkgs $$c" ;; \
	    bwrap)             apt_pkgs="$$apt_pkgs bubblewrap" ;; \
	    gitleaks)          need_gitleaks=1 ;; \
	    claude)            need_claude=1 ;; \
	  esac; \
	done; \
	if [ $$missing -eq 1 ]; then \
	  echo ""; echo "不足があります。次を実行してください:"; \
	  if [ -n "$$apt_pkgs" ]; then echo "sudo apt update && sudo apt install -y$$apt_pkgs"; fi; \
	  if [ $$need_gitleaks -eq 1 ]; then echo "scripts/setup/install-gitleaks.sh"; fi; \
	  if [ $$need_claude -eq 1 ]; then echo "curl -fsSL https://claude.ai/install.sh | bash"; fi; \
	fi

help: # [Makefileを自己文書化する](https://postd.cc/auto-documented-makefile/)
	@grep -E '^[24a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sed -e 's/.*Makefile://g' | sort | awk 'BEGIN {FS = ": ## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

