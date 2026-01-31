---
name: fix
description: 指定したPRのレビュー指摘（人間/AI/CI）に対応してコード修正を行う。PR番号を引数で指定する。
triggers:
  - "/fix"
  - "レビュー対応"
  - "指摘を修正"
  - "コメントに対応"
---

# Fix

PR #$ARGUMENTS のレビュー指摘に対応してコード修正を行うスキル。

## Usage

```
/fix 123      → PR #123 の指摘に対応
/fix 124      → PR #124 の指摘に対応
/fix          → 現在のworktreeのPR一覧から選択
```

## Arguments

### PR番号指定（推奨）

```
/fix 123
```

直接対象PRを指定。

### 省略時（PR一覧表示）

```
/fix

現在のworktreeに紐づくPRs:
  1. PR #123 - feat: user model [✅ Approved]
  2. PR #124 - feat: password hash [⚠️ Changes Requested]
  3. PR #125 - feat: JWT [🔄 Review pending]

どのPRを修正しますか？ (番号 or PR#)
> 2

→ PR #124 の指摘に対応します。
```

### PR一覧の取得

```bash
# 現在のブランチを確認
git branch --show-current

# このworktreeに紐づくPRを取得
git spr status
```

## Announcement

スキル発動時に宣言:
> "I'm using the fix skill to address review comments on PR #$ARGUMENTS."

## Input Sources

対応するコメントの種類:

| ソース | 内容 |
|--------|------|
| **人間レビュアー** | コードレビューでの指摘 |
| **自己レビュー** | `/review` での指摘 |
| **reviewdog** | CI/CDでの静的解析結果 |
| **その他CI** | lint、test、security scan等 |

## Workflow

```
1. 指定PRのコメント取得
   $ gh pr view $ARGUMENTS --comments
   $ gh pr reviews $ARGUMENTS
   
2. 指摘への対応
   FOR each comment:
     a. 指摘内容を理解
     b. 修正方針を決定
     c. コードを修正
     d. テスト実行・確認
     
3. コミット修正
   $ git add .
   $ git amend
   
4. PR更新
   $ git spr update
```

## Comment Retrieval

```bash
# PR #$ARGUMENTS のコメントを確認
gh pr view $ARGUMENTS --comments

# レビューコメントを確認
gh pr reviews $ARGUMENTS
```

## Fix Process

### 指摘の分類

| 種類 | 対応 |
|------|------|
| **Must Fix** | 必ず修正 |
| **Should Fix** | 修正推奨 |
| **Nit** | 任意（今回は見送りも可） |
| **Question** | 回答をコメントで返す |

### コード修正

```bash
# 修正を実施
# ...コード編集...

# テスト確認
pnpm test:unit

# 該当コミットを修正
git add .
git amend  # 該当コミットを選択

# PR更新
git spr update
```

### コメントへの返信

```bash
# 修正完了を報告
gh pr comment $ARGUMENTS --body "Fixed in latest commit:
- ✅ Added password minimum length validation
- ✅ Added error handling for edge cases"
```

## State Update

```yaml
# .claude/workflow-state.yml
phase: fix
current_pr: $ARGUMENTS
fix_iterations: 1  # 修正回数
```

## Report

```
## レビュー対応完了

### 対象PR
PR #$ARGUMENTS

### 対応した指摘
- ✅ パスワード最小長チェック追加
- ✅ エラーハンドリング追加
- ✅ typo修正

### PR更新
$ git spr update

### 次のステップ
1. レビュー再確認待ち
2. Approve後 → `/cleanup` でマージ
```

## 自動 Checkpoint

修正完了・PR更新時に自動で checkpoint を実行し、状態を保存する。
これにより `/abort` で修正開始前の状態に戻ることが可能。

## Related Skills

- **review**: 自己レビュー（前提）
- **test**: テスト実行
- **cleanup**: マージ・クリーンアップ（次のステップ）
- **status**: 進捗確認
