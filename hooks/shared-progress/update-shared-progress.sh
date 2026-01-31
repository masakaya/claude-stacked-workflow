#!/bin/bash
# update-shared-progress.sh
#
# shared-progress.yml を安全に更新するためのスクリプト
# ロック機構を使用して同時書き込みを防止
#
# 使用方法:
#   ./update-shared-progress.sh complete <task_id>
#   ./update-shared-progress.sh start <task_id>
#   ./update-shared-progress.sh cancel <task_id>
#   ./update-shared-progress.sh status
#   ./update-shared-progress.sh summary
#   ./update-shared-progress.sh cleanup-worktree <group_name>
#   ./update-shared-progress.sh validate
#   ./update-shared-progress.sh unlock  # 緊急用

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/shared-progress-lock.sh"

CLAUDE_DIR="${CLAUDE_DIR:-.claude}"
PROGRESS_FILE="${CLAUDE_DIR}/shared-progress.yml"
ARCHIVE_DIR="${CLAUDE_DIR}/archive"

# ヘルプ表示
show_help() {
    cat << EOF
shared-progress.yml 更新スクリプト

使用方法:
  $0 complete <task_id> [--pr <pr_number>]  タスクを完了にする
  $0 start <task_id>                        タスクを開始にする
  $0 pending <task_id>                      タスクを待機に戻す
  $0 cancel <task_id>                       タスクをキャンセル（pending に戻す + 理由記録）
  $0 status                                 全体の進捗を表示
  $0 summary                                次のアクション可視化（ready/blocked）
  $0 cleanup-worktree <group_name>          削除された worktree のグループを除去
  $0 validate                               shared-progress.yml と実際の worktree の整合性を検証
  $0 lock-status                            ロック状態を確認
  $0 unlock                                 ロックを強制解除（緊急用）

例:
  $0 complete 2 --pr 123
  $0 start 4
  $0 cancel 3
  $0 cleanup-worktree chain-a
  $0 validate
  $0 status
  $0 summary
EOF
}

# shared-progress.yml が存在するか確認
check_progress_file() {
    if [ ! -f "$PROGRESS_FILE" ]; then
        echo "❌ $PROGRESS_FILE が見つかりません"
        echo "   Parallel Strategy が有効になっていることを確認してください。"
        exit 1
    fi
}

# version をインクリメント
increment_version() {
    local current_version=$(grep "^version:" "$PROGRESS_FILE" | awk '{print $2}' || echo "0")
    local new_version=$((current_version + 1))
    
    if grep -q "^version:" "$PROGRESS_FILE"; then
        sed -i.bak "s/^version:.*/version: $new_version/" "$PROGRESS_FILE"
    else
        # version がなければ追加
        sed -i.bak "1a\\
version: $new_version" "$PROGRESS_FILE"
    fi
    rm -f "${PROGRESS_FILE}.bak"
}

# updated_at を更新
update_timestamp() {
    local now=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    sed -i.bak "s/^updated_at:.*/updated_at: $now/" "$PROGRESS_FILE"
    rm -f "${PROGRESS_FILE}.bak"
}

