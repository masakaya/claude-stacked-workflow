---
name: develop
description: タスクを順次実行し、Stacked PRsを作成する。TDDで実装を進める。
triggers:
  - "/develop"
  - "実装を開始"
  - "stacked PRで実行"
  - "開発を進めて"
---

# Develop

タスクを順次実行し、Stacked PRsを作成するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the develop skill to implement tasks and create stacked PRs."

## Prerequisites

- `/task-planner` 完了済み

```bash
cat .claude/workflow-state.yml
# phase: task-planner
# strategy: sequential | parallel
```

## Shared Progress (Parallel Strategy)

Parallel Strategy の場合、複数ターミナル間で進捗を共有する。

### 共有ファイルの場所

```
/project/
├── .claude/shared-progress.yml  ← 全 worktree から参照・更新
│
└── .git/phantom/worktrees/  ← Phantom が管理
    ├── chain-a/
    │   └── .claude/workflow-state.yml  ← Chain A のローカル状態
    │
    └── chain-b/
        └── .claude/workflow-state.yml  ← Chain B のローカル状態
```

### shared-progress.yml 形式

```yaml
# main worktree の .claude/shared-progress.yml
feature: user-auth
updated_at: 2025-01-31T14:30:00Z
main_worktree: /path/to/project
groups:
  chain-a:
    worktree: .git/phantom/worktrees/chain-a
    tasks:
      - id: 1
        name: User モデル作成
        status: done
        pr_number: 123
      - id: 2
        name: パスワードハッシュ化
        status: in_progress
      - id: 3
        name: JWT生成
        status: pending
  chain-b:
    worktree: .git/phantom/worktrees/chain-b
    tasks:
      - id: 4
        name: 認証サービス
        status: pending
        depends_on: [2]  # Task 2 に依存
      - id: 5
        name: ログインAPI
        status: pending
      - id: 6
        name: E2Eテスト
        status: pending
```

### 共有ファイルの更新タイミング

- 各タスク完了時
- 各タスク開始時
- `/status --shared` 実行時

### 共有ファイルの更新方法（ロック機構）

同時書き込みを防ぐため、`hooks/shared-progress/update-shared-progress.sh` を使用：

```bash
# タスク開始時
./hooks/shared-progress/update-shared-progress.sh start <task_id>

# タスク完了時
./hooks/shared-progress/update-shared-progress.sh complete <task_id> --pr <pr_number>

# 進捗確認
./hooks/shared-progress/update-shared-progress.sh status
```

**ロック機構の動作:**
1. `mkdir` アトミック操作でロック取得
2. 最大30秒待機（自動リトライ）
3. 更新処理
4. ロック解放
5. stale lock（プロセス終了済み/5分経過）は自動クリーンアップ

**ロック競合時の出力例:**
```
🔒 ロック取得中...
   待機中... (10/30秒)
✅ ロック取得成功
📝 Task 2 を 'done' に更新中...
✅ Task 2 を 'done' に更新しました

💡 実行可能になったタスク:
   - Task 4（認証サービス）← chain-b

🔓 ロック解放
```

## Dependency Check (Parallel Strategy)

/develop 開始時に依存タスクの完了をチェック。

### チェックフロー

```
/develop
    ↓
1. shared-progress.yml を読み込み
2. 次のタスクの depends_on を確認
3. 依存タスクが全て done か？
    ├─→ YES: 実行開始
    └─→ NO: 待機オプションを提示
```

### 依存未完了時の出力

```
依存タスクを確認中...

⚠️ Task 4（認証サービス）は以下のタスクに依存しています:
  - Task 2（パスワードハッシュ化）: 🔄 in_progress（Chain A）

オプション:
1. Task 2 完了まで待機（他のターミナルで作業中）
2. 依存のない Task 5（ログインAPI）から開始
3. 依存を無視して Task 4 を開始（非推奨）

どれで進めますか？
```

### 依存完了時の出力

```
依存タスクを確認中...

✅ Task 4 の依存タスクは全て完了しています:
  - Task 2（パスワードハッシュ化）: ✅ done（PR #124）

Task 4（認証サービス）を開始します。
```

## Parallel Task Notification

タスク完了時に、他のターミナルで実行可能になったタスクを通知。

### 通知の出力

```
✅ Task 2（パスワードハッシュ化）完了

shared-progress.yml を更新しました。

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
💡 他のターミナルで実行可能になったタスク:
  - Task 4（認証サービス）← Task 2 の依存が解消

Chain B のターミナルで /develop を実行できます。
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

次のタスク: Task 3（JWT生成）を開始します。
```

### 全タスク完了通知

自分のグループのタスクが全て完了した場合：

```
✅ Chain A の全タスクが完了しました！

このターミナルでの作業:
- Task 1: ✅ done (PR #123)
- Task 2: ✅ done (PR #124)
- Task 3: ✅ done (PR #125)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📊 全体の進捗:
  - Chain A: 3/3 ✅ 完了
  - Chain B: 1/3 🔄 作業中

⏳ Chain B の完了を待っています。
   完了後、main worktree で /cleanup を実行してください。
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

## Workflow

### Sequential Strategy

```
FOR each task:
    0. ⚠️ 現在地確認（pwd, git branch）
    1. タスク開始宣言
    2. TDD実行
       - 🔴 RED: テスト作成
       - 🟢 GREEN: 実装
       - 🔵 REFACTOR: リファクタリング
    3. コミット（amend可能な形式）
    4. git spr update（PR作成/更新）
    5. タスク完了 + checkpoint
