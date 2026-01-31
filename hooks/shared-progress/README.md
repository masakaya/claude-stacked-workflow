# Shared Progress Hooks

Parallel Strategy で使用する `shared-progress.yml` の同時書き込みを防止するためのロック機構と、依存関係の循環検出機能。

## 概要

複数の Claude Code セッションが同時に `shared-progress.yml` を更新しようとすると、データ競合が発生する可能性があります。このフックはファイルロックを使用して、安全な更新を保証します。

また、タスクの依存関係に循環がある場合（A→B→C→A）、永遠に待機状態になるデッドロックが発生します。循環検出機能でこれを事前に防止します。

## ファイル構成

```
hooks/shared-progress/
├── README.md                      # このファイル
├── shared-progress-lock.sh        # ロック機構（ライブラリ）
├── update-shared-progress.sh      # 更新スクリプト（メイン）
├── check-dependency-cycle.sh      # 循環依存検出
└── cleanup-parallel.sh            # Parallel Strategy 完了後のクリーンアップ
```

## 使用方法

### タスクの完了を記録

```bash
./hooks/shared-progress/update-shared-progress.sh complete 2 --pr 123
```

出力例:
```
🔒 ロック取得中...
✅ ロック取得成功
📝 Task 2 を 'done' に更新中...
✅ Task 2 を 'done' に更新しました

💡 実行可能になったタスク:
   - Task 4（認証サービス）← chain-b

🔓 ロック解放
```

### タスクの開始を記録

```bash
./hooks/shared-progress/update-shared-progress.sh start 4
```

### 進捗状況を表示

```bash
./hooks/shared-progress/update-shared-progress.sh status
```

### サマリー表示（次のアクション可視化）

```bash
./hooks/shared-progress/update-shared-progress.sh summary
```

出力例:
```
🧭 Parallel Status Summary
========================================

⚠️  STALE（長時間 in_progress）:
   Task 2 パスワードハッシュ化 (65m) [chain-a]
      → クラッシュの可能性。cancel または complete を検討

🔄 実行中:
   Task 3 JWT生成 (15m) [chain-a]

▶️  READY（実行可能）:
   Task 5 ログインAPI [chain-b]

⏳ BLOCKED（依存待ち）:
   Task 4 認証サービス [chain-b]
      ← blocked by Task 2
   Task 6 E2Eテスト [chain-b]
      ← blocked by Task 4, 5

========================================
進捗: 1/6 (16%)

💡 次のアクション: Task 5（ログインAPI）を開始
   → ./update-shared-progress.sh start 5
```

**表示内容:**
- ⚠️ STALE: 60分以上 in_progress のタスク（クラッシュの可能性）
- 🔄 実行中: 現在実行中のタスク（経過時間付き）
- ▶️ READY: 依存が解消され、実行可能なタスク
- ⏳ BLOCKED: 依存待ちのタスク

出力例:
```
## 全体進捗（Parallel Strategy）
Feature: user-auth

chain-a: 2/3 🔄 (67%)
  ✅ Task 1: User モデル作成 PR#121
  ✅ Task 2: パスワードハッシュ化 PR#123
  ⏳ Task 3: JWT生成

chain-b: 0/3 🔄 (0%)
  ⏳ Task 4: 認証サービス (depends: [2])
  ⏳ Task 5: ログインAPI
  ⏳ Task 6: E2Eテスト (depends: [4, 5])

合計: 2/6 (33%)
```

### ロック状態を確認

```bash
./hooks/shared-progress/update-shared-progress.sh lock-status
```

出力例:
```
🔒 ロック中
   PID: 12345
   経過: 3秒
   状態: active（有効）
```

### ロックを強制解除（緊急用）

```bash
./hooks/shared-progress/update-shared-progress.sh unlock
```

⚠️ セッションがクラッシュしてロックが残った場合のみ使用してください。

### タスクをキャンセル

```bash
./hooks/shared-progress/update-shared-progress.sh cancel 3
./hooks/shared-progress/update-shared-progress.sh cancel 3 "設計変更のため"
```

出力例:
```
⏹️ Task 3 をキャンセル中...
✅ Task 3 をキャンセルしました
   前のステータス: in_progress
   理由: 設計変更のため
```

キャンセルされたタスクは `pending` に戻り、`cancelled_at` と `cancel_reason` が記録されます。

### worktree の整合性を検証

```bash
./hooks/shared-progress/update-shared-progress.sh validate
```