# タスクのステータスを更新
update_task_status() {
    local task_id="$1"
    local new_status="$2"
    local pr_number="${3:-}"
    
    check_progress_file
    
    # ロック取得
    if ! acquire_lock; then
        echo "❌ 更新に失敗しました"
        exit 1
    fi
    
    # trap で確実にロック解放
    trap 'release_lock' EXIT
    
    echo "📝 Task $task_id を '$new_status' に更新中..."
    
    # タスクの存在確認
    if ! grep -q "id: $task_id" "$PROGRESS_FILE"; then
        echo "❌ Task $task_id が見つかりません"
        release_lock
        trap - EXIT
        exit 1
    fi
    
    # 自動バックアップ（更新前）
    mkdir -p "$ARCHIVE_DIR"
    cp "$PROGRESS_FILE" "$ARCHIVE_DIR/latest.yml"
    
    # Python を使用して YAML を安全に更新
    python3 << PYTHON_SCRIPT
import yaml
import sys
from datetime import datetime, timezone

with open('$PROGRESS_FILE', 'r') as f:
    data = yaml.safe_load(f)

task_found = False
for group_name, group_data in data.get('groups', {}).items():
    for task in group_data.get('tasks', []):
        if task.get('id') == $task_id:
            task['status'] = '$new_status'
            
            # in_progress 開始時に started_at を記録（heartbeat 用）
            if '$new_status' == 'in_progress':
                task['started_at'] = datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
            
            # done 時に completed_at を記録
            if '$new_status' == 'done':
                task['completed_at'] = datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
                # started_at があれば所要時間を計算
                if 'started_at' in task:
                    try:
                        start = datetime.fromisoformat(task['started_at'].replace('Z', '+00:00'))
                        end = datetime.now(timezone.utc)
                        duration_minutes = int((end - start).total_seconds() / 60)
                        task['duration_minutes'] = duration_minutes
                    except:
                        pass
            
            if '$pr_number':
                task['pr_number'] = int('$pr_number') if '$pr_number'.isdigit() else None
            task_found = True
            break
    if task_found:
        break

if not task_found:
    print("❌ Task $task_id が見つかりません", file=sys.stderr)
    sys.exit(1)

with open('$PROGRESS_FILE', 'w') as f:
    yaml.dump(data, f, default_flow_style=False, allow_unicode=True, sort_keys=False)
PYTHON_SCRIPT
    
    # version と timestamp を更新
    increment_version
    update_timestamp
    
    echo "✅ Task $task_id を '$new_status' に更新しました"
    
    # 依存解消の通知
    if [ "$new_status" = "done" ]; then
        check_unblocked_tasks "$task_id"
    fi
    
    # ロック解放
    release_lock
    trap - EXIT
}

# 依存が解消されたタスクをチェック
check_unblocked_tasks() {
    local completed_task_id="$1"
    
    # Python で依存チェック
    python3 << PYTHON_SCRIPT
import yaml

with open('$PROGRESS_FILE', 'r') as f:
    data = yaml.safe_load(f)

completed_tasks = set()
for group_name, group_data in data.get('groups', {}).items():
    for task in group_data.get('tasks', []):
        if task.get('status') == 'done':
            completed_tasks.add(task.get('id'))

unblocked = []
for group_name, group_data in data.get('groups', {}).items():
    for task in group_data.get('tasks', []):
        if task.get('status') == 'pending':
            deps = task.get('depends_on', [])
            if deps and all(d in completed_tasks for d in deps):
                unblocked.append((task.get('id'), task.get('name'), group_name))

if unblocked:
    print()
    print("💡 実行可能になったタスク:")
    for task_id, task_name, group in unblocked:
        print(f"   - Task {task_id}（{task_name}）← {group}")
PYTHON_SCRIPT
}

# 進捗状況を表示
show_status() {
    check_progress_file
    
    python3 << PYTHON_SCRIPT
import yaml

with open('$PROGRESS_FILE', 'r') as f:
    data = yaml.safe_load(f)

print(f"## 全体進捗（Parallel Strategy）")
print(f"Feature: {data.get('feature', 'N/A')}")
print()

total_done = 0
total_tasks = 0

for group_name, group_data in data.get('groups', {}).items():
    tasks = group_data.get('tasks', [])
    done = sum(1 for t in tasks if t.get('status') == 'done')
    total = len(tasks)
    total_done += done
    total_tasks += total
    
    pct = int(done / total * 100) if total > 0 else 0
    status_icon = "✅" if done == total else "🔄"
    print(f"{group_name}: {done}/{total} {status_icon} ({pct}%)")
    
    for task in tasks:
        status = task.get('status', 'pending')
        icon = {"done": "✅", "in_progress": "🔄", "pending": "⏳"}.get(status, "❓")
        deps = task.get('depends_on', [])
        dep_str = f" (depends: {deps})" if deps else ""
        pr = task.get('pr_number')
        pr_str = f" PR#{pr}" if pr else ""
        print(f"  {icon} Task {task['id']}: {task['name']}{dep_str}{pr_str}")
    print()

total_pct = int(total_done / total_tasks * 100) if total_tasks > 0 else 0
print(f"合計: {total_done}/{total_tasks} ({total_pct}%)")
PYTHON_SCRIPT
}

