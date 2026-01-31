---
name: test-add
description: 既存コードにテストを追加する。カバレッジ向上、リグレッション防止用。
triggers:
  - "/test:add"
  - "/test:add <対象>"
  - "テストを追加"
  - "テストがないので追加"
---

# Test Add

既存コードにテストを追加するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the test-add skill to add tests to existing code."

## Purpose

- カバレッジ向上
- リグレッション防止
- リファクタリング前の安全網構築
- レガシーコードのテスト整備

## Test Levels

| レベル | バックエンド | フロントエンド |
|--------|-------------|---------------|
| **Unit** | function, class単位 | function, 単一コンポーネント |
| **Integration** | API単位（エンドポイント） | ページ単位（APIモック） |
| **E2E** | - | フロントエンド → バックエンド（実通信） |

## Usage

```bash
# ユニットテスト追加（デフォルト）
/test:add src/services/auth.py
/test:add src/components/Button.tsx

# 統合テスト追加
/test:add src/api/auth.py --type integration
/test:add src/pages/LoginPage.tsx --type integration

# E2Eテスト追加
/test:add src/pages/LoginPage.tsx --type e2e

# カバレッジ目標を指定
/test:add src/services/ --target 80

# テストケース一覧のみ表示
/test:add src/utils/ --dry-run
```

## Options

| オプション | 説明 | デフォルト |
|-----------|------|-----------|
| `--type <level>` | unit / integration / e2e | unit |
| `--target <N>` | 目標カバレッジ% | 80 |
| `--dry-run` | テストケース一覧のみ | false |

## /develop との違い

| スキル | 目的 | テスト作成 | 実装 |
|--------|------|----------|------|
| **/develop** | 新規実装 | TDDで同時 | ✅ |
| **/test:add** | 既存コードにテスト追加 | ✅ | ❌ |

## Workflow

```
1. 対象コードの分析
   - 公開API（関数、メソッド、クラス）の特定
   - 既存テストの確認
   - カバレッジ状況の確認

2. テストレベルの決定
   - --type オプションで指定
   - または対象に応じて提案

3. テストケースの設計
   - 正常系
   - 異常系・エッジケース
   - 境界値

4. テストの作成
   - テストファイル作成（なければ）
   - テストケース実装
   - モック・スタブの設定（Unit/Integration）

5. 検証
   - テスト実行
   - カバレッジ確認
```

## Examples by Test Level

### Unit Test（バックエンド）

```python
# tests/unit/test_auth_service.py
import pytest
from unittest.mock import Mock
from services.auth import AuthService

class TestAuthenticate:
    def setup_method(self):
        self.user_repo = Mock()
        self.password_hasher = Mock()
        self.service = AuthService(self.user_repo, self.password_hasher)

    def test_returns_user_when_credentials_valid(self):
        # Arrange
        user = Mock(id=1, is_active=True)
        self.user_repo.find_by_username.return_value = user
        self.password_hasher.verify.return_value = True

        # Act
        result = self.service.authenticate("john", "password123")

        # Assert
        assert result == user
```

### Unit Test（フロントエンド）

```typescript
// tests/unit/Button.test.tsx
import { render, screen, fireEvent } from '@testing-library/react'
import { Button } from '@/components/Button'

describe('Button', () => {
  it('calls onClick when clicked', () => {
    const onClick = vi.fn()
    render(<Button onClick={onClick}>Click me</Button>)
    
    fireEvent.click(screen.getByRole('button'))
    
    expect(onClick).toHaveBeenCalledOnce()
  })

  it('is disabled when loading', () => {
    render(<Button loading>Submit</Button>)
    
    expect(screen.getByRole('button')).toBeDisabled()
  })
})
```

### Integration Test（バックエンド - API単位）

