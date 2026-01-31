---
name: cleanup
description: PRをマージし、worktree削除、ブランチ整理を行う。
triggers:
  - "/cleanup"
  - "マージして"
  - "クリーンアップ"
  - "ブランチを完了"
---

# Cleanup

PRをマージし、worktree削除、ブランチ整理を行うスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the cleanup skill to merge PRs and clean up."

## Prerequisites

- 全PRがApproved
- CIが通っている

```bash
git spr status
# すべて ✅ Approved であること
```

## Workflow

```
1. マージ前確認
   - 全PRのステータス確認
   - CI結果確認
   
2. マージ実行
   $ git spr merge
   
3. worktree削除（Parallel時）
   $ phantom delete <worktree>
   または
   $ git worktree remove <path>
   
4. ローカルブランチ整理
   $ git branch -d <branch>
   
5. 状態リセット
```

## Pre-merge Check

```bash
# PRステータス確認
git spr status

# 期待する出力:
# PR #123: ✅ Approved, CI passed
# PR #124: ✅ Approved, CI passed
# PR #125: ✅ Approved, CI passed
```

## Merge

### spr merge

```bash
# Stacked PRsを順番にマージ
git spr merge

# 個別にマージする場合
git spr merge --count 1  # 最初の1つだけ
```

### マージ後の確認

```bash
# mainを更新
git checkout main
git pull

# マージされたことを確認
git log --oneline -10
```

## Worktree Cleanup

### Parallel開発の場合

**自動クリーンアップ（推奨）:**

```bash
# 削除対象を確認
./hooks/shared-progress/cleanup-parallel.sh --dry-run

# アーカイブして削除（推奨）
./hooks/shared-progress/cleanup-parallel.sh --archive
```

このスクリプトは以下を一括で実行:
1. 全 worktree を削除（`phantom delete`）
2. `shared-progress.yml` をアーカイブ
3. ロックファイルを削除
4. `workflow-state.yml` をリセット

**手動クリーンアップ:**

```bash
# worktree 一覧を確認
phantom list

# worktree を削除
phantom delete chain-a
phantom delete chain-b

# 確認
phantom list
```

### Parallel 後の shared-progress.yml

クリーンアップ時に `--archive` を指定すると、進捗ファイルが保存されます:

```
.claude/archive/
└── shared-progress-user-auth-20260131-143052.yml
```

後から振り返りたい場合に有用です。

## Branch Cleanup

```bash
# マージ済みブランチを削除
git branch -d feature/auth-chain-a
git branch -d feature/auth-chain-b

# リモートブランチも削除（GitHub設定でauto-delete推奨）
git push origin --delete feature/auth-chain-a
```

## State Reset

```yaml
# .claude/workflow-state.yml
feature: null
phase: setup
tasks: []
current_task: null
```

## Report

```
## クリーンアップ完了

### マージされたPRs
- ✅ #123: feat: implement user model
- ✅ #124: feat: add password hashing
- ✅ #125: feat: implement JWT service

### 削除されたworktrees
- feature/auth-chain-a
- feature/auth-chain-b

### 削除されたブランチ
- feature/auth-chain-a
- feature/auth-chain-b

### 状態
ワークフローをリセットしました。
新しい機能開発は `/design` から開始してください。
```

## Related Skills

- **fix**: レビュー対応（前提）
- **setup**: 環境設定
- **design**: 新しい機能の設計
- **status**: 進捗確認
