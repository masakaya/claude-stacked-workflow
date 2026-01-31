#!/bin/bash
# pre-compact.sh
# コンテキスト圧縮前に重要な状態を保存

set -e

# 設定
SESSION_DIR="${CLAUDE_SESSION_DIR:-$HOME/.claude/sessions}"
DATE=$(date +%Y-%m-%d)
TIME=$(date +%H:%M:%S)

# セッションディレクトリがなければ作成
mkdir -p "$SESSION_DIR"

# プロジェクト名を取得（gitリポジトリ名 or カレントディレクトリ名）
if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    PROJECT=$(basename "$(git rev-parse --show-toplevel)")
    BRANCH=$(git branch --show-current 2>/dev/null || echo "unknown")
else
    PROJECT=$(basename "$(pwd)")
    BRANCH="N/A"
fi

SESSION_FILE="$SESSION_DIR/$DATE-$PROJECT.md"

# セッションファイルが存在しない場合は作成
if [ ! -f "$SESSION_FILE" ]; then
    cat > "$SESSION_FILE" << EOF
# Session: $DATE - $PROJECT

## Context
- Project: $PROJECT
- Branch: $BRANCH
- Working Directory: $(pwd)

## Progress
<!-- Add progress items here -->

## Learnings
<!-- Add learnings here -->

## Timestamps
- Started: $DATE $TIME
EOF
fi

# 圧縮イベントを記録
echo "- Compact: $TIME" >> "$SESSION_FILE"

# 標準エラー出力に通知（Claudeに表示される）
echo "[Hook] Context compact detected. State saved to: $SESSION_FILE" >&2
