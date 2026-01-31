---
name: task-planner
description: タスクの依存性分析、グループ分け、実行戦略（Sequential/Parallel）を決定する。
triggers:
  - "/task-planner"
  - "タスクを分析"
  - "実行戦略を決めて"
  - "依存関係を調べて"
---

# Task Planner

タスクの依存性分析、グループ分け、実行戦略を決定するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the task-planner skill to analyze dependencies and determine execution strategy."

## Prerequisites

- `/plan` 完了済み（tasks が設定されている）

```bash
cat .claude/workflow-state.yml
# phase: plan
# tasks: [...]
```

## ⚠️ Scope Clarification

### task-planner がやること（How & When）

- 依存グラフの分析と可視化
- Sequential / Parallel の判断
- タスクグループの最適化
- worktree 作成の判断と実行
- 実行順序の最適化

### task-planner がやらないこと（plan の責務）

- ❌ タスクの追加・削除
- ❌ タスク内容の変更
- ❌ TDDステップの修正
- ❌ 完了条件の変更

**plan が決めた「何を」に対して、「どう実行するか」を決める。**

## Workflow

```
0. 循環依存チェック
   - 循環があれば /plan に戻る
   
1. タスク依存性分析
   - 依存グラフ作成
   - クリティカルパス特定
   
2. グループ分け
   - 独立グループの特定
   - 依存チェーンの特定
   
3. 実行戦略決定
   - Sequential: 依存が多い場合
   - Parallel: 独立グループが多い場合
   
4. Parallel時: worktree準備
```

## Dependency Analysis

### 循環依存チェック（最初に実行）

依存分析の前に循環がないかチェック：

```bash
./hooks/shared-progress/check-dependency-cycle.sh .claude/workflow-state.yml
```

**循環なしの場合:**
```
✅ 循環依存はありません（6 タスクをチェック）
```

**循環ありの場合:**
```
❌ 循環依存を検出しました！

循環パス:
   Task 2（パスワードハッシュ化）[chain-a]
      ↓ depends_on
   Task 4（認証サービス）[chain-b]
      ↓ depends_on
   Task 6（E2Eテスト）[chain-b]
      ↓ depends_on
   Task 2（パスワードハッシュ化）[chain-a] ← 循環！

解決方法:
1. Task 6（E2Eテスト）の depends_on から 2 を削除
2. タスクを分割して依存関係を整理
3. 依存の向きを見直す（本当に必要な依存か確認）

修正してから再度実行してください。
```

⚠️ **循環が検出された場合は `/plan` に戻って依存関係を修正する。**

### 依存グラフ可視化

```
Task 1 (User モデル)
  ↓
Task 2 (パスワードハッシュ) ──→ Task 4 (認証サービス)
  ↓                              ↓
Task 3 (JWT生成)  ─────────→ Task 5 (ログインAPI)
                                 ↓
                            Task 6 (E2Eテスト)
```

### グループ分類

| グループ | タスク | 特徴 |
|---------|--------|------|
| **Chain A** | 1→2→3 | 依存チェーン |
| **Chain B** | 4→5→6 | 依存チェーン |
| **Independent** | 7, 8 | 並列実行可能 |

## Execution Strategy

### デフォルト: Sequential（単一ターミナル）

```
条件:
- 単一ターミナルで作業（デフォルト）
- タスク数 ≤ 5
- 短時間で完了見込み

実行:
main worktree で順次実行
追加のターミナル不要
```

### オプション: Parallel（複数ターミナル必要）

```
条件:
- 独立グループが 2つ以上
- 各グループに 3+ タスク
- 長時間タスクあり
- ⚠️ 複数ターミナルを立ち上げられる環境

実行:
各グループごとに worktree 作成
各 worktree で別ターミナルを起動
```

### Strategy 選択の確認

Parallel が有効な場合、ユーザーに確認：

```
依存性分析の結果、並列実行が可能です。

グループ構成（案）:
- Chain A: Task 1, 2, 3
- Chain B: Task 4, 5, 6

どの実行戦略で進めますか？

1. Sequential（単一ターミナル、順次実行）← デフォルト
2. Parallel（並列実行）
```

### Parallel 選択時: ターミナル管理方法

```
Parallel を選択しました。

ターミナル管理方法を選んでください:

a. 手動（別ターミナルを自分で立ち上げ）← デフォルト
b. tmux（ペイン分割で1ターミナル内に展開）
```

**手動**: 別ウィンドウ/タブでターミナルを立ち上げる従来方式
**tmux**: 1ターミナル内でペイン分割して並列作業

### workflow-config.yml での事前設定

