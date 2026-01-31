---
name: test-e2e
description: E2Eテストのみを実行する。
triggers:
  - "/test:e2e"
  - "E2Eテストを実行"
  - "エンドツーエンドテスト"
---

# Test: E2E

E2E（エンドツーエンド）テストのみを実行するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the test-e2e skill to run end-to-end tests."

## Definition

フロントエンドからバックエンドまで、実際の通信を通してテスト。

```
[Browser] → [Frontend] → [Backend API] → [Database]
    ↑                                         |
    └─────────── Response ←──────────────────┘
```

| 項目 | 内容 |
|------|------|
| スコープ | ユーザーシナリオ全体 |
| 通信 | 実際のAPI通信（モックなし） |
| 環境 | 本番に近い環境（staging等） |
| 実行時間 | 長い（数分） |

### Unit / Integration / E2E の違い

| レベル | Backend | Frontend | 通信 |
|--------|---------|----------|------|
| Unit | function/class | component/function | なし |
| Integration | API単位 | ページ単位 | モック |
| **E2E** | - | **全体** | **実通信** |

## Execute

```bash
# workflow-config.yml から取得
${config.test.e2e}
# 例: pnpm test:e2e, playwright test, cypress run
```

## Common Tools

| ツール | 特徴 |
|--------|------|
| Playwright | 高速、複数ブラウザ、公式MCP有 |
| Cypress | 豊富なUI、デバッグしやすい |

## Examples

### Playwright

```typescript
// tests/e2e/auth.spec.ts
import { test, expect } from '@playwright/test'

test.describe('Authentication Flow', () => {
  test('user can login and see dashboard', async ({ page }) => {
    // Navigate to login page
    await page.goto('/login')

    // Fill credentials
    await page.fill('[name="username"]', 'testuser')
    await page.fill('[name="password"]', 'password123')
    
    // Submit
    await page.click('button[type="submit"]')

    // Verify redirect to dashboard
    await expect(page).toHaveURL('/dashboard')
    await expect(page.locator('h1')).toContainText('Welcome')
  })

  test('invalid credentials show error', async ({ page }) => {
    await page.goto('/login')
    await page.fill('[name="username"]', 'wrong')
    await page.fill('[name="password"]', 'wrong')
    await page.click('button[type="submit"]')

    await expect(page.locator('.error')).toContainText('Invalid credentials')
  })
})
```

## Report

```
## E2Eテスト結果: ✅ PASS

8 tests passed in 45.3s

### シナリオ
✅ User registration flow
✅ Login/logout flow
✅ Password reset flow
✅ Profile update flow

### 環境
- Browser: Chromium
- Base URL: http://localhost:3000
- Backend: http://localhost:8000
```

## Debugging

失敗時:

```bash
# スクリーンショット確認
ls test-results/

# トレース確認（Playwright）
pnpm playwright show-trace trace.zip

# ヘッドフルモード（ブラウザ表示）
pnpm test:e2e --headed

# 特定テストのみ
pnpm test:e2e --grep "login"
```

## MCP Integration

Playwright MCPを使用すると、E2Eテストの作成・デバッグが容易に:

```
# MCPでブラウザ操作しながらテスト作成
Playwright MCP → 操作を記録 → テストコード生成
```

## Related Skills

- **test**: 全テスト
- **test-unit**: ユニットテスト
- **test-integration**: 統合テスト
- **test-coverage**: カバレッジ
- **test-add**: テスト追加
