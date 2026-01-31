---
name: plan
description: 設計ドキュメントまたは分析レポートからタスク分割し、実装計画を作成する。
triggers:
  - "/plan"
  - "実装計画を作成"
  - "Planを書いて"
  - "タスクに分割"
---

# Plan

設計ドキュメントまたは分析レポートからタスク分割し、実装計画を作成するスキル。

## Announcement

スキル発動時に宣言:
> "I'm using the plan skill to create implementation tasks."

## Prerequisites

以下のいずれかが完了していること:
- `/design` 完了済み（新規開発）→ design_doc が設定されている
- `/reverse` 完了済み（既存修正）→ analysis_doc が設定されている

```bash
cat .claude/workflow-state.yml
# source: new → design_doc を参照
# source: existing → analysis_doc を参照
```

## Principles

- **2-5分サイズ** - 各タスクは小さく
- **TDD明記** - テストファーストのステップを含める
- **独立性** - 可能な限り独立したタスクに
- **検証可能** - 完了条件を明確に

## ⚠️ Scope Clarification

### plan がやること（What）

- タスクの洗い出しと分割
- 各タスクの完了条件定義
- TDDステップの明記
- 依存関係の記述（AはBの後）

### plan がやらないこと（task-planner の責務）

- ❌ Sequential / Parallel の判断
- ❌ worktree 作成の判断
- ❌ タスクグループの最適化
- ❌ 実行順序の最適化

**依存関係は記述するが、実行戦略は決めない。**

## Workflow

```
1. 入力ドキュメント読み込み
   - 新規開発: design_doc（設計書）
   - 既存修正: analysis_doc（分析レポート）
   
2. タスク分割
   - 各タスク 2-5分サイズ
   - TDDステップ明記
   
3. 依存関係の整理
   - 前提タスクを明記
   
4. 計画ファイル出力
   - docs/plans/YYYY-MM-DD-<feature>-plan.md
   
5. 計画レビュー
   - [plan-reviewer] サブエージェントに委譲
   - 抜け漏れがあれば修正
```

## Subagents

| Subagent | 責務 | タイミング |
|----------|------|-----------|
| **plan-reviewer** | 計画の抜け漏れをチェック | Phase 5 |

## Task Format

```markdown
## Task 1: [タスク名]

**目的**: [このタスクで達成すること]

**完了条件**:
- [ ] テストが書かれている
- [ ] 実装が完了している
- [ ] テストが通る

**TDDステップ**:
1. 🔴 RED: [失敗するテストを書く]
2. 🟢 GREEN: [最小限の実装]
3. 🔵 REFACTOR: [リファクタリング]

**依存**: なし / Task N
```

## Output Example

```markdown
# User Authentication 実装計画

## 概要
設計書: docs/plans/2026-01-21-user-auth-design.md
作成日: 2026-01-21
見積もり: 8タスク

---

## Task 1: User モデル作成

**目的**: ユーザーデータを表現するモデルを作成

**完了条件**:
- [ ] User モデルのテストが書かれている
- [ ] User モデルが実装されている
- [ ] テストが通る

**TDDステップ**:
1. 🔴 RED: `test_user_model.py` を作成、基本属性のテスト
2. 🟢 GREEN: `models/user.py` を作成、テストを通す
3. 🔵 REFACTOR: バリデーション追加

**依存**: なし

---

## Task 2: パスワードハッシュ化

**目的**: パスワードを安全にハッシュ化する機能

**完了条件**:
- [ ] ハッシュ化関数のテストが書かれている
- [ ] bcrypt でハッシュ化が実装されている
- [ ] テストが通る

**TDDステップ**:
1. 🔴 RED: `test_password.py` を作成
2. 🟢 GREEN: `services/password.py` を実装
3. 🔵 REFACTOR: エラーハンドリング追加

**依存**: Task 1

---
```

## State Update

計画完了後、状態ファイルを更新:

```yaml
# .claude/workflow-state.yml
feature: user-auth
phase: plan
design_doc: docs/plans/2026-01-21-user-auth-design.md
plan_doc: docs/plans/2026-01-21-user-auth-plan.md
tasks:
  - id: 1
    name: User モデル作成
    status: pending
    depends_on: []
  - id: 2
    name: パスワードハッシュ化
    status: pending
    depends_on: [1]
```

## Completion

```
実装計画を作成しました：
docs/plans/2026-01-21-user-auth-plan.md

[plan-reviewer] レビュー結果: ✅ 承認
- 抜け漏れ: なし
- 粒度: 適切

タスク数: 8
見積もり時間: 約2時間

次のステップ:
`/task-planner` で依存性分析と実行戦略を決定します。
```

### 自動 Checkpoint

計画完了・承認時に自動で checkpoint を実行し、状態を保存する。
これにより `/abort` で計画開始前の状態に戻ることが可能。

## Related Skills

- **design**: 新規開発の設計（前提・新規の場合）
- **reverse**: 既存コードの分析（前提・既存修正の場合）
- **task-planner**: 依存性分析・実行戦略（次のステップ）
- **status**: 進捗確認

## Related Subagents

- **plan-reviewer**: 計画の抜け漏れチェック
