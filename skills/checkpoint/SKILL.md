---
name: checkpoint
description: セッションの進捗を要約・保存し、次セッションで継続可能にする。トークン状況も確認。
triggers:
  - "/checkpoint"
  - "進捗を保存"
  - "セッションを保存"
---

# Checkpoint

セッションの進捗と学習内容を要約・保存するスキル。トークン使用状況も確認。

## 自動 vs 手動 Checkpoint

### 自動 Checkpoint（各スキルで自動実行）

以下のタイミングで自動的に checkpoint が作成されます：

| スキル | タイミング |
|--------|-----------|
| /design | 設計完了・承認時 |
| /reverse | 分析完了・承認時 |
| /plan | 計画完了・承認時 |
| /develop | 各タスク完了時 |
| /fix | 修正完了・PR更新時 |
| /test:add | テスト追加完了時 |

これらの checkpoint は `/abort` でロールバックする先として使用されます。

### 手動 Checkpoint（このスキル）

手動で `/checkpoint` を実行する場面：

- 長時間作業の途中で念のため保存
- コンテキスト使用率を確認したい時
- 自動 checkpoint に加えて追加で保存したい時
- セッション終了前に明示的に保存したい時

## Announcement

スキル発動時に宣言:
> "I'm using the checkpoint skill to save session progress and check context status."

## Purpose

- コンテキスト圧縮前に重要な情報を保存
- 次セッションでの継続を容易にする
- 学習内容（パターン、回避策）を永続化
- **トークン使用状況の確認と最適化提案**

## Workflow

```
1. トークン状況を確認
   - /context でコンテキスト使用量を確認
   - 危険信号がないかチェック
   - 必要に応じて最適化を提案

2. 現在の状態を収集
   - 作業中の機能/タスク
   - 完了したタスク
   - 未完了のタスク
   - 現在のブランチ
   
3. 学習内容を抽出
   - 発見したパターン
   - 回避策
   - 重要な設計判断
   
4. 次のステップを明確化
   - 次に何をすべきか
   - ブロッカーがあれば記録
   
5. ファイルに保存
   - .claude/sessions/YYYY-MM-DD-<project>.md
   
6. 次のアクションを提案
   - 継続可能 / /compact推奨 / 新セッション推奨
```

## Token Health Check

checkpoint実行時に自動で確認：

### 確認項目

| 項目 | 確認内容 |
|------|---------|
| コンテキスト使用率 | /context で確認 |
| 危険信号 | テストskip、結果省略、繰り返し修正 |
| MCP状況 | 有効なMCP数、不要なものがないか |

### 判定基準

| 使用率 | 状態 | 推奨アクション |
|--------|------|---------------|
| 0-50% | 🟢 健全 | 継続可能 |
| 50-70% | 🟡 注意 | フェーズ完了時に /compact 推奨 |
| 70-85% | 🟠 警告 | 即座に /compact を実行 |
| 85%+ | 🔴 危険 | 新セッションを開始 |

### 危険信号チェック

```
□ テストを .skip にしていないか
□ 結果を省略・要約していないか
□ 同じ修正を繰り返していないか
□ エラーを無視・隠蔽していないか
```

## Output Format

```markdown
# Session Checkpoint: <date> - <project>

## Context Health
- 使用率: XX% (🟢健全 / 🟡注意 / 🟠警告 / 🔴危険)
- 有効MCP: N個
- 推奨: 継続可能 / /compact推奨 / 新セッション推奨

## Current State
- Feature: <feature-name>
- Branch: <branch-name>
- Phase: <design|plan|develop|test|review>

## Completed
- [x] Task 1
- [x] Task 2

## In Progress
- [ ] Task 3 (60% complete)

## Learnings
- <Pattern or insight discovered>
- <Workaround found>
- <Design decision made>

## Blockers
- <Any blocking issues>

## Next Steps
1. <First thing to do next session>
2. <Second thing>

## Context for Next Session
<Brief summary of important context that shouldn't be lost>
```

## Save Location

```bash
# デフォルト保存先
.claude/sessions/YYYY-MM-DD-<project>.md

# または環境変数で指定
$CLAUDE_SESSION_DIR/YYYY-MM-DD-<project>.md
```

## Usage Examples

### 手動チェックポイント

```
/checkpoint

# または
/checkpoint "認証機能の実装中、JWTサービスまで完了"
```

### コンテキスト圧縮前

```
コンテキストが大きくなってきたので、/checkpoint で保存してから /compact します。
```

### セッション終了前

```
今日はここまで。/checkpoint で保存して終了。
```

## Integration with Hooks

`hooks/memory-persistence/` と連携：

- **PreCompact Hook**: 自動で checkpoint 相当の処理を実行
- **Stop Hook**: セッション終了時に自動保存
- **SessionStart Hook**: 前回の checkpoint を通知

手動で `/checkpoint` を使う場合は、より詳細な情報を保存可能。

## Completion

### 健全な場合（🟢）

```
チェックポイントを保存しました。

コンテキスト状況:
- 使用率: 35% 🟢 健全
- 有効MCP: 4個

保存先: .claude/sessions/2025-01-31-my-project.md

→ セッション継続可能です。
```

### 注意が必要な場合（🟡🟠）

```
チェックポイントを保存しました。

コンテキスト状況:
- 使用率: 72% 🟠 警告
- 有効MCP: 6個

保存先: .claude/sessions/2025-01-31-my-project.md

⚠️ コンテキスト使用率が高くなっています。
推奨: /compact を実行してください。

/compact 以下を残して圧縮:
- 確定した設計決定
- 完了タスク一覧
- 次のステップ
```

### 危険な場合（🔴）

```
チェックポイントを保存しました。

コンテキスト状況:
- 使用率: 88% 🔴 危険
- 危険信号: テスト結果の省略を検出

保存先: .claude/sessions/2025-01-31-my-project.md

🚨 新セッションを開始してください。

次回セッション開始時:
1. cat .claude/sessions/2025-01-31-my-project.md
2. 内容を確認して作業を継続
```

## Related Skills

- **status**: 現在の進捗確認
- **develop**: 実装中のチェックポイント
- **abort**: 緊急停止時にも checkpoint 推奨
- **learn**: 発見したパターンの永続化

## Related Rules

- **token-optimization.md**: トークン最適化の詳細ルール
