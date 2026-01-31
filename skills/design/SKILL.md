---
name: design
description: 要件の明確化、設計議論、アーキテクチャ決定を行う。設計ドキュメントを出力する。--revise で既存設計の差分修正。
triggers:
  - "/design"
  - "/design --revise"
  - "設計して"
  - "設計を相談"
  - "アーキテクチャを考えて"
  - "設計を見直したい"
---

# Design

要件の明確化、設計議論、アーキテクチャ決定を行うスキル。

## Usage

```
/design           → 新規設計
/design --revise  → 既存設計の差分修正（実装中の設計見直し）
```

## Announcement

スキル発動時に宣言:
> "I'm using the design skill to clarify requirements and create architecture."

--revise の場合:
> "I'm using the design skill to revise existing design based on implementation feedback."

## Principles

- **1つずつ質問** - 複数の質問で圧倒しない
- **選択肢を提示** - オープンエンドより選択式を優先
- **YAGNI** - 不要な機能は設計から除外
- **段階的検証** - セクションごとに承認を得る

## Workflow

### 新規設計（デフォルト）

```
1. 要件の理解
   - 何を作りたいか
   - なぜ必要か
   
2. 制約の確認
   - 技術スタック
   - 既存システムとの連携
   
3. 設計オプションの探索
   - 2-3のアプローチを提案
   - Pros/Cons
   
4. 詳細設計
   - アーキテクチャ図
   - コンポーネント分割
   
5. 設計ドキュメント出力
   - [spec-writer] サブエージェントに委譲
   - docs/plans/YYYY-MM-DD-<feature>-design.md
   
6. 設計レビュー
   - [architecture-reviewer] サブエージェントに委譲
   - 問題があれば修正
```

### 設計差分修正（--revise）

実装中に「設計が合わない」と気づいた場合の軽量フロー。

```
1. 既存設計の読み込み
   - design_doc から現在の設計を確認
   
2. 問題点のヒアリング
   - 何が想定と違ったか
   - どこを変更したいか
   
3. 差分設計
   - 変更箇所のみ再設計
   - 影響範囲の特定
   
4. 設計ドキュメント更新
   - 既存 design_doc に「## Revision History」セクション追加
   - 変更内容と理由を記録
   
5. 差分レビュー
   - [architecture-reviewer] に差分のみレビュー依頼
```

## Revise Mode Details

### When to Use

| 状況 | 使用 |
|------|------|
| 実装してみたら設計が非現実的だった | ✅ /design --revise |
| APIの仕様が想定と違った | ✅ /design --revise |
| パフォーマンス問題で設計変更が必要 | ✅ /design --revise |
| 要件自体が大きく変わった | ❌ /design（新規） |
| 全く別のアプローチに変えたい | ❌ /design（新規） |

### Revision History Format

```markdown
## Revision History

### Rev 1 (2026-01-31)

**変更理由**: 
実装中に外部APIのレート制限が想定より厳しいことが判明

**変更内容**:
- キャッシュ層を追加
- バッチ処理に変更

**影響範囲**:
- Component A: キャッシュ追加
- Component B: 変更なし

**レビュー**: [architecture-reviewer] ✅ 承認
```

## Subagents

| Subagent | 責務 | タイミング |
|----------|------|-----------|
| **spec-writer** | 設計ドキュメントを構造化して作成 | Phase 5 |
| **architecture-reviewer** | 設計の妥当性をレビュー | Phase 6 |

## Phase 1: Requirements

### 質問例

```
何を作りたいですか？

例えば：
a) 新機能の追加
b) 既存機能の改善
c) バグ修正
d) リファクタリング
```

## Phase 2: Constraints

### 技術スタック確認

```
使用する技術スタックを確認させてください：

言語: 
フレームワーク: 
データベース: 
パッケージマネージャー:  ← 追加
```

### 新規プロジェクト: phantom.config.json 生成

技術スタック決定後、`/setup` で未生成の場合は `phantom.config.json` を生成：

```
技術スタックを設定しました:
- 言語: TypeScript
- フレームワーク: Next.js
- パッケージマネージャー: pnpm

---

phantom.config.json を生成しました:
{
  "copyFiles": ["docs/", ".claude/workflow-config.yml"],
  "postCreate": ["pnpm install"]
}

.claude/workflow-config.yml を更新しました:
tools:
  package_manager: pnpm
```

### パッケージマネージャー → postCreate マッピング

| パッケージマネージャー | postCreate |
|----------------------|------------|
| pnpm | `pnpm install` |
| npm | `npm install` |
| yarn | `yarn install` |
| bun | `bun install` |
| uv | `uv sync` |
| poetry | `poetry install` |
| pip | `pip install -r requirements.txt` |
| go | `go mod download` |
| cargo | `cargo fetch` |
| composer | `composer install` |

## Phase 3: Design Options

### 提案フォーマット

```markdown
## 設計オプション

### Option A: [名前]
**概要**: 
**Pros**: 
**Cons**: 

### Option B: [名前]
**概要**: 
**Pros**: 
**Cons**: 

### 推奨
Option A を推奨。理由は...
```

## Phase 4: Design Document

### 出力先

```
docs/plans/YYYY-MM-DD-<feature-name>-design.md
```

### ドキュメント構成

```markdown
# [Feature Name] 設計書

## 概要
[1-2文で説明]

## 背景・目的
[なぜこの機能が必要か]

## 要件
### 機能要件
- 

### 非機能要件
- 

## 技術スタック
- 

## アーキテクチャ
[図と説明]

## コンポーネント設計
### [Component A]
- 責務:
- インターフェース:

## テスト戦略
- 単体テスト:
- 統合テスト:
- E2Eテスト:
```

## State Update

設計完了後、状態ファイルを更新:

```yaml
# .claude/workflow-state.yml
feature: user-auth
phase: design
design_doc: docs/plans/2026-01-21-user-auth-design.md
```

## Completion

```
設計ドキュメントを作成しました：
docs/plans/2026-01-21-user-auth-design.md

[architecture-reviewer] レビュー結果: ✅ 承認

この設計で進めてよろしいですか？

承認後、`/plan` で実装計画を作成します。
```

### 自動 Checkpoint

設計完了・承認時に自動で checkpoint を実行し、状態を保存する。
これにより `/abort` で設計開始前の状態に戻ることが可能。

## Related Skills

- **setup**: 環境設定（前提）
- **plan**: 実装計画作成（次のステップ）
- **status**: 進捗確認

## Related Subagents

- **spec-writer**: 設計ドキュメント作成
- **architecture-reviewer**: 設計レビュー
