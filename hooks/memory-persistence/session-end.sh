#!/bin/bash
# session-end.sh
# セッション終了時に進捗・学習内容を保存

set -e

# 設定
SESSION_DIR="${CLAUDE_SESSION_DIR:-$HOME/.claude/sessions}"
DATE=$(date +%Y-%m-%d)
TIME=$(date +%H:%M:%S)

# セッションディレクトリがなければ作成
mkdir -p "$SESSION_DIR"

# プロジェクト名を取得
if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    PROJECT=$(basename "$(git rev-parse --show-toplevel)")
    BRANCH=$(git branch --show-current 2>/dev/null || echo "unknown")
    
    # 未コミットの変更があるか確認
    if git diff --quiet 2>/dev/null; then
        DIRTY="No"
    else
        DIRTY="Yes"
    fi
    
    # 最新コミットメッセージ
    LAST_COMMIT=$(git log -1 --pretty=format:"%s" 2>/dev/null || echo "N/A")
else
    PROJECT=$(basename "$(pwd)")
    BRANCH="N/A"
    DIRTY="N/A"
    LAST_COMMIT="N/A"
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

## Next Steps
<!-- Add next steps here -->

## Timestamps
- Started: $DATE $TIME
EOF
fi

# 終了情報を追記
cat >> "$SESSION_FILE" << EOF

---
## Session End: $TIME
- Branch: $BRANCH
- Uncommitted Changes: $DIRTY
- Last Commit: $LAST_COMMIT
EOF

# workflow-state.yml が存在すれば、その内容も記録
WORKFLOW_STATE=".claude/workflow-state.yml"
if [ -f "$WORKFLOW_STATE" ]; then
    echo "" >> "$SESSION_FILE"
    echo "### Workflow State" >> "$SESSION_FILE"
    echo '```yaml' >> "$SESSION_FILE"
    cat "$WORKFLOW_STATE" >> "$SESSION_FILE"
    echo '```' >> "$SESSION_FILE"
fi

# 標準エラー出力に通知
echo "[Hook] Session saved to: $SESSION_FILE" >&2
echo "[Hook] 💡 発見したパターンがあれば /learn で永続化してください。" >&2