```python
# tests/integration/test_auth_api.py
import pytest
from httpx import AsyncClient

@pytest.mark.integration
async def test_login_returns_token(client: AsyncClient, test_user):
    response = await client.post("/api/auth/login", json={
        "username": test_user.username,
        "password": "correct_password"
    })
    
    assert response.status_code == 200
    assert "access_token" in response.json()

@pytest.mark.integration
async def test_login_invalid_credentials(client: AsyncClient):
    response = await client.post("/api/auth/login", json={
        "username": "wrong",
        "password": "wrong"
    })
    
    assert response.status_code == 401
```

### Integration Test（フロントエンド - ページ単位 + APIモック）

```typescript
// tests/integration/LoginPage.test.tsx
import { render, screen, fireEvent, waitFor } from '@testing-library/react'
import { http, HttpResponse } from 'msw'
import { server } from '@/mocks/server'
import { LoginPage } from '@/pages/LoginPage'

describe('LoginPage', () => {
  it('redirects to dashboard on successful login', async () => {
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

  it('shows error message on failed login', async () => {
    server.use(
      http.post('/api/auth/login', () => {
        return HttpResponse.json(
          { error: 'Invalid credentials' },
          { status: 401 }
        )
      })
    )

    render(<LoginPage />)
    fireEvent.click(screen.getByRole('button', { name: 'Login' }))

    await waitFor(() => {
      expect(screen.getByText('Invalid credentials')).toBeInTheDocument()
    })
  })
})
```

### E2E Test（実通信）

```typescript
// tests/e2e/auth.spec.ts
import { test, expect } from '@playwright/test'

test.describe('Authentication', () => {
  test('user can login and access dashboard', async ({ page }) => {
    await page.goto('/login')
    
    await page.fill('[name="username"]', 'testuser')
    await page.fill('[name="password"]', 'password123')
    await page.click('button[type="submit"]')

    // 実際のAPIを通じて認証
    await expect(page).toHaveURL('/dashboard')
    await expect(page.locator('h1')).toContainText('Welcome')
  })
})
```

## Output Format

### テスト追加計画

```markdown
## テスト追加計画

対象: src/services/auth.py
タイプ: unit

### 現状
- 既存テスト: 3件
- カバレッジ: 45%

### 追加するテスト

| 関数 | テストケース | 優先度 |
|------|-------------|--------|
| authenticate | 正常認証 | 高 |
| authenticate | ユーザー不存在 | 高 |
| authenticate | パスワード不一致 | 高 |
| verify_token | 有効トークン | 高 |
| verify_token | 期限切れトークン | 中 |

予想カバレッジ: 85%

続行しますか？ [Y/n]
```

### 完了レポート

```markdown
## テスト追加完了

対象: src/services/auth.py
タイプ: unit

### 追加したテスト
- tests/unit/test_auth_service.py (8 cases)

### カバレッジ変化
- Before: 45% → After: 87%

### 実行結果
✅ 8 passed, 0 failed
```

## Best Practices

### AAA パターン

```python
def test_example():
    # Arrange（準備）
    user = create_test_user()
    
    # Act（実行）
    result = service.process(user)
    
    # Assert（検証）
    assert result.status == "success"
```

### テスト命名規則

```python
# test_<対象>_<条件>_<期待結果>
def test_authenticate_with_valid_credentials_returns_user():
    ...

def test_authenticate_with_invalid_password_returns_none():
    ...
```

## Completion

```
テスト追加が完了しました。

対象: src/services/auth.py
タイプ: unit

追加したテスト:
- tests/unit/test_auth_service.py (8 cases)

カバレッジ:
- Before: 45% → After: 87%

実行結果:
✅ 8 passed, 0 failed

次のステップ:
- /test で全体テスト実行
- /test:coverage で詳細確認
```

## 自動 Checkpoint

テスト追加完了時に自動で checkpoint を実行し、状態を保存する。
これにより `/abort` でテスト追加前の状態に戻ることが可能。

## Related Skills

- **/test**: 全テスト実行
- **/test:unit**: ユニットテスト実行
- **/test:integration**: 統合テスト実行
- **/test:e2e**: E2Eテスト実行
- **/test:coverage**: カバレッジ計測
- **/develop**: 新規実装（TDD）
