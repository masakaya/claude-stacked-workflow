# Claude Stacked Workflow

Git worktree + Stacked PRs を活用した Claude Code 開発ワークフロー。

## 概要

設計から実装、テスト、レビュー、マージまでの開発サイクルを21のスキルで体系化。

## インストール

### Plugin（推奨）

```bash
/plugin install masakaya/claude-stacked-workflow
```

または CLI から：

```bash
claude plugin install masakaya/claude-stacked-workflow
```

### 手動インストール

```bash
# スキルをコピー
cp -r skills/* ~/.claude/skills/

# サブエージェントをコピー
cp -r agents/* ~/.claude/agents/

# ルールをコピー
cp -r rules/* ~/.claude/rules/

# フックをコピー（オプション）
cp -r hooks/* ~/.claude/hooks/
chmod +x ~/.claude/hooks/**/*.sh

# 設定例をコピー
cp examples/workflow-config.yml .claude/
```

## 必須ツール

このワークフローは **Phantom + spr** を前提に設計されています。

```bash
# GitHub CLI
gh --version

# spr (Stacked PRs)
# https://github.com/ejoffe/spr
go install github.com/ejoffe/spr@latest

# Phantom (worktree 管理) ← 必須
# https://github.com/aku11i/phantom
# Homebrew (推奨)
brew install aku11i/tap/phantom
# または npm
npm install -g @aku11i/phantom
```

### なぜ Phantom が必須か

```
通常の git worktree:
/project/
/project-chain-a/  ← ルートディレクトリが散らかる
/project-chain-b/

Phantom:
/project/
└── .git/phantom/worktrees/  ← 隠蔽ディレクトリに格納
    ├── chain-a/
    └── chain-b/
```

- **ディレクトリの隠蔽**: worktree が `.git/phantom/worktrees/` に格納され、プロジェクトルートが散らからない
- **簡単な操作**: `phantom shell`, `phantom ai` で worktree への移動・Claude 起動が一発
- **spr との相性**: 各 worktree で独立した Stacked PRs を管理

## 推奨MCP

開発効率を上げる推奨MCP。`/setup` で検出・確認。

| MCP | 用途 | 活用スキル |
|-----|------|-----------|
| **Serena** | コードナビゲーション、シンボル検索 | `/reverse` |
| **Context7** | ライブラリドキュメント検索 | `/design`, `/develop` |
| **Playwright** | E2Eテスト、ブラウザ操作 | `/test:e2e` |
| **Sequential Thinking** | 複雑な問題の段階的思考 | `/design`, `/plan`, `/reverse` |
| **Memory** | 知識グラフによるセッション間メモリ | `/learn` |

```json
// claude_desktop_config.json
{
  "mcpServers": {
    "serena": { "command": "uvx", "args": ["serena"] },
    "context7": { "command": "npx", "args": ["-y", "@context7/mcp"] },
    "playwright": { "command": "npx", "args": ["-y", "@anthropic/mcp-playwright"] },
    "sequential-thinking": { "command": "npx", "args": ["-y", "@modelcontextprotocol/server-sequential-thinking"] },
    "memory": { "command": "npx", "args": ["-y", "@modelcontextprotocol/server-memory"] }
  }
}
```

## Hooks

セッション間でコンテキストと学習内容を永続化するフック。**インストールすれば自動で動作**。

| フック | タイミング | 機能 |
|--------|-----------|------|
| **SessionStart** | セッション開始時 | 前回の状態検出・復旧提案 |
| **PreCompact** | コンテキスト圧縮前 | 重要な状態をファイルに保存 |
| **Stop** | セッション終了時 | 進捗・学習内容を永続化 |

### 突然の切断からの復旧

セッションが突然切れた場合（ネットワーク断、クラッシュ等）:

