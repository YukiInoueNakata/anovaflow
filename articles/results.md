# 結果を本文・表・図にする

このページでは，[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
の結果から，論文の本文に書く統計値・表・図・Word や Excel
のファイルを作る方法を説明します．例には，[2
要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)のデータを使います．

``` r

library(anovaflow)
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

## 1. 結果の取り出し（ID）

結果はすべて ID で指します．一覧は
[`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md)
で得られます．

``` r

anovaflow_list(res)
#> # A tibble: 25 × 7
#>    id                       dv    kind   effect       at            forms  usage
#>    <chr>                    <chr> <chr>  <chr>        <chr>         <chr>  <chr>
#>  1 desc                     score desc   ""           ""            table… "ano…
#>  2 anova                    score anova  ""           ""            table  "ano…
#>  3 anova/group              score anova  "group"      ""            stat,… "ano…
#>  4 anova/time               score anova  "time"       ""            stat,… "ano…
#>  5 anova/group:time         score anova  "group:time" ""            stat,… "ano…
#>  6 simple/group@*           score simple "group"      "*"           table… "ano…
#>  7 simple/time@*            score simple "time"       "*"           table… "ano…
#>  8 simple/group@time=pre    score simple "group"      "time=pre"    stat,… "ano…
#>  9 simple/group@time=post   score simple "group"      "time=post"   stat,… "ano…
#> 10 simple/group@time=follow score simple "group"      "time=follow" stat,… "ano…
#> # ℹ 15 more rows
```

### ID の読み方

ID は「何の結果か」を `/` と `@` でつないだ名札です．

| ID の形 | 意味 | 例 |
|----|----|----|
| `desc` | 記述統計 | `"desc"` |
| `anova` | 分散分析表の全体 | `"anova"` |
| `anova/効果` | 分散分析表の 1 つの行．交互作用は `:` でつなぐ | `"anova/time"`，`"anova/group:time"` |
| `simple/効果@条件` | 単純主効果（`@` の後ろが固定した条件） | `"simple/time@group=training"` |
| `simple/効果@条件1,条件2` | 単純単純主効果（固定した条件を `,` でつなぐ） | `"simple/a@b=b1,c=c2"` |
| `simple/効果@*` | その単純主効果をすべての条件でまとめたもの（表と図だけ） | `"simple/time@*"` |
| `mc/要因` | 主効果の多重比較の全体（表と図） | `"mc/time"` |
| `mc/要因@条件` | 単純主効果の多重比較の全体（表と図） | `"mc/time@group=training"` |
| `mc/要因@条件/水準1-水準2` | 多重比較の 1 つの組 | `"mc/time@group=training/pre-post"` |
| `diff/要因@条件` | 2 水準の効果の平均の差と 95% 信頼区間（本文の統計値だけ） | `"diff/group@time=post"` |
| `desc/要因=水準,…` | その条件の平均と標準偏差（本文の統計値だけ．[`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md) には出ない） | `"desc/group=training,time=post"` |

従属変数が 2 つ以上あるときは，頭に従属変数の名前が付きます（例
`"anx/anova/group:time"`）．`anovaflow_list(res)` の `forms`
の列は，その ID で作れるもの（`stat` 本文の統計値，`table` 表，`fig`
図）です．

### 本文に書く統計値

[`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md)
は，本文に書く統計値の文字列（APA 形式の Markdown）を返します．

``` r

anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/time@group=training")
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
anovaflow_stat(res, "mc/time@group=training/pre-post")
#> [1] "*t*(11) = 8.09, *p*~adj~ < .001"
```

R Markdown の本文に `` `r anovaflow_stat(res, "anova/group:time")` ``
と書くと，次のように数値が入ります: 交互作用が有意であった（*F*(1.73,
38.15) = 9.99, *MS*<sub>e</sub> = 1.48, *p* \< .001, *η*<sub>p</sub>² =
.31）．数値を手で写さないので，写し間違いが起きません．

### 水準が 2 つの効果の平均と差

水準が 2
つの効果は多重比較をしないので，「どちらがどれだけ高いか」は平均と差で書きます．

``` r

anovaflow_stat(res, "desc/group=training,time=post")
#> [1] "*M* = 12.68, *SD* = 1.93"
anovaflow_stat(res, "desc/group=control,time=post")
#> [1] "*M* = 10.27, *SD* = 1.80"
anovaflow_stat(res, "diff/group@time=post/training-control")
#> [1] "*M*~diff~ = 2.41, 95% CI [0.83, 3.99]"
```

- `desc/` の後ろに条件を `要因=水準`
  で書くと，その条件の平均と標準偏差が出ます．書かない要因は，人ごとにならします（`desc/group=training`
  なら，訓練群の人ごとの 3 時期の平均の，平均と標準偏差）．
