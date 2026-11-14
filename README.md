# anovasan

井関龍太 ANOVA君（anovakun 4.9.0）を改変し，wide/long 両対応・tidy な結果・gt/ggplot・日英の報告文を出す R パッケージ

## 必要環境

- R TBD+
- TBD

## セットアップ

```bash
# Python の場合（必須: uv．pip は使わない）
uv sync

# R の場合
Rscript -e 'renv::restore()'

# Node の場合
npm install
```

## 使い方

```bash
# Python: uv run（必須）
uv run python -m anovasan

# 単発スクリプト実行（PEP 723 self-contained）
uv run scripts/foo.py
```

## 開発

詳細は `CLAUDE.md` 参照．

## ライセンス

TBD（未定なら MIT 推奨）
