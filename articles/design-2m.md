# 2 要因の混合計画（被験者間 1 × 被験者内 1）

## どんなときに使うか

**被験者間の要因**（人を分けたグループ）と**被験者内の要因**（同じ人を何度も測る条件）が
1 つずつある計画です．心理学の実験でとてもよく使われます．

例: 24 人を統制群と訓練群に 12
人ずつ分け，全員の得点を練習の前（事前）・直後（事後）・しばらく後（追跡）に測る．「訓練群だけ得点が伸びたか」は，群
× 時期の交互作用で調べます．

## 準備

``` r

library(anovaflow)
```

## 例のデータ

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

`anovaflow_example` は練習用の架空のデータです．1 行が 1
人です（wide）．

| 列 | 意味 |
|----|----|
| `id` | 参加者の番号 |
| `group` | 群（`control` 統制群，`training` 訓練群）．被験者間の要因 |
| `sex` | 性別（このページでは使いません） |
| `pre`，`post`，`follow` | 事前・事後・追跡の得点．この 3 列で被験者内の要因「時期」になります |

## 1. データを確かめる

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

| 書いたもの              | 意味                                           |
|-------------------------|------------------------------------------------|
| `between = group`       | 被験者間の要因の列                             |
| `within = pre:follow`   | 被験者内の条件の列（`pre` から `follow` まで） |
| `id = id`               | 参加者の番号の列                               |
| `within_names = "time"` | 3 つの列をまとめた要因の名前                   |

## 2. 分析する

