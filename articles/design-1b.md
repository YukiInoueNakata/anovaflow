# 1 要因の被験者間計画

## どんなときに使うか

**別々の人たち**を 2
つ以上のグループ（条件）に分け，グループのあいだで平均に差があるかを調べるときに使います．1
人は 1 つのグループにしか入りません．

例: 講義・討論・自習の 3
つの教え方のどれかで学んだ学生のテストの得点を比べる．

グループが 2 つだけなら *t* 検定と同じ結論になります．3
つ以上あるときは，分散分析で「どこかに差があるか」を調べ，そのあと多重比較で「どれとどれのあいだに差があるか」を調べます．anovaflow
はこの 2 段階を一度に行います．

## 準備

``` r

library(anovaflow)
```

[`library(anovaflow)`](https://github.com/YukiInoueNakata/anovaflow)
は，R を起動するたびに 1
回実行します（パッケージを使える状態にする命令です）．インストールがまだなら「[はじめに](https://yukiinouenakata.github.io/anovaflow/articles/anovaflow.md)」を見てください．

## 例のデータ

`anovaflow_between`
は，このパッケージに入っている練習用の架空のデータです．72
人の学生の得点が入っています．

``` r

head(anovaflow_between)
#>    id  method feedback grade score
#> 1 s01 lecture       no first    51
#> 2 s02 lecture       no first    58
#> 3 s03 lecture       no first    60
#> 4 s04 lecture       no first    52
#> 5 s05 lecture       no first    61
#> 6 s06 lecture       no first    59
```

[`head()`](https://rdrr.io/r/utils/head.html) は，データの最初の 6
行を見せる命令です．1 行が 1 人で，列の意味は次のとおりです．

| 列         | 意味                                                     |
|------------|----------------------------------------------------------|
| `id`       | 学生の番号                                               |
| `method`   | 教え方（`lecture` 講義，`discussion` 討論，`self` 自習） |
| `feedback` | 演習へのフィードバックの有無（このページでは使いません） |
| `grade`    | 学年（このページでは使いません）                         |
| `score`    | テストの得点                                             |

このページでは，`method`（教え方）によって
`score`（得点）が違うかを調べます．

## 1. データを確かめる

分析の前に，[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
でデータに問題が無いかを確かめます．

``` r

anovaflow_check(anovaflow_between, dv = score, between = method)
#> 
#> == 計画 ==
#> 被験者間: method
#> 被験者内: なし
#> 従属変数: score
#> N: 72
#> 
#> == 要因の値（人数つき） ==
#> method: lecture (24), discussion (24), self (24)
#> 
#> == 従属変数の値 ==
#> score: range 51 - 84, distinct 29, NA 0
#> 
#> == 被験者間のセルの人数 (score) ==
#>      method  n
#>     lecture 24
#>  discussion 24
#>        self 24
#> 
#> == 注意 ==
#> 問題は見つからなかった．
```

書いたものの意味は次のとおりです．

| 書いたもの | 意味 |
|----|----|
| `anovaflow_check(` | データを確かめる関数 |
| `anovaflow_between` | 使うデータの名前 |
| `dv = score` | 従属変数（dependent variable．比べたい得点）の列．ここでは `score` の列 |
| `between = method` | 被験者間の要因（人を分けたグループ）の列．ここでは `method` の列 |

出力の「計画」で要因と人数を，「要因の値（人数つき）」で各グループの人数を確かめます．「注意」に「問題は見つからなかった」と出れば，分析に進めます．数字でない値（全角の数字や「欠席」などの文字）が混ざっていると，ここで知らせてくれます．

## 2. 分析する

[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
と同じものを
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
に渡します．

``` r

res <- anovaflow(anovaflow_between, dv = score, between = method)
```

`res <-` は「結果に `res`
という名前を付けてしまっておく」という意味です．名前は何でもかまいません（`result`
や `kekka` でも動きます）．この名前を使って，あとで表や図を作ります．

## 3. 結果を読む

### 読む順番

anovaflow
は，分散分析の後の検定（多重比較）までまとめて出します．全部を読む必要はありません．次の順に読みます．

![1
要因の被験者間計画の結果を読む順番．何を確かめたかったかを決め，主効果が有意で水準が
3
つ以上なら多重比較へ進む．有意でなければそこで終わる．](flow/design-1b.svg)

### 読む順番（文章で）

見る所は，何を確かめたかったか（仮説）で変わります．ここでは「教え方によって得点が違うか」を確かめたいときの順番です．

- **1. 主効果が有意なとき**（`anova/method`）
  - **1.1** 水準が 3
    つ以上なら，多重比較（`mc/method`）で，どの組に差があるかを見る．
  - **1.2** 水準が 2 つなら，多重比較は要らない．2
    つの平均（`desc/…`）と，平均の差と 95%
    信頼区間（`diff/…`）で，向きと大きさを書く．
  - **1.3**
    多重比較でどの組も有意でなければ，下の「よくある困りごと」を見る．
- **2. 主効果が有意でないとき**
  - **2.1** 「教え方によって得点に差があるとは言えない」と書く．
  - **2.2** 多重比較に進んで，有意な組を探すことはしない．
- 主効果が有意でないことは，「教え方によって得点が違わない」ことの証拠にはなりません．
- 水準が 2
  つの要因なら，主効果が有意なら，それで「どちらが高いか」まで分かります．多重比較は要りません．報告には，2
  つの平均（`desc/`）と，平均の差とその 95% 信頼区間（`diff/`．水準が 2
  つのときだけ出ます）を添えます．
- anovaflow は，主効果の *p* が .05 未満なら多重比較を自動で計算します．
- 自分の結果の ID は `anovaflow_list(res)` で一覧できます．

**研究室や指導教員によって方針が分かれる所**（迷ったら指導教員に確かめてください）

- **後の検定（多重比較）に進む基準**．anovaflow の既定は *p* \< .05
  です．*p* \< .10 にするなら `post_alpha = .10` です．

### よくある困りごと: 主効果は有意なのに，多重比較でどの組も有意でない

おかしな結果ではありません．2 つの検定は，別のことを調べているからです．

- **主効果**は，「3 つの平均のどこかに差があるか」を 1
  回の検定で調べます．
- **多重比較**は，2
  つずつの組を何回も調べます．偶然に有意になる組が増えないよう，1
  組ごとの基準を厳しくしています（*p* 値の調整）．
- このため，差が全体に少しずつ散らばっているときなどに，全体では有意でも，1
  組ずつでは有意にならないことがあります．

**書き方**: 結果をそのまま書きます．

> 教え方の主効果は有意であったが（*F*(…) =
> …），多重比較では，いずれの組の間にも有意な差は見られなかった．

- 平均の図を付けて，どの水準が高い傾向にあるかを読み手が見られるようにします．
- 考察では，「教え方によって得点が違った」までは言えます．「討論が講義より高かった」とは言えません．
- 有意な組を出すために，調整の方法を後から変える（たとえば Shaffer
  の方法から調整なしへ）ことはしません．調整の方法は分析の前に決めておきます．

### この例の出力

`res` と打つと結果が出ます．

``` r

res
#> 
#> == 従属変数: score ==
#> 被験者間: method (lecture, discussion, self)
#> 被験者内: なし
#> 分析した人数: 72
#> 
#> == 記述統計 ==
#>      method  n   mean    sd
#>     lecture 24 59.167 3.975
#>  discussion 24 69.375 5.663
#>        self 24 67.375 8.155
#> 
#> == 分散分析表 ==
#>    要因       SS df      MS      F      p peta2 geta2
#>  method 1404.694  2 702.347 18.423 < .001 0.348 0.348
#>   Error 2630.583 69  38.124                          
#> 
#> == 多重比較 (調整の方法: shaffer) ==
#>  effect at               pair    diff     t df      p  p_adj
#>  method    lecture-discussion -10.208 5.727 69 < .001 < .001
#>  method          lecture-self  -8.208 4.605 69 < .001 < .001
#>  method       discussion-self   2.000 1.122 69   .266   .266
#> 下位検定は探索的な分解であり，検定の集まり全体の誤りの率は制御していない． 
#> 
#> == 取り出せる結果 ==
#>  id                           forms         
#>  desc                         table,fig     
#>  anova                        table         
#>  anova/method                 stat,table,fig
#>  mc/method                    table,fig     
#>  mc/method/lecture-discussion stat,table    
#>  mc/method/lecture-self       stat,table    
#>  mc/method/discussion-self    stat,table
```

上から順に，次のことが書かれています．

1.  **記述統計**:
    グループごとの人数（`n`），平均（`mean`），標準偏差（`sd`）．まずここで，どのグループの平均が高いかを見ます．
2.  **分散分析表**: `method` の行の `p` を見ます．`p` が .05
    より小さければ「教え方によって得点に有意な差がある」と言えます．`F`
    は検定の統計量，`df` は自由度，`peta2`（偏 η²）は効果の大きさです．
3.  **多重比較**:
    分散分析で差があったので，どのグループとどのグループのあいだに差があるかを調べた結果です．`pair`
    が比べた組，`diff` が平均の差（左の水準の平均 −
    右の水準の平均），`p_adj` が調整した *p* 値です．`p_adj` が .05
    より小さい組に差があると言えます．調整の方法は Shaffer
    の方法です（`posthoc =` で変えられます）．
4.  **取り出せる結果**: 表・図・本文の数値にできる結果の一覧です．左の
    `id` を使って取り出します（次の節）．

この例では，講義より討論と自習のほうが得点が高く，討論と自習のあいだには差が無い，と読めます．

## 4. 論文に書く

### 何を書くか

**方法**（分析の節）に書くこと:

- 計画: 教え方（3 水準）を被験者間の要因とする 1 要因の計画であること．
- 多重比較の調整の方法（anovaflow の既定は Shaffer の方法）と有意水準．
- 使ったソフトウェアとその版（R と anovaflow）．

**結果**に書くこと:

1.  記述統計:
    グループごとの平均と標準偏差（表か図．`anovaflow_table(res, "desc")`，`anovaflow_fig(res, "desc")`）．
2.  分散分析: 教え方の主効果の統計量．有意でなくても書きます．
3.  主効果が有意で水準が 3 つ以上なら，多重比較の結果．水準が 2
    つなら，多重比較の代わりに 2
    つの平均と差の信頼区間で，向きと大きさを示します．
4.  統計値は *F*（自由度 1，自由度
    2）・*MS*<sub>e</sub>・*p*・効果量（*η*<sub>p</sub>²）．多重比較は
    *t*（自由度）と調整した *p*．

### 数値の取り出し方

[`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md)
に結果の `id` を渡すと，論文に書く形の統計値が出ます．

``` r

anovaflow_stat(res, "anova/method")
#> [1] "*F*(2, 69) = 18.42, *MS*~e~ = 38.12, *p* < .001, *η*~p~^2^ = .35"
anovaflow_stat(res, "mc/method/lecture-discussion")
#> [1] "*t*(69) = 5.73, *p*~adj~ < .001"
anovaflow_stat(res, "desc/method=lecture")
#> [1] "*M* = 59.17, *SD* = 3.97"
```

- `"anova/method"` は「分散分析表の `method` の行」という意味です．
- `"mc/method/lecture-discussion"` は「`method` の多重比較（multiple
  comparison）のうち，`lecture` と `discussion` の組」という意味です．
- `"desc/method=lecture"` は「講義のグループの平均と標準偏差」です．
- 水準が 2 つの要因なら，`"diff/要因"` で平均の差と 95%
  信頼区間が出ます（この例は 3 水準なので出ません）．

R Markdown で書いているなら，本文に
`` `r anovaflow_stat(res, "anova/method")` ``
と書くと，数値がその場で入ります．数値を手で写さないので，写し間違いが起きません．

### 書き方の例

**方法**

> 得点について，教え方（講義・討論・自習）を被験者間の要因とする 1
> 要因の分散分析を行った．多重比較には Shaffer の方法を用い，有意水準は
> 5% とした．分析には R（バージョン 4.5.1）と anovaflow（バージョン
> 0.9.1）を用いた．

**結果**

> 教え方ごとの得点の平均と標準偏差を表 1
> に示す．分散分析の結果，教え方の主効果が有意であった（*F*(2, 69) =
> 18.42, *MS*<sub>e</sub> = 38.12, *p* \< .001, *η*<sub>p</sub>² = .35）．
>
> 多重比較を行ったところ，討論（*M* = 69.38, *SD* = 5.66）と自習（*M* =
> 67.38, *SD* = 8.16）の得点は，講義（*M* = 59.17, *SD* =
> 3.97）より高かった（講義と討論: *t*(69) = 5.73, *p*<sub>adj</sub> \<
> .001，講義と自習: *t*(69) = 4.61, *p*<sub>adj</sub> \<
> .001）．討論と自習の間に差はなかった（*t*(69) = 1.12, *p*<sub>adj</sub> =
> .266）．

## 5. 表と図

``` r

anovaflow_table(res, "desc")
```

![methodごとのscoreの平均値と標準偏差（N = 72）](design-1b_files/tables/table-1.svg)

``` r

anovaflow_table(res, "anova")
```

![scoreの分散分析表（N = 72）](design-1b_files/tables/table-2.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                         |       |       |         |          |
|-------------------------------|-------|-------|---------|----------|
| scoreの分散分析表（*N* = 72） |       |       |         |          |
| 要因                          | *df*  | *F*   | *p*     | *η*<sub>p</sub>² |
| method                        | 2, 69 | 18.42 | \< .001 | .35      |

</details>

``` r

anovaflow_fig(res, "desc")
```

![教え方ごとの得点の平均を示した図．エラーバーは標準偏差．](design-1b_files/figure-html/unnamed-chunk-8-1.png)

- `anovaflow_table(res, "desc")`: 記述統計（description）の表
- `anovaflow_table(res, "anova")`: 分散分析表
- `anovaflow_fig(res, "desc")`:
  平均の図．エラーバーは標準偏差です（`error = "se"`
  で標準誤差，`error = "ci"` で 95% 信頼区間）．

横軸が被験者間の要因（別々のグループ）なので，図は棒グラフになります．グループを線でつなぐと，続いた量のように見えるためです．折れ線にしたいときは
`type = "line"`，箱ひげ図は `type = "box"` です．Word
に保存するには次のようにします．

``` r

anovaflow_save(res, "anova", "anova.docx")   # 分散分析表を Word に
anovaflow_save(res, "desc", "desc.png")      # 図を画像に
```

## 自分のデータで使うとき

自分のデータを `mydata`
という名前で読み込んだら（読み込み方は「[データの形と読み込み](https://yukiinouenakata.github.io/anovaflow/articles/data-shape.md)」），列の名前を自分のものに替えるだけです．

``` r

anovaflow_check(mydata, dv = 得点の列, between = グループの列)
res <- anovaflow(mydata, dv = 得点の列, between = グループの列)
res
```

グループの名前を日本語で表示したいときは「[表示の名前を変える](https://yukiinouenakata.github.io/anovaflow/articles/labels.md)」，表や図の細かな直し方は「[よくある質問](https://yukiinouenakata.github.io/anovaflow/articles/faq.md)」を見てください．
