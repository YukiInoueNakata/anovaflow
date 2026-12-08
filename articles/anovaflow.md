# はじめに: anovaflow で分散分析をする

## anovaflow でできること

anovaflow は，心理学の実験や調査でよく使う**分散分析**（ANOVA）を R
で行うためのパッケージです．計算は論文の式から書いています．

1 つの命令で，次のことをまとめて行います．

- 記述統計（条件ごとの平均・標準偏差・人数）
- 分散分析表
- 交互作用が有意なときの**単純主効果**（3
  要因なら単純交互作用・単純単純主効果まで）
- 水準が 3 つ以上ある要因の**多重比較**

結果からは，論文の本文に書く統計値（例: *F*(1, 22) = 10.00, *MS*<sub>e</sub> =
3.48, *p* = .005, *η*<sub>p</sub>² = .31），APA
と日本心理学会の形の表と図，Word・Excel のファイルを作れます．

## 説明書の地図

| 知りたいこと | 読むページ |
|----|----|
| R の準備から最初の分析まで | このページ |
| 自分のデータの形（wide と long）と読み込み方 | [データの形と読み込み](https://yukiinouenakata.github.io/anovaflow/articles/data-shape.md) |
| 自分の計画での書き方と結果の読み方 | 下の「計画ごとの使い方」の表 |
| 本文の統計値・表・図・Word への保存 | [結果を本文・表・図にする](https://yukiinouenakata.github.io/anovaflow/articles/results.md) |
| 要因名や水準名を日本語などに変える | [表示の名前を変える](https://yukiinouenakata.github.io/anovaflow/articles/labels.md) |
| 「表のタイトルを変えたい」などの困りごと | [よくある質問](https://yukiinouenakata.github.io/anovaflow/articles/faq.md) |
| 関数と引数をまとめて見る | [関数と引数の一覧](https://yukiinouenakata.github.io/anovaflow/articles/functions.md) |
| ChatGPT などに使い方を聞く | [LLM に聞くとき](https://yukiinouenakata.github.io/anovaflow/articles/llm.md) |

### 計画ごとの使い方

**被験者間**の要因は「人を分けたグループ」（1 人は 1
つのグループにだけ入る），**被験者内**の要因は「同じ人を何度も測る条件」（全員がすべての条件を受ける）です．自分の計画に合うページを開いてください．

| 要因の数 | 被験者間だけ | 被験者内だけ | 混合（間と内の両方） |
|----|----|----|----|
| 1 | [1 要因の被験者間](https://yukiinouenakata.github.io/anovaflow/articles/design-1b.md) | [1 要因の被験者内](https://yukiinouenakata.github.io/anovaflow/articles/design-1w.md) | なし |
| 2 | [2 要因の被験者間](https://yukiinouenakata.github.io/anovaflow/articles/design-2b.md) | [2 要因の被験者内](https://yukiinouenakata.github.io/anovaflow/articles/design-2w.md) | [間 1 × 内 1](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md) |
| 3 | [3 要因の被験者間](https://yukiinouenakata.github.io/anovaflow/articles/design-3b.md) | [3 要因の被験者内](https://yukiinouenakata.github.io/anovaflow/articles/design-3w.md) | [間 2 × 内 1](https://yukiinouenakata.github.io/anovaflow/articles/design-3m-2b1w.md)，[間 1 × 内 2](https://yukiinouenakata.github.io/anovaflow/articles/design-3m-1b2w.md) |

4 要因以上でも同じ書き方で分析できます．

## 1. 準備（最初の 1 回だけ）

### R と RStudio を入れる

1.  **R** を入れます: <https://cran.r-project.org/>
    から，自分のパソコン（Windows・Mac）用のものをダウンロードしてインストールします．
2.  **RStudio** を入れます: <https://posit.co/download/rstudio-desktop/>
    から無料版（RStudio
    Desktop）をダウンロードしてインストールします．RStudio は R
    を使いやすくする画面です．
3.  RStudio
    を開きます．左下（か左）の「Console」と書かれた欄に命令を打って
    Enter を押すと，実行されます．

### anovaflow を入れる

Console に次の 2 行を打ちます（1 行ずつ Enter）．

``` r

install.packages("remotes")
remotes::install_github("YukiInoueNakata/anovaflow")
```

1 行目で，GitHub からパッケージを入れるための道具（remotes）を入れ，2
行目で anovaflow を入れます．途中で「Update
all/some/none?」と聞かれたら，`3`（None）と打って Enter で構いません．

Word・Excel・画像に書き出すときは，追加のパッケージが要ります．まとめて入れておくなら次の
1 行です．

``` r

install.packages(c("officer", "zip", "xml2", "openxlsx2", "svglite", "webshot2"))
```

## 2. 使うたびにすること

R（RStudio）を起動するたびに，次の 1
行を実行します．パッケージを使える状態にする命令です．

``` r

library(anovaflow)
```

## 3. 最初の分析（5 分）

パッケージに入っている練習用のデータで，一通り試してみます．

### データを見る

``` r

head(anovaflow_example)
#>    id   group    sex  pre post follow
#> 1 p01 control female  6.9  9.0    5.5
#> 2 p02 control   male 12.8 12.0   11.5
#> 3 p03 control female  8.7  7.5   11.3
#> 4 p04 control   male 11.1 12.2    9.9
#> 5 p05 control female  9.6 11.2   10.5
#> 6 p06 control   male  7.9 10.2    8.3
```

`anovaflow_example`
は練習用の架空のデータの名前です．[`head()`](https://rdrr.io/r/utils/head.html)
は最初の 6 行を見せる命令です．1 行が 1 人で，次の列があります．

| 列 | 意味 |
|----|----|
| `id` | 参加者の番号 |
| `group` | 群（`control` 統制群，`training` 訓練群） |
| `sex` | 性別 |
| `pre`，`post`，`follow` | 練習の前（事前）・直後（事後）・しばらく後（追跡）の得点 |

群（2 つ）と時期（3 回）の 2
要因の混合計画です．「訓練群だけ得点が伸びたか」を調べます．

### データを確かめる

``` r

anovaflow_check(anovaflow_example, between = group, within = pre:follow, id = id, within_names = "time")
#> 
#> == 計画 ==
#> 被験者間: group
#> 被験者内: time
#> 従属変数: y
#> N: 24
#> 
#> == 列と条件の対応 ==
#>  column   time dv
#>     pre    pre  y
#>    post   post  y
#>  follow follow  y
#> 
#> == 要因の値（人数つき） ==
#> group: control (12), training (12)
#> time: pre (24), post (24), follow (24)
#> 
#> == 従属変数の値 ==
#> y: range  5.5 - 16.3, distinct 53, NA 0
#> 
#> == 被験者間のセルの人数 (y) ==
#>     group  n
#>   control 12
#>  training 12
#> 
#> == 注意 ==
#> 問題は見つからなかった．
```

| 書いたもの | 意味 |
|----|----|
| `anovaflow_check(` | データを確かめる関数．分析はせず，要因・人数・欠損・数字でない値などを確かめる |
| `anovaflow_example` | 使うデータの名前 |
| `between = group` | 被験者間の要因（人を分けたグループ）の列．ここでは `group` |
| `within = pre:follow` | 被験者内の条件の列．`pre:follow` は「`pre` から `follow` までの列」 |
| `id = id` | 参加者の番号の列（左が引数の名前，右が列の名前） |
| `within_names = "time"` | 3 つの列をまとめた被験者内の要因に付ける名前 |

最後の「注意」に「問題は見つからなかった」と出れば，分析に進めます．

### 分析する

``` r

res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
と同じものに `dv = score` を足して
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
に渡します．

- `dv = score`:
  従属変数（比べたい得点）に付ける**名前**です．このデータのように条件が横に並んでいるときは，得点が
  3 つの列に分かれているので，`dv =`
  は列を選ぶのではなく名前を付けるものです．図の縦軸や表のタイトルにこの名前が出ます（省くと
  `y`）．[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
  では省いても構いません．被験者間の要因だけのデータや縦長（long）のデータでは，`dv =`
  は得点の列を指します．
- `res <-`: 結果に `res`
  という名前を付けてしまっておく，という意味です．名前は何でも構いません．

### 結果を見る

``` r

res
#> 
#> == 従属変数: score ==
#> 被験者間: group (control, training)
#> 被験者内: time (pre, post, follow)
#> 分析した人数: 24
#> 
#> == 記述統計 ==
#>     group   time  n   mean    sd
#>   control    pre 12  9.733 2.004
#>   control   post 12 10.267 1.803
#>   control follow 12  9.892 2.312
#>  training    pre 12  9.508 1.466
#>  training   post 12 12.675 1.925
#>  training follow 12 12.458 1.647
#> 
#> == 分散分析表 ==
#>           要因      SS     df     MS      F      p peta2 geta2
#>          group  45.125  1.000 45.125  5.910   .024 0.212 0.162
#>          Error 167.966 22.000  7.635                          
#>           time  47.404  1.734 27.335 16.045 < .001 0.422 0.169
#>  group × time  29.506  1.734 17.015  9.987 < .001 0.312 0.112
#>     Error:time  64.997 44.000  1.477                          
#> 自由度と p を補正した方法: GG
#> 
#> == 球面性の検定とイプシロン ==
#>  effect statistic   chi df    p    GG    HF    CM    LB
#>    time     0.847 3.495  2 .174 0.867 0.935 0.913 0.500
#> 
#> == 単純主効果と交互作用の分解 ==
#>  effect               at     SS    df df_error      F      p peta2 status
#>   group       time = pre  0.304 1.000   22.000  0.099   .757 0.004       
#>   group      time = post 34.800 1.000   22.000 10.002   .005 0.313       
#>   group    time = follow 39.527 1.000   22.000  9.813   .005 0.308       
#>    time  group = control  1.801 1.643   18.068  0.593   .531 0.051       
#>    time group = training 75.109 1.759   19.348 26.142 < .001 0.704       
#> 
#> == 多重比較 (調整の方法: shaffer) ==
#>  effect               at        pair   diff     t df      p  p_adj
#>    time                     pre-post -1.850 6.333 22 < .001 < .001
#>    time                   pre-follow -1.554 4.562 22 < .001 < .001
#>    time                  post-follow  0.296 0.722 22   .478   .478
#>    time group = training    pre-post -3.167 8.086 11 < .001 < .001
#>    time group = training  pre-follow -2.950 5.741 11 < .001 < .001
#>    time group = training post-follow  0.217 0.395 11   .700   .700
#> 下位検定は探索的な分解であり，検定の集まり全体の誤りの率は制御していない． 
#> 
#> == 取り出せる結果 ==
#>  id                                 forms         
#>  desc                               table,fig     
#>  anova                              table         
#>  anova/group                        stat,table,fig
#>  anova/time                         stat,table,fig
#>  anova/group:time                   stat,table,fig
#>  simple/group@*                     table,fig     
#>  simple/time@*                      table,fig     
#>  simple/group@time=pre              stat,table,fig
#>  simple/group@time=post             stat,table,fig
#>  simple/group@time=follow           stat,table,fig
#>  simple/time@group=control          stat,table,fig
#>  simple/time@group=training         stat,table,fig
#>  mc/time                            table,fig     
#>  mc/time@group=training             table,fig     
#>  mc/time@*                          table,fig     
#>  mc/time/pre-post                   stat,table    
#>  mc/time/pre-follow                 stat,table    
#>  mc/time/post-follow                stat,table    
#>  mc/time@group=training/pre-post    stat,table    
#>  mc/time@group=training/pre-follow  stat,table    
#>  mc/time@group=training/post-follow stat,table    
#>  diff/group                         stat          
#>  diff/group@time=pre                stat          
#>  diff/group@time=post               stat          
#>  diff/group@time=follow             stat
```

上から，記述統計・分散分析表・球面性の検定・単純主効果・多重比較・取り出せる結果の一覧が出ます．それぞれの読み方は，計画ごとのページ（この例は[2
要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)）で説明しています．

### 本文の統計値・表・図

``` r

anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_table(res, "desc")
```

![group・timeごとのscoreの平均値と標準偏差（N = 24）](anovaflow_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc")
```

![時期ごとの得点の平均を，群で線を分けて示した図．](anovaflow_files/figure-html/unnamed-chunk-9-1.png)

- `anovaflow_stat(res, "anova/group:time")`: 分散分析表の群 ×
  時期の交互作用の行を，論文に書く形にします．
- `anovaflow_table(res, "desc")`: 記述統計の表．
- `anovaflow_fig(res, "desc")`: 平均の図．

`"anova/group:time"` や `"desc"` は結果の **ID**（名札）です．ID
の一覧は `res` を表示したときの最後か，`anovaflow_list(res)`
で見られます．くわしくは「[結果を本文・表・図にする](https://yukiinouenakata.github.io/anovaflow/articles/results.md)」へ．

## 4. 自分のデータで分析する

1.  Excel などでデータを作ります．1 行に 1 人，1 列に 1
    つの変数（番号・群・各条件の得点）を入れ，1
    行目は列の名前にします．列の名前は半角の英数字と `_`
    にしておくと安心です（例 `id`, `group`, `pre`, `post`）．
2.  R
    に読み込みます（「[データの形と読み込み](https://yukiinouenakata.github.io/anovaflow/articles/data-shape.md)」）．

``` r

mydata <- read.csv("mydata.csv")
```

3.  自分の計画のページの「自分のデータで使うとき」を見て，列の名前を自分のものに替えて実行します．

## 主な既定の設定

- 下位検定に進む基準は *p* \< .05 です（`post_alpha` で変えられます）．
- 球面性の補正は，常に Greenhouse-Geisser です（`sphericity = "none"`
  で補正しません）．球面性の検定は Mauchly
  の検定です（`sph_test = "mendoza"` で Mendoza の多標本の検定）．
- Mendoza
  の多標本の球面性検定は，群の人数がそろわないときも論文の式のとおりに計算します．
- 3
  要因以上の交互作用も，自動で単純交互作用・単純単純主効果・多重比較まで分解します．
- 自動の下位検定は探索的な分解で，検定の集まり全体の誤りの率は制御していません．必要なら，結果の生の
  *p* を [`p.adjust()`](https://rdrr.io/r/stats/p.adjust.html)
  で補正してください．
