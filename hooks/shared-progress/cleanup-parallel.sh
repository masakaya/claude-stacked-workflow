#!/bin/bash
# cleanup-parallel.sh
#
# Parallel Strategy 完了後のクリーンアップスクリプト
# - 全 worktree を削除
# - shared-progress.yml を削除またはアーカイブ
# - ロックファイルを削除
#
# 使用方法:
#   ./cleanup-parallel.sh [--archive] [--force]
#   ./cleanup-parallel.sh --dry-run

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/shared-progress-lock.sh"

CLAUDE_DIR="${CLAUDE_DIR:-.claude}"
PROGRESS_FILE="${CLAUDE_DIR}/shared-progress.yml"
ARCHIVE_DIR="${CLAUDE_DIR}/archive"

# カラー出力
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ヘルプ表示
show_help() {
    cat << EOF
Parallel Strategy クリーンアップスクリプト

使用方法:
  $0 [オプション]

オプション:
  --dry-run    実際には削除せず、削除対象を表示のみ
  --archive    shared-progress.yml を削除せずアーカイブ
  --force      確認なしで実行
  --help       このヘルプを表示

例:
  $0 --dry-run          # 削除対象を確認
  $0 --archive          # アーカイブして削除
  $0 --force            # 確認なしで削除
  $0 --archive --force  # 確認なしでアーカイブして削除
EOF
}

# 進捗確認
check_all_done() {
    if [ ! -f "$PROGRESS_FILE" ]; then
        echo -e "${YELLOW}⚠️ shared-progress.yml が見つかりません${NC}"
        return 1
    fi
    
    python3 << 'PYTHON_SCRIPT'
import yaml
import sys

PROGRESS_FILE = '.claude/shared-progress.yml'

with open(PROGRESS_FILE, 'r') as f:
    data = yaml.safe_load(f)

total_tasks = 0
done_tasks = 0
in_progress = []

for group_name, group_data in data.get('groups', {}).items():
    for task in group_data.get('tasks', []):
        total_tasks += 1
        status = task.get('status', 'pending')
        if status == 'done':
            done_tasks += 1
        elif status == 'in_progress':
            in_progress.append(f"Task {task['id']} ({task['name']}) - {group_name}")

if in_progress:
    print("⚠️ 実行中のタスクがあります:")
    for task in in_progress:
        print(f"   - {task}")
    sys.exit(1)

if done_tasks < total_tasks:
    pending = total_tasks - done_tasks
    print(f"⚠️ 未完了のタスクがあります: {pending}/{total_tasks}")
    sys.exit(2)

print(f"✅ 全タスク完了: {done_tasks}/{total_tasks}")
sys.exit(0)
PYTHON_SCRIPT
}

# worktree 一覧を取得
get_worktrees() {
    if [ ! -f "$PROGRESS_FILE" ]; then
        return
    fi
    
    python3 << 'PYTHON_SCRIPT'
import yaml
import os

PROGRESS_FILE = '.claude/shared-progress.yml'

with open(PROGRESS_FILE, 'r') as f:
    data = yaml.safe_load(f)

main_worktree = data.get('main_worktree', os.getcwd())

for group_name, group_data in data.get('groups', {}).items():
    worktree_path = group_data.get('worktree', '')
    if worktree_path:
        # 相対パスを絶対パスに変換
        if worktree_path.startswith('.git/'):
            full_path = os.path.join(main_worktree, worktree_path)
        else:
            full_path = worktree_path
        print(f"{group_name}:{full_path}")
PYTHON_SCRIPT
}

