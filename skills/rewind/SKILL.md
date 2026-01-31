---
name: rewind
description: 特定のPRを取り下げ、設計からやり直す。部分的な巻き戻し。
triggers:
  - "/rewind"
  - "/rewind <PR番号>"
  - "PRを取り下げて設計し直し"
  - "やり直し"
---

# Rewind

特定のPRを取り下げ、設計フェーズに戻るスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the rewind skill to withdraw PR and restart from design phase."

## Purpose

- 根本的な設計問題が見つかった時の対応
- 実装途中で方針変更が必要になった時
- より良いアプローチが見つかった時
- 技術的制約が判明した時

## /abort との違い

| 項目 | /abort | /rewind |
|------|--------|---------|
| **用途** | 緊急停止、全体中止 | 特定PRの取り下げ |
| **範囲** | 全PR、全作業 | 指定PRのみ |
| **ロールバック** | checkpointまで戻す | しない |
| **セッション** | 中止 | 継続 |
| **次のアクション** | 最初からやり直し | /design --revise |

### 使い分け

| シナリオ | 使うスキル |
|----------|-----------|
| 「全部やめたい、最初からやり直し」 | `/abort` |
| 「このPRだけダメ、設計し直したい」 | `/rewind` |
| 「レビューでNGもらった、修正する」 | `/fix` |

## Usage

```bash
# 特定のPRを取り下げて設計し直し
/rewind #123

# 現在のタスクを巻き戻し
/rewind

# 理由を添えて
/rewind #123 "認証方式をJWTからセッションに変更するため"
```

## Workflow

```
1. 対象PRの確認
   - PR番号の特定（引数 or 選択）
   - 関連するブランチ/worktree
   - 依存するPRがないか確認

2. 巻き戻し理由の記録
   - なぜ取り下げるのか
   - 何を変更する予定か
   - 学んだ教訓

3. PRのクローズ
   - PRをクローズ（またはドラフトに戻す）
   - クローズ理由をコメント

4. クリーンアップ
   - ローカルブランチの削除（オプション）
   - worktreeの削除（使用時）
   - workflow-state.yml の更新

5. 設計フェーズへ移行
   - /design --revise を実行
   - または新規 /design
```

## Options

| オプション | 説明 | デフォルト |
|-----------|------|-----------|
| `--draft` | クローズせずドラフトに戻す | false |
| `--keep-branch` | ブランチを削除しない | false |
| `--no-design` | 設計フェーズに移行しない | false |

```bash
# ドラフトに戻すだけ（後で再開可能）
/rewind #123 --draft

# ブランチは残す
/rewind #123 --keep-branch

# 設計には戻らない（単純な取り下げ）
/rewind #123 --no-design
```

## Rewind Reasons

よくある巻き戻し理由：

| カテゴリ | 例 |
|----------|-----|
| **設計問題** | アーキテクチャの根本的な誤り |
| **技術制約** | 想定していた技術が使えない |
| **要件変更** | 要件が変わり設計が合わなくなった |
| **パフォーマンス** | 性能要件を満たせない |
| **セキュリティ** | セキュリティ上の問題が見つかった |
| **より良い方法** | より良いアプローチが見つかった |

## Output Format

### PR選択（引数なしの場合）

```
現在のPR一覧:

1. #123 - feat: add user authentication (task-1-auth)
2. #124 - feat: add user profile (task-2-profile)
3. #125 - feat: add settings page (task-3-settings)

どのPRを取り下げますか？（番号または "all"）:
```

### 確認プロンプト

```
以下のPRを取り下げます:

PR: #123 - feat: add user authentication
ブランチ: task-1-auth
Worktree: ~/project/.git/phantom/worktrees/task-1-auth

⚠️ 依存するPR:
- #124 (task-2-profile) - このPRに依存しています

理由を入力してください（Enter でスキップ）:
> 認証方式をJWTからセッションベースに変更するため

実行しますか？ [y/N]:
```

## Execution

### PRをクローズする場合

```bash
# PRをクローズ
gh pr close 123 --comment "設計見直しのため取り下げ: 認証方式をJWTからセッションベースに変更"

# ブランチ削除
git branch -D task-1-auth
git push origin --delete task-1-auth

# worktree削除（使用時）
phantom delete task-1-auth
# または
git worktree remove .git/phantom/worktrees/task-1-auth
```

### ドラフトに戻す場合

```bash
# ドラフトに変換
gh pr ready 123 --undo

# コメント追加
gh pr comment 123 --body "設計見直し中: 認証方式の検討"
```

## State Update

```yaml
# .claude/workflow-state.yml 更新
feature: user-auth
phase: design  # develop から design に戻る
tasks:
  - id: task-1-auth
    status: rewound  # completed/in_progress から rewound に
    rewind_reason: "認証方式をJWTからセッションベースに変更"
    rewound_at: "2025-01-31T12:00:00Z"
```

## Learning Record

巻き戻し時に学んだ教訓を記録：

```markdown
# .claude/sessions/rewind-2025-01-31.md

## Rewind Record

### PR #123 - feat: add user authentication

**取り下げ日時**: 2025-01-31 12:00
**理由**: 認証方式をJWTからセッションベースに変更

**学んだ教訓**:
- JWTはステートレスだが、リフレッシュトークンの管理が複雑
- セッションベースの方がログアウト処理が容易
- 次回は認証方式の選定を設計段階で十分に検討する

**次のアクション**:
1. セッションベース認証の設計
2. Redisセッションストアの検討
```

## Completion

```
PRを取り下げました。

取り下げたPR:
- #123 - feat: add user authentication

理由: 認証方式をJWTからセッションベースに変更

クリーンアップ:
- [x] PRをクローズ
- [x] ブランチ削除
- [x] worktree削除
- [x] workflow-state.yml 更新

記録:
- .claude/sessions/rewind-2025-01-31.md

次のステップ:
→ /design --revise で設計を見直してください

💡 この経験を /learn で記録することをお勧めします。
```

## Integration

### /design --revise との連携

```
/rewind #123
    ↓
設計見直しが必要
    ↓
/design --revise
    ↓
差分設計を作成
    ↓
/plan で新しい計画
    ↓
/develop で再実装
```

### /checkpoint との連携

巻き戻し前に `/checkpoint` で状態を保存しておくと、後で参照可能。

### /learn との連携

巻き戻しで得た教訓は `/learn` で永続化：

```
/learn "JWTよりセッションベースの方がログアウト管理が容易"
```

## Related Skills

- **/abort**: 全体中止（緊急時）
- **/design --revise**: 設計の差分修正
- **/cleanup**: マージ後のクリーンアップ
- **/checkpoint**: 状態保存
- **/learn**: 教訓の永続化

## Tips

### いつ /rewind を使うか

✅ 使うべき場面：
- レビューで根本的な設計問題を指摘された
- 実装を進めて技術的制約が判明した
- より良いアプローチを思いついた
- 要件の誤解が判明した

❌ 使わない方が良い場面：
- 軽微なバグ修正 → `/fix` を使う
- コードスタイルの問題 → そのまま修正
- 小さな設計変更 → PRに追加コミット

### Stacked PRs での注意

依存するPRがある場合は、依存元から順に取り下げる必要がある：

```
#125 (depends on #124)
#124 (depends on #123)
#123 (base)

→ #123 を取り下げるには、先に #125, #124 を取り下げ
```
