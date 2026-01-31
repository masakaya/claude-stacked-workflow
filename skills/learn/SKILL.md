---
name: learn
description: 発見したパターン・回避策・設計判断をルールとして永続化する。
triggers:
  - "/learn"
  - "/learn <内容>"
  - "これを覚えて"
  - "パターンを保存"
---

# Learn

発見したパターン・回避策・設計判断をルールとして永続化するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the learn skill to persist patterns and learnings."

## Purpose

- セッション中に発見したパターンを永続化
- 次回以降のセッションで自動適用
- 同じ問題を繰り返さない
- チーム知識の蓄積

## Workflow

```
1. 学習内容の特定
   - 引数で指定された場合: そのまま使用
   - 引数なしの場合: 現セッションから抽出
   
2. 分類
   - pattern: コードパターン、ベストプラクティス
   - workaround: 回避策、ハック
   - decision: 設計判断、アーキテクチャ選択
   - debug: デバッグテクニック、トラブルシューティング
   - tooling: ツール設定、環境構築
   
3. ルールファイルに永続化
   - .claude/rules/learned-<category>.md
   
4. 確認メッセージ
```

## Usage

### 引数で直接指定

```
/learn "FastAPIのDependsは同一リクエスト内でキャッシュされる"

/learn "Pydantic v2ではvalidatorではなくmodel_validatorを使う"

/learn "TypeScriptのstrictNullChecksを有効にするとOptional chainingが必須"
```

### セッションから抽出

```
> [デバッグ作業後]
> /learn

→ Claudeが現セッションを分析し、学習すべきパターンを抽出
```

### カテゴリ指定

```
/learn --category workaround "M1 Macでpygraphvizをインストールするにはbrew install graphvizが必要"

/learn --category decision "認証はJWTではなくセッションベースを採用（理由: ...）"
```

## Output Format

### ルールファイル構造

```
.claude/rules/
├── learned-patterns.md      # コードパターン
├── learned-workarounds.md   # 回避策
├── learned-decisions.md     # 設計判断
├── learned-debug.md         # デバッグテクニック
└── learned-tooling.md       # ツール設定
```

### ファイル内容フォーマット

```markdown
# Learned Patterns

このファイルはClaudeが学習したパターンを記録します。
自動的に読み込まれ、将来のセッションで適用されます。

---

## 2025-01-31: FastAPI Depends キャッシュ

**発見**: FastAPIのDependsは同一リクエスト内でキャッシュされる
**コンテキスト**: 認証ミドルウェア実装時に複数回呼び出しが発生
**適用場面**: Dependsを使った依存性注入
**注意点**: リクエスト跨ぎではキャッシュされない

---

## 2025-01-30: Pydantic v2 バリデーション

**発見**: Pydantic v2ではvalidatorではなくmodel_validatorを使う
**コンテキスト**: v1からv2への移行時
**適用場面**: モデルのバリデーション実装
**コード例**:
```python
from pydantic import BaseModel, model_validator

class User(BaseModel):
    name: str
    
    @model_validator(mode='after')
    def validate_name(self):
        if len(self.name) < 2:
            raise ValueError('Name too short')
        return self
```
```

## Auto-Extraction

引数なしで `/learn` を実行した場合、以下を分析して抽出：

### 抽出対象

| シグナル | 例 |
|----------|-----|
| 「わかった」「発見」 | 「原因がわかった」「こうすれば動く」 |
| エラー解決 | 複数回の試行後に成功 |
| 設計判断 | 「〜の理由で〜を採用」 |
| 回避策 | 「〜の代わりに〜を使う」 |

### 抽出しないもの

| 除外対象 | 理由 |
|----------|------|
| プロジェクト固有の実装詳細 | 汎用性がない |
| 一時的なデバッグコード | 永続化不要 |
| 既知の基本事項 | 冗長 |

## Integration

### Memory MCP との連携

Memory MCP が利用可能な場合、知識グラフとして保存：

```
/learn "FastAPIのDependsは同一リクエスト内でキャッシュされる"

→ Memory MCP に以下を保存:
   - Entity: "FastAPI Depends キャッシュ"
   - Type: pattern
   - Relations: FastAPI → Depends → キャッシュ動作
```

**メリット**:
- セマンティック検索が可能
- 関連パターンの自動発見
- エンティティ間の関係を保持

**Markdownファイルとの使い分け**:
- Memory MCP: 構造化された検索・関連付け
- `.claude/rules/learned-*.md`: 人間が読める形式、Git管理

### Hooksとの連携

`session-end.sh` が終了時に通知：

```
[Hook] Session ended.
💡 発見したパターンがあれば /learn で保存してください。
```

### checkpointとの連携

`/checkpoint` 実行時にも学習内容を含める：

```
## Learnings
- [pattern] FastAPIのDependsはキャッシュされる
- [workaround] M1 Macでは追加パッケージが必要
```

### 将来の拡張

```bash
# 学習したパターンを適用しながら反復改善（ralph-wiggum連携）
/ralph-loop "このコードをリファクタリング。
.claude/rules/learned-*.md のパターンを適用して。"
```

## Completion

```
学習内容を保存しました。

カテゴリ: pattern
ファイル: .claude/rules/learned-patterns.md

保存内容:
- FastAPIのDependsは同一リクエスト内でキャッシュされる

次回セッションから自動的に適用されます。
```

## Related Skills

- **checkpoint**: セッション進捗の保存（学習内容も含む）
- **status**: 現在の状態確認
- **develop**: 実装中の発見を記録

## Tips

### 良い学習内容

✅ 「PydanticのField(default_factory=list)を使わないとミュータブルデフォルト問題が発生する」
✅ 「pytest-asyncioはasync defテストに@pytest.mark.asyncioが必要」
✅ 「Next.js App RouterではuseClientを明示しないとサーバーコンポーネントになる」

### 避けるべき内容

❌ 「UserServiceにcreate_userメソッドを追加した」（プロジェクト固有）
❌ 「Pythonでリストを作るにはlist()を使う」（基本すぎる）
❌ 「console.logを追加してデバッグした」（一時的）