# サマリー表示（次のアクション可視化）
show_summary() {
    check_progress_file
    
    python3 << 'PYTHON_SCRIPT'
import yaml
from datetime import datetime, timezone

PROGRESS_FILE = '.claude/shared-progress.yml'
STALE_THRESHOLD_MINUTES = 60  # 60分以上更新がなければ stale 警告

with open(PROGRESS_FILE, 'r') as f:
    data = yaml.safe_load(f)

# 完了タスク ID を収集
done_tasks = set()
all_tasks = {}

for group_name, group_data in data.get('groups', {}).items():
    for task in group_data.get('tasks', []):
        task_id = task.get('id')
        all_tasks[task_id] = {**task, 'group': group_name}
        if task.get('status') == 'done':
            done_tasks.add(task_id)

# タスクを分類
ready_tasks = []      # 実行可能（依存解消済み、pending）
blocked_tasks = []    # ブロック中（依存未解消）
in_progress = []      # 実行中
stale_tasks = []      # 長時間 in_progress

now = datetime.now(timezone.utc)

for task_id, task in all_tasks.items():
    status = task.get('status', 'pending')
    deps = task.get('depends_on', [])
    group = task.get('group')
    
    if status == 'done':
        continue
    
    if status == 'in_progress':
        # stale チェック
        started_at = task.get('started_at')
        elapsed_str = ""
        is_stale = False
        
        if started_at:
            try:
                start_time = datetime.fromisoformat(started_at.replace('Z', '+00:00'))
                elapsed = now - start_time
                elapsed_minutes = int(elapsed.total_seconds() / 60)
                elapsed_str = f" ({elapsed_minutes}m)"
                if elapsed_minutes >= STALE_THRESHOLD_MINUTES:
                    is_stale = True
            except:
                pass
        
        if is_stale:
            stale_tasks.append({
                'id': task_id,
                'name': task.get('name'),
                'group': group,
                'elapsed': elapsed_str
            })
        else:
            in_progress.append({
                'id': task_id,
                'name': task.get('name'),
                'group': group,
                'elapsed': elapsed_str
            })
        continue
    
    # pending の場合
    if deps:
        # 依存チェック
        unmet_deps = [d for d in deps if d not in done_tasks]
        if unmet_deps:
            blocked_tasks.append({
                'id': task_id,
                'name': task.get('name'),
                'group': group,
                'blocked_by': unmet_deps
            })
        else:
            ready_tasks.append({
                'id': task_id,
                'name': task.get('name'),
                'group': group
            })
    else:
        # 依存なし = ready
        ready_tasks.append({
            'id': task_id,
            'name': task.get('name'),
            'group': group
        })

# 出力
print("🧭 Parallel Status Summary")
print("=" * 40)
print()

# Stale 警告（最優先）
if stale_tasks:
    print("⚠️  STALE（長時間 in_progress）:")
    for t in stale_tasks:
        print(f"   Task {t['id']} {t['name']}{t['elapsed']} [{t['group']}]")
        print(f"      → クラッシュの可能性。cancel または complete を検討")
    print()

# 実行中
if in_progress:
    print("🔄 実行中:")
    for t in in_progress:
        print(f"   Task {t['id']} {t['name']}{t['elapsed']} [{t['group']}]")
    print()

# Ready（次にやるべき）
if ready_tasks:
    print("▶️  READY（実行可能）:")
    for t in ready_tasks:
        print(f"   Task {t['id']} {t['name']} [{t['group']}]")
    print()

# Blocked
if blocked_tasks:
    print("⏳ BLOCKED（依存待ち）:")
    for t in blocked_tasks:
        blocked_str = ', '.join(str(b) for b in t['blocked_by'])
        print(f"   Task {t['id']} {t['name']} [{t['group']}]")
        print(f"      ← blocked by Task {blocked_str}")
    print()

# 完了数
done_count = len(done_tasks)
total_count = len(all_tasks)
print("=" * 40)
print(f"進捗: {done_count}/{total_count} ({int(done_count/total_count*100) if total_count else 0}%)")

if ready_tasks:
    first_ready = ready_tasks[0]
    print()
    print(f"💡 次のアクション: Task {first_ready['id']}（{first_ready['name']}）を開始")
    print(f"   → ./update-shared-progress.sh start {first_ready['id']}")
elif not in_progress and not blocked_tasks:
    print()
    print("🎉 全タスク完了！ cleanup-parallel.sh を実行してください。")
PYTHON_SCRIPT
}