1. **SessionStart Hook** が自動で検出・通知
   ```
   [Hook] ⚠️ Previous workflow state detected
     Feature: user-auth
     Phase: develop
   [Hook] ⚠️ Uncommitted changes detected: 2 file(s)
   [Hook] 💡 Recommendation:
     → Run /status --reconcile to check and recover state
   ```

2. `/status --reconcile` で復旧
   - 直近の checkpoint を表示
   - Git/GitHub の実態と同期
   - 復旧オプションを提案

詳細: `hooks/memory-persistence/README.md`

## スキル一覧（21スキル）

### メインフロー（順次実行）

| スキル | トリガー | 責務 |
|--------|---------|------|
| setup | `/setup` | 環境設定・ツール検出 |
| design | `/design`, `/design --revise` | 新規設計 / 既存設計の差分修正 |
| reverse | `/reverse <対象>` | 既存コードの分析・修正方針決定 |
| hotfix | `/hotfix <バグ>` | 緊急バグ修正（特急レーン） |
| plan | `/plan` | 実装計画・タスク分割 |
| task-planner | `/task-planner` | 依存性分析・実行戦略 |
| develop | `/develop` | 実装・Stacked PRs作成 |
| test | `/test` | 全テスト実行 |
| review | `/review` | 自己レビュー（洗い出しのみ） |
| fix | `/fix [PR番号]` | 指定PRのレビュー指摘対応 |
| cleanup | `/cleanup` | マージ・クリーンアップ |

### 補助スキル（任意のタイミングで手動実行）

| スキル | トリガー | 責務 | 推奨タイミング |
|--------|---------|------|---------------|
| status | `/status`, `/status --reconcile`, `/status --shared` | 進捗確認 / 状態同期・復旧 / 全worktree進捗 | 作業状況を把握したい時、**突然切れた後**、**Parallel時** |
| checkpoint | `/checkpoint` | 手動で状態保存（自動checkpointに追加） | 長時間作業時、念のため |
| abort | `/abort` | 緊急停止・直近のcheckpointにロールバック | 全体中止が必要な時 |
| rewind | `/rewind [PR番号]` | PRを取り下げて再設計 | 設計に根本的問題がある時 |
| learn | `/learn [内容]` | パターンをルール化 | 有用な知見を得た時 |

### テストスキル（必要に応じて実行）

| スキル | トリガー | 責務 |
|--------|---------|------|
| test-unit | `/test:unit` | ユニットテストのみ実行 |
| test-integration | `/test:integration` | 統合テストのみ実行 |
| test-e2e | `/test:e2e` | E2Eテストのみ実行 |
| test-coverage | `/test:coverage` | カバレッジ計測 |
| test-add | `/test:add <対象>` | 既存コードにテスト追加 |

### 自動 Checkpoint

以下のスキル完了時に自動で checkpoint が作成されます（`/abort` で戻る先）：

| スキル | タイミング |
|--------|-----------|
| design | 設計完了・承認時 |
| reverse | 分析完了・承認時 |
| plan | 計画完了・承認時 |
| develop | 各タスク完了時 |
| fix | 修正完了・PR更新時 |
| test-add | テスト追加完了時 |

## テスト定義

| レベル | バックエンド | フロントエンド | 通信 |
|--------|-------------|---------------|------|
| **Unit** | function, class単位 | function, 単一コンポーネント | なし（全モック） |
| **Integration** | API単位（エンドポイント） | ページ単位（APIモック） | モック |
| **E2E** | - | フロントエンド → バックエンド | 実通信 |

### テスト関連スキル

| スキル | 用途 |
|--------|------|
| `/test` | 全テスト実行 |
| `/test:unit` | ユニットテスト実行 |
| `/test:integration` | 統合テスト実行 |
| `/test:e2e` | E2Eテスト実行 |
| `/test:coverage` | カバレッジ計測 |
| `/test:add` | 既存コードにテスト追加 |

### /test:add の使い方

