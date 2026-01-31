---
name: hotfix
description: 緊急バグ修正用の特急レーン。design/planをスキップし、最小限の修正を迅速に行う。
triggers:
  - "/hotfix"
  - "緊急修正"
  - "ホットフィックス"
---

# Hotfix

緊急バグ修正用の特急レーン。design/plan をスキップして最小限の修正を迅速に行う。

## Usage

```
/hotfix <バグ内容またはIssue>
/hotfix ログインできないバグを修正
/hotfix #456
/hotfix https://github.com/owner/repo/issues/789
```

## Announcement

スキル発動時に宣言:
> "I'm using the hotfix skill for urgent fix: $ARGUMENTS. Skipping design/plan phases."

## ⚠️ Arguments Required

引数が指定されていない場合:
```
❌ 引数が必要です。

使用例:
  /hotfix ログインできないバグ
  /hotfix #456
  /hotfix https://github.com/owner/repo/issues/789

何を修正しますか？
```

## When to Use

| 状況 | 使用 |
|------|------|
| 本番で発生している緊急バグ | ✅ /hotfix |
| セキュリティ脆弱性の緊急対応 | ✅ /hotfix |
| 軽微なtypo修正 | ✅ /hotfix |
| 新機能追加 | ❌ /design |
| 複雑なバグ（原因不明） | ❌ /reverse |
| リファクタリング | ❌ /reverse |

## Workflow

```
1. 対象の特定
   - Issue URL → gh issue view
   - バグ内容 → 関連コード検索
   
2. 影響範囲の確認（最小限）
   - 修正対象ファイル
   - 既存テストの確認
   
3. 修正実行
   - 最小限の変更
   - テスト追加（必須）
   
4. PR作成
   - hotfix/ ブランチ
   - 単一コミット
   
5. 即座にレビュー依頼
```

## Simplified Process

通常フロー vs Hotfix:

| フェーズ | 通常 | Hotfix |
|---------|------|--------|
| setup | ✅ | ✅（必要なら） |
| design/reverse | ✅ | ⏭️ スキップ |
| plan | ✅ | ⏭️ スキップ |
| task-planner | ✅ | ⏭️ スキップ |
| develop | ✅ | ✅（簡略化） |
| test | ✅ | ✅（対象のみ） |
| review | ✅ | ✅（簡略化） |
| fix | ✅ | ✅ |
| cleanup | ✅ | ✅ |

## Execution

### 1. 対象特定

```bash
# Issue詳細を取得
gh issue view $ARGUMENTS

# 関連コード検索
grep -rn "error keyword" --include="*.py" .
```

### 2. ブランチ作成

```bash
# hotfix専用ブランチ
git checkout -b hotfix/<issue-number>-<short-description>
# 例: hotfix/456-login-fix
```

### 3. 修正（最小限）

```
⚠️ Hotfix のルール:
- 修正は最小限に留める
- 関連しない変更を含めない
- テストは必ず追加する
```

### 4. コミット

```bash
git add .
git commit -m "fix: <簡潔な説明>

Fixes #<issue-number>"
```

### 5. PR作成

```bash
# 通常のPR（sprは使わない）
gh pr create --title "fix: <説明>" --body "
## 概要
緊急バグ修正

## 修正内容
- 

## テスト
- [ ] ユニットテスト追加
- [ ] 既存テスト通過

Fixes #<issue-number>
"
```

## State Update

```yaml
# .claude/workflow-state.yml
feature: hotfix-456
phase: hotfix
source: hotfix
issue: "#456"
```

## Report

```
## Hotfix 完了

### 対象
Issue: #456 - ログインできないバグ

### 修正内容
- `src/services/auth.py:42` - トークン検証ロジック修正

### テスト
- ✅ test_login_with_expired_token 追加
- ✅ 既存テスト通過

### PR
#789: fix: トークン検証のバグを修正

### 次のステップ
1. レビュー依頼済み
2. Approve後 → マージ
3. 本番デプロイ
```

## Constraints

Hotfix では以下を**禁止**:

- ❌ 複数ファイルにまたがる大規模変更
- ❌ リファクタリング
- ❌ 新機能追加
- ❌ 「ついでに」の修正

違反を検出した場合:
```
⚠️ この修正は Hotfix の範囲を超えています。

理由: 5ファイル以上の変更が検出されました

提案:
- /reverse を使用して適切に分析・計画してください
- または、修正範囲を最小限に絞ってください
```

## Related Skills

- **reverse**: 複雑なバグの分析（Hotfix不適切な場合）
- **cleanup**: マージ・完了
- **status**: 進捗確認