# worktree の整合性を検証
validate_worktrees() {
    check_progress_file
    
    echo "🔍 worktree の整合性を検証中..."
    echo
    
    python3 << 'PYTHON_SCRIPT'
import yaml
import os
import sys

PROGRESS_FILE = os.environ.get('PROGRESS_FILE', '.claude/shared-progress.yml')

with open(PROGRESS_FILE, 'r') as f:
    data = yaml.safe_load(f)

main_worktree = data.get('main_worktree', os.getcwd())
issues = []
valid_groups = []

for group_name, group_data in data.get('groups', {}).items():
    worktree_path = group_data.get('worktree', '')
    
    # 相対パスを絶対パスに変換
    if worktree_path.startswith('.git/'):
        full_path = os.path.join(main_worktree, worktree_path)
    else:
        full_path = worktree_path
    
    if os.path.exists(full_path):
        valid_groups.append(group_name)
        print(f"✅ {group_name}: {worktree_path}")
    else:
        issues.append({
            'group': group_name,
            'path': worktree_path,
            'issue': 'worktree が存在しません'
        })
        print(f"❌ {group_name}: {worktree_path} (存在しません)")

print()

if issues:
    print("⚠️ 問題が見つかりました:")
    print()
    for issue in issues:
        print(f"   {issue['group']}: {issue['issue']}")
        print(f"      パス: {issue['path']}")
    print()
    print("解決方法:")
    print("   1. worktree を再作成: phantom create <group_name>")
    print("   2. グループを削除: ./update-shared-progress.sh cleanup-worktree <group_name>")
    sys.exit(1)
else:
    print("✅ すべての worktree が正常です")
    sys.exit(0)
PYTHON_SCRIPT
}

# 削除された worktree のグループを除去
cleanup_worktree() {
    local group_name="$1"
    
    check_progress_file
    
    if [ -z "$group_name" ]; then
        echo "❌ グループ名を指定してください"
        exit 1
    fi
    
    # ロック取得
    if ! acquire_lock; then
        echo "❌ 更新に失敗しました"
        exit 1
    fi
    
    trap 'release_lock' EXIT
    
    echo "🗑️ グループ '$group_name' を shared-progress.yml から削除中..."
    
    python3 << PYTHON_SCRIPT
import yaml
import sys

PROGRESS_FILE = '$PROGRESS_FILE'
GROUP_NAME = '$group_name'

with open(PROGRESS_FILE, 'r') as f:
    data = yaml.safe_load(f)

groups = data.get('groups', {})

if GROUP_NAME not in groups:
    print(f"❌ グループ '{GROUP_NAME}' が見つかりません")
    print(f"   存在するグループ: {list(groups.keys())}")
    sys.exit(1)

# 削除前の情報を表示
group_data = groups[GROUP_NAME]
tasks = group_data.get('tasks', [])
print(f"削除されるタスク:")
for task in tasks:
    status = task.get('status', 'pending')
    print(f"   - Task {task['id']}: {task['name']} ({status})")

# グループを削除
del groups[GROUP_NAME]
data['groups'] = groups

# version をインクリメント
data['version'] = data.get('version', 0) + 1

# updated_at を更新
from datetime import datetime
data['updated_at'] = datetime.utcnow().strftime('%Y-%m-%dT%H:%M:%SZ')

with open(PROGRESS_FILE, 'w') as f:
    yaml.dump(data, f, default_flow_style=False, allow_unicode=True, sort_keys=False)

print()
print(f"✅ グループ '{GROUP_NAME}' を削除しました")
PYTHON_SCRIPT
    
    release_lock
    trap - EXIT
}

