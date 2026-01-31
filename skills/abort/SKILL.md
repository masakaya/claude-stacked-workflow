---
name: abort
description: 現在の作業を中断し、安全な状態にロールバックする。設計ミス発覚時や作業の破棄に使用。
triggers:
  - "/abort"
  - "作業を中断"
  - "ロールバック"
  - "やり直したい"
---

# Abort

現在の作業を中断し、直近の checkpoint 状態にロールバックするスキル。

## Checkpoint について

`/abort` は直近の自動 checkpoint まで戻ります。

自動 checkpoint は以下のタイミングで作成されます：
- /design 完了時
- /reverse 完了時
- /plan 完了時
- /develop の各タスク完了時
- /fix 完了時
- /test:add 完了時

checkpoint がない場合は、PRをクローズして状態をリセットします。

## Usage

```
/abort              → 確認後、現在のworktreeを破棄
/abort --force      → 確認なしで即座に破棄
/abort --to-plan    → planフェーズに戻る
/abort --to-design  → design/reverseフェーズに戻る
```

## Announcement

スキル発動時に宣言:
> "I'm using the abort skill to safely rollback. This is a DESTRUCTIVE operation."

## ⚠️ Warning

このスキルは**破壊的操作**を含みます。実行前に必ず確認します。

## Workflow

```
1. 現在の状態確認
   - phase, feature, 未コミットの変更
   
2. ユーザーに確認
   - 何を破棄するか明示
   - --force でスキップ可能
   
3. ロールバック実行
   - 未プッシュのコミットを破棄
   - worktreeを削除（Parallel時）
   - PRをクローズ（必要に応じて）
   
4. 状態をリセット
   - workflow-state.yml を更新
```

## Confirmation

```
⚠️ 以下の作業を破棄します:

Feature: user-auth
Phase: develop
未コミットの変更: 3ファイル
作成済みPR: #123, #124（クローズされます）
Worktree: feature/auth-chain-a（削除されます）

本当に実行しますか？ (yes/no)
```

## Rollback Levels

### Level 1: 現在のタスクのみ破棄

```bash
# 未コミットの変更を破棄
git checkout -- .
git clean -fd
```

### Level 2: worktree を破棄（Parallel時）

```bash
# main worktree に移動
cd /path/to/main

# phantom で worktree を削除
phantom delete chain-a

# 確認
phantom list
```
```

### Level 3: PRをクローズ

```bash
# 作成済みPRをクローズ
gh pr close 123 --comment "Aborted: 設計見直しのため"
gh pr close 124 --comment "Aborted: 設計見直しのため"
```

## State Reset

### --to-plan

```yaml
# .claude/workflow-state.yml
feature: user-auth
phase: plan  # developからplanに戻る
tasks: []    # タスクをリセット
```

### --to-design

```yaml
# .claude/workflow-state.yml
feature: user-auth
phase: design  # または reverse
# design_doc/analysis_doc は保持
```

### 完全リセット

```yaml
# .claude/workflow-state.yml
feature: null
phase: setup
```

## Report

```
## Abort 完了

### 破棄した内容
- ❌ 未コミットの変更: 3ファイル
- ❌ PR #123, #124: クローズ
- ❌ Worktree: feature/auth-chain-a

### 現在の状態
- Phase: plan
- 次のアクション: `/plan` で計画を修正

### 保持された内容
- ✅ 設計書: docs/plans/...-design.md
```

## Escalation to Human

以下の場合は人間に確認を求めます:

```
⚠️ 以下の状況のため、自動ロールバックを中断しました:

- マージ済みPRが存在します（#122）
- リモートにプッシュ済みのコミットがあります

手動での対応が必要です。
```

## Related Skills

- **status**: 現在の状態確認
- **design**: 設計やり直し
- **plan**: 計画やり直し
