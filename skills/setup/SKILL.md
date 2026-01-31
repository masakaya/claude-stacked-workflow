---
name: setup
description: ワークフロー環境をセットアップする。ツール検出、設定ファイル生成を行う。
triggers:
  - "/setup"
  - "ワークフローをセットアップ"
  - "開発環境を設定"
---

# Setup

ワークフロー環境をセットアップするスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the setup skill to configure the workflow environment."

## Workflow

```
1. ツール検出
   - git, gh CLI
   - spr (git-spr)
   - phantom (optional)
   
2. MCP検出
   - Serena (コードナビゲーション)
   - Context7 (ドキュメント検索)
   - Playwright (E2Eテスト)
   - Sequential Thinking (段階的思考)
   
3. テスト環境検出
   - package.json / pyproject.toml / go.mod 等から推測
   
4. 設定ファイル生成
   - .claude/workflow-config.yml
   - .claude/workflow-state.yml（初期状態）
```

## Tool Detection

### 必須ツール

```bash
# Git
git --version

# GitHub CLI
gh --version

# spr (Stacked PRs) - 必須
git spr --help

# Phantom (worktree管理) - 必須
phantom --version
```

**⚠️ phantom と spr は必須です。**

このワークフローは Phantom + spr を前提に設計されています：
- **Phantom**: worktree を `.git/phantom/worktrees/` に隠蔽し、プロジェクトルートを散らかさない
- **spr**: Stacked PRs を効率的に管理

未インストールの場合：

```bash
# spr インストール
# https://github.com/ejoffe/spr
go install github.com/ejoffe/spr@latest

# phantom インストール
# https://github.com/aku11i/phantom
# Homebrew (推奨)
brew install aku11i/tap/phantom
# または npm
npm install -g @aku11i/phantom
```

### オプションツール

```bash
# mgrep (セマンティック検索、grep/ripgrepより高性能)
# https://github.com/mixedbread-ai/mgrep
mgrep --version
```

### テストランナー検出

| ファイル | 推測 |
|----------|------|
| package.json | npm/pnpm/yarn/bun |
| pyproject.toml | Python (pytest) |
| go.mod | Go (go test) |
| Cargo.toml | Rust (cargo test) |

## MCP Detection

開発効率を上げる推奨MCPの検出・確認。

### 推奨MCP

| MCP | 用途 | 活用スキル |
|-----|------|-----------|
| **Serena** | LSP連携、シンボル検索、定義ジャンプ | `/reverse` でのコード分析 |
| **Context7** | ライブラリドキュメント検索 | `/design`, `/develop` での技術選定・実装 |
| **Playwright** | ブラウザ自動化、E2Eテスト | `/test:e2e` の強化 |
| **Sequential Thinking** | 複雑な問題の段階的思考 | `/design`, `/plan`, `/reverse` での推論 |
| **Memory** | 知識グラフによるセッション間メモリ | `/learn` でのパターン永続化・検索 |

### MCP設定確認

```bash
# Claude Code の MCP 設定確認
cat ~/.claude/claude_desktop_config.json

# または Claude Code 内で
# Settings > MCP Servers
```

### Serena

コードベース理解に必須。`/reverse` でのコード分析を大幅に強化。

```json
{
  "mcpServers": {
    "serena": {
      "command": "uvx",
      "args": ["serena"]
    }
  }
}
```

**活用例**:
- シンボル定義へのジャンプ
- 参照箇所の検索
- クラス/関数の一覧取得

### Context7

外部ライブラリのドキュメントを即座に検索。

```json
{
  "mcpServers": {
    "context7": {
      "command": "npx",
      "args": ["-y", "@context7/mcp"]
    }
  }
}
```

**活用例**:
- FastAPI, React 等のAPIドキュメント検索
- ライブラリのベストプラクティス確認

### Playwright MCP

E2Eテストとブラウザ操作を強化。

```json
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": ["-y", "@anthropic/mcp-playwright"]
    }
  }
}
```

**活用例**:
- E2Eテストの実行・デバッグ
- スクリーンショット取得
- ブラウザ操作の自動化

### Sequential Thinking MCP

複雑な問題を段階的に思考。設計・計画・分析を強化。

```json
{
  "mcpServers": {
    "sequential-thinking": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-sequential-thinking"]
    }
  }
}
```

**活用例**:
- 複雑な設計判断の推論プロセス明示化
- タスク分割時の依存関係分析
- バグの根本原因分析

### Memory MCP

知識グラフによるセッション間メモリ。`/learn` スキルと連携。

```json
{
  "mcpServers": {
    "memory": {
      "command": "npx",
      "args": ["-y", "@modelcontextprotocol/server-memory"]
    }
  }
}
```

**活用例**:
- `/learn` で保存したパターンの構造化管理
- 過去の学習内容のセマンティック検索
- エンティティ間の関連付け（技術→問題→解決策）

**hooks/memory-persistence との違い**:
- hooks: Markdown形式、人間が読みやすい、セッション進捗向け
- Memory MCP: 知識グラフ、検索に強い、学習パターン向け

## Plugin Detection

開発効率を上げる推奨Pluginの案内。

### 推奨Plugin

| Plugin | 用途 | 優先度 |
|--------|------|--------|
| **security-guidance** | セキュリティリスク自動検出 | 必須 |
| **hookify** | カスタムフック作成支援 | 推奨 |
| **commit-commands** | Git操作自動化（/commit等） | 推奨 |
| **code-review** | PR自動レビュー | 推奨 |
| **frontend-design** | 高品質フロントエンド生成 | フロントエンド開発時 |

### インストール方法

