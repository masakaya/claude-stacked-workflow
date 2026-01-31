---
name: test
description: 全テストを実行し、結果を報告する。
triggers:
  - "/test"
  - "テストを実行"
  - "全テスト"
---

# Test

全テストを実行し、結果を報告するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the test skill to run all tests."

## Prerequisites

```bash
cat .claude/workflow-config.yml
# test:
#   runner: pnpm
#   all: "pnpm test"
```

## Execute

```bash
# 設定からコマンドを取得して実行
${config.test.all}
# 例: pnpm test, pytest, go test ./...
```

**Note**: コマンドは `.claude/workflow-config.yml` から取得。

## Report

### 成功時

```
## テスト結果: ✅ PASS

全テスト通過しました。

- Unit: 42 passed
- Integration: 12 passed
- E2E: 8 passed

実行時間: 45.3s

### 次のステップ
`/review` で自己レビューを実行
```

### 失敗時

```
## テスト結果: ❌ FAIL

### 失敗したテスト
- tests/test_user.py::test_email_validation
  AssertionError: Expected valid email

### 原因分析
email validation のロジックに問題がある可能性。
`src/models/user.py` の `validate_email` を確認。

### 次のステップ
`/fix` で修正を実行
```

## Sub-commands

| コマンド | 説明 |
|----------|------|
| `/test:unit` | ユニットテストのみ |
| `/test:integration` | 統合テストのみ |
| `/test:e2e` | E2Eテストのみ |
| `/test:coverage` | カバレッジレポート |

## Related Skills

- **develop**: 開発（前提）
- **test-unit**: ユニットテスト
- **test-integration**: 統合テスト
- **test-e2e**: E2Eテスト
- **test-coverage**: カバレッジ
- **review**: 自己レビュー（次のステップ）
