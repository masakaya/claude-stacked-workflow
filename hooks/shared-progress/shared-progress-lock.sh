#!/bin/bash
# shared-progress-lock.sh
# 
# shared-progress.yml への同時書き込みを防ぐためのロック機構
# mkdir アトミック操作 + PID による stale lock 検出
#
# 使用方法:
#   source hooks/shared-progress/shared-progress-lock.sh
#   acquire_lock && {
#       # 更新処理
#       release_lock
#   }

set -euo pipefail

# 設定
CLAUDE_DIR="${CLAUDE_DIR:-.claude}"
LOCK_DIR="${CLAUDE_DIR}/.shared-progress.lock"
LOCK_TIMEOUT="${LOCK_TIMEOUT:-30}"  # 秒
LOCK_RETRY_INTERVAL="${LOCK_RETRY_INTERVAL:-0.5}"  # 秒

# ロック取得
# 成功: return 0
# 失敗: return 1
acquire_lock() {
    local start_time=$(date +%s)
    
    echo "🔒 ロック取得中..."
    
    while true; do
        # mkdir はアトミック - 成功すればロック取得
        if mkdir "$LOCK_DIR" 2>/dev/null; then
            # ロック取得成功 - PID とタイムスタンプを記録
            echo $$ > "$LOCK_DIR/pid"
            date +%s > "$LOCK_DIR/timestamp"
            echo "✅ ロック取得成功"
            return 0
        fi
        
        # 経過時間チェック
        local elapsed=$(($(date +%s) - start_time))
        
        # stale lock チェック（5秒ごと）
        if [ $((elapsed % 5)) -eq 0 ] && [ $elapsed -gt 0 ]; then
            if is_stale_lock; then
                echo "⚠️ stale lock を検出、クリーンアップします..."
                rm -rf "$LOCK_DIR"
                continue
            fi
        fi
        
        # タイムアウトチェック
        if [ $elapsed -ge $LOCK_TIMEOUT ]; then
            echo "❌ ロック取得タイムアウト（${LOCK_TIMEOUT}秒）"
            echo "   他のセッションが shared-progress.yml を更新中です。"
            echo "   しばらく待ってから再試行してください。"
            return 1
        fi
        
        # 待機中の表示（10秒ごと）
        if [ $((elapsed % 10)) -eq 0 ] && [ $elapsed -gt 0 ]; then
            echo "   待機中... (${elapsed}/${LOCK_TIMEOUT}秒)"
        fi
        
        sleep $LOCK_RETRY_INTERVAL
    done
}

# ロック解放
release_lock() {
    if [ -d "$LOCK_DIR" ]; then
        rm -rf "$LOCK_DIR"
        echo "🔓 ロック解放"
    fi
}

# stale lock チェック
# stale: return 0
# 有効: return 1
is_stale_lock() {
    # ロックディレクトリが存在しない
    if [ ! -d "$LOCK_DIR" ]; then
        return 0
    fi
    
    # PID ファイルチェック
    local lock_pid=""
    if [ -f "$LOCK_DIR/pid" ]; then
        lock_pid=$(cat "$LOCK_DIR/pid" 2>/dev/null || echo "")
    fi
    
    if [ -z "$lock_pid" ]; then
        return 0  # PID ファイルなし = stale
    fi
    
    # プロセスが生きているかチェック
    if ! kill -0 "$lock_pid" 2>/dev/null; then
        return 0  # プロセス終了済み = stale
    fi
    
    # タイムスタンプチェック（5分以上前なら stale）
    if [ -f "$LOCK_DIR/timestamp" ]; then
        local lock_time=$(cat "$LOCK_DIR/timestamp" 2>/dev/null || echo "0")
        local now=$(date +%s)
        local age=$((now - lock_time))
        if [ $age -gt 300 ]; then
            return 0  # 5分以上経過 = stale
        fi
    fi
    
    return 1  # 有効なロック
}

# ロック状態確認
check_lock_status() {
    if [ ! -d "$LOCK_DIR" ]; then
        echo "🔓 ロックなし"
        return 0
    fi
    
    local lock_pid=$(cat "$LOCK_DIR/pid" 2>/dev/null || echo "不明")
    local lock_time=$(cat "$LOCK_DIR/timestamp" 2>/dev/null || echo "0")
    local now=$(date +%s)
    local age=$((now - lock_time))
    
    echo "🔒 ロック中"
    echo "   PID: $lock_pid"
    echo "   経過: ${age}秒"
    
    if is_stale_lock; then
        echo "   状態: stale（無効）"
    else
        echo "   状態: active（有効）"
    fi
}

# 強制ロック解除（緊急用）
force_release_lock() {
    if [ -d "$LOCK_DIR" ]; then
        echo "⚠️ 強制ロック解除"
        rm -rf "$LOCK_DIR"
        echo "✅ 完了"
    else
        echo "ロックは存在しません"
    fi
}