``` r

res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

`dv = score` は従属変数に付ける名前です（wide
では列を選ぶものではありません．省くと `y`）．

## 3. 結果を読む

### 読む順番

anovaflow
は，分散分析の後の検定（単純主効果・多重比較）をまとめて出します．全部を読む必要はありません．次の順に，枝を
1 本だけたどります．

![2
要因の混合計画の結果を読む順番．何を確かめたかったかを決め，交互作用が有意なら単純主効果から多重比較へ，有意でなければ主効果から多重比較へ進む．](flow/design-2m.svg)

### 読む順番（文章で）

見る所は，何を確かめたかったか（仮説）で変わります．この例のように「訓練群だけ得点が伸びたか」を確かめたいなら，答えは交互作用にあります．「群によって得点が違うか」のように主効果を確かめたいときも，先に交互作用を見ます．交互作用が有意なら，主効果だけでは答えにならないからです．

- **1. 交互作用が有意なとき**（`anova/group:time`）
  - **1.1** 単純主効果を見る．分解の向きは 2
    通りあるので，仮説に合う向きを 1 つ選んで読む．
    - 例: 群ごとの時期の効果（`simple/time@group=training`
      など）．もう一方の向き（時期ごとの群の差（`simple/group@time=post`
      など））は，必要なときだけ読む．
    - **1.1.1** 単純主効果が有意で，水準が 3
      つ以上なら，多重比較（`mc/time@group=training` など）．
    - **1.1.2** 単純主効果が有意で，水準が 2 つなら，2
      つの平均（`desc/…`）と，平均の差と 95%
      信頼区間（`diff/group@time=post` など）．
    - **1.1.3**
      単純主効果が有意でなければ，「その条件では差があるとは言えない」と書く．どれも有意でないときは，下の「よくある困りごと」を見る．
  - **1.2**
    主効果は，統計量は書いておくが，解釈は控えることが多い（下の「方針が分かれる所」）．
- **2. 交互作用が有意でないとき**
  - **2.1** 主効果を見る（`anova/group`，`anova/time`）．
    - **2.1.1** 有意で，水準が 3 つ以上なら，多重比較（`mc/time`）．
    - **2.1.2** 有意で，水準が 2 つなら，2 つの平均と，平均の差と 95%
      信頼区間（`diff/group`）．
    - **2.1.3** 有意でなければ，「差があるとは言えない」と書く．
  - **2.2**
    「交互作用が無い（時期による変化は群で同じ）」とは書かない．有意でないことは，違わないことの証拠にならないため．
- 交互作用が有意でないことは，「群によって時期の効果が違わない」ことの証拠にはなりません．
- 水準が 2
  つの要因（この例の群）は，単純主効果や主効果が有意なら，それで「どちらが高いか」まで分かります．多重比較は要りません．報告には，2
  つの平均（`desc/`）と，平均の差とその 95%
  信頼区間（`diff/`）を添えます（下の「数値の取り出し方」）．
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
  統制群では事後のほうが少し低く，訓練群では事後のほうが少し高い．
- **単純主効果**は，それぞれの群の中の差を 1
  つずつ調べます．上の例では，どちらの群の差も小さいので，1
  つずつ見ると有意になりません．
- 逆向きの小さな差どうしを比べると，その違いは大きくなります．このため，交互作用だけが有意になることがあります．

**書き方**: 結果をそのまま書きます．

> 群と時期の交互作用は有意であったが（*F*(…) =
> …），時期の単純主効果は，統制群（*F*(…) = …）と訓練群（*F*(…) =
> …）のいずれでも有意でなかった．

- 図を付けて，「群によって時期の変化の向きが違った」ことを読み手が見られるようにします．
- 考察では，「群によって変化のしかたが違った」までは言えます．「訓練群で得点が上がった」とは言えません．
- 単純主効果を有意にするために，検定の基準や方法を後から変えることはしません．

**逆の場合にも注意**:
交互作用が有意でないのに，「訓練群では有意な差があり，統制群では無かったので，訓練の効果があった」と書くのは誤りです．「有意な差」と「有意でない差」の違いそのものは，検定されていないからです．群で効果が違うと言えるのは，交互作用が有意なときです．anovaflow
は，交互作用が有意でないときは単純主効果を計算しません．

### この例の出力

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

1.  **記述統計**: 群 × 時期の 6
    つの平均．訓練群だけ事後と追跡で高くなっています．
2.  **分散分析表**: 上半分（`group` と
    `Error`）が被験者間の部分，下半分（`time`・`group × time`・`Error:time`）が被験者内の部分です．それぞれ別の誤差で検定しています．`group × time`（交互作用）が有意です．
3.  **球面性の検定とイプシロン**: 時期（3 水準）を含む効果は
    Greenhouse-Geisser の方法で補正しています．
4.  **単純主効果**:
    - `group` の行:
      時期ごとの群の差．事前では差が無く，事後と追跡では差があります．
    - `time` の行:
      群ごとの時期の効果．統制群では有意でなく，訓練群では有意です．
5.  **多重比較**: 訓練群の中で，どの時期とどの時期に差があるか（`at` が
    `group = training` の行）．`at`
    が空の行は時期の主効果の多重比較です．交互作用が有意なので，ここでは単純主効果のほうの多重比較を読みます．

## 4. 論文に書く

### 何を書くか

**方法**（分析の節）に書くこと:

- 計画: 群（2 水準）× 時期（3 水準）の 2
  要因混合計画であること．どちらが被験者間の要因で，どちらが被験者内の要因か．
- 球面性の補正の方法（anovaflow の既定は Greenhouse-Geisser）．
- 多重比較の調整の方法（anovaflow の既定は Shaffer の方法）と有意水準．
- 使ったソフトウェアとその版（R と anovaflow）．

**結果**に書くこと:

1.  記述統計:
    条件ごとの平均と標準偏差（表か図．`anovaflow_table(res, "desc")`，`anovaflow_fig(res, "desc")`）．
2.  分散分析: 群の主効果・時期の主効果・交互作用の **3
    つすべて**の統計量．有意でない効果も書きます．交互作用が有意なときの主効果も，解釈はしなくても統計量は書いておくのが一般的です．
3.  交互作用が有意なら単純主効果，有意な単純主効果で水準が 3
    つ以上なら多重比較．水準が 2 つの効果は，多重比較の代わりに 2
    つの平均と差の信頼区間で，向きと大きさを示します．
4.  統計値は *F*（自由度 1，自由度
    2）・*MS*<sub>e</sub>・*p*・効果量（*η*<sub>p</sub>²）．補正した自由度は小数のまま書きます（例:
    *F*(1.73, 38.15)）．

本文には全部の数値を並べず，分散分析表と記述統計の表を付けて，本文では大事な効果を述べる形もよく使われます．球面性の検定の値や，分散分析表の
`Global` の行は，書かないことが多いです．

### 数値の取り出し方

``` r

anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/time@group=training")
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
anovaflow_stat(res, "simple/time@group=control")
#> [1] "*F*(1.64, 18.07) = 0.59, *MS*~e~ = 1.52, *p* = .531, *η*~p~^2^ = .05"
anovaflow_stat(res, "mc/time@group=training/pre-post")
#> [1] "*t*(11) = 8.09, *p*~adj~ < .001"
anovaflow_stat(res, "desc/group=training,time=post")
#> [1] "*M* = 12.68, *SD* = 1.93"
anovaflow_stat(res, "diff/group@time=post/training-control")
#> [1] "*M*~diff~ = 2.41, 95% CI [0.83, 3.99]"
```

最後の 2 つは，水準が 2 つの効果（事後の群の差）を書くときに使います．

| ID の形 | 出るもの |
|----|----|
| `desc/group=training,time=post` | その条件の平均と標準偏差．書かない要因は，人ごとにならします（`desc/group=training` なら訓練群の 3 時期の平均） |
| `diff/group@time=post` | 2 水準の効果の平均の差と 95% 信頼区間．差は「前の水準 − 後の水準」で，`/training-control` を付けると向きを逆にできます．一覧は `anovaflow_list(res)` |

`diff/` の信頼区間は，その効果の *F*
検定と同じ誤差と自由度から求めています．このため，区間が 0
を含まないことと *p* \< .05 は必ず一致します．

R Markdown で書くなら，本文の中に
`` `r anovaflow_stat(res, "anova/group:time")` ``
と書けば数値が入ります．手で写さないので，写し間違いが起きません．

### 書き方の例

**方法**

> 得点について，群（統制群・訓練群）× 時期（事前・事後・追跡）の 2
> 要因混合計画の分散分析を行った．群は被験者間の要因，時期は被験者内の要因である．時期を含む効果は
> Greenhouse-Geisser の方法で自由度を補正した．多重比較には Shaffer
> の方法を用い，有意水準は 5% とした．分析には R（バージョン 4.5.1）と
> anovaflow（バージョン 0.9.1）を用いた．

**結果**

> 各条件の得点の平均と標準偏差を表 1
> に示す．分散分析の結果，群と時期の交互作用が有意であった（*F*(1.73,
> 38.15) = 9.99, *MS*<sub>e</sub> = 1.48, *p* \< .001, *η*<sub>p</sub>² =
> .31）．群の主効果（*F*(1, 22) = 5.91, *MS*<sub>e</sub> = 7.63, *p* = .024,
> *η*<sub>p</sub>² = .21）と時期の主効果（*F*(1.73, 38.15) = 16.04, *MS*<sub>e</sub> =
> 1.48, *p* \< .001, *η*<sub>p</sub>² =
> .42）も有意であったが，交互作用が有意であったため，単純主効果を検定した．
>
> 時期の単純主効果は，訓練群で有意であった（*F*(1.76, 19.35) = 26.14,
> *MS*<sub>e</sub> = 1.44, *p* \< .001, *η*<sub>p</sub>² =
> .70）が，統制群では有意でなかった（*F*(1.64, 18.07) = 0.59, *MS*<sub>e</sub> =
> 1.52, *p* = .531, *η*<sub>p</sub>² =
> .05）．訓練群で多重比較を行ったところ，事後（*t*(11) = 8.09, *p*<sub>adj</sub>
> \< .001）と追跡（*t*(11) = 5.74, *p*<sub>adj</sub> \<
> .001）の得点は事前より高く，事後と追跡の間に差はなかった（*t*(11) =
> 0.39, *p*<sub>adj</sub> = .700）．
>
> 群の単純主効果は，事前では有意でなかった（*F*(1, 22) = 0.10, *MS*<sub>e</sub>
> = 3.08, *p* = .757, *η*<sub>p</sub>² = .00）．事後では有意であり（*F*(1, 22) =
> 10.00, *MS*<sub>e</sub> = 3.48, *p* = .005, *η*<sub>p</sub>² = .31），訓練群（*M* =
> 12.68, *SD* = 1.93）の得点が統制群（*M* = 10.27, *SD* =
> 1.80）より高かった（*M*<sub>diff</sub> = 2.41, 95% CI \[0.83,
> 3.99\]）．追跡でも同じく有意であり（*F*(1, 22) = 9.81, *MS*<sub>e</sub> =
> 4.03, *p* = .005, *η*<sub>p</sub>² = .31），訓練群の得点が高かった（*M*<sub>diff</sub>
> = 2.57, 95% CI \[0.87, 4.27\]）．

この例は，交互作用の分解を「時期の効果を群ごとに」と「群の差を時期ごとに」の両方で書いています．仮説に近いほう（この例なら「訓練群だけ伸びたか」なので時期の効果）だけを書く形もあります．

## 5. 表と図

``` r

