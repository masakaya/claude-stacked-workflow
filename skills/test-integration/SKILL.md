---
name: test-integration
description: 統合テストのみを実行する。
triggers:
  - "/test:integration"
  - "統合テストを実行"
---

# Test: Integration

統合テストのみを実行するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the test-integration skill to run integration tests."

## Definition

| 対象 | スコープ | 例 |
|------|---------|-----|
| バックエンド | API単位（エンドポイント） | `POST /api/auth/login` |
| フロントエンド | ページ単位（APIモック） | `<LoginPage />` 全体 |

### バックエンド

```
[テスト] → [API Endpoint] → [Service] → [Repository] → [TestDB]
```

- 実際のDBアクセス（テスト用DB）
- HTTPリクエスト/レスポンス検証
- 認証・認可フロー

### フロントエンド

```
[テスト] → [Page Component] → [子Components] → [MockAPI]
```

- 複数コンポーネントの連携
- APIはモック（MSW等）
- ユーザーインタラクション

## Execute

```bash
# workflow-config.yml から取得
${config.test.integration}
# 例: pnpm test:integration, pytest tests/integration/
```

## Common Tools

| 対象 | ツール |
|------|--------|
| Backend API | pytest + httpx, supertest |
| Frontend Page | React Testing Library + MSW |
| API Mock | MSW, nock, responses |

## Examples

### バックエンド（FastAPI）

```python
# tests/integration/test_auth_api.py
import pytest
from httpx import AsyncClient

@pytest.mark.integration
async def test_login_success(client: AsyncClient, test_user):
    response = await client.post("/api/auth/login", json={
        "username": test_user.username,
        "password": "correct_password"
    })
    assert response.status_code == 200
    assert "access_token" in response.json()
```

### フロントエンド（React + MSW）

```typescript
// tests/integration/LoginPage.test.tsx
import { render, screen, fireEvent, waitFor } from '@testing-library/react'
import { server } from '../mocks/server'
import { http, HttpResponse } from 'msw'
import { LoginPage } from '@/pages/LoginPage'

test('successful login redirects to dashboard', async () => {
  server.use(
    http.post('/api/auth/login', () => {
      return HttpResponse.json({ token: 'fake-token' })
    })
  )

  render(<LoginPage />)
  
  fireEvent.change(screen.getByLabelText('Username'), {
    target: { value: 'john' }
  })
  fireEvent.change(screen.getByLabelText('Password'), {
    target: { value: 'password123' }
  })
  fireEvent.click(screen.getByRole('button', { name: 'Login' }))

  await waitFor(() => {
    expect(window.location.pathname).toBe('/dashboard')
  })
})
```

## Report

```
## 統合テスト結果: ✅ PASS

12 tests passed in 15.2s

### バックエンド
- API: 8 tests (PostgreSQL test DB)

### フロントエンド
- Pages: 4 tests (MSW mock)
```

## Related Skills

- **test**: 全テスト
- **test-unit**: ユニットテスト
- **test-e2e**: E2Eテスト
- **test-coverage**: カバレッジ
- **test-add**: テスト追加