出力例（正常）:
```
🔍 worktree の整合性を検証中...

✅ chain-a: .git/phantom/worktrees/chain-a
✅ chain-b: .git/phantom/worktrees/chain-b

✅ すべての worktree が正常です
```

出力例（問題あり）:
```
🔍 worktree の整合性を検証中...

✅ chain-a: .git/phantom/worktrees/chain-a
❌ chain-b: .git/phantom/worktrees/chain-b (存在しません)

⚠️ 問題が見つかりました:

   chain-b: worktree が存在しません
      パス: .git/phantom/worktrees/chain-b

解決方法:
   1. worktree を再作成: phantom create chain-b
   2. グループを削除: ./update-shared-progress.sh cleanup-worktree chain-b
```

### 削除された worktree のグループを除去

```bash
./hooks/shared-progress/update-shared-progress.sh cleanup-worktree chain-b
```

出力例:
```
🗑️ グループ 'chain-b' を shared-progress.yml から削除中...
削除されるタスク:
   - Task 4: 認証サービス (pending)
   - Task 5: ログインAPI (in_progress)
   - Task 6: E2Eテスト (pending)

✅ グループ 'chain-b' を削除しました
```

⚠️ このコマンドは `shared-progress.yml` からグループを完全に削除します。
タスクの進捗情報も失われるため、慎重に使用してください。

## 自動バックアップ

`update-shared-progress.sh` でステータスを更新するたびに、自動的にバックアップが作成されます。

**バックアップ場所:**
```
.claude/archive/latest.yml
```

**用途:**
- 誤操作からの復旧
- main worktree の shared-progress.yml 消失時の復旧

**復旧方法:**
```bash
cp .claude/archive/latest.yml .claude/shared-progress.yml
```

## Heartbeat / Stale 検出

タスクが `in_progress` に変更されると、`started_at` が自動的に記録されます。

```yaml
- id: 2
  name: パスワードハッシュ化
  status: in_progress
  started_at: '2026-01-31T05:28:23Z'
```

**Stale 検出:**
- `summary` コマンドで 60分以上 `in_progress` のタスクを警告
- クラッシュや強制終了で `in_progress` のまま放置されたタスクを検出

```
⚠️  STALE（長時間 in_progress）:
   Task 2 パスワードハッシュ化 (65m) [chain-a]
      → クラッシュの可能性。cancel または complete を検討
```

**完了時の記録:**
```yaml
- id: 2
  name: パスワードハッシュ化
  status: done
  started_at: '2026-01-31T05:28:23Z'
  completed_at: '2026-01-31T05:45:10Z'
  duration_minutes: 16
  pr_number: 123
```

## 循環依存検出

### 使用方法

```bash
./hooks/shared-progress/check-dependency-cycle.sh
# または
./hooks/shared-progress/check-dependency-cycle.sh .claude/workflow-state.yml
```

### 循環なしの場合

```
✅ 循環依存はありません（6 タスクをチェック）
```

### 循環ありの場合

```
❌ 循環依存を検出しました！

循環パス:
   Task 2（パスワードハッシュ化）[chain-a]
      ↓ depends_on
   Task 4（認証サービス）[chain-b]
      ↓ depends_on
   Task 6（E2Eテスト）[chain-b]
      ↓ depends_on
   Task 2（パスワードハッシュ化）[chain-a] ← 循環！

解決方法:
1. Task 6（E2Eテスト）の depends_on から 2 を削除
2. タスクを分割して依存関係を整理
3. 依存の向きを見直す（本当に必要な依存か確認）

修正してから再度実行してください。
```

### /task-planner での使用

`/task-planner` の最初のステップで自動的に循環チェックが行われます。
循環が検出された場合は `/plan` に戻って依存関係を修正する必要があります。

## ロック機構

### 仕組み

1. **mkdir アトミック操作**: `mkdir` は OS レベルでアトミック。同時に同じディレクトリを作成できない。
2. **PID 記録**: ロック所有者の PID を記録し、プロセス終了を検出可能。
3. **タイムアウト**: 30秒でロック取得を諦める。
4. **Stale lock 検出**: プロセス終了済み or 5分以上経過したロックは無効とみなす。

### ロックファイル

```
.claude/.shared-progress.lock/
├── pid         # ロック所有者の PID
└── timestamp   # ロック取得時刻（Unix timestamp）
```

### 設定（環境変数）