```

### Parallel Strategy

```
/develop 開始時:
    1. shared-progress.yml を読み込み
    2. 依存タスクのチェック
       ├─→ 依存完了: 次のタスク開始
       └─→ 依存未完了: オプション提示

FOR each task in current_group:
    0. ⚠️ 現在地確認（pwd, git branch）
    1. 依存チェック（Parallel 時）
    2. タスク開始宣言
    3. 🔒 shared-progress.yml 更新（ロック取得）
       → ./hooks/shared-progress/update-shared-progress.sh start <task_id>
    4. TDD実行
    5. コミット（amend可能な形式）
    6. git spr update（PR作成/更新）
    7. タスク完了
    8. 🔒 shared-progress.yml 更新（ロック取得）
       → ./hooks/shared-progress/update-shared-progress.sh complete <task_id> --pr <pr_number>
    9. 新たに実行可能になったタスクを通知（自動）
    10. checkpoint
```

## ⚠️ Context Verification

各タスク開始前に必ず確認:

```bash
# 現在地確認（必須）
pwd
git branch --show-current
git status
```

worktreeが期待と異なる場合は停止して確認。

## TDD Cycle

### 🔴 RED: テスト作成

```bash
# テストファイル作成
# テスト実行 → 失敗することを確認
# ※コマンドは workflow-config.yml から取得
${config.test.unit} -- --filter="test_name"
```

### 🟢 GREEN: 最小限の実装

```bash
# 実装
# テスト実行 → 成功することを確認
${config.test.unit} -- --filter="test_name"
```

### 🔵 REFACTOR: リファクタリング

```bash
# コード改善
# テスト実行 → 成功が維持されることを確認
${config.test.unit}
```

**Note**: テストコマンドは `.claude/workflow-config.yml` の `test` セクションから取得。

## Commit Strategy

### spr用コミット形式

```bash
# 1タスク = 1コミット
git add .
git commit -m "feat: implement user model

- Add User class with validation
- Add password hashing
- Add unit tests"

# 修正が必要な場合は amend
git add .
git amend  # spr提供のコマンド
```

## PR Creation

### Stacked PRs作成

```bash
# PRを作成/更新
git spr update

# ステータス確認
git spr status
```

### ⚠️ spr 失敗時のエスカレーション

`git spr update` が失敗した場合:

```
⚠️ git spr update が失敗しました。

エラー内容:
[エラーメッセージ]

自動リカバリーを試みません。以下の対応をお願いします:

1. リベース競合の場合:
   $ git rebase --abort
   $ git spr status
   
2. 認証エラーの場合:
   $ gh auth status
   
3. その他のエラー:
   手動での確認が必要です。

続行しますか、それとも /abort で中断しますか？
```

**重要**: リベース失敗時に自動で `git rebase --continue` を繰り返さない。3回失敗したら人間にエスカレーション。

### PR説明文

```markdown
## Summary
[タスクの概要]

## Changes
- [変更点1]
- [変更点2]

## Testing
- [ ] Unit tests added
- [ ] All tests passing

## Related
- Design: docs/plans/...-design.md
- Plan: docs/plans/...-plan.md
```

## State Update

各タスク完了後:

### ローカル状態（workflow-state.yml）

```yaml
# .claude/workflow-state.yml
tasks:
  - id: 1
    name: User モデル作成
    status: done        # pending → in_progress → done
    pr_number: 123
  - id: 2
    name: パスワードハッシュ化
    status: in_progress
```

### 共有状態（Parallel 時のみ）

```bash
# main worktree の shared-progress.yml を更新
MAIN_WORKTREE=$(git worktree list | grep -E '\(bare\)|main|master' | head -1 | awk '{print $1}')
# または設定ファイルから取得

# 更新
cat >> "${MAIN_WORKTREE}/.claude/shared-progress.yml" << EOF
# ... 更新内容
EOF
```

### 自動 Checkpoint

各タスク完了時に自動で checkpoint を実行し、状態を保存する。
これにより `/abort` で直前のタスク完了時点に戻ることが可能。

## Progress Report

```
## 進捗レポート

### 完了タスク
✅ Task 1: User モデル作成 (PR #123)
✅ Task 2: パスワードハッシュ化 (PR #124)

### 進行中
🔄 Task 3: JWT生成

### 残り
⏳ Task 4: 認証サービス
⏳ Task 5: ログインAPI

### PRステータス
$ git spr status
```

## Completion

```
全タスクの実装が完了しました。

作成されたPRs:
- #123: feat: implement user model
- #124: feat: add password hashing
- #125: feat: implement JWT service
- #126: feat: create auth service
- #127: feat: add login API

次のステップ:
1. `/test` - 全テスト実行
2. `/review` - 自己レビュー
3. `/status` - 進捗確認

PRがレビュー待ちです。
```

## Interrupt & Resume

### 中断

作業中に中断する場合:
- 現在のタスクをコミット（WIP可）
- 状態ファイルは自動保存

### 再開

```
/develop
```

→ pending タスクから再開

## Related Skills

- **task-planner**: 実行戦略（前提）
- **test**: テスト実行（次のステップ）
- **review**: 自己レビュー
- **status**: 進捗確認