# クリーンアップ実行
do_cleanup() {
    local dry_run="$1"
    local archive="$2"
    
    echo "🧹 Parallel Strategy クリーンアップ"
    echo "=================================="
    echo
    
    # 1. worktree の削除
    echo "📁 Worktree の削除:"
    local worktrees=$(get_worktrees)
    
    if [ -z "$worktrees" ]; then
        echo "   (削除対象なし)"
    else
        while IFS=: read -r group_name worktree_path; do
            if [ -d "$worktree_path" ]; then
                if [ "$dry_run" = "true" ]; then
                    echo "   [DRY-RUN] 削除予定: $group_name ($worktree_path)"
                else
                    echo "   削除中: $group_name ($worktree_path)"
                    # Phantom を使用して削除（存在する場合）
                    if command -v phantom &> /dev/null; then
                        phantom delete "$group_name" 2>/dev/null || rm -rf "$worktree_path"
                    else
                        rm -rf "$worktree_path"
                    fi
                    echo -e "   ${GREEN}✅ 削除完了${NC}"
                fi
            else
                echo "   スキップ: $group_name (既に存在しません)"
            fi
        done <<< "$worktrees"
    fi
    echo
    
    # 2. shared-progress.yml の処理
    echo "📄 shared-progress.yml の処理:"
    if [ -f "$PROGRESS_FILE" ]; then
        if [ "$archive" = "true" ]; then
            if [ "$dry_run" = "true" ]; then
                echo "   [DRY-RUN] アーカイブ予定: $PROGRESS_FILE → $ARCHIVE_DIR/"
            else
                mkdir -p "$ARCHIVE_DIR"
                local timestamp=$(date +"%Y%m%d-%H%M%S")
                local feature=$(grep "^feature:" "$PROGRESS_FILE" | awk '{print $2}' || echo "unknown")
                local archive_name="shared-progress-${feature}-${timestamp}.yml"
                mv "$PROGRESS_FILE" "$ARCHIVE_DIR/$archive_name"
                echo -e "   ${GREEN}✅ アーカイブ完了: $ARCHIVE_DIR/$archive_name${NC}"
            fi
        else
            if [ "$dry_run" = "true" ]; then
                echo "   [DRY-RUN] 削除予定: $PROGRESS_FILE"
            else
                rm -f "$PROGRESS_FILE"
                echo -e "   ${GREEN}✅ 削除完了${NC}"
            fi
        fi
    else
        echo "   (既に存在しません)"
    fi
    echo
    
    # 3. ロックファイルの削除
    echo "🔒 ロックファイルの削除:"
    if [ -d "$LOCK_DIR" ]; then
        if [ "$dry_run" = "true" ]; then
            echo "   [DRY-RUN] 削除予定: $LOCK_DIR"
        else
            rm -rf "$LOCK_DIR"
            echo -e "   ${GREEN}✅ 削除完了${NC}"
        fi
    else
        echo "   (ロックなし)"
    fi
    echo
    
    # 4. workflow-state.yml の phase をリセット
    local state_file="${CLAUDE_DIR}/workflow-state.yml"
    echo "📋 workflow-state.yml のリセット:"
    if [ -f "$state_file" ]; then
        if [ "$dry_run" = "true" ]; then
            echo "   [DRY-RUN] リセット予定: strategy を削除、phase を cleanup に"
        else
            python3 << PYTHON_SCRIPT
import yaml
import sys

STATE_FILE = '$state_file'

try:
    with open(STATE_FILE, 'r') as f:
        data = yaml.safe_load(f)
    
    # データが dict でない場合は新規作成
    if not isinstance(data, dict):
        data = {}
except:
    data = {}

# Parallel Strategy 関連をリセット
data['phase'] = 'cleanup'
data.pop('strategy', None)
data.pop('groups', None)

with open(STATE_FILE, 'w') as f:
    yaml.dump(data, f, default_flow_style=False, allow_unicode=True, sort_keys=False)
PYTHON_SCRIPT
            echo -e "   ${GREEN}✅ リセット完了${NC}"
        fi
    else
        echo "   (存在しません)"
    fi
    echo
    
    # 完了メッセージ
    if [ "$dry_run" = "true" ]; then
        echo "=================================="
        echo "これは DRY-RUN です。実際には何も削除されていません。"
        echo "実行するには --dry-run を外してください。"
    else
        echo "=================================="
        echo -e "${GREEN}✅ クリーンアップ完了${NC}"
        echo
        echo "次のステップ:"
        echo "   /cleanup を実行して PR をマージしてください。"
    fi
}

# メイン処理
main() {
    local dry_run="false"
    local archive="false"
    local force="false"
    
    # 引数解析
    while [ $# -gt 0 ]; do
        case "$1" in
            --dry-run)
                dry_run="true"
                shift
                ;;
            --archive)
                archive="true"
                shift
                ;;
            --force)
                force="true"
                shift
                ;;
            --help|-h)
                show_help
                exit 0
                ;;
            *)
                echo "❌ 不明なオプション: $1"
                show_help
                exit 1
                ;;
        esac
    done
    
    # 進捗確認（dry-run でない場合）
    if [ "$dry_run" = "false" ] && [ "$force" = "false" ]; then
        echo "📊 進捗を確認中..."
        if ! check_all_done; then
            echo
            echo -e "${YELLOW}⚠️ 全タスクが完了していません。${NC}"
            echo "   --force オプションで強制実行できます。"
            exit 1
        fi
        echo
        
        # 確認
        echo "以下の操作を行います:"
        echo "   - 全 worktree を削除"
        if [ "$archive" = "true" ]; then
            echo "   - shared-progress.yml をアーカイブ"
        else
            echo "   - shared-progress.yml を削除"
        fi
        echo "   - ロックファイルを削除"
        echo "   - workflow-state.yml をリセット"
        echo
        read -p "続行しますか？ [y/N] " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "キャンセルしました"
            exit 0
        fi
    fi
    
    do_cleanup "$dry_run" "$archive"
}

main "$@"