```bash
# Unit（デフォルト）
/test:add src/services/auth.py
/test:add src/components/Button.tsx

# Integration
/test:add src/api/auth.py --type integration
/test:add src/pages/LoginPage.tsx --type integration

# E2E
/test:add src/pages/LoginPage.tsx --type e2e
```

詳細: `rules/test-strategy.md`

## サブエージェント一覧（7エージェント）

| エージェント | 責務 | 呼び出し元 |
|-------------|------|-----------|
| spec-writer | 設計ドキュメントを構造化して作成 | `/design` |
| architecture-reviewer | 設計・修正方針の妥当性をレビュー | `/design`, `/reverse` |
| code-analyst | 既存コードの読解・分析 | `/reverse` |
| plan-reviewer | 計画の抜け漏れをチェック | `/plan` |
| security-reviewer | セキュリティ脆弱性を専門的に分析 | `/review` |
| build-error-resolver | ビルドエラー・型エラーを解決 | `/develop`, `/fix` |
| refactor-cleaner | デッドコード削除・リファクタリング | `/review`, `/cleanup` |

## ルール一覧（5ルール）

| ルール | 内容 |
|--------|------|
| spr-commit-convention | Stacked PRs のコミット規約 |
| security | セキュリティルール（認証情報、入力検証等） |
| hooks-best-practices | フック活用ガイドライン |
| token-optimization | コンテキスト最適化戦略 |
| test-strategy | テストレベル定義と使い分け |

## ワークフロー

```
/setup（環境設定）
    │
    ├─→ 新規開発 ─────────────────────┐
    │   /design（設計）                │
    │       ├─→ [spec-writer]          │
    │       └─→ [architecture-reviewer]│
    │       └─→ ✅ 自動checkpoint       │
    │                                  │
    ├─→ 既存修正 ─────────────────────┤
    │   /reverse <対象>（分析）        │
    │       ├─→ [code-analyst]         │
    │       └─→ [architecture-reviewer]│
    │       └─→ ✅ 自動checkpoint       │
    │                                  │
    └─→ 緊急修正 ─────────────────────┤
        /hotfix <バグ>（特急レーン）   │
            → design/plan スキップ     │
                                       ↓
                              /plan（計画作成）
                                  ├─→ [plan-reviewer]
                                  └─→ ✅ 自動checkpoint
                                       ↓
                              /task-planner（実行戦略）
                                  │    ├─→ Sequential（デフォルト・単一ターミナル）
                                  │    └─→ Parallel（複数ターミナル必要）
                                  │              → worktree作成
                                  │              → 新ターミナル立ち上げ指示
                                       ↓
                              /develop（実装・PR作成）
                                  │    ↓  各タスク完了時: ✅ 自動checkpoint
                                  │    ├─→ 設計見直し必要？
                                  │    │   ├─→ /design --revise（軽微な修正）
                                  │    │   └─→ /rewind（根本的な問題）
                                  │    │           → /design に戻る
                                  │    ↓
                              /test（テスト実行）
                                       ↓
                              /review（自己レビュー）
                                       ↓
                              [人間/reviewdog がレビュー]
                                       ↓
                                  ├─→ 修正で対応可能 → /fix [PR番号]
                                  │       └─→ ✅ 自動checkpoint
                                  └─→ 設計からやり直し → /rewind [PR番号]
                                       ↓
                              /cleanup（マージ・クリーンアップ）
                                       ↓
                              (/learn) ← 有用な知見があれば

─── 補助スキル（任意のタイミング）───
/status          ... 進捗確認
/checkpoint      ... 手動で状態保存（自動に加えて追加で取りたい時）
/abort           ... 緊急停止・直近のcheckpointにロールバック
/rewind [PR番号] ... 特定PRを取り下げて再設計
/learn [内容]    ... 知見をルール化して永続化
```

## 使用例