anovaflow_table(res, "desc")
```

![group・timeごとのscoreの平均値と標準偏差（N = 24）](design-2m_files/tables/table-1.svg)

``` r

anovaflow_table(res, "anova")
```

![scoreの分散分析表（N = 24）](design-2m_files/tables/table-2.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                         |             |       |         |          |
|-------------------------------|-------------|-------|---------|----------|
| scoreの分散分析表（*N* = 24） |             |       |         |          |
| 要因                          | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| group                         | 1, 22       | 5.91  | .024    | .21      |
| time                          | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| group × time                  | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

``` r

anovaflow_fig(res, "desc")
```

![時期ごとの得点の平均を，群で線を分けて示した図．](design-2m_files/figure-html/unnamed-chunk-8-1.png)

``` r

anovaflow_fig(res, "mc/time@group=training", error = "cind")
```

![訓練群の時期ごとの得点の平均と，有意な差のある組を結んだ線．](design-2m_files/figure-html/unnamed-chunk-9-1.png)

2
つ目の図は，訓練群の多重比較の図です．有意な差のある組を線と星で結んでいます（`sig_lines = FALSE`
で消せます）．

評定尺度やテストの点のように，得点の範囲が決まっているときは，`y_range`
で縦軸をその範囲にできます．[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
に書けば，すべての図に効きます．

``` r

anovaflow_fig(res, "desc", y_range = c(0, 20))   # 例: 0〜20 点のテスト
```

![縦軸を 0〜20
点にした，時期ごとの得点の平均の図．](design-2m_files/figure-html/unnamed-chunk-10-1.png)

範囲を超えるエラーバーは範囲の端で切り（天井効果・床効果のときに，ありえない値までバーが伸びないように），図の注に範囲と，実際の得点の最小値・最大値を書きます．

## 自分のデータで使うとき

``` r

res <- anovaflow(mydata, dv = 従属変数の名前, between = 群の列, within = 最初の条件の列:最後の条件の列,
                id = 番号の列, within_names = "要因の名前")
```

long のデータなら `within = 条件の列, dv = 得点の列, format = "long"`
です（「[データの形と読み込み](https://yukiinouenakata.github.io/anovaflow/articles/data-shape.md)」）．
