# Hooks Best Practices

Claude Code フックの活用ガイドライン。

## フックの種類

| フック | タイミング | 用途 |
|--------|-----------|------|
| **PreToolUse** | ツール実行前 | ブロック、警告、確認 |
| **PostToolUse** | ツール実行後 | フォーマット、検証、ログ |
| **SessionStart** | セッション開始時 | 状態読み込み、通知 |
| **Stop** | セッション終了時 | 状態保存、クリーンアップ |
| **PreCompact** | コンテキスト圧縮前 | 重要情報の保存 |

## 推奨フック

### 1. Doc Blocker（不要ファイル作成防止）

不要な `.md`/`.txt` ファイルの作成をブロック。

```json
{
  "PreToolUse": [{
    "matcher": "tool == 'Write' && tool_input.file_path matches '\\.(md|txt)$'",
    "hooks": [{
      "type": "command",
      "command": "echo '[Hook] Creating documentation file. Is this necessary?' >&2"
    }]
  }]
}
```

**目的**: Claudeが過剰にREADMEやドキュメントを作成するのを防ぐ。

### 2. Console.log Warning（デバッグコード警告）

編集後にconsole.logを検出して警告。

```json
{
  "PostToolUse": [{
    "matcher": "tool == 'Edit' && tool_input.file_path matches '\\.(ts|tsx|js|jsx)$'",
    "hooks": [{
      "type": "command",
      "command": "grep -n 'console\\.log' \"$TOOL_INPUT_FILE_PATH\" && echo '[Hook] Remove console.log before commit' >&2 || true"
    }]
  }]
}
```

### 3. Auto Format（自動フォーマット）

編集後に自動でフォーマッターを実行。

```json
{
  "PostToolUse": [{
    "matcher": "tool == 'Edit' && tool_input.file_path matches '\\.(ts|tsx|js|jsx)$'",
    "hooks": [{
      "type": "command",
      "command": "npx prettier --write \"$TOOL_INPUT_FILE_PATH\" 2>/dev/null || npx biome format --write \"$TOOL_INPUT_FILE_PATH\" 2>/dev/null || true"
    }]
  }]
}
```

### 4. TypeScript Check（型チェック）

TypeScriptファイル編集後に型チェック。

```json
{
  "PostToolUse": [{
    "matcher": "tool == 'Edit' && tool_input.file_path matches '\\.tsx?$'",
    "hooks": [{
      "type": "command",
      "command": "npx tsc --noEmit 2>&1 | head -20 || true"
    }]
  }]
}
```

### 5. Python Lint（Python品質チェック）

Pythonファイル編集後にlint。

```json
{
  "PostToolUse": [{
    "matcher": "tool == 'Edit' && tool_input.file_path matches '\\.py$'",
    "hooks": [{
      "type": "command",
      "command": "ruff check \"$TOOL_INPUT_FILE_PATH\" 2>&1 | head -10 || true"
    }]
  }]
}
```

## セッション管理フック

### Memory Persistence（本ワークフロー提供）

```
hooks/memory-persistence/
├── pre-compact.sh    # 圧縮前に状態保存
├── session-start.sh  # 開始時に前回読み込み
└── session-end.sh    # 終了時に進捗保存
```

詳細: `hooks/memory-persistence/README.md`

## TodoWrite 活用

フックではないが、同様に重要な機能。

### 用途

- 複数ステップタスクの進捗追跡
- 指示の理解度検証
- リアルタイムステアリング
- 粒度の細かい実装ステップ表示

### 確認すべき点

TodoWriteのリストを見て以下を確認：

| 問題 | 意味 |
|------|------|
| ステップの順序が違う | 理解が間違っている |
| 項目が不足 | 要件を見落としている |
| 余計な項目がある | 過剰エンジニアリング |
| 粒度が荒い | 計画が不十分 |

## Yolo Mode（自動承認）

```bash
claude --dangerously-skip-permissions
```

### ⚠️ 注意事項

| 状況 | 推奨 |
|------|------|
| 信頼できる、明確な計画がある | 🟢 使用可 |
| 探索的な作業 | 🔴 使用禁止 |
| 本番環境に影響する操作 | 🔴 使用禁止 |

### 代替: allowedTools

```json
// ~/.claude.json
{
  "allowedTools": [
    "Read",
    "Write",
    "Edit",
    "Bash(npm test:*)",
    "Bash(git add:*)",
    "Bash(git commit:*)"
  ]
}
```

## フック作成のヒント

### hookify Plugin 使用

```
/hookify
「TypeScriptファイル編集後にESLintを実行したい」
→ フック設定を自動生成
```

### 手動作成のポイント

1. **matcher を正確に**: 対象を絞り込む
2. **エラーを握りつぶさない**: `|| true` で継続、`>&2` で通知
3. **出力を制限**: `| head -N` で長い出力を抑制
4. **冪等性**: 何度実行しても同じ結果

### デバッグ

```bash
# フックの実行ログ確認
claude --verbose
```

## 関連

- **hookify Plugin**: 会話形式でフック作成
- **security-guidance Plugin**: セキュリティチェックフック
- **/checkpoint**: 手動でセッション状態を保存
- **/learn**: 発見したパターンを永続化
