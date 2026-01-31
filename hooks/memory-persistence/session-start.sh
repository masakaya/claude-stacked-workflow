#!/bin/bash
# session-start.sh
# セッション開始時に前回のコンテキストを通知
# 突然の切断からの復旧もサポート

set -e

# 設定
SESSION_DIR="${CLAUDE_SESSION_DIR:-$HOME/.claude/sessions}"
WORKFLOW_STATE=".claude/workflow-state.yml"
RETENTION_DAYS=7

OUTPUT=""

# === 1. ワークフロー状態の確認 ===
if [ -f "$WORKFLOW_STATE" ]; then
    # 前回の作業状態を検出
    FEATURE=$(grep "^feature:" "$WORKFLOW_STATE" 2>/dev/null | cut -d: -f2 | tr -d ' ' || echo "")
    PHASE=$(grep "^phase:" "$WORKFLOW_STATE" 2>/dev/null | cut -d: -f2 | tr -d ' ' || echo "")
    
    if [ -n "$FEATURE" ] && [ "$FEATURE" != "null" ]; then
        OUTPUT+="[Hook] ⚠️ Previous workflow state detected\n"
        OUTPUT+="  Feature: $FEATURE\n"
        OUTPUT+="  Phase: $PHASE\n"
        OUTPUT+="\n"
    fi
fi

# === 2. Git状態の確認（未コミット変更） ===
if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
    # 未コミットの変更
    UNCOMMITTED=$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')
    if [ "$UNCOMMITTED" -gt 0 ]; then
        OUTPUT+="[Hook] ⚠️ Uncommitted changes detected: $UNCOMMITTED file(s)\n"
    fi
    
    # stash の確認
    STASH_COUNT=$(git stash list 2>/dev/null | wc -l | tr -d ' ')
    if [ "$STASH_COUNT" -gt 0 ]; then
        OUTPUT+="[Hook] 📦 Git stash entries: $STASH_COUNT\n"
    fi
    
    PROJECT=$(basename "$(git rev-parse --show-toplevel)")
else
    PROJECT=$(basename "$(pwd)")
fi

# === 3. 直近の checkpoint 確認 ===
if [ -d "$SESSION_DIR" ]; then
    # プロジェクト固有のセッションを検索
    LATEST_SESSION=$(find "$SESSION_DIR" -name "*${PROJECT}*.md" -mtime -$RETENTION_DAYS -type f 2>/dev/null | sort -r | head -1)
    
    if [ -n "$LATEST_SESSION" ]; then
        FILENAME=$(basename "$LATEST_SESSION")
        MODIFIED=$(stat -c %y "$LATEST_SESSION" 2>/dev/null | cut -d. -f1 || stat -f %Sm "$LATEST_SESSION" 2>/dev/null)
        OUTPUT+="[Hook] 📁 Latest checkpoint: $FILENAME\n"
        OUTPUT+="  Modified: $MODIFIED\n"
    fi
fi

# === 4. 復旧が必要かの判定と提案 ===
if [ -n "$OUTPUT" ]; then
    OUTPUT+="\n"
    
    # ワークフロー状態または未コミット変更がある場合
    if [ -f "$WORKFLOW_STATE" ] || [ "$UNCOMMITTED" -gt 0 ] 2>/dev/null; then
        OUTPUT+="[Hook] 💡 Recommendation:\n"
        OUTPUT+="  → Run /status --reconcile to check and recover state\n"
    else
        OUTPUT+="[Hook] 💡 To load previous context:\n"
        OUTPUT+="  → cat $SESSION_DIR/<filename>\n"
    fi
    
    OUTPUT+="\n"
fi

# 標準エラー出力に通知（Claudeに表示される）
if [ -n "$OUTPUT" ]; then
    echo -e "$OUTPUT" >&2
fi
