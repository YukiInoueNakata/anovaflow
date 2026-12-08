# Package index

## 分析（Analysis）

データの確認と分散分析．下位検定（多重比較・単純主効果・単純単純主効果）まで一括で行う．

- [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
  : Factorial ANOVA with automatic follow-up tests
- [`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
  : Check the input before the analysis

## 結果の取り出し（Results）

結果の一覧と，インラインで使う統計値の 1 行．

- [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md)
  : List the results that can be extracted
- [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md)
  : Statistic for inline reporting

## 表と図（Tables and figures）

APA と日本心理学会の形の表（gt）と図（ggplot2），R Markdown
の見出しつきの出力．

- [`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md)
  : Table of a result
- [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md)
  : Figure of a result
- [`anovaflow_report()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_report.md)
  : Markdown report with headings for R Markdown

## 書き出し（Saving）

Word・Excel・SVG・PNG への書き出し．

- [`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md)
  : Save a table or figure
- [`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md)
  : Save all main tables and figures

## 表示のラベル（Labels）

要因名・水準名の表示を付け替える（数値と ID は変わらない）．

- [`anovaflow_relabel()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_relabel.md)
  : Replace the labels of an analysis
- [`anovaflow_label_template()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_label_template.md)
  : Write a template of the label dictionary

## データとパッケージ（Data and package）

- [`anovaflow_example`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_example.md)
  : Example data: a training study (fictitious)
- [`anovaflow_between`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_between.md)
  : Example data: between-subjects design (fictitious)
- [`anovaflow_within2`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_within2.md)
  : Example data: two within-subject factors and a group (fictitious)
- [`anovaflow_within3`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_within3.md)
  : Example data: three within-subject factors (fictitious)
- [`anovaflow-package`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow-package.md)
  : anovaflow: factorial ANOVA with automatic follow-up tests