```
User: ユーザー認証機能を作りたい

Claude: [/setup → /design → /plan → /task-planner]
        設計・計画を作成

User: 実装を開始して

Claude: [/develop]
        TDDでタスクを順次実行
        Stacked PRsを作成

User: テストして

Claude: [/test]
        全テスト実行

User: レビューして

Claude: [/review]
        自己レビュー実施

User: マージして

Claude: [/cleanup]
        PRマージ、クリーンアップ
```

## Parallel Strategy（複数ターミナル）

大規模な機能開発で並列実行が有効な場合に使用。

### 進捗共有の仕組み

```
/project/
├── .claude/shared-progress.yml  ← 全 worktree から参照・更新
│
└── .git/phantom/worktrees/  ← Phantom が管理（隠蔽ディレクトリ）
    ├── chain-a/
    │   └── .claude/workflow-state.yml  ← Chain A のローカル状態
    │
    └── chain-b/
        └── .claude/workflow-state.yml  ← Chain B のローカル状態
```

### ターミナルの起動

**手動モード（複数ターミナル）:**
```bash
# ターミナル 1（Chain A）
phantom shell chain-a  # または phantom ai chain-a
claude
/develop

# ターミナル 2（別ウィンドウで）
cd /path/to/project
phantom shell chain-b  # または phantom ai chain-b
claude
/develop
```

**tmux モード（1ターミナル内でペイン分割）:**
```bash
# Chain A: 現在のペイン
phantom create chain-a
phantom shell chain-a
claude

# Chain B: tmux で新ペイン作成
phantom create chain-b --tmux-vertical
# 自動でペイン分割され、claude を起動

# 結果:
# ┌─────────────────┐
# │   Chain A       │
# ├─────────────────┤
# │   Chain B       │
# └─────────────────┘
```

### Parallel 時のフロー

```
ターミナル 1（Chain A）              ターミナル 2（Chain B）
────────────────────────            ────────────────────────
/develop                            /develop
  ↓                                   ↓
Task 1 開始                         依存チェック
  ↓                                   ↓
Task 1 完了                         ⚠️ Task 4 は Task 2 に依存
  ↓                                   ↓
shared-progress 更新                Task 5 から開始（依存なし）
  ↓                                   ↓
Task 2 開始                         Task 5 完了
  ↓                                   ↓
Task 2 完了                         shared-progress 更新
  ↓                                   ↓
💡 Task 4 実行可能を通知             /status --shared で確認
  ↓                                   ↓
Task 3 開始                         Task 4 開始（依存解消）
```

### 依存チェック

`/develop` 開始時に自動でチェック：

```
依存タスクを確認中...

⚠️ Task 4（認証サービス）は以下のタスクに依存しています:
  - Task 2（パスワードハッシュ化）: 🔄 in_progress（Chain A）

オプション:
1. Task 2 完了まで待機
2. 依存のない Task 5 から開始
3. 依存を無視して開始（非推奨）
```

### 進捗確認

```bash
/status --shared

# 全 worktree の進捗を表示
Chain A: 2/3 ✅ (67%)
Chain B: 1/3 🔄 (33%)
合計: 3/6 (50%)
```

### サマリー表示（次のアクション可視化）

```bash
./hooks/shared-progress/update-shared-progress.sh summary
```

出力例:
```
🧭 Parallel Status Summary
========================================

⚠️  STALE（長時間 in_progress）:
   Task 2 パスワードハッシュ化 (65m) [chain-a]
      → クラッシュの可能性。cancel または complete を検討

🔄 実行中:
   Task 3 JWT生成 (15m) [chain-a]

▶️  READY（実行可能）:
   Task 5 ログインAPI [chain-b]

⏳ BLOCKED（依存待ち）:
   Task 4 認証サービス [chain-b]
      ← blocked by Task 2

========================================
進捗: 1/6 (16%)

💡 次のアクション: Task 5（ログインAPI）を開始
```

### Stale 検出（クラッシュ対策）

タスク開始時に `started_at` を自動記録。60分以上 `in_progress` のタスクは `summary` で警告表示。

