#!/bin/bash
# check-dependency-cycle.sh
#
# タスクの依存関係に循環がないかチェックするスクリプト
# /task-planner および /develop で使用
#
# 使用方法:
#   ./check-dependency-cycle.sh [progress_file]
#   ./check-dependency-cycle.sh                    # デフォルト: .claude/shared-progress.yml
#   ./check-dependency-cycle.sh plan.yml           # 指定ファイル

set -euo pipefail

CLAUDE_DIR="${CLAUDE_DIR:-.claude}"
DEFAULT_PROGRESS_FILE="${CLAUDE_DIR}/shared-progress.yml"
PROGRESS_FILE="${1:-$DEFAULT_PROGRESS_FILE}"

# ヘルプ表示
show_help() {
    cat << EOF
依存関係の循環検出スクリプト

使用方法:
  $0 [progress_file]

例:
  $0                           # .claude/shared-progress.yml をチェック
  $0 .claude/plan.yml          # 指定ファイルをチェック

出力:
  循環なし: exit 0, "✅ 循環依存はありません"
  循環あり: exit 1, 循環パスを表示
EOF
}

# 引数チェック
if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    show_help
    exit 0
fi

# ファイル存在チェック
if [ ! -f "$PROGRESS_FILE" ]; then
    echo "❌ ファイルが見つかりません: $PROGRESS_FILE"
    exit 2
fi

# Python で循環検出
python3 << 'PYTHON_SCRIPT'
import yaml
import sys
from collections import defaultdict

def load_tasks(filepath):
    """YAML ファイルからタスクを読み込む"""
    with open(filepath, 'r') as f:
        data = yaml.safe_load(f)
    
    tasks = {}
    
    # shared-progress.yml 形式（groups あり）
    if 'groups' in data:
        for group_name, group_data in data.get('groups', {}).items():
            for task in group_data.get('tasks', []):
                task_id = task.get('id')
                tasks[task_id] = {
                    'name': task.get('name', f'Task {task_id}'),
                    'depends_on': task.get('depends_on', []),
                    'group': group_name
                }
    # plan.yml 形式（tasks リスト）
    elif 'tasks' in data:
        for task in data.get('tasks', []):
            task_id = task.get('id')
            tasks[task_id] = {
                'name': task.get('name', f'Task {task_id}'),
                'depends_on': task.get('depends_on', []),
                'group': task.get('group', 'default')
            }
    
    return tasks

def detect_cycle(tasks):
    """DFS で循環を検出"""
    # 状態: 0=未訪問, 1=訪問中, 2=訪問済み
    state = defaultdict(int)
    parent = {}
    
    def dfs(node, path):
        """深さ優先探索で循環を検出"""
        state[node] = 1  # 訪問中
        path.append(node)
        
        deps = tasks.get(node, {}).get('depends_on', [])
        for dep in deps:
            if dep not in tasks:
                # 存在しないタスクへの依存（別のエラー）
                continue
            
            if state[dep] == 1:
                # 訪問中のノードに到達 = 循環発見
                cycle_start = path.index(dep)
                cycle = path[cycle_start:] + [dep]
                return cycle
            
            if state[dep] == 0:
                result = dfs(dep, path)
                if result:
                    return result
        
        state[node] = 2  # 訪問済み
        path.pop()
        return None
    
    # 全ノードから DFS
    for task_id in tasks:
        if state[task_id] == 0:
            cycle = dfs(task_id, [])
            if cycle:
                return cycle
    
    return None

def format_cycle(cycle, tasks):
    """循環パスを整形"""
    lines = []
    for i, task_id in enumerate(cycle):
        task = tasks.get(task_id, {})
        name = task.get('name', f'Task {task_id}')
        group = task.get('group', '')
        
        if i < len(cycle) - 1:
            lines.append(f"   Task {task_id}（{name}）[{group}]")
            lines.append(f"      ↓ depends_on")
        else:
            lines.append(f"   Task {task_id}（{name}）[{group}] ← 循環！")
    
    return '\n'.join(lines)

def suggest_fix(cycle, tasks):
    """修正方法を提案"""
    suggestions = []
    
    # 最後の依存を削除する提案
    last_task = cycle[-2]  # 循環の最後から2番目
    first_task = cycle[0]   # 循環の最初
    
    last_name = tasks.get(last_task, {}).get('name', f'Task {last_task}')
    first_name = tasks.get(first_task, {}).get('name', f'Task {first_task}')
    
    suggestions.append(f"1. Task {last_task}（{last_name}）の depends_on から {first_task} を削除")
    suggestions.append(f"2. タスクを分割して依存関係を整理")
    suggestions.append(f"3. 依存の向きを見直す（本当に必要な依存か確認）")
    
    return '\n'.join(suggestions)

def main():
    filepath = sys.argv[1] if len(sys.argv) > 1 else '.claude/shared-progress.yml'
    
    try:
        tasks = load_tasks(filepath)
    except Exception as e:
        print(f"❌ ファイル読み込みエラー: {e}", file=sys.stderr)
        sys.exit(2)
    
    if not tasks:
        print("⚠️ タスクが見つかりません")
        sys.exit(0)
    
    cycle = detect_cycle(tasks)
    
    if cycle:
        print("❌ 循環依存を検出しました！")
        print()
        print("循環パス:")
        print(format_cycle(cycle, tasks))
        print()
        print("解決方法:")
        print(suggest_fix(cycle, tasks))
        print()
        print("修正してから再度実行してください。")
        sys.exit(1)
    else:
        print(f"✅ 循環依存はありません（{len(tasks)} タスクをチェック）")
        sys.exit(0)

if __name__ == '__main__':
    main()
PYTHON_SCRIPT

exit $?