| 変数 | デフォルト | 説明 |
|------|-----------|------|
| `LOCK_TIMEOUT` | 30 | ロック取得のタイムアウト（秒） |
| `LOCK_RETRY_INTERVAL` | 0.5 | リトライ間隔（秒） |
| `CLAUDE_DIR` | .claude | Claude 設定ディレクトリ |

## スキルからの使用

### /develop でのタスク完了時

```bash
# スキル内で呼び出し
./hooks/shared-progress/update-shared-progress.sh complete "$TASK_ID" --pr "$PR_NUMBER"
```

### /cleanup での Parallel Strategy 完了後

```bash
# 全タスク完了後のクリーンアップ
./hooks/shared-progress/cleanup-parallel.sh --archive
```

### ライブラリとして使用（シェルスクリプト内）

```bash
source ./hooks/shared-progress/shared-progress-lock.sh

# ロック取得
if acquire_lock; then
    # 安全に更新処理
    # ...
    
    release_lock
else
    echo "ロック取得失敗"
fi
```

## Parallel Strategy クリーンアップ

全タスク完了後、worktree や進捗ファイルを一括削除します。

### 使用方法

```bash
# 削除対象を確認（実際には削除しない）
./hooks/shared-progress/cleanup-parallel.sh --dry-run

# アーカイブして削除（推奨）
./hooks/shared-progress/cleanup-parallel.sh --archive

# 確認なしで削除
./hooks/shared-progress/cleanup-parallel.sh --force

# アーカイブ + 確認なし
./hooks/shared-progress/cleanup-parallel.sh --archive --force
```

### 実行内容

1. **全 worktree を削除**: `phantom delete` または `rm -rf`
2. **shared-progress.yml の処理**:
   - `--archive`: `.claude/archive/` に移動
   - なし: 削除
3. **ロックファイルを削除**: `.claude/.shared-progress.lock/`
4. **workflow-state.yml をリセット**: `strategy` を削除、`phase` を `cleanup` に

### 出力例（--dry-run）

```
🧹 Parallel Strategy クリーンアップ
==================================

📁 Worktree の削除:
   [DRY-RUN] 削除予定: chain-a (.git/phantom/worktrees/chain-a)
   [DRY-RUN] 削除予定: chain-b (.git/phantom/worktrees/chain-b)

📄 shared-progress.yml の処理:
   [DRY-RUN] アーカイブ予定: .claude/shared-progress.yml → .claude/archive/

🔒 ロックファイルの削除:
   [DRY-RUN] 削除予定: .claude/.shared-progress.lock

📋 workflow-state.yml のリセット:
   [DRY-RUN] リセット予定: strategy を削除、phase を cleanup に

==================================
これは DRY-RUN です。実際には何も削除されていません。
```

### アーカイブ場所

```
.claude/archive/
└── shared-progress-user-auth-20260131-143052.yml
```

ファイル名: `shared-progress-{feature}-{timestamp}.yml`

## エラーハンドリング

### ロック取得タイムアウト

```
❌ ロック取得タイムアウト（30秒）
   他のセッションが shared-progress.yml を更新中です。
   しばらく待ってから再試行してください。
```

**対処法:**
1. 他のセッションの更新が完了するまで待機
2. `./update-shared-progress.sh lock-status` でロック状態を確認
3. ロックが stale なら自動的にクリーンアップされる

### Stale lock

プロセスがクラッシュしてロックが残った場合、以下の条件で自動検出・クリーンアップ:

1. PID のプロセスが存在しない
2. ロック取得から5分以上経過

手動で解除する場合:
```bash
./hooks/shared-progress/update-shared-progress.sh unlock
```

## 依存関係

- **Bash**: 4.0+
- **Python 3**: PyYAML（標準的な環境にはインストール済み）

PyYAML がない場合:
```bash
pip install pyyaml
# または
pip3 install pyyaml
```

## 制限事項

- **NFS/ネットワークファイルシステム**: mkdir のアトミック性が保証されない場合あり
- **Windows**: 未対応（Linux/macOS のみ）
- **非常に高い並列数**: 10+ セッションでは待機時間が増加する可能性

## トラブルシューティング

### Q: ロックが解除されない

A: `./update-shared-progress.sh lock-status` で状態確認後、`unlock` で強制解除

### Q: Python エラーが出る

A: PyYAML がインストールされているか確認
```bash
python3 -c "import yaml; print('OK')"
```

### Q: Task が見つからないエラー

A: `shared-progress.yml` のタスク ID を確認。`status` コマンドで一覧表示可能。
