---
name: test-coverage
description: テストカバレッジを計測し、レポートを生成する。
triggers:
  - "/test:coverage"
  - "カバレッジを確認"
  - "テストカバレッジ"
---

# Test: Coverage

テストカバレッジを計測し、レポートを生成するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the test-coverage skill to measure test coverage."

## Execute

```bash
# workflow-config.yml から取得
${config.test.coverage}
# 例: pnpm test:coverage, pytest --cov, go test -cover ./...
```

## Common Tools

| 言語 | ツール |
|------|--------|
| JS/TS | c8, istanbul, vitest --coverage |
| Python | coverage.py, pytest-cov |
| Go | go test -cover |
| Rust | cargo tarpaulin |

## Report

```
## カバレッジレポート

### サマリー
| Metric | Coverage |
|--------|----------|
| Lines | 85.2% |
| Branches | 78.4% |
| Functions | 92.1% |
| Statements | 84.8% |

### ファイル別
| File | Lines | Branches |
|------|-------|----------|
| src/models/user.py | 95% | 88% |
| src/services/auth.py | 88% | 72% |
| src/routes/login.py | 72% | 65% | ⚠️

### 改善が必要
- `src/routes/login.py` のカバレッジが低い
  - エラーハンドリングのテストが不足
  - 追加推奨: test_login_invalid_credentials
```

## Threshold Check

```bash
# カバレッジ閾値チェック（例: 80%以上）
pnpm test:coverage --coverage-threshold 80
```

## Uncovered Lines

```bash
# HTMLレポート生成
pnpm test:coverage --reporter=html
open coverage/index.html
```

## Related Skills

- **test**: 全テスト
- **test-unit**: ユニットテスト
- **test-integration**: 統合テスト
- **test-e2e**: E2Eテスト