# タスクをキャンセル（pending に戻す + 理由記録）
cancel_task() {
    local task_id="$1"
    local reason="${2:-ユーザーによるキャンセル}"
    
    check_progress_file
    
    if [ -z "$task_id" ]; then
        echo "❌ task_id を指定してください"
        exit 1
    fi
    
    # ロック取得
    if ! acquire_lock; then
        echo "❌ 更新に失敗しました"
        exit 1
    fi
    
    trap 'release_lock' EXIT
    
    echo "⏹️ Task $task_id をキャンセル中..."
    
    python3 << PYTHON_SCRIPT
import yaml
import sys
from datetime import datetime

PROGRESS_FILE = '$PROGRESS_FILE'
TASK_ID = $task_id
REASON = '$reason'

with open(PROGRESS_FILE, 'r') as f:
    data = yaml.safe_load(f)

task_found = False
previous_status = None

for group_name, group_data in data.get('groups', {}).items():
    for task in group_data.get('tasks', []):
        if task.get('id') == TASK_ID:
            previous_status = task.get('status')
            task['status'] = 'pending'
            task['cancelled_at'] = datetime.utcnow().strftime('%Y-%m-%dT%H:%M:%SZ')
            task['cancel_reason'] = REASON
            # PR 番号があれば保持（再開時に使用可能）
            task_found = True
            break
    if task_found:
        break

if not task_found:
    print(f"❌ Task {TASK_ID} が見つかりません")
    sys.exit(1)

if previous_status == 'pending':
    print(f"⚠️ Task {TASK_ID} は既に pending です")
    sys.exit(0)

# version をインクリメント
data['version'] = data.get('version', 0) + 1
data['updated_at'] = datetime.utcnow().strftime('%Y-%m-%dT%H:%M:%SZ')

with open(PROGRESS_FILE, 'w') as f:
    yaml.dump(data, f, default_flow_style=False, allow_unicode=True, sort_keys=False)

print(f"✅ Task {TASK_ID} をキャンセルしました")
print(f"   前のステータス: {previous_status}")
print(f"   理由: {REASON}")
PYTHON_SCRIPT
    
    release_lock
    trap - EXIT
}

# メイン処理
main() {
    if [ $# -eq 0 ]; then
        show_help
        exit 0
    fi
    
    local command="$1"
    shift
    
    case "$command" in
        complete)
            local task_id="${1:-}"
            local pr_number=""
            shift || true
            while [ $# -gt 0 ]; do
                case "$1" in
                    --pr)
                        pr_number="${2:-}"
                        shift 2
                        ;;
                    *)
                        shift
                        ;;
                esac
            done
            if [ -z "$task_id" ]; then
                echo "❌ task_id を指定してください"
                exit 1
            fi
            update_task_status "$task_id" "done" "$pr_number"
            ;;
        start)
            local task_id="${1:-}"
            if [ -z "$task_id" ]; then
                echo "❌ task_id を指定してください"
                exit 1
            fi
            update_task_status "$task_id" "in_progress"
            ;;
        pending)
            local task_id="${1:-}"
            if [ -z "$task_id" ]; then
                echo "❌ task_id を指定してください"
                exit 1
            fi
            update_task_status "$task_id" "pending"
            ;;
        status)
            show_status
            ;;
        summary)
            show_summary
            ;;
        cancel)
            local task_id="${1:-}"
            local reason="${2:-}"
            if [ -z "$task_id" ]; then
                echo "❌ task_id を指定してください"
                exit 1
            fi
            cancel_task "$task_id" "$reason"
            ;;
        cleanup-worktree)
            local group_name="${1:-}"
            if [ -z "$group_name" ]; then
                echo "❌ グループ名を指定してください"
                exit 1
            fi
            cleanup_worktree "$group_name"
            ;;
        validate)
            validate_worktrees
            ;;
        lock-status)
            check_lock_status
            ;;
        unlock)
            force_release_lock
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            echo "❌ 不明なコマンド: $command"
            show_help
            exit 1
            ;;
    esac
}

main "$@"
