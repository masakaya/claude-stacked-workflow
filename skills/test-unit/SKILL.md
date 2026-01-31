---
name: test-unit
description: ユニットテストのみを実行する。
triggers:
  - "/test:unit"
  - "ユニットテストを実行"
---

# Test: Unit

ユニットテストのみを実行するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the test-unit skill to run unit tests."

## Definition

| 対象 | スコープ | 例 |
|------|---------|-----|
| バックエンド | function, class単位 | `UserService.authenticate()` |
| フロントエンド | function, 単一コンポーネント | `<Button />`, `formatDate()` |

特徴:
- 外部依存は全てモック
- DBアクセスなし
- API呼び出しなし
- 高速実行（数秒）

## Execute

```bash
# workflow-config.yml から取得
${config.test.unit}
# 例: pnpm test:unit, pytest tests/unit/, go test -short ./...
```

## Common Tools

| 言語/FW | ツール |
|---------|--------|
| JS/TS | Vitest, Jest |
| React | React Testing Library |
| Python | pytest |
| Go | go test |
| Rust | cargo test |

## Report

```
## ユニットテスト結果: ✅ PASS

42 tests passed in 2.3s

### カバレッジ（対象ファイル）
- src/models/user.py: 95%
- src/services/auth.py: 88%
```

## Related Skills

- **test**: 全テスト
- **test-integration**: 統合テスト
- **test-e2e**: E2Eテスト
- **test-coverage**: カバレッジ
- **test-add**: テスト追加
