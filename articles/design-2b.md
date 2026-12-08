# 2 要因の被験者間計画

## どんなときに使うか

人を 2 種類の分け方で同時にグループに分け，それぞれの要因の効果と，2
つの要因の組み合わせの効果（**交互作用**）を調べるときに使います．1 人は
1 つの組み合わせにしか入りません．

例: 教え方（講義・討論・自習）とフィードバック（なし・あり）の 3 × 2 = 6
通りの組み合わせに学生を分け，テストの得点を比べる．

分散分析表には 3 つの行が出ます．

- **教え方の主効果**:
  フィードバックを無視して，教え方によって平均が違うか
- **フィードバックの主効果**:
  教え方を無視して，フィードバックの有無で平均が違うか
- **交互作用**: フィードバックの効き方が教え方によって違うか（例:
  自習ではフィードバックが効くが，講義では効かない）

交互作用が有意なら，**単純主効果**（一方の要因の水準ごとに，もう一方の要因の効果を見る）に進みます．anovaflow
はこれを自動で行います．

## 準備

``` r

library(anovaflow)
```

## 例のデータ

`anovaflow_between` は練習用の架空のデータです（72 人）．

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

| 列         | 意味                                                     |
|------------|----------------------------------------------------------|
| `id`       | 学生の番号                                               |
| `method`   | 教え方（`lecture` 講義，`discussion` 討論，`self` 自習） |
| `feedback` | フィードバック（`no` なし，`yes` あり）                  |
| `grade`    | 学年（このページでは使いません）                         |
| `score`    | テストの得点                                             |

## 1. データを確かめる

``` r

anovaflow_check(anovaflow_between, dv = score, between = c(method, feedback))
#> 
#> == 計画 ==
#> 被験者間: method, feedback
#> 被験者内: なし
#> 従属変数: score
#> N: 72
#> 
#> == 要因の値（人数つき） ==
#> method: lecture (24), discussion (24), self (24)
#> feedback: no (36), yes (36)
#> 
#> == 従属変数の値 ==
#> score: range 51 - 84, distinct 29, NA 0
#> 
#> == 被験者間のセルの人数 (score) ==
#>      method feedback  n
#>     lecture       no 12
#>  discussion       no 12
#>        self       no 12
#>     lecture      yes 12
#>  discussion      yes 12
#>        self      yes 12
#> 
#> == 注意 ==
#> 問題は見つからなかった．
```