毎回聞かれるのが面倒な場合は事前設定可能：

```yaml
# .claude/workflow-config.yml
parallel:
  terminal: manual  # manual | tmux
  tmux_layout: vertical  # vertical | horizontal（tmux 選択時）
```

## Worktree Creation (Parallel)

### ⚠️ 前提条件

- **Phantom**: 必須（worktree 管理）
- **spr**: 必須（Stacked PRs）
- **tmux**: オプション（ペイン分割を使う場合）
- **phantom.config.json**: 設計書・計画書のコピー＋依存インストール設定

### phantom.config.json の設定

worktree 作成時に設計書・計画書を自動コピーし、依存をインストール：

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

**コピーされるファイル:**
| ファイル | 用途 |
|---------|------|
| `docs/designs/` | 設計書（実装の参考） |
| `docs/plans/` | 計画書（タスク詳細） |
| `.claude/workflow-config.yml` | テストコマンド等の設定 |

**コピーされないファイル（意図的）:**
| ファイル | 理由 |
|---------|------|
| `.claude/workflow-state.yml` | 各 worktree で独自に生成 |
| `.claude/shared-progress.yml` | main worktree のみ（参照で共有） |
| `node_modules/` 等 | `postCreate` で自動インストール |

### ⚠️ copyFiles の同期について

`copyFiles` は **worktree 作成時に一度だけコピー** されます。
main worktree でファイルが更新されても、既存の worktree には反映されません。

**影響を受けるケース:**
- 設計書（`docs/designs/`）を修正した
- テストコマンド（`workflow-config.yml`）を変更した

**対処法:**

1. **手動コピー（推奨）:**
```bash
# main worktree から chain-a にコピー
cp docs/designs/user-auth-design.md .git/phantom/worktrees/chain-a/docs/designs/
```

2. **worktree 再作成:**
```bash
# 未着手のタスクが多い場合
phantom delete chain-a
phantom create chain-a
```

3. **Git で同期（コミット済みの場合）:**
```bash
# chain-a worktree で
cd .git/phantom/worktrees/chain-a
git pull origin main
```

**ベストプラクティス:**
- 設計書・計画書は `/task-planner` 前に確定させる
- 途中で大きな変更がある場合は `/status --shared` で進捗を確認してから判断

### Phantom の利点

```
通常の git worktree:
/project/
/project-chain-a/  ← ルートディレクトリが散らかる
/project-chain-b/

Phantom:
/project/
└── .git/phantom/worktrees/  ← 隠蔽ディレクトリに格納
    ├── chain-a/
    │   ├── docs/designs/  ← copyFiles
    │   ├── docs/plans/    ← copyFiles
    │   ├── .claude/workflow-config.yml  ← copyFiles
    │   └── node_modules/  ← postCreate
    └── chain-b/
        └── ...
```

---

### 手動モード（terminal: manual）

複数ターミナル/ウィンドウを自分で立ち上げる方式。

**ターミナル 1（現在）:**
```bash
# worktree 作成（copyFiles により設計書等が自動コピー）
phantom create chain-a
phantom create chain-b

# Chain A を担当（このターミナル）
phantom shell chain-a
claude
```

**ターミナル 2（新規立ち上げ）:**
```bash
cd /path/to/project
phantom shell chain-b
claude
```

**または phantom ai で一発起動:**
```bash
phantom ai chain-a  # ターミナル 1
phantom ai chain-b  # ターミナル 2（別ウィンドウで）
```

---

### tmux モード（terminal: tmux）

1ターミナル内でペイン分割して並列作業。

```bash
# Chain A: worktree 作成（現在のペイン）
phantom create chain-a

# Chain B: worktree 作成 + tmux ペイン分割
phantom create chain-b --tmux-vertical
# または --tmux-horizontal で横分割
```

**結果:**
```
┌─────────────────────────────────┐
│ Chain A                         │
│ $ claude                        │
│                                 │
├─────────────────────────────────┤
│ Chain B                         │
│ $ claude                        │
│                                 │
└─────────────────────────────────┘
```

**既存 worktree を tmux で開く:**
```bash
phantom shell chain-a           # 現在のペイン
phantom shell chain-b --tmux-v  # 新しいペインで開く
```

**tmux レイアウトオプション:**
| オプション | 短縮形 | 効果 |
|-----------|--------|------|
| `--tmux` | - | 新しいウィンドウ |
| `--tmux-vertical` | `--tmux-v` | 縦分割（上下） |
| `--tmux-horizontal` | `--tmux-h` | 横分割（左右） |

---

### 各ターミナル/ペインでの作業

各セッション（Claude Code）は独立して動作：

