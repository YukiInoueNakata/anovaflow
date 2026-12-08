# anovaflow

被験者間・被験者内・混合の要因計画の分散分析を行い，結果を読んで論文に書くところまでを手伝う
R パッケージです（開発中）．

1
つの命令で，分散分析と下位検定（単純主効果・高次の交互作用の分解・多重比較）を自動で行い，次のことができます．

- wide・long
  のデータを変数名で指定して受け取る（引用符なしでも文字列でもよい．入力の事前チェックつき）
- 結果を tidy な表で返し，結果の一覧から ID で統計値・表・図を取り出す
- APA 形式の gt の表と ggplot の図，R Markdown
  の本文に埋め込む統計値，見出しつきの出力
- 2 水準の効果の平均の差と 95% 信頼区間，尺度の範囲に合わせた図の縦軸
- 複数の従属変数の一括分析，表示のラベルの付け替え，日本語と英語の出力，Word・Excel・SVG・PNG
  への書き出し（Word・Excel に貼った図は「図形に変換」で直せる）

## インストール

``` r

# install.packages("remotes")
remotes::install_github("YukiInoueNakata/anovaflow")
```

## 説明書

R
を初めて使う人にも分かるように，説明書のサイトを用意しています（日本語と英語）．計画ごとのページには，結果を読む順番（フローチャート）と論文の書き方の例があります．

- [はじめに](https://yukiinouenakata.github.io/anovaflow/articles/anovaflow.html):
  R の準備・インストール・最初の分析
- 計画ごとの使い方: [1
  要因の被験者間](https://yukiinouenakata.github.io/anovaflow/articles/design-1b.html)，[1
  要因の被験者内](https://yukiinouenakata.github.io/anovaflow/articles/design-1w.html)，[2
  要因の被験者間](https://yukiinouenakata.github.io/anovaflow/articles/design-2b.html)，[2
  要因の被験者内](https://yukiinouenakata.github.io/anovaflow/articles/design-2w.html)，[2
  要因の混合](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.html)，[3
  要因の被験者間](https://yukiinouenakata.github.io/anovaflow/articles/design-3b.html)，[3
  要因の被験者内](https://yukiinouenakata.github.io/anovaflow/articles/design-3w.html)，[3
  要因の混合（間 2 × 内
  1）](https://yukiinouenakata.github.io/anovaflow/articles/design-3m-2b1w.html)，[3
  要因の混合（間 1 × 内
  2）](https://yukiinouenakata.github.io/anovaflow/articles/design-3m-1b2w.html)
- [よくある質問](https://yukiinouenakata.github.io/anovaflow/articles/faq.html)，[関数と引数の一覧](https://yukiinouenakata.github.io/anovaflow/articles/functions.html)
- [LLM（ChatGPT
  など）に聞くとき](https://yukiinouenakata.github.io/anovaflow/articles/llm.html):
  使い方を LLM
  に理解させるための説明を同梱しています（`inst/llm/anovaflow-llm.md`）
- English: [Getting
  started](https://yukiinouenakata.github.io/anovaflow/articles/anovaflow-en.html)

## 使い方の例

``` r

library(anovaflow)

# 例のデータ anovaflow_example（wide: 1 行が 1 人．被験者内の条件 pre, post, follow が列）
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                 within_names = "time")
res                                   # 分散分析表などと，取り出せる結果の一覧

anovaflow_list(res)                   # 取り出せる結果の一覧（ID と使える形）
anovaflow_stat(res, "anova/group:time")
#> *F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31
anovaflow_table(res, "desc")          # 記述統計の表（gt）
anovaflow_fig(res, "simple/time@group=training")   # 図（ggplot）
```

R Markdown の本文では `` `r anovaflow_stat(res, "anova/group:time")` ``
のように書くと，数値を手で写さずに済みます．`results = "asis"`
のチャンクで `anovaflow_report(res)`
を呼ぶと，見出しつきで表・図・統計値を順に出します．

### 主な関数

| 関数 | すること |
|----|----|
| [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md) | 分散分析と自動の下位検定 |
| [`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md) | 分析の前に入力を確かめる（計画・列と条件の対応・要因の値と人数・型の変換・欠損・セルの人数） |
| [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md) | 取り出せる結果の一覧 |
| [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) | 本文に書く統計値の文字列（APA 形式．平均と SD，2 水準の効果の差と信頼区間も） |
| [`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md) | 表（gt．日本心理学会の手びきと APA 第 7 版の体裁．タイトルと (*N* = ●) を自動で付け，`number`・`style`・`stub_label` で番号・罫線・見出しを選ぶ） |
| [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md) | 図（ggplot．エラーバーは SD・SE・CI・cin・cind．`y_range` で縦軸を尺度の範囲に） |
| [`anovaflow_report()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_report.md) | R Markdown の見出しつきの出力 |
| [`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md)・[`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md) | 表と図の書き出し（docx・xlsx・png・svg ほか） |
| [`anovaflow_label_template()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_label_template.md)・[`anovaflow_relabel()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_relabel.md) | 表示のラベルの辞書（CSV）のひな形と付け替え |

### 主な引数

- データの形: `format = "wide"`（既定）か `"long"`．wide
  の列と条件の対応は，区切りの文字（`names_sep`）・列名の型（`names_pattern`）・対応表（`columns`）・水準の並び順（`within_levels`）のどれかで指定します．
- 平方和: `type = 3`（既定）か `2`．
- 下位検定に進む基準: `post_alpha = .05`（既定）．
- 多重比較の調整:
  `posthoc = "shaffer"`（既定）・`"holm"`・`"bonferroni"`・`"none"`．
- 球面性の補正: 既定で，被験者内の効果をすべて Greenhouse-Geisser
  で補正します（`sphericity = "gg"`）．補正しないなら `"none"`，検定が p
  \< .05 の効果だけ補正するなら `"auto_gg"`，ほかに
  `"hf"`・`"cm"`・`"lb"` を選べます．球面性の検定は Mauchly
  の検定が既定で，`sph_test = "mendoza"` で Mendoza
  の多標本の検定にできます．
- 前提の確認: `check = TRUE`
  で前提の確認を表に出し，等分散性の検定（Brown-Forsythe）が p \< .05
  なら Welch 型の多重比較にします．個別に `posthoc_welch`
  でも指定できます．
- 一般化 η² の測定した要因: `measured = c("sex")`．

## 計算の確かめ方

計算は論文の式から書いています．数値は，ほかの実装の結果と照らすテストで確かめています（分散分析・球面性の検定とイプシロン・タイプ
II・効果量・多重比較・単純主効果・cin と cind）．afex・car
などのパッケージや R の関数とも照らしています．

- Mendoza
  の多標本の球面性検定は，群の人数がそろわないときも，論文（Mendoza,
  1980）の式 (3)
  のとおりに計算します．群の人数が自由度以下の群があるときは検定しません．
- 3
  要因以上の交互作用も，自動で単純交互作用・単純単純主効果・多重比較まで分解します．
- 自動の下位検定は探索的な分解で，検定の集まり全体の誤りの率は制御していません．

## フォルダ

- `R/`: パッケージのコード
- `tests/testthat/`: テスト．`fixtures/` は照合の参照の数値
- `data-raw/`:
  照合の参照・例のデータ・説明書の図を作るスクリプト（説明は
  `data-raw/README.md`）
- `vignettes/`: 説明書（`articles/` はサイトだけに載せるページ）
- `inst/llm/`: LLM 向けの説明
- `inst/i18n/`: 出力の言葉（日本語と英語）

## ライセンス

GPL (\>= 3)
