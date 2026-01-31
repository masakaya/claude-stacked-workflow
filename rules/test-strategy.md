# Test Strategy

テストレベルの定義と使い分け。

## テストレベル定義

| レベル | バックエンド | フロントエンド | 通信 |
|--------|-------------|---------------|------|
| **Unit** | function, class単位 | function, 単一コンポーネント | なし（全モック） |
| **Integration** | API単位（エンドポイント） | ページ単位（APIモック） | モック |
| **E2E** | - | フロントエンド → バックエンド | 実通信 |

## 詳細

### Unit Test

**バックエンド**
- スコープ: 単一の function または class
- 依存: 全てモック
- DB: なし
- 速度: 高速（ミリ秒）

```python
# 例: AuthService.authenticate() のテスト
class TestAuthenticate:
    def setup_method(self):
        self.user_repo = Mock()  # モック
        self.service = AuthService(self.user_repo)

    def test_returns_user_when_valid(self):
        self.user_repo.find_by_username.return_value = user
        result = self.service.authenticate("john", "pass")
        assert result == user
```

**フロントエンド**
- スコープ: 単一の function または コンポーネント
- 依存: 全てモック
- API: なし
- 速度: 高速（ミリ秒）

```typescript
// 例: <Button /> コンポーネントのテスト
test('calls onClick when clicked', () => {
  const onClick = vi.fn()
  render(<Button onClick={onClick}>Click</Button>)
  fireEvent.click(screen.getByRole('button'))
  expect(onClick).toHaveBeenCalled()
})
```

### Integration Test

**バックエンド**
- スコープ: API エンドポイント単位
- 依存: 実際のDB（テスト用）
- 外部API: モック
- 速度: 中速（秒）

```python
# 例: POST /api/auth/login のテスト
@pytest.mark.integration
async def test_login_success(client: AsyncClient, test_user):
    response = await client.post("/api/auth/login", json={
        "username": test_user.username,
        "password": "password123"
    })
    assert response.status_code == 200
    assert "access_token" in response.json()
```

**フロントエンド**
- スコープ: ページ単位（複数コンポーネント）
- API: モック（MSW等）
- 速度: 中速（秒）

```typescript
// 例: <LoginPage /> のテスト（APIモック）
test('redirects on successful login', async () => {
  server.use(
    http.post('/api/auth/login', () => {
      return HttpResponse.json({ token: 'fake' })
    })
  )
  render(<LoginPage />)
  fireEvent.change(screen.getByLabelText('Username'), { target: { value: 'john' } })
  fireEvent.change(screen.getByLabelText('Password'), { target: { value: 'pass' } })
  fireEvent.click(screen.getByRole('button', { name: 'Login' }))
  
  await waitFor(() => {
    expect(window.location.pathname).toBe('/dashboard')
  })
})
```

### E2E Test

- スコープ: ユーザーシナリオ全体
- 通信: 実際のAPI（実通信）
- 環境: 本番に近い環境
- 速度: 低速（分）

```typescript
// 例: ログインフロー全体のテスト
test('user can login and see dashboard', async ({ page }) => {
  await page.goto('/login')
  await page.fill('[name="username"]', 'testuser')
  await page.fill('[name="password"]', 'password123')
  await page.click('button[type="submit"]')
  
  // 実際のAPIを通じて認証
  await expect(page).toHaveURL('/dashboard')
  await expect(page.locator('h1')).toContainText('Welcome')
})
```

## テスト作成ガイド

### どのレベルを書くか

| 状況 | 推奨レベル |
|------|-----------|
| ビジネスロジックの検証 | Unit |
| APIの動作確認 | Integration |
| 複数コンポーネントの連携 | Integration |
| ユーザーフロー全体 | E2E |
| リグレッション防止 | Unit + Integration |
| 本番環境の動作確認 | E2E |

### テストピラミッド

```
        /\
       /  \      E2E（少数）
      /----\
     /      \    Integration（中程度）
    /--------\
   /          \  Unit（多数）
  --------------
```

- Unit: 70-80%
- Integration: 15-20%
- E2E: 5-10%

## /test:add の使い方

```bash
# Unit（デフォルト）
/test:add src/services/auth.py
/test:add src/components/Button.tsx

# Integration
/test:add src/api/auth.py --type integration
/test:add src/pages/LoginPage.tsx --type integration

# E2E
/test:add src/pages/LoginPage.tsx --type e2e
```

## /develop での TDD

`/develop` ではTDDサイクルでテストを作成：

```
🔴 RED: テスト作成（失敗するテスト）
    ↓
🟢 GREEN: 最小限の実装（テストを通す）
    ↓
🔵 REFACTOR: リファクタリング
```

TDDで作成するのは主に Unit Test。
Integration / E2E は `/test:add` で追加。

## 関連スキル

| スキル | 用途 |
|--------|------|
| `/develop` | TDDで実装（Unitテスト作成） |
| `/test:add` | 既存コードにテスト追加 |
| `/test` | 全テスト実行 |
| `/test:unit` | Unitテスト実行 |
| `/test:integration` | Integrationテスト実行 |
| `/test:e2e` | E2Eテスト実行 |
| `/test:coverage` | カバレッジ計測 |