```bash
# 1. Marketplaceを追加
/plugin marketplace add anthropics/claude-code

# 2. Pluginをインストール
/plugin
# → Browse and install plugins を選択
# → 対象を選択してスペースでチェック
# → i キーでインストール

# 3. Claude Code を再起動
```

### security-guidance

ファイル編集時にセキュリティリスクを自動検出。

**検出例**:
- ハードコードされた認証情報
- SQLインジェクションリスク
- 安全でないデシリアライゼーション

### hookify

会話形式でカスタムフックを作成。

**使用例**:
```
/hookify
「TypeScriptファイル編集後にprettierを実行したい」
→ フック設定を自動生成
```

### commit-commands

| コマンド | 機能 |
|----------|------|
| `/commit` | コミットメッセージ自動生成 |
| `/commit-push-pr` | ブランチ作成→コミット→PR一括実行 |
| `/clean_gone` | 削除済みリモートブランチのローカル残存を削除 |

## Config Generation

### パッケージマネージャー検出

lock ファイルからパッケージマネージャーを自動検出：

| ファイル | パッケージマネージャー | postCreate |
|---------|----------------------|------------|
| `pnpm-lock.yaml` | pnpm | `pnpm install` |
| `package-lock.json` | npm | `npm install` |
| `yarn.lock` | yarn | `yarn install` |
| `bun.lockb` | bun | `bun install` |
| `uv.lock` | uv | `uv sync` |
| `poetry.lock` | poetry | `poetry install` |
| `Pipfile.lock` | pipenv | `pipenv install` |
| `requirements.txt` | pip | `pip install -r requirements.txt` |
| `go.mod` | go | `go mod download` |
| `Cargo.lock` | cargo | `cargo fetch` |
| `composer.lock` | composer | `composer install` |

### phantom.config.json

Parallel Strategy で worktree 作成時の設定：

**既存プロジェクト（lock ファイルあり）:**
```
パッケージマネージャーを検出中...

✅ pnpm-lock.yaml を検出

phantom.config.json を生成しました:
{
  "copyFiles": ["docs/", ".claude/workflow-config.yml"],
  "postCreate": ["pnpm install"]
}
```

**新規プロジェクト（lock ファイルなし）:**
```
パッケージマネージャーを検出中...

⚠️ lock ファイルが見つかりません（新規プロジェクト？）

phantom.config.json は /design で技術スタックを決定後に生成されます。
現時点では copyFiles のみ設定:
{
  "copyFiles": ["docs/", ".claude/workflow-config.yml"]
}
```

**生成されるファイル（プロジェクトルート）:**
```json
{
  "copyFiles": [
    "docs/",
    ".claude/workflow-config.yml"
  ],
  "postCreate": [
    "pnpm install"
  ]
}
```

### workflow-config.yml

```yaml
# .claude/workflow-config.yml
version: 1

# ツール設定
tools:
  worktree: phantom  # 必須
  stacked_pr: spr    # 必須
  package_manager: pnpm  # 検出結果（/design で設定される場合も）

# 並列実行設定
parallel:
  terminal: manual   # manual | tmux
  tmux_layout: vertical  # vertical | horizontal

# MCP設定（検出結果を記録）
mcp:
  serena: true              # コードナビゲーション
  context7: true            # ドキュメント検索
  playwright: true          # E2Eテスト
  sequential_thinking: true # 段階的思考
  memory: true              # 知識グラフ

# テスト設定（自動検出 or 手動設定）
test:
  runner: pnpm
  all: "pnpm test"
  unit: "pnpm test:unit"
  integration: "pnpm test:integration"
  e2e: "pnpm test:e2e"
  coverage: "pnpm test:coverage"

# PR設定
pr:
  auto_merge: false
  require_ci: true
```

### workflow-state.yml

```yaml
# .claude/workflow-state.yml
feature: null
phase: setup
tasks: []
current_task: null
```

## Completion

```
環境セットアップが完了しました。

検出されたツール:
- git: ✅
- gh: ✅
- spr: ✅
- phantom: ✅
- mgrep: ✅ (セマンティック検索)

MCP:
- Serena: ✅ (コードナビゲーション)
- Context7: ✅ (ドキュメント検索)
- Playwright: ✅ (E2Eテスト)
- Sequential Thinking: ✅ (段階的思考)
- Memory: ✅ (知識グラフ)

テストコマンド:
- all: pnpm test
- unit: pnpm test:unit
- e2e: pnpm test:e2e

生成された設定ファイル:
- phantom.config.json（worktree 作成時のファイルコピー設定）
- .claude/workflow-config.yml（ワークフロー設定）
- .claude/workflow-state.yml（状態管理）

次のステップ:
1. `/design` - 新規機能の設計を開始
2. `/reverse` - 既存コードの分析を開始
3. `/status` - 現在の状態を確認
```

## MCP Not Found

MCPが未設定の場合の案内:

```
⚠️ 推奨MCPが未設定です:

- Serena: ❌ 未検出
  → /reverse でのコード分析に推奨
  → 設定: uvx serena

- Context7: ❌ 未検出
  → ライブラリドキュメント検索に推奨
  → 設定: npx -y @context7/mcp

- Playwright: ❌ 未検出
  → E2Eテストに推奨
  → 設定: npx -y @anthropic/mcp-playwright

- Sequential Thinking: ❌ 未検出
  → 複雑な問題の段階的思考に推奨
  → 設定: npx -y @modelcontextprotocol/server-sequential-thinking

MCPなしでも動作しますが、設定すると開発効率が向上します。
```

## Related Skills

- **design**: 設計（次のステップ）
- **status**: 進捗確認
