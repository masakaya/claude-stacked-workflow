# Memory Persistence Hooks

セッション間でコンテキストと学習内容を永続化するフック。

## 概要

Claude Code のセッションは独立しており、コンテキストは引き継がれない。
このフックにより：

- セッション終了時に進捗・学習内容を自動保存
- コンテキスト圧縮前に重要な状態を保存
- 次セッション開始時に前回の状態を自動通知

## インストール

### 1. ファイルをコピー

```bash
mkdir -p ~/.claude/hooks/memory-persistence
cp *.sh ~/.claude/hooks/memory-persistence/
chmod +x ~/.claude/hooks/memory-persistence/*.sh
```

### 2. セッション保存先を作成

```bash
mkdir -p ~/.claude/sessions
```

### 3. hooks.json を Claude Code 設定に追加

`~/.claude.json` または `.claude/settings.json` に以下を追加：

```json
{
  "hooks": {
    "PreCompact": [
      {
        "matcher": "*",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/memory-persistence/pre-compact.sh"
          }
        ]
      }
    ],
    "SessionStart": [
      {
        "matcher": "*",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/memory-persistence/session-start.sh"
          }
        ]
      }
    ],
    "Stop": [
      {
        "matcher": "*",
        "hooks": [
          {
            "type": "command",
            "command": "~/.claude/hooks/memory-persistence/session-end.sh"
          }
        ]
      }
    ]
  }
}
```

## フックの動作

### PreCompact（圧縮前）

コンテキスト圧縮が発生する前に実行。

- 圧縮タイムスタンプを記録
- アクティブセッションファイルを更新
- 重要な状態が失われる前に保存

### SessionStart（開始時）

新しいセッション開始時に実行。

- 前回の workflow-state.yml を検出
- 未コミットの変更・stash を確認
- 過去7日分のセッションファイルを確認
- 復旧が必要な場合は `/status --reconcile` を提案

**出力例（突然切れた後）:**

```
[Hook] ⚠️ Previous workflow state detected
  Feature: user-auth
  Phase: develop

[Hook] ⚠️ Uncommitted changes detected: 2 file(s)
[Hook] 📦 Git stash entries: 1
[Hook] 📁 Latest checkpoint: 2025-01-31-user-auth.md
  Modified: 2025-01-31 14:30:00

[Hook] 💡 Recommendation:
  → Run /status --reconcile to check and recover state
```

### Stop（終了時）

セッション終了時に実行。

- 日次セッションファイルを作成/更新
- 開始/終了時刻を記録
- 学習内容・進捗を保存するテンプレートを生成

## セッションファイル形式

保存先: `~/.claude/sessions/YYYY-MM-DD-<project>.md`

```markdown
# Session: 2025-01-31 - my-project

## Context
- Working on: feature-auth
- Branch: feature/auth-chain-a

## Progress
- [x] User model implemented
- [x] Password hashing added
- [ ] JWT service pending

## Learnings
- FastAPI の Depends は関数単位でキャッシュされる
- Pydantic v2 では model_validator を使う

## Next Steps
- JWT service を実装
- 認証エンドポイントを追加

## Timestamps
- Started: 2025-01-31 10:00
- Ended: 2025-01-31 12:30
- Compacts: 1
```

## カスタマイズ

### セッション保存先を変更

各スクリプトの `SESSION_DIR` を編集：

```bash
SESSION_DIR="${CLAUDE_SESSION_DIR:-$HOME/.claude/sessions}"
```

環境変数でも指定可能：

```bash
export CLAUDE_SESSION_DIR="/path/to/sessions"
```

### 保持期間を変更

`session-start.sh` の `RETENTION_DAYS` を編集：

```bash
RETENTION_DAYS=7  # デフォルト: 7日
```

## ワークフローとの連携

このフックは `claude-stacked-workflow` と独立して動作するが、
併用すると以下が可能：

- `/status` で確認した進捗が自動保存される
- `/develop` 中の学習内容が次セッションで参照可能
- コンテキスト圧縮時の情報損失を軽減
- **突然の切断からの復旧をサポート**

## 突然の切断からの復旧

セッションが突然切れた場合（ネットワーク断、クラッシュ等）でも、
以下の情報は残っています：

| 情報 | 保存先 | 自動保存 |
|------|--------|---------|
| ワークフロー状態 | `.claude/workflow-state.yml` | ✅ |
| 直近の checkpoint | `.claude/sessions/` | ✅（各フェーズ完了時） |
| Git コミット | `.git/` | ✅ |
| 未コミット変更 | ワーキングディレクトリ | - |
| Git stash | `.git/` | - |
| GitHub PR | GitHub | ✅ |

### 復旧手順

1. 次のセッション開始時、**SessionStart Hook** が自動通知
2. `/status --reconcile` を実行
3. 状態を確認し、復旧オプションを選択

## トラブルシューティング

### フックが動作しない

```bash
# スクリプトに実行権限があるか確認
ls -la ~/.claude/hooks/memory-persistence/

# 手動実行でエラー確認
~/.claude/hooks/memory-persistence/session-start.sh
```

### セッションファイルが作成されない

```bash
# ディレクトリが存在するか確認
ls -la ~/.claude/sessions/

# 書き込み権限があるか確認
touch ~/.claude/sessions/test.md && rm ~/.claude/sessions/test.md
```

### 突然切れた後の復旧がうまくいかない

```bash
# 1. Git の状態を確認
git status
git stash list
git log --oneline -5

# 2. workflow-state.yml を確認
cat .claude/workflow-state.yml

# 3. 直近の checkpoint を確認
ls -la ~/.claude/sessions/

# 4. PR の状態を確認
gh pr list
git spr status  # spr 使用時

# 5. /status --reconcile を実行
#    Claude Code 内で実行
```

## 参考

- [Claude Code Hooks Documentation](https://code.claude.com/docs/ja/hooks)
- [The Longform Guide to Everything Claude Code](https://x.com/affaanmustafa/status/2014040193557471352)
