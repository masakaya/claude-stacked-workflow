---
name: review
description: 自己レビューを実施し、問題点を洗い出してGitHubコメントに記録する。修正は行わない。
triggers:
  - "/review"
  - "自己レビュー"
  - "コードレビューして"
---

# Review

自己レビューを実施し、問題点を洗い出すスキル。**修正は行わず、指摘の記録のみ**。

## Announcement

スキル発動時に宣言:
> "I'm using the review skill to identify issues. I will NOT fix them - use /fix <PR番号> for that."

## Prerequisites

- `/develop` 完了済み
- PRが作成されている

```bash
git spr status
```

## Workflow

```
1. PR差分を取得
2. レビュー観点でチェック
3. 問題点をGitHubコメントとして記録
4. レポート出力

※ 修正は行わない → /fix <PR番号> で対応
```

## Review Checklist

### コード品質

- [ ] 命名は適切か
- [ ] 関数は単一責任か
- [ ] 重複コードはないか
- [ ] マジックナンバーはないか

### セキュリティ

- [ ] 入力バリデーションは適切か
- [ ] SQLインジェクション対策
- [ ] XSS対策
- [ ] 機密情報のハードコードはないか

### パフォーマンス

- [ ] N+1クエリはないか
- [ ] 不要なループはないか
- [ ] メモリリークの可能性はないか

### テスト

- [ ] テストカバレッジは十分か
- [ ] エッジケースはテストされているか
- [ ] テストは独立しているか

## Execution

### PR差分取得

```bash
# 各PRの差分を確認
gh pr diff <PR番号>
```

### 問題点の記録

問題を発見した場合、GitHubコメントとして記録:

```bash
gh pr comment <PR番号> --body "## 自己レビュー指摘

### 問題点
- [ ] `src/services/auth.py:42` - エラーハンドリングが不足
- [ ] `src/models/user.py:15` - バリデーション追加推奨

### 提案
..."
```

## Report

```
## 自己レビュー結果

### PR #123: feat: implement user model
- ✅ コード品質: OK
- ⚠️ セキュリティ: 1件の指摘
  - パスワード最小長チェックを追加推奨
- ✅ パフォーマンス: OK
- ✅ テスト: OK

### PR #124: feat: add password hashing
- ✅ 全項目OK

### 次のステップ
指摘事項がある場合:
  → `/fix 123` で PR #123 の指摘を修正
  → `/fix 124` で PR #124 の指摘を修正

指摘事項がない場合:
  → レビュー待ち → `/cleanup` でマージ
```

## Future: AI Reviewer Integration

将来的にはCodex/Geminiに委譲可能な設計:

```yaml
# workflow-config.yml（将来）
review:
  provider: codex  # claude | codex | gemini
  auto_comment: true
```

## Related Skills

- **develop**: 開発（前提）
- **test**: テスト実行
- **fix**: 指摘修正（次のステップ） - `/fix <PR番号>` で指定PRを修正
- **cleanup**: マージ・クリーンアップ