- `diff/` は，2 水準の主効果・単純主効果の平均の差と 95%
  信頼区間です．差は「前の水準 − 後の水準」で，最後に
  `/後の水準-前の水準` を付けると向きが逆になります．
- 平均は，ほかの要因の条件の平均を重みを付けずにならしたものです（タイプ
  III の平方和の検定と同じ比べ方）．
- 信頼区間は，その効果の *F*
  検定と同じ誤差と自由度から求めます．このため，区間が 0
  を含まないことと *p* \< .05 は必ず一致します．

### 統計値の 1 行を変える

| 引数 | 既定 | 意味 |
|----|----|----|
| `mse` | `TRUE` | 誤差の平均平方 *MS*<sub>e</sub> を *F* の後に入れる．`FALSE` で外す（`options(anovaflow.mse = FALSE)` で既定も変えられる） |
| `es` | `"peta2"` | 効果量．`"geta2"`（一般化 η²），`"eta2"`（η²），`"none"`（書かない） |
| `style` | `"markdown"` | `"unicode"` にすると，R Markdown を使わずに Word などへ貼れる文字（`F(1, 22) = ...`）になる |

``` r

anovaflow_stat(res, "anova/group:time", mse = FALSE, es = "geta2", style = "unicode")
#> [1] "F(1.73, 38.15) = 9.99, p < .001, ηG² = .11"
```

### ID の代わりに「どの効果を，どの条件で」と指す

ID は `"simple/time@group=training"` のような 1
つの文字列です．同じ結果を，部品に分けた引数で指すこともできます．

| 引数 | 意味 | 例 |
|----|----|----|
| `effect =` | 見たい効果（要因の名前．交互作用は `"group:time"`） | `effect = "time"` |
| `at =` | ほかの要因をどの水準に固定するか（名前つきのリスト）．省くと分散分析表の効果 | `at = list(group = "training")` |
| `pair =` | 多重比較で比べる 2 つの水準 | `pair = c("pre", "post")` |

たとえば次の 2
行は同じ結果を指します．どちらも「訓練群だけで見たとき，時期（事前・事後・追跡）によって得点に差があるか」，つまり訓練群の中での時期の単純主効果です．

``` r

anovaflow_stat(res, "simple/time@group=training")                      # ID で指す
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
anovaflow_stat(res, effect = "time", at = list(group = "training"))    # 構造で指す
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
```

`at` を省くと，群を固定しない時期の主効果（分散分析表の行
`anova/time`）になります．`pair`
を足すと，訓練群の中での事前と事後の多重比較です．

``` r

anovaflow_stat(res, effect = "time")
#> [1] "*F*(1.73, 38.15) = 16.04, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .42"
anovaflow_stat(res, effect = "time", at = list(group = "training"), pair = c("pre", "post"))
#> [1] "*t*(11) = 8.09, *p*~adj~ < .001"
```

構造で指すと便利なのは，水準を変数で渡せるからです．ID なら
`paste0("simple/time@group=", g)`
のように文字列を組み立てる必要がありますが，構造なら水準を入れ替えるだけで，群ごとに同じ統計値を並べられます．

``` r

for (g in levels(anovaflow_example$group)) {
  cat(g, ": ", anovaflow_stat(res, effect = "time", at = list(group = g)), "\n", sep = "")
}
#> control: *F*(1.64, 18.07) = 0.59, *MS*~e~ = 1.52, *p* = .531, *η*~p~^2^ = .05
#> training: *F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70
```

