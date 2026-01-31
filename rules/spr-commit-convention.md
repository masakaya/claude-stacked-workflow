# SPR Commit Convention

Stacked PRs (spr) を使用する際のコミット規約。

## Commit Message Format

```
<type>: <subject>

<body>
```

## Types

| Type | 用途 |
|------|------|
| feat | 新機能 |
| fix | バグ修正 |
| refactor | リファクタリング |
| test | テスト追加・修正 |
| docs | ドキュメント |
| chore | その他（設定変更等） |

## Rules

1. **1タスク = 1コミット** - タスクごとに1つのコミット
2. **amend で修正** - 修正は `git amend` で既存コミットに追加
3. **意味のある単位** - 各コミットは独立してレビュー可能な単位に
4. **テストを含める** - 実装とテストは同じコミットに

## Examples

### Good

```
feat: implement user model

- Add User class with email, password_hash fields
- Add email validation
- Add unit tests for User model
```

### Bad

```
WIP
```

```
fix bugs
```

## Amend Workflow

```bash
# 修正を既存コミットに追加
git add .
git amend

# コミット選択画面が表示される
# 修正したいコミットを選択
```

## CHANGELOG生成

Conventional Commits形式に従うことで、以下のツールでCHANGELOG自動生成が可能:

| ツール | 特徴 |
|--------|------|
| git-cliff | Rust製、高速、カスタマイズ性高 |
| conventional-changelog | Node.js製、定番 |
| release-please | Google製、GitHub Actions連携 |
| semantic-release | CI/CD統合、全自動リリース |

```bash
# git-cliff の例
git cliff --output CHANGELOG.md

# conventional-changelog の例
npx conventional-changelog -p angular -i CHANGELOG.md -s
```
