---
name: status
description: 現在の進捗状況を表示する。どのフェーズからでも呼び出し可能。--reconcile でstateと実態の乖離を検出・修正。--shared で全worktreeの進捗を表示。
triggers:
  - "/status"
  - "/status --reconcile"
  - "/status --shared"
  - "進捗を確認"
  - "状態を表示"
  - "今どこ？"
---

# Status

現在の進捗状況を表示するスキル。

## Usage

```
/status             → 現在の状態を表示
/status --reconcile → stateと実態の乖離を検出・修正（復旧時にも使用）
/status --shared    → 全worktreeの進捗を表示（Parallel時）
```

## Announcement

スキル発動時に宣言:
> "I'm using the status skill to show current progress."

--reconcile の場合:
> "I'm using the status skill to reconcile state with actual git/gh status."

--shared の場合:
> "I'm using the status skill to show shared progress across all worktrees."

## Workflow

```
1. 状態ファイル読み込み
2. PRステータス取得
3. レポート生成
```

## Shared Mode（--shared）

Parallel Strategy 時に全 worktree の進捗を表示。

### shared-progress.yml の読み込み

```bash
# main worktree の shared-progress.yml を取得
MAIN_WORKTREE=$(git worktree list | grep -E 'main|master' | head -1 | awk '{print $1}')
cat "${MAIN_WORKTREE}/.claude/shared-progress.yml"
```

### Shared Status Report

```
## 全体進捗（Parallel Strategy）

Feature: user-auth
最終更新: 2025-01-31 14:30:00

### Chain A（feature/auth-chain-a）
| Task | 名前 | 状態 | PR |
|------|------|------|-----|
| 1 | User モデル作成 | ✅ done | #123 |
| 2 | パスワードハッシュ化 | ✅ done | #124 |
| 3 | JWT生成 | 🔄 in_progress | - |

進捗: 2/3 (67%)

### Chain B（feature/auth-chain-b）
| Task | 名前 | 状態 | PR | 依存 |
|------|------|------|-----|------|
| 4 | 認証サービス | ⏳ pending | - | Task 2 ✅ |
| 5 | ログインAPI | ⏳ pending | - | - |
| 6 | E2Eテスト | ⏳ pending | - | - |

進捗: 0/3 (0%)

### 全体進捗
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Chain A: ████████░░ 67%
Chain B: ░░░░░░░░░░ 0%
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
合計: 2/6 タスク完了 (33%)

### 実行可能タスク
- Task 4（認証サービス）← 依存解消済み
- Task 5（ログインAPI）← 依存なし
```

## Status Check

```bash
# 状態ファイル確認
cat .claude/workflow-state.yml

# PRステータス確認
git spr status

# worktree確認（Parallel時）
git worktree list
```

## Report Format

```
## ワークフロー状態

### 基本情報
- Feature: user-auth
- Phase: develop
- Strategy: parallel

### タスク進捗
| # | タスク | ステータス | PR |
|---|--------|----------|-----|
| 1 | User モデル作成 | ✅ done | #123 |
| 2 | パスワードハッシュ化 | ✅ done | #124 |
| 3 | JWT生成 | 🔄 in_progress | - |
| 4 | 認証サービス | ⏳ pending | - |
| 5 | ログインAPI | ⏳ pending | - |

### PRステータス
$ git spr status
PR #123: ✅ Approved
PR #124: ⚠️ Changes Requested

### Worktrees（Parallel時）
- main: /path/to/project
- feature/auth-chain-a: /path/to/project-chain-a (current)
- feature/auth-chain-b: /path/to/project-chain-b

### 次のアクション
- 現在のタスク（Task 3）を完了させる
- PR #124 のレビュー指摘に対応 → `/fix`
```

## Phase Indicators

| Phase | 説明 | 次のアクション |
|-------|------|---------------|
| setup | 環境設定完了 | `/design` |
| design | 設計完了 | `/plan` |
| plan | 計画完了 | `/task-planner` |
| task-planner | 実行準備完了 | `/develop` |
| develop | 開発中 | 継続 or `/test` |
| test | テスト中 | `/review` |
| review | レビュー中 | `/fix` or `/cleanup` |
| fix | 修正中 | `/cleanup` |

## Quick Status

簡易表示:

```
📍 Phase: develop (3/5 tasks)
🔄 Current: Task 3 - JWT生成
📝 PRs: 2 created, 1 approved, 1 changes requested
```

## Reconcile Mode（--reconcile）

stateファイルと実態（git/gh）の乖離を検出・修正する。

**突然セッションが切れた場合の復旧にも使用。**

### いつ使うか

| 状況 | 使用 |
|------|------|
| **セッションが突然切れた** | ✅ |
| **ネットワーク断・クラッシュ後** | ✅ |
| 手動でPRをマージした | ✅ |
| 手動でworktreeを削除した | ✅ |
| gh上で直接PRをクローズした | ✅ |
| 別のツールでコミットした | ✅ |

### Reconcile Workflow

```
1. 直近の checkpoint を確認
   - .claude/sessions/ から最新を取得
   - 前回の作業状態を表示
   
2. 実態の取得
   - git status（未コミットの変更）
   - git log（直近のコミット）
   - git spr status（PRの実際の状態）
   - git worktree list（worktreeの実態）
   - gh pr list（PRの詳細）
   
3. stateとの比較
   - 各PR: state vs 実態
   - 各Task: state vs PR存在
   - 各Worktree: state vs 実態
   
4. 乖離のレポート + 復旧提案
   
5. ユーザー確認後、state更新
```

### 復旧時の追加チェック

突然切れた場合に特に重要な確認項目：

```bash
# 未コミットの変更
git status

# 途中のファイル（.orig, .bak など）
find . -name "*.orig" -o -name "*.bak"

# stash に残っている変更
git stash list

# 直近のコミット履歴
git log --oneline -10
```

### Reconcile Report（復旧モード）

```
## 状態復旧レポート

### 直近の Checkpoint
📁 .claude/sessions/2025-01-31-user-auth.md
   - 最終更新: 2時間前
   - Phase: develop
   - 完了タスク: 3/5

### 前回の作業状態
- Feature: user-auth
- 作業中タスク: Task 4 - 認証サービス
- 未コミット変更: 2ファイル

### Git 状態
$ git status
  modified: src/services/auth.py
  modified: tests/test_auth.py

$ git stash list
  stash@{0}: WIP on feature/auth: abc1234 feat: add jwt

### PR ステータス
| PR | state | 実態 | 差分 |
|----|-------|------|------|
| #123 | done | merged | ✅ OK |
| #124 | done | merged | ✅ OK |
| #125 | in_progress | open | ✅ OK |

---

### 復旧オプション

1. **未コミット変更を継続**
   → そのまま作業を継続

2. **stash を復元**
   → git stash pop

3. **checkpoint の状態に戻す**
   → 未コミット変更を破棄

どのオプションで進めますか？
```

## Related Skills

- 全スキルから呼び出し可能
