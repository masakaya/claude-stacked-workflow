# Security Rules

コード実装時に遵守すべきセキュリティルール。

## 絶対禁止

### ハードコードされた認証情報

```python
# ❌ 禁止
API_KEY = "sk-1234567890abcdef"
PASSWORD = "mysecretpassword"
DATABASE_URL = "postgresql://user:pass@host/db"

# ✅ 正しい
API_KEY = os.environ["API_KEY"]
PASSWORD = os.environ["PASSWORD"]
DATABASE_URL = os.environ["DATABASE_URL"]
```

### 検出パターン

以下のパターンがコードに含まれていないか確認：

- `api_key = "..."`
- `password = "..."`
- `secret = "..."`
- `token = "..."`
- `AWS_ACCESS_KEY_ID = "..."`
- `PRIVATE_KEY = "..."`

## .env ファイル管理

### 必須設定

```gitignore
# .gitignore に必ず追加
.env
.env.local
.env.*.local
*.pem
*.key
```

### .env.example の提供

```bash
# .env.example（コミット可）
API_KEY=your-api-key-here
DATABASE_URL=postgresql://user:pass@localhost/db
```

## 入力バリデーション

### すべての外部入力を検証

```python
# ❌ 禁止: 入力をそのまま使用
def get_user(user_id):
    return db.execute(f"SELECT * FROM users WHERE id = {user_id}")

# ✅ 正しい: パラメータ化クエリ
def get_user(user_id: int):
    return db.execute("SELECT * FROM users WHERE id = ?", [user_id])
```

### バリデーションライブラリ使用

```python
# Python: Pydantic
from pydantic import BaseModel, EmailStr

class UserCreate(BaseModel):
    email: EmailStr
    age: int = Field(ge=0, le=150)
```

```typescript
// TypeScript: Zod
import { z } from 'zod'

const UserSchema = z.object({
  email: z.string().email(),
  age: z.number().int().min(0).max(150)
})
```

## ログ出力

### 機密情報をログに出力しない

```python
# ❌ 禁止
logger.info(f"User logged in with password: {password}")
logger.debug(f"API response: {response_with_tokens}")

# ✅ 正しい
logger.info(f"User {user_id} logged in")
logger.debug(f"API response status: {response.status_code}")
```

### マスキング

```python
def mask_sensitive(value: str) -> str:
    if len(value) <= 4:
        return "****"
    return value[:2] + "****" + value[-2:]

logger.info(f"Token: {mask_sensitive(token)}")
```

## 依存関係

### 既知の脆弱性チェック

```bash
# Python
pip-audit

# Node.js
npm audit
pnpm audit

# Go
govulncheck ./...
```

### 定期的な更新

```bash
# 依存関係の更新確認
pip list --outdated
npm outdated
```

## HTTPS

### 本番環境では常にHTTPS

```python
# ❌ 禁止（本番）
requests.get("http://api.example.com/data")

# ✅ 正しい
requests.get("https://api.example.com/data")
```

## セッション・認証

### セキュアなセッション設定

```python
# Cookie設定
SESSION_COOKIE_SECURE = True      # HTTPS only
SESSION_COOKIE_HTTPONLY = True    # JavaScript からアクセス不可
SESSION_COOKIE_SAMESITE = 'Lax'   # CSRF対策
```

### パスワードハッシュ

```python
# ❌ 禁止: 平文保存、MD5、SHA1
password_hash = hashlib.md5(password.encode()).hexdigest()

# ✅ 正しい: bcrypt, argon2
from passlib.hash import bcrypt
password_hash = bcrypt.hash(password)
```

## エラーハンドリング

### 詳細なエラーを外部に公開しない

```python
# ❌ 禁止（本番）
@app.exception_handler(Exception)
async def handler(request, exc):
    return JSONResponse({"error": str(exc), "traceback": traceback.format_exc()})

# ✅ 正しい
@app.exception_handler(Exception)
async def handler(request, exc):
    logger.error(f"Unhandled error: {exc}", exc_info=True)
    return JSONResponse({"error": "Internal server error"}, status_code=500)
```

## チェックリスト

PRレビュー時に確認：

- [ ] ハードコードされた認証情報がない
- [ ] .env が .gitignore に含まれている
- [ ] すべての外部入力がバリデーションされている
- [ ] 機密情報がログに出力されていない
- [ ] SQLインジェクション対策がされている
- [ ] XSS対策がされている（フロントエンド）
- [ ] HTTPS が使用されている（外部API呼び出し）

## 関連

- **security-guidance Plugin**: 編集時にセキュリティリスクを自動検出
- **/review**: 自己レビューでセキュリティチェック