| セッション | Worktree | 担当タスク | 場所 |
|-----------|----------|-----------|------|
| 1 | chain-a | Task 1, 2, 3 | `.git/phantom/worktrees/chain-a/` |
| 2 | chain-b | Task 4, 5, 6 | `.git/phantom/worktrees/chain-b/` |

### ⚠️ Context Loss Prevention

worktree 切り替え後は必ず現在地を確認：

```bash
# 切り替え後の確認（必須）
pwd
git branch --show-current
```

## State Update

### Sequential Strategy

```yaml
# .claude/workflow-state.yml
feature: user-auth
phase: task-planner
strategy: sequential
tasks:
  - id: 1
    name: User モデル作成
    status: pending
  - id: 2
    name: パスワードハッシュ化
    status: pending
    depends_on: [1]
  # ...
```

### Parallel Strategy

ローカル状態に加えて、共有進捗ファイルを作成：

```yaml
# .claude/workflow-state.yml（各 worktree: .git/phantom/worktrees/chain-a/ 等）
feature: user-auth
phase: task-planner
strategy: parallel
group: chain-a  # このworktreeの担当グループ
main_worktree: /path/to/project
tasks:
  - id: 1
    name: User モデル作成
    status: pending
  - id: 2
    name: パスワードハッシュ化
    status: pending
  - id: 3
    name: JWT生成
    status: pending
```

```yaml
# .claude/shared-progress.yml（main worktree のみ）
feature: user-auth
created_at: 2025-01-31T14:00:00Z
updated_at: 2025-01-31T14:00:00Z
main_worktree: /path/to/project
groups:
  chain-a:
    worktree: .git/phantom/worktrees/chain-a
    tasks:
      - id: 1
        name: User モデル作成
        status: pending
      - id: 2
        name: パスワードハッシュ化
        status: pending
      - id: 3
        name: JWT生成
        status: pending
  chain-b:
    worktree: .git/phantom/worktrees/chain-b
    tasks:
      - id: 4
        name: 認証サービス
        status: pending
        depends_on: [2]
      - id: 5
        name: ログインAPI
        status: pending
      - id: 6
        name: E2Eテスト
        status: pending
        depends_on: [4, 5]
```

## Completion

### Sequential（デフォルト）

```
実行戦略: Sequential（単一ターミナル）

タスク実行順序:
1. User モデル作成
2. パスワードハッシュ化
3. JWT生成
4. 認証サービス
5. ログインAPI

次のステップ:
→ /develop で実装を開始します。
```

### Parallel（手動モード）

```
実行戦略: Parallel（手動 - 複数ターミナル）

グループ構成:
- Chain A: Task 1, 2, 3
- Chain B: Task 4, 5, 6

worktree を作成しました（.git/phantom/worktrees/ 内）:
- chain-a
- chain-b

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
⚠️ 次の手順:

【このターミナル（Chain A 担当）】
$ phantom shell chain-a
$ claude
→ /develop で Task 1, 2, 3 を実行

【新しいターミナルを立ち上げ（Chain B 担当）】
$ cd /path/to/project
$ phantom shell chain-b
$ claude
→ /develop で Task 4, 5, 6 を実行

※ または phantom ai で一発起動:
$ phantom ai chain-a
$ phantom ai chain-b  # 別ターミナルで
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

全グループ完了後:
→ main worktree に戻り /cleanup

確認:
$ phantom list  # worktree 一覧
$ /status --shared  # 全体進捗
```

### Parallel（tmux モード）

```
実行戦略: Parallel（tmux - ペイン分割）

グループ構成:
- Chain A: Task 1, 2, 3
- Chain B: Task 4, 5, 6

worktree を作成し、tmux ペインを分割しました:

┌─────────────────────────────────┐
│ Chain A (.git/phantom/worktrees/chain-a/) │
│ $ claude                        │
│ → /develop で Task 1, 2, 3      │
├─────────────────────────────────┤
│ Chain B (.git/phantom/worktrees/chain-b/) │
│ $ claude                        │
│ → /develop で Task 4, 5, 6      │
└─────────────────────────────────┘

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
💡 tmux 操作:
- ペイン切り替え: Ctrl+b → 矢印キー
- ペイン一覧: Ctrl+b → w
- ペイン最大化: Ctrl+b → z（再度押すと戻る）
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

全グループ完了後:
→ main worktree に戻り /cleanup

確認:
$ phantom list  # worktree 一覧
$ /status --shared  # 全体進捗
```

## Related Skills

- **plan**: 実装計画（前提）
- **develop**: タスク実行（次のステップ）
- **status**: 進捗確認