```yaml
# shared-progress.yml
- id: 2
  name: パスワードハッシュ化
  status: in_progress
  started_at: '2026-01-31T05:28:23Z'  # 自動記録
```

### 自動バックアップ

ステータス更新のたびに `.claude/archive/latest.yml` に自動保存：

```bash
# 復旧方法
cp .claude/archive/latest.yml .claude/shared-progress.yml
```

### 同時書き込み防止（ロック機構）

複数セッションからの `shared-progress.yml` 同時更新を防ぐため、ロック機構を実装：

```bash
# タスク完了時（内部で自動実行）
./hooks/shared-progress/update-shared-progress.sh complete 2 --pr 123

# ロック競合時は最大30秒待機して自動リトライ
🔒 ロック取得中...
   待機中... (10/30秒)
✅ ロック取得成功
```

**トラブルシューティング:**
```bash
# ロック状態を確認
./hooks/shared-progress/update-shared-progress.sh lock-status

# ロックを強制解除（緊急用）
./hooks/shared-progress/update-shared-progress.sh unlock
```

## 設定ファイル

### workflow-config.yml

```yaml
version: 1

tools:
  worktree: phantom  # 必須
  stacked_pr: spr    # 必須

# 並列実行設定（オプション）
parallel:
  terminal: manual   # manual | tmux
  tmux_layout: vertical  # vertical | horizontal

test:
  runner: pnpm
  all: "pnpm test"
  unit: "pnpm test:unit"
  e2e: "pnpm test:e2e"
```

### phantom.config.json

Parallel Strategy で worktree 作成時に設計書・計画書を自動コピー＋依存インストール：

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

**生成タイミング:**
- 既存プロジェクト: `/setup` で lock ファイルから自動検出
- 新規プロジェクト: `/design` で技術スタック決定時

### workflow-state.yml（自動生成）

```yaml
feature: user-auth
phase: develop
tasks:
  - id: 1
    name: User モデル作成
    status: done
    pr_number: 123
```

## ディレクトリ構成

```
claude-stacked-workflow/
├── .claude-plugin/
│   └── plugin.json
├── README.md
├── skills/
│   ├── setup/
│   ├── design/
│   ├── reverse/
│   ├── hotfix/
│   ├── plan/
│   ├── task-planner/
│   ├── develop/
│   ├── test/
│   ├── test-unit/
│   ├── test-integration/
│   ├── test-e2e/
│   ├── test-coverage/
│   ├── test-add/
│   ├── review/
│   ├── fix/
│   ├── rewind/
│   ├── cleanup/
│   ├── abort/
│   ├── status/
│   ├── checkpoint/
│   └── learn/
├── agents/
│   ├── spec-writer.md
│   ├── architecture-reviewer.md
│   ├── code-analyst.md
│   ├── plan-reviewer.md
│   ├── security-reviewer.md
│   ├── build-error-resolver.md
│   └── refactor-cleaner.md
├── rules/
│   ├── spr-commit-convention.md
│   ├── security.md
│   ├── hooks-best-practices.md
│   ├── token-optimization.md
│   └── test-strategy.md
├── hooks/
│   ├── memory-persistence/
│   │   ├── hooks.json
│   │   ├── session-start.sh
│   │   ├── session-end.sh
│   │   ├── pre-compact.sh
│   │   └── README.md
│   └── shared-progress/
│       ├── shared-progress-lock.sh
│       ├── update-shared-progress.sh
│       ├── check-dependency-cycle.sh
│       ├── cleanup-parallel.sh
│       └── README.md
└── examples/
    ├── workflow-config.yml
    └── phantom.config.json
```

## 関連リンク

- [Claude Code Plugins ドキュメント](https://code.claude.com/docs/en/plugins)
- [spr (Stacked PRs)](https://github.com/ejoffe/spr)
- [Phantom (worktree管理)](https://github.com/nicholasoxford/phantom)
- [Claude Code](https://claude.ai/code)