統制群では時期の差が有意でなく，訓練群では有意だった，と読めます．中では
ID
に組み立て直して探すので，計算されていない組み合わせを指すと，対応する
ID を示してエラーで知らせます（ID の一覧は
[`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md)）．

## 2. 表と図

表は gt，図は ggplot で，APA 形式です．

``` r

anovaflow_table(res, "desc")
```

![group・timeごとのscoreの平均値と標準偏差（N = 24）](results_files/tables/table-1.svg)

``` r

anovaflow_table(res, "mc/time@group=training")
```

![scoreにおけるtime (group = training)の多重比較](results_files/tables/table-2.svg)

<details>
<summary>表の中身（文字）</summary>

| Table |  |  |  |  |  |  |
|----|----|----|----|----|----|----|
| scoreにおけるtime (group = training)の多重比較 |  |  |  |  |  |  |
| 条件 | ペア | Diff. | *t* | *df* | *p* | *p*<sub>adj</sub> |
| group = training | pre - post | -3.17 | 8.09 | 11 | \< .001 | \< .001 |
| group = training | pre - follow | -2.95 | 5.74 | 11 | \< .001 | \< .001 |
| group = training | post - follow | 0.22 | 0.39 | 11 | .700 | .700 |
| 調整の方法: Shaffer の方法 |  |  |  |  |  |  |

</details>

``` r

anovaflow_fig(res, "desc")
```

![群ごとに，時期による得点の平均を折れ線で示した図．エラーバーは標準偏差．](results_files/figure-html/unnamed-chunk-10-1.png)

``` r

anovaflow_fig(res, "mc/time@group=training", error = "cind")
```

![訓練群の時期による得点の平均を示した図．エラーバーは差分調整した正規化信頼区間．](results_files/figure-html/unnamed-chunk-10-2.png)

エラーバーは `error =`
で選びます．既定は標準偏差（`"sd"`）で，ほかに標準誤差（`"se"`）・95%
信頼区間（`"ci"`）・Cousineau-Morey
の正規化した信頼区間（`"cin"`）・差分調整した正規化信頼区間（`"cind"`）があります．被験者内の条件どうしを比べる図には
`"cind"`
が向いています．図の種類は，既定では横軸が被験者間の要因なら棒グラフ，被験者内の要因なら折れ線です．`type =`
で折れ線・棒グラフ・箱ひげ図・バイオリンプロットから選べ，`points = TRUE`
で個人の値を重ねられます．

記述統計の表の並べ方は `table_rows`・`table_cols`・`stats`
で変えられます．

``` r

anovaflow_table(res, "desc", stats = "cell")
```

![group・timeごとのscoreの平均値と標準偏差（N = 24）](results_files/tables/table-3.svg)

表の体裁は，日本心理学会の「執筆・投稿の手びき」（2022 年版）と APA 第 7
版に合わせてあります．

- タイトルは，従属変数・要因・表の種類から自動で付きます．後ろに (*N* =
  ●) が付きます（`title_n = FALSE` で外す）．`title = "..."`
  で差し替え，`title = FALSE` で無しにできます．
- タイトルの上の行に「Table」が付きます（番号は文書の側で入れる）．`number = 2`
  で「Table 2」，`number = FALSE` か `options(anovaflow.number = FALSE)`
  で無しにできます．
- 罫線は横線だけで，タイトルの上には引きません．`style = "jpa"`（既定）は手びきの見本どおりいちばん上だけ太線，`style = "apa"`
  はすべて同じ細さです．
- 左端の列の見出しは `stub_label =` で差し替えられます（例
  `stub_label = "変動因"`）．
- 列の要因名は，行の見出しと数値のあいだに，その要因の水準の段と同じ高さで置きます（`factor_heads = "side"`．既定）．`factor_heads = "combined"`
  でいちばん上に「C / B」と 1 段にまとめ，`"each"`
  で要因名を水準の上に段ごとに出せます．
- 列のまとまりのあいだには 2 mm
  のすき間を入れ，見出しの下の線をまとまりごとに切ります（`gap = 2`．`gap = 0`
  ですき間なし）．
- 行に 2
  つ以上の要因を置いたとき，一番外側の要因の水準が変わる行の上を少し空けます．
- 従属変数が複数あるとき，`anovaflow_table(res, "desc")`・`anovaflow_table(res, "anova")`
  のように従属変数を指定しないと，1
  つの表にまとめます．記述統計は従属変数を列のいちばん外側の段に，分散分析表は従属変数ごとに行のまとまりを作って効果の行を
  1
  字下げます．従属変数によって欠損で除いた人が違い，人数がそろわないときは，N（と群ごとの
  n）を表の注か，まとまりの見出しに書きます．1 つの従属変数の表は
  `dv = "anx"` か `"anx/desc"`
  のように指定します．図も同じで，`anovaflow_fig(res, "desc")`
  は従属変数ごとにパネルを分けた 1
  枚の図になります（縦軸の目盛りは従属変数ごと．群の人数が従属変数のあいだでそろわなければ
  (n = ●) を出しません）．
- 列の多い表を Word
  に書き出すと，縦のページに収まらなければページを横向き（A4）にします．横向きにも収まらなければ警告が出ます．そのときは
  SD を M
  の下の行に置く（`stats = "stack"`）か，要因の一部を行に置いてください（`table_rows`）．[`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md)
  の Word は 1
  つの文書にまとめるので，ページは縦のままで警告だけ出ます．

``` r

anovaflow_table(res, "anova", number = 2, style = "apa")
```

![scoreの分散分析表（N = 24）](results_files/tables/table-4.svg)

<details>
<summary>表の中身（文字）</summary>

| **Table 2**                   |             |       |         |          |
|-------------------------------|-------------|-------|---------|----------|
| scoreの分散分析表（*N* = 24） |             |       |         |          |
| 要因                          | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| group                         | 1, 22       | 5.91  | .024    | .21      |
| time                          | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| group × time                  | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

Word（`anovaflow_save(res, "desc", "desc.docx")`）に書き出しても，同じ罫線とタイトルになります．

## 3. R Markdown での見出しつきの出力