| 書いたもの | 意味 |
|----|----|
| `dv = score` | 従属変数（比べたい得点）の列 |
| `between = c(method, feedback)` | 被験者間の要因の列．2 つ以上あるときは [`c( )`](https://rdrr.io/r/base/c.html) でまとめます |

「被験者間のセルの人数」で，6
つの組み合わせ（セル）それぞれの人数を確かめます．人数が 1
人以下のセルがあると止まります．

## 2. 分析する

``` r

res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback))
```

## 3. 結果を読む

### 読む順番

anovaflow
は，分散分析の後の検定（単純主効果・多重比較）をまとめて出します．全部を読む必要はありません．次の順に，枝を
1 本だけたどります．

![2
要因の被験者間計画の結果を読む順番．何を確かめたかったかを決め，交互作用が有意なら単純主効果から多重比較（2
水準なら平均の差）へ，有意でなければ主効果から多重比較（2
水準なら平均の差）へ進む．](flow/design-2b.svg)

### 読む順番（文章で）

見る所は，何を確かめたかったか（仮説）で変わります．この例のように「フィードバックの効き方は教え方で違うか」を確かめたいなら，答えは交互作用にあります．「教え方によって得点が違うか」のように主効果を確かめたいときも，先に交互作用を見ます．交互作用が有意なら，主効果だけでは答えにならないからです．

- **1. 交互作用が有意なとき**（`anova/method:feedback`）
  - **1.1** 単純主効果を見る．分解の向きは 2
    通りあるので，仮説に合う向きを 1 つ選んで読む．
    - 例:
      教え方ごとのフィードバックの効果（`simple/feedback@method=self`
      など）．もう一方の向き（フィードバックの有無ごとの教え方の効果（`simple/method@feedback=yes`
      など））は，必要なときだけ読む．
    - **1.1.1** 単純主効果が有意で，水準が 3
      つ以上なら，多重比較（`mc/method@feedback=yes` など）．
    - **1.1.2** 単純主効果が有意で，水準が 2 つなら，2
      つの平均（`desc/…`）と，平均の差と 95%
      信頼区間（`diff/feedback@method=self` など）．
    - **1.1.3**
      単純主効果が有意でなければ，「その条件では差があるとは言えない」と書く．どれも有意でないときは，下の「よくある困りごと」を見る．
  - **1.2**
    主効果は，統計量は書いておくが，解釈は控えることが多い（下の「方針が分かれる所」）．
- **2. 交互作用が有意でないとき**
  - **2.1** 主効果を見る（`anova/method`，`anova/feedback`）．
    - **2.1.1** 有意で，水準が 3 つ以上なら，多重比較（`mc/method`）．
    - **2.1.2** 有意で，水準が 2 つなら，2 つの平均と，平均の差と 95%
      信頼区間（`diff/feedback`）．
    - **2.1.3** 有意でなければ，「差があるとは言えない」と書く．
  - **2.2**
    「交互作用が無い（フィードバックの効き方は教え方で同じ）」とは書かない．有意でないことは，違わないことの証拠にならないため．
- 交互作用が有意でないことは，「フィードバックの効き方が教え方によって違わない」ことの証拠にはなりません．
- 水準が 2
  つの要因（この例のフィードバック）は，単純主効果や主効果が有意なら，それで「どちらが高いか」まで分かります．多重比較は要りません．報告には，2
  つの平均（`desc/`）と，平均の差とその 95%
  信頼区間（`diff/`）を添えます（下の「数値の取り出し方」）．
- 水準が 3
  つ以上の要因（この例の教え方）は，単純主効果や主効果が有意なら，多重比較でどの組に差があるかを見ます．
- anovaflow は，交互作用の *p* が .05
  未満なら単純主効果を，単純主効果や主効果が有意なら多重比較を，自動で計算します．
- 自分の結果の ID は `anovaflow_list(res)` で一覧できます．

**研究室や指導教員によって方針が分かれる所**（迷ったら指導教員に確かめてください）

- **交互作用が有意なとき，主効果を解釈するか**．主効果は「もう一方の要因をならした効果」なので，交互作用があると意味が薄れます．解釈はしないことが多いですが，主効果の統計量は報告しておくのが一般的です（下の書き方の例）．
- **後の検定に進む基準**．anovaflow の既定は *p* \< .05 です．*p* \< .10
  にするなら `post_alpha = .10` です．

### よくある困りごと: 交互作用は有意なのに，単純主効果がどれも有意でない

おかしな結果ではありません．2 つの検定は，別のことを調べているからです．

- **交互作用**は「差の**違い**」を調べます．例:
  講義ではフィードバックありのほうが少し低く，自習ではフィードバックありのほうが少し高い．
- **単純主効果**は，それぞれの教え方の中の差を 1
  つずつ調べます．上の例では，どの教え方の差も小さいので，1
  つずつ見ると有意になりません．
- 逆向きの小さな差どうしを比べると，その違いは大きくなります．このため，交互作用だけが有意になることがあります．

**書き方**: 結果をそのまま書きます．

> 教え方とフィードバックの交互作用は有意であったが（*F*(…) =
> …），フィードバックの単純主効果は，講義（*F*(…) = …）・討論（*F*(…) =
> …）・自習（*F*(…) = …）のいずれでも有意でなかった．

- 図を付けて，「教え方によってフィードバックの効く向きが違った」ことを読み手が見られるようにします．
- 考察では，「教え方によってフィードバックの効き方が違った」までは言えます．「自習ではフィードバックで得点が上がった」とは言えません．
- 単純主効果を有意にするために，検定の基準や方法を後から変えることはしません．

**逆の場合にも注意**:
交互作用が有意でないのに，「自習ではフィードバックの効果が有意で，講義では有意でなかったので，フィードバックは自習でだけ効く」と書くのは誤りです．「有意な差」と「有意でない差」の違いそのものは，検定されていないからです．教え方でフィードバックの効果が違うと言えるのは，交互作用が有意なときです．anovaflow
は，交互作用が有意でないときは単純主効果を計算しません．

### この例の出力

``` r

res
#> 
#> == 従属変数: score ==
#> 被験者間: method (lecture, discussion, self); feedback (no, yes)
#> 被験者内: なし
#> 分析した人数: 72
#> 
#> == 記述統計 ==
#>      method feedback  n   mean    sd
#>     lecture       no 12 59.750 5.429
#>     lecture      yes 12 58.583 1.676
#>  discussion       no 12 67.500 4.927
#>  discussion      yes 12 71.250 5.926
#>        self       no 12 61.333 4.459
#>        self      yes 12 73.417 6.288
#> 
#> == 分散分析表 ==
#>                要因       SS df      MS      F      p peta2 geta2
#>              method 1404.694  2 702.347 27.891 < .001 0.458 0.458
#>            feedback  430.222  1 430.222 17.085 < .001 0.206 0.206
#>  method × feedback  538.361  2 269.181 10.689 < .001 0.245 0.245
#>               Error 1662.000 66  25.182                          
#> 
#> == 単純主効果と交互作用の分解 ==
#>    effect                  at       SS df df_error      F      p peta2 status
#>    method       feedback = no  402.389  2       66  7.990 < .001 0.195       
#>    method      feedback = yes 1540.667  2       66 30.591 < .001 0.481       
#>  feedback    method = lecture    8.167  1       66  0.324   .571 0.005       
#>  feedback method = discussion   84.375  1       66  3.351   .072 0.048       
#>  feedback       method = self  876.042  1       66 34.789 < .001 0.345       
#> 
#> == 多重比較 (調整の方法: shaffer) ==
#>  effect             at               pair    diff     t df      p  p_adj
#>  method                lecture-discussion -10.208 7.047 66 < .001 < .001
#>  method                      lecture-self  -8.208 5.666 66 < .001 < .001
#>  method                   discussion-self   2.000 1.381 66   .172   .172
#>  method  feedback = no lecture-discussion  -7.750 3.783 66 < .001   .001
#>  method  feedback = no       lecture-self  -1.583 0.773 66   .442   .442
#>  method  feedback = no    discussion-self   6.167 3.010 66   .004   .004
#>  method feedback = yes lecture-discussion -12.667 6.183 66 < .001 < .001
#>  method feedback = yes       lecture-self -14.833 7.241 66 < .001 < .001
#>  method feedback = yes    discussion-self  -2.167 1.058 66   .294   .294
#> 下位検定は探索的な分解であり，検定の集まり全体の誤りの率は制御していない． 
#> 
#> == 取り出せる結果 ==
#>  id                                        forms         
#>  desc                                      table,fig     
#>  anova                                     table         
#>  anova/method                              stat,table,fig
#>  anova/feedback                            stat,table,fig
#>  anova/method:feedback                     stat,table,fig
#>  simple/method@*                           table,fig     
#>  simple/feedback@*                         table,fig     
#>  simple/method@feedback=no                 stat,table,fig
#>  simple/method@feedback=yes                stat,table,fig
#>  simple/feedback@method=lecture            stat,table,fig
#>  simple/feedback@method=discussion         stat,table,fig
#>  simple/feedback@method=self               stat,table,fig
#>  mc/method                                 table,fig     
#>  mc/method@feedback=no                     table,fig     
#>  mc/method@feedback=yes                    table,fig     
#>  mc/method@*                               table,fig     
#>  mc/method/lecture-discussion              stat,table    
#>  mc/method/lecture-self                    stat,table    
#>  mc/method/discussion-self                 stat,table    
#>  mc/method@feedback=no/lecture-discussion  stat,table    
#>  mc/method@feedback=no/lecture-self        stat,table    
#>  mc/method@feedback=no/discussion-self     stat,table    
#>  mc/method@feedback=yes/lecture-discussion stat,table    
#>  mc/method@feedback=yes/lecture-self       stat,table    
#>  mc/method@feedback=yes/discussion-self    stat,table    
#>  diff/feedback                             stat          
#>  diff/feedback@method=lecture              stat          
#>  diff/feedback@method=discussion           stat          
#>  diff/feedback@method=self                 stat
```

1.  **記述統計**: 6 つの組み合わせごとの平均と標準偏差．
2.  **分散分析表**:
    `method`・`feedback`・`method × feedback`（交互作用）の 3 つの行の
    `p` を見ます．ここでは 3 つとも有意です．被験者間だけの計画では，3
    つの効果を同じ誤差（`Error` の行）で検定します．
3.  **単純主効果と交互作用の分解**:
    交互作用が有意だったので，自動で行われた分析です．
    - `method` の行（`at` が `feedback = no` と `feedback = yes`）:
      フィードバックなし・ありのそれぞれで，教え方の効果があるか．
    - `feedback` の行（`at` が `method = ...`）:
      教え方ごとに，フィードバックの効果があるか．自習（`self`）では有意で，講義と討論では有意でない，と読めます．
4.  **多重比較**: 単純主効果が有意で水準が 3
    つ以上ある要因（ここでは教え方）について，どの組に差があるか．`at`
    の欄が，どの条件の中での比較かを示します．

主効果の多重比較（`at`
が空の行）も出ますが，交互作用が有意なので，ここでは単純主効果のほうの多重比較を読みます．

## 4. 論文に書く

### 何を書くか

**方法**（分析の節）に書くこと:

- 計画: 教え方（3 水準）× フィードバック（2 水準）の 2
  要因被験者間計画であること．各条件の人数．
- 多重比較の調整の方法（anovaflow の既定は Shaffer の方法）と有意水準．
- 使ったソフトウェアとその版（R と anovaflow）．

**結果**に書くこと:

1.  記述統計:
    条件ごとの平均と標準偏差（表か図．`anovaflow_table(res, "desc")`，`anovaflow_fig(res, "desc")`）．
2.  分散分析: 教え方の主効果・フィードバックの主効果・交互作用の **3
    つすべて**の統計量．有意でない効果も書きます．交互作用が有意なときの主効果も，解釈はしなくても統計量は書いておくのが一般的です．
3.  交互作用が有意なら単純主効果，有意な単純主効果で水準が 3
    つ以上なら多重比較．水準が 2 つの効果は，多重比較の代わりに 2
    つの平均と差の信頼区間で，向きと大きさを示します．
4.  統計値は *F*（自由度 1，自由度
    2）・*MS*<sub>e</sub>・*p*・効果量（*η*<sub>p</sub>²）．被験者間だけの計画では，どの効果も同じ誤差で検定するので，*MS*<sub>e</sub>
    はどの行も同じ値になります．

本文には全部の数値を並べず，分散分析表と記述統計の表を付けて，本文では大事な効果を述べる形もよく使われます．

### 数値の取り出し方

``` r

anovaflow_stat(res, "anova/method:feedback")
#> [1] "*F*(2, 66) = 10.69, *MS*~e~ = 25.18, *p* < .001, *η*~p~^2^ = .24"
anovaflow_stat(res, "simple/feedback@method=self")
#> [1] "*F*(1, 66) = 34.79, *MS*~e~ = 25.18, *p* < .001, *η*~p~^2^ = .35"
anovaflow_stat(res, "simple/feedback@method=lecture")
#> [1] "*F*(1, 66) = 0.32, *MS*~e~ = 25.18, *p* = .571, *η*~p~^2^ = .00"
anovaflow_stat(res, "mc/method@feedback=yes/lecture-self")
#> [1] "*t*(66) = 7.24, *p*~adj~ < .001"
anovaflow_stat(res, "desc/method=self,feedback=yes")
#> [1] "*M* = 73.42, *SD* = 6.29"
anovaflow_stat(res, "diff/feedback@method=self/yes-no")
#> [1] "*M*~diff~ = 12.08, 95% CI [7.99, 16.17]"
```

ID の読み方:

- `"anova/method:feedback"`: 分散分析表の交互作用の行（`:`
  は交互作用を表します）
- `"simple/feedback@method=self"`: `method` が `self` のときの
  `feedback` の単純主効果（`@` の後ろが「どの条件の中で」）
- `"mc/method@feedback=yes/lecture-self"`:
  フィードバックありの中での，講義と自習の多重比較

最後の 2 つは，水準が 2
つの効果（自習の中のフィードバックの差）を書くときに使います．

| ID の形 | 出るもの |
|----|----|
| `desc/method=self,feedback=yes` | その条件の平均と標準偏差．書かない要因はならします（`desc/feedback=yes` ならフィードバックありの全員） |
| `diff/feedback@method=self` | 2 水準の効果の平均の差と 95% 信頼区間．差は「前の水準 − 後の水準」（ここでは no − yes）で，`/yes-no` を付けると向きを逆にできます．一覧は `anovaflow_list(res)` |

`diff/` の信頼区間は，その効果の *F*
検定と同じ誤差と自由度から求めています．このため，区間が 0
を含まないことと *p* \< .05 は必ず一致します．

R Markdown で書くなら，本文の中に
`` `r anovaflow_stat(res, "anova/method:feedback")` ``
と書けば数値が入ります．手で写さないので，写し間違いが起きません．

### 書き方の例

**方法**

> テストの得点について，教え方（講義・討論・自習）×
> フィードバック（なし・あり）の 2
> 要因被験者間計画の分散分析を行った．多重比較には Shaffer
> の方法を用い，有意水準は 5% とした．分析には R（バージョン 4.5.1）と
> anovaflow（バージョン 0.9.1）を用いた．

**結果**

> 各条件の得点の平均と標準偏差を表 1
> に示す．分散分析の結果，教え方とフィードバックの交互作用が有意であった（*F*(2,
> 66) = 10.69, *MS*<sub>e</sub> = 25.18, *p* \< .001, *η*<sub>p</sub>² =
> .24）．教え方の主効果（*F*(2, 66) = 27.89, *MS*<sub>e</sub> = 25.18, *p* \<
> .001, *η*<sub>p</sub>² = .46）とフィードバックの主効果（*F*(1, 66) = 17.08,
> *MS*<sub>e</sub> = 25.18, *p* \< .001, *η*<sub>p</sub>² =
> .21）も有意であったが，交互作用が有意であったため，単純主効果を検定した．
>
> フィードバックの単純主効果は，自習で有意であり（*F*(1, 66) = 34.79,
> *MS*<sub>e</sub> = 25.18, *p* \< .001, *η*<sub>p</sub>² =
> .35），フィードバックありの得点（*M* = 73.42, *SD* = 6.29）がなし（*M*
> = 61.33, *SD* = 4.46）より高かった（*M*<sub>diff</sub> = 12.08, 95% CI \[7.99,
> 16.17\]）．講義（*F*(1, 66) = 0.32, *MS*<sub>e</sub> = 25.18, *p* = .571,
> *η*<sub>p</sub>² = .00）と討論（*F*(1, 66) = 3.35, *MS*<sub>e</sub> = 25.18, *p* =
> .072, *η*<sub>p</sub>² = .05）では有意でなかった．
>
> 教え方の単純主効果は，フィードバックなし（*F*(2, 66) = 7.99, *MS*<sub>e</sub>
> = 25.18, *p* \< .001, *η*<sub>p</sub>² = .19）とあり（*F*(2, 66) = 30.59,
> *MS*<sub>e</sub> = 25.18, *p* \< .001, *η*<sub>p</sub>² =
> .48）のいずれでも有意であった．多重比較を行ったところ，フィードバックなしでは，討論の得点が講義（*t*(66)
> = 3.78, *p*<sub>adj</sub> = .001）と自習（*t*(66) = 3.01, *p*<sub>adj</sub> =
> .004）より高く，講義と自習の間に差はなかった（*t*(66) = 0.77,
> *p*<sub>adj</sub> = .442）．フィードバックありでは，討論（*t*(66) = 6.18,
> *p*<sub>adj</sub> \< .001）と自習（*t*(66) = 7.24, *p*<sub>adj</sub> \<
> .001）の得点が講義より高く，討論と自習の間に差はなかった（*t*(66) =
> 1.06, *p*<sub>adj</sub> = .294）．

この例は，交互作用の分解を「フィードバックの効果を教え方ごとに」と「教え方の差をフィードバックの有無ごとに」の両方で書いています．仮説に近いほう（この例なら「フィードバックの効き方が教え方で違うか」なのでフィードバックの効果）だけを書く形もあります．

## 5. 表と図

``` r

anovaflow_table(res, "desc")
```

![method・feedbackごとのscoreの平均値と標準偏差（N = 72）](design-2b_files/tables/table-1.svg)

既定では，被験者間の要因はすべて行に並びます．`table_cols`
で列に移すと，教え方ごとに「フィードバックなし・あり」を横に並べて見比べられます．

``` r

anovaflow_table(res, "desc", table_cols = feedback)
```

![method・feedbackごとのscoreの平均値と標準偏差（N = 72）](design-2b_files/tables/table-2.svg)

`table_rows` と `table_cols`
で，行と列に置く要因と，その順（書いた順に外側から）を選べます．被験者間の要因を行と列の両方に置くと，(*n*
= ●)
は見出しではなく，表の注に条件ごとの人数として出ます．見出しに書くと，列をまたいだ合計の人数になって，1
つのセルの人数と合わないためです．論文で何を比べてほしいかに合わせて，比べたい条件が横に並ぶように組むと読みやすくなります．

``` r

anovaflow_fig(res, "desc")
```

![教え方ごとの得点の平均を，フィードバックの有無で棒を分けて示した図．](design-2b_files/figure-html/unnamed-chunk-9-1.png)

横軸が被験者間の要因なので，図は棒グラフになります（折れ線は
`type = "line"`）．横軸と棒の色分けを入れ替えたいときは
`anovaflow_fig(res, "desc", fig_x = feedback, fig_trace = method)`
です．単純主効果の表は `anovaflow_table(res, "simple/feedback@*")`
で出せます（`*` は「すべての条件」）．

## 自分のデータで使うとき

``` r

anovaflow_check(mydata, dv = 得点の列, between = c(要因1の列, 要因2の列))
res <- anovaflow(mydata, dv = 得点の列, between = c(要因1の列, 要因2の列))
res
```
