---
name: reverse
description: 既存コードを分析し、修正方針を決定する。機能名、バグ内容、GitHub Issue URL等を引数で指定。
triggers:
  - "/reverse"
  - "既存コードを分析"
  - "バグを調査"
  - "リファクタリングしたい"
---

# Reverse

既存コードを分析し、修正方針を決定するスキル。新規開発は `/design`、既存修正は `/reverse`。

## Usage

```
/reverse ログイン機能のバグ修正
/reverse https://github.com/owner/repo/issues/123
/reverse 認証モジュールのリファクタリング
/reverse #456  (GitHub Issue番号)
```

## ⚠️ Arguments Required

引数が指定されていない場合:
```
❌ 引数が必要です。

使用例:
  /reverse ログイン機能のバグ修正
  /reverse https://github.com/owner/repo/issues/123
  /reverse #456

何を分析しますか？
```

**重要**: 引数がない場合は推測せず、必ず確認してください。

## Announcement

スキル発動時に宣言:
> "I'm using the reverse skill to analyze existing code for: $ARGUMENTS"

## Prerequisites

- `/setup` 完了済み

## Workflow

```
1. 対象の特定
   - 機能名 → 関連ファイルを検索
   - バグ内容 → エラーメッセージから追跡
   - Issue URL → gh issue view で詳細取得
   
2. コード読解
   - [code-analyst] サブエージェントに委譲
   - エントリーポイント特定
   - 依存関係の把握
   - データフローの追跡
   
3. 現状の設計理解
   - アーキテクチャ図生成
   - 主要クラス/関数の責務整理
   - 既存テストの確認
   
4. 修正方針の決定
   - [architecture-reviewer] サブエージェントに委譲
   - 影響範囲の特定
   - リスク評価
   - 修正アプローチの提案
   
5. 分析ドキュメント出力
   - docs/plans/YYYY-MM-DD-<feature>-analysis.md
```

## Subagents

| Subagent | 責務 | タイミング |
|----------|------|-----------|
| **code-analyst** | 既存コードの読解・分析 | Phase 2 |
| **architecture-reviewer** | 修正方針のレビュー | Phase 4 |

## Input Processing

### GitHub Issue URL

```bash
# Issue詳細を取得
gh issue view $ARGUMENTS

# または Issue番号のみの場合
gh issue view 123
```

### 機能名・バグ内容

```bash
# 関連ファイルを検索
grep -r "keyword" --include="*.py" --include="*.ts"

# 関数定義を探す
grep -rn "def function_name\|function function_name" .
```

## Analysis Document

### 出力先

```
docs/plans/YYYY-MM-DD-<feature>-analysis.md
```

### ドキュメント構成

```markdown
# [Feature/Bug] 分析レポート

## 概要
- 対象: $ARGUMENTS
- 分析日: YYYY-MM-DD

## 現状の理解

### エントリーポイント
- ファイル: 
- 関数/クラス: 

### 依存関係
```
ComponentA → ComponentB → ComponentC
```

### データフロー
```
Input → Validation → Processing → Output
```

## 問題点の特定

### 根本原因
[バグの場合]

### 改善ポイント
[リファクタリングの場合]

## 影響範囲

### 直接影響
- ファイル: 
- テスト: 

### 間接影響
- 依存コンポーネント: 

## 修正方針

### アプローチ
1. 
2. 
3. 

### リスク
- 

### 代替案
- 

## テスト戦略
- 既存テスト: 
- 追加が必要なテスト: 

## 次のステップ
→ `/plan` で実装計画を作成
```

## State Update

分析完了後、状態ファイルを更新:

```yaml
# .claude/workflow-state.yml
feature: login-bug-fix
phase: reverse
analysis_doc: docs/plans/2026-01-31-login-bug-analysis.md
source: existing  # new | existing
```

## Completion

```
分析レポートを作成しました：
docs/plans/2026-01-31-login-bug-analysis.md

[code-analyst] コード分析: 完了
[architecture-reviewer] 修正方針レビュー: ✅ 承認

修正方針:
1. 認証トークンの検証ロジックを修正
2. エラーハンドリングを追加
3. ユニットテストを追加

影響範囲: 3ファイル、既存テスト影響なし

次のステップ:
`/plan` で実装計画を作成します。
```

### 自動 Checkpoint

分析完了・承認時に自動で checkpoint を実行し、状態を保存する。
これにより `/abort` で分析開始前の状態に戻ることが可能。

## Related Skills

- **setup**: 環境設定（前提）
- **design**: 新規開発の設計（対比）
- **plan**: 実装計画作成（次のステップ）
- **status**: 進捗確認

## Related Subagents

- **code-analyst**: コード読解・分析
- **architecture-reviewer**: 修正方針レビュー