`results = "asis"` のチャンクで `anovaflow_report(res)`
を呼ぶと，従属変数・節（記述統計・分散分析・下位検定）・有意だった効果の見出しを付けて，表・図・統計値を順に出します．

    ```{r, results = "asis"}
    anovaflow_report(res)
    ```

## 4. Word・Excel・画像に書き出す

``` r

anovaflow_save(res, "desc", "desc.png")            # 図
anovaflow_save(res, "anova", "anova.docx")         # 表（Word）
anovaflow_save(res, "anova", "anova.xlsx")         # 表（Excel）
anovaflow_save_all(res, "out", format = c("docx", "svg"))   # まとめて
anovaflow_save_all(res, "out", format = "xlsx")    # Excel の 1 つのファイル（1 シートに 1 つの表か図）
```

Excel には，表を見出しの段・結合したセル・APA
の罫線のまま書きます．数値は数値のセルとして書き，小数の桁は表示の書式で保ちます（*p*
の「.045」のように先頭の 0 を外した値は文字のまま）．*M*・*SD*・(*n* =
●) の斜体も保ち，日本語の字は游明朝，英数字は Times New Roman
で書きます．Excel への書き出しには openxlsx2 パッケージが要ります．

Word と Excel に貼る図は，Office
の中で直せます．図を右クリックして「図形に変換」を選ぶと，線・点・軸・文字が
1 つずつの図形になり，色や太さ，文字を直せます（Office 2016 以降の
Microsoft 365 など．図は SVG で持たせ，SVG を読めない古い Office
には同じ図の PNG を出します．svglite パッケージが要り，無ければ PNG
だけを貼ります）．数値を持ったグラフ（Excel のグラフ）にはなりません．

Rscript から日本語の図を PDF
に描くと，フォントが無いという警告が出ることがあります．そのときは PNG
か SVG に書き出すか，`lang = "en"` で英語の出力にしてください．

## 5. 表と図を細かく直す

[`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md)
は gt
の表，[`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md)
は ggplot の図を返します．どちらも R
のリストなので，どの設定になっているかを読み出せ，上から関数を足して変えられます．読み出した設定を
LLM に見せて「この線を消すには」と聞くのも手です．

**図（ggplot）**

- 読む:
  `p$labels`（軸の名前・凡例の見出し・注），`p$theme`（体裁），`p$scales`（目盛りと凡例），`p$layers`（線・点・エラーバーとその大きさ），`ggplot2::ggplot_build(p)$data`（計算後の値）．
- 変える: `+` で足したものが前の設定に勝ちます．

``` r

p <- anovaflow_fig(res, "desc")
p$labels
p + ggplot2::labs(y = "得点") +
  ggplot2::scale_y_continuous(limits = c(0, 20)) +
  ggplot2::theme(legend.position = "bottom")
```

線の太さのように層（`geom_line()`
など）に固定した値は，足すだけでは変わりません．そのときは
`p$layers[[1]]$aes_params$linewidth <- 1` のように層の中を直します．

**表（gt）**

- 読む:
  `g[["_options"]]`（体裁の全項目と値の表），`g[["_styles"]]`（セルごとの書式），`g[["_heading"]]`（番号の行とタイトル），`g[["_spanners"]]`（まとまりの見出し），`g[["_data"]]`（中身の文字）．
- 変える:
  [`gt::tab_options()`](https://gt.rstudio.com/reference/tab_options.html)・[`gt::tab_style()`](https://gt.rstudio.com/reference/tab_style.html)・[`gt::cols_label()`](https://gt.rstudio.com/reference/cols_label.html)・[`gt::tab_footnote()`](https://gt.rstudio.com/reference/tab_footnote.html)
  などを足します．

``` r

g <- anovaflow_table(res, "anova")
subset(g[["_options"]], grepl("border", parameter))[, c("parameter", "value")]
g <- g |> gt::tab_style(gt::cell_text(weight = "bold"), gt::cells_body(rows = 1))
```

**手を加えたものの書き出し**

手を加えた表や図は，[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md)
にそのまま渡せます（ID は要りません）．

``` r

anovaflow_save(g, file = "anova.docx")
anovaflow_save(p + ggplot2::labs(y = "得点"), file = "desc.png")
```

Word の表は，書き出すときに anovaflow の体裁に直します．そのため，gt
で変えた次の項目は Word では保たれません:
罫線（太さ・位置），セルの余白と段落の間隔，字体（`font =`
で指定したもの），タイトルの色と大きさ．本文の字の大きさは gt の Word
の書き出しの都合で 10 pt
になります．太字・斜体・見出しの文字・中身の文字・注は保たれます．HTML
と PNG には gt で変えたものがそのまま出ます．

細かな直し方の例は「[よくある質問](https://yukiinouenakata.github.io/anovaflow/articles/faq.md)」にまとめています．
