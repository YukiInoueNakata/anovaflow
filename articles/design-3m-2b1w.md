# 3 要因の混合計画（被験者間 2 × 被験者内 1）

## どんなときに使うか

被験者間の要因が 2 つ，被験者内の要因が 1 つの計画です．

例: 統制群・訓練群（群）と女性・男性（性別）に分かれた 24
人の得点を，事前・事後・追跡の 3
回測る．「訓練の効果は性別によって違うか」を調べたいときは，群 × 性別 ×
時期の 3 要因の交互作用を見ます．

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

| 列 | 意味 |
|----|----|
| `id` | 参加者の番号 |
| `group` | 群（`control` 統制群，`training` 訓練群）．被験者間 |
| `sex` | 性別（`female`，`male`）．被験者間 |
| `pre`，`post`，`follow` | 事前・事後・追跡の得点．被験者内の要因「時期」 |

## 1. データを確かめる

``` r

anovaflow_check(anovaflow_example, between = c(group, sex), within = pre:follow, id = id, within_names = "time")
#> 
#> == 計画 ==
#> 被験者間: group, sex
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
#> sex: female (12), male (12)
#> time: pre (24), post (24), follow (24)
#> 
#> == 従属変数の値 ==
#> y: range  5.5 - 16.3, distinct 53, NA 0
#> 
#> == 被験者間のセルの人数 (y) ==
#>     group    sex n
#>   control female 6
#>  training female 6
#>   control   male 6
#>  training   male 6
#> 
#> == 注意 ==
#> 問題は見つからなかった．
```

被験者間の要因が 2 つなので `between = c(group, sex)` と書きます．群 ×
性別の 4 つのセルの人数を確かめます（ここでは 6 人ずつ）．

## 2. 分析する

``` r

res <- anovaflow(anovaflow_example, dv = score, between = c(group, sex), within = pre:follow, id = id,
                within_names = "time", measured = sex)
```

`measured = sex`
は「性別は操作した要因ではなく，測った（選べない）要因である」という指定です．効果量の一般化
η²（`geta2`）の計算だけに使います．性別・年齢層のような要因で一般化 η²
を報告するときに付けます．

## 3. 結果を読む

### 読む順番

anovaflow
は，分散分析の後の検定（単純交互作用・単純主効果・多重比較）をまとめて出します．全部を読む必要はありません．3
要因では，まず 3 次の交互作用（3
つの要因すべての交互作用）を見て，次の順に枝を 1 本だけたどります．

![3 要因の混合計画（被験者間 2 × 被験者内 1）の結果を読む順番．3
次の交互作用が有意なら単純交互作用から単純単純主効果，多重比較へ．有意でなければ
2 次の交互作用を 2 要因と同じ流れで見る．](flow/design-3m-2b1w.svg)

### 読む順番（文章で）

見る所は，何を確かめたかったか（仮説）で変わります．3
次の交互作用を分解すると，分解の向きが何通りもあるので，結果がとても多く出ます．全部を読まず，仮説に合う向きを
1
つ決めて，その枝だけを読みます．ここでは「訓練の効果は性別で違うか」を確かめたいときの順番です（ID
は，その結果が出たときの形の例）．

- **1. 3 次の交互作用が有意なとき**（`anova/group:sex:time`）
  - **1.1** 分解の向きを 1 つ決める．例: 「性別ごとに，群 × 時期
    の交互作用を見る」．
  - **1.2** 単純交互作用を見る（`simple/group:time@sex=female` など）．
    - **1.2.1**
      有意なら，単純単純主効果を見る（`simple/time@group=training,sex=female`
      など）．
      - **1.2.1.1** 有意で，水準が 3
        つ以上なら，多重比較（`mc/time@group=training,sex=female`
        など）．
      - **1.2.1.2** 有意で，水準が 2 つなら，2
        つの平均（`desc/…`）と，平均の差と 95% 信頼区間（`diff/…`）．
      - **1.2.1.3**
        有意でなければ，「その条件では差があるとは言えない」と書く．
    - **1.2.2**
      有意でなければ，「その水準では，群と時期の組み合わせの効果があるとは言えない」と書く．どれも有意でないときは，下の「よくある困りごと」を見る．
  - **1.3** 2
    次の交互作用と主効果は，統計量は書いておくが，解釈は控えることが多い．
- **2. 3 次の交互作用が有意でないとき**
  - **2.1** 2 次の交互作用を 3
    つ見る（`anova/group:sex`，`anova/group:time`，`anova/sex:time`）．
    - **2.1.1** 有意な交互作用は，2 要因の計画と同じ順で読む（単純主効果
      → 多重比較・平均の差）．
  - **2.2** 有意な交互作用に入っていない要因は，主効果を見る（水準が 3
    つ以上なら多重比較，2 つなら平均と差）．
  - **2.3** 有意でない効果は，「差があるとは言えない」と書く．
- **3 次の交互作用が有意なとき**: 「群 ×
  時期の交互作用の形が，性別で違う」という意味です．性別ごとの群 ×
  時期の交互作用（**単純交互作用**）を見て，有意なものをさらに 1
  つの要因の効果（**単純単純主効果**）に分けます．
- **3 次の交互作用が有意でないとき**: 3 つの 2 次の交互作用（群 ×
  性別・群 × 時期・性別 × 時期）を，[2
  要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)と同じ流れで見ます．このとき残りの
  1
  つの要因はならした（平均した）結果です．有意な交互作用に入っていない要因は，主効果を見ます．
- 水準が 2
  つの要因（群・性別）は，単純主効果や主効果が有意なら，それで「どちらが高いか」まで分かります．多重比較は要りません．報告には，2
  つの平均（`desc/`）と，平均の差とその 95%
  信頼区間（`diff/`）を添えます（下の「数値の取り出し方」）．
- anovaflow は，交互作用の *p* が .05
  未満なら分解を，分解した効果や主効果が有意なら多重比較を，自動で計算します．自分の結果の
  ID は `anovaflow_list(res)` で一覧できます．

**研究室や指導教員によって方針が分かれる所**（迷ったら指導教員に確かめてください）

- **交互作用が有意なとき，それに含まれる主効果や 2
  次の交互作用を解釈するか**．解釈はしないことが多いですが，統計量は報告しておくのが一般的です（下の書き方の例）．
- **後の検定に進む基準**．anovaflow の既定は *p* \< .05 です．*p* \< .10
  にするなら `post_alpha = .10` です．

### よくある困りごと

**3 次の交互作用は有意なのに，単純交互作用がどれも有意でない**:
おかしな結果ではありません．3 次の交互作用は「群 ×
時期の交互作用の形が，女性と男性で**違うか**」を調べ，単純交互作用は女性・男性それぞれの中の交互作用を
1
つずつ調べます．向きの逆な小さな交互作用どうしを比べると，その違いは大きくなるので，3
次だけが有意になることがあります．結果をそのまま書き，性別でパネルを分けた図を添えて，「性別によって群
× 時期のパターンが違った」までを述べます．

**交互作用は有意なのに，単純主効果がどれも有意でない**: 理由と書き方は 2
要因と同じです（[2
要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)の「よくある困りごと」）．逆に，交互作用が有意でないのに「訓練群でだけ有意だったから効果が違う」と書くのは誤りです．

**効果によって誤差が違う**: 被験者間の効果（群・性別・群 ×
性別）は人と人のあいだのばらつき（`Error`），時期を含む効果は同じ人の中のばらつき（`Error:time`）を誤差にして検定します．このため，*MS*<sub>e</sub>
と自由度は効果によって違い，同じくらいの差でも被験者間の効果のほうが有意になりにくいことがあります．

### この例の出力

``` r

res
#> 
#> == 従属変数: score ==
#> 被験者間: group (control, training); sex (female, male)
#> 被験者内: time (pre, post, follow)
#> 分析した人数: 24
#> 
#> == 記述統計 ==
#>     group    sex   time n   mean    sd
#>   control female    pre 6  9.800 2.136
#>   control female   post 6  9.967 1.976
#>   control female follow 6 10.583 2.608
#>   control   male    pre 6  9.667 2.064
#>   control   male   post 6 10.567 1.742
#>   control   male follow 6  9.200 1.951
#>  training female    pre 6  9.767 0.831
#>  training female   post 6 12.867 2.099
#>  training female follow 6 13.233 1.998
#>  training   male    pre 6  9.250 1.969
#>  training   male   post 6 12.483 1.914
#>  training   male follow 6 11.683 0.731
#> 
#> == 分散分析表 ==
#>                  要因      SS     df     MS      F      p peta2 geta2
#>                 group  45.125  1.000 45.125  5.601   .028 0.219 0.162
#>                   sex   5.667  1.000  5.667  0.703   .412 0.034 0.024
#>          group × sex   1.176  1.000  1.176  0.146   .706 0.007 0.005
#>                 Error 161.123 20.000  8.056                          
#>                  time  47.404  1.829 25.911 16.775 < .001 0.456 0.169
#>         group × time  29.506  1.829 16.128 10.441 < .001 0.343 0.112
#>           sex × time   7.944  1.829  4.342  2.811   .078 0.123 0.034
#>  group × sex × time   0.537  1.829  0.293  0.190   .809 0.009 0.002
#>            Error:time  56.517 40.000  1.413                          
#> 自由度と p を補正した方法: GG
#> 
#> == 球面性の検定とイプシロン ==
#>  effect statistic   chi df    p    GG    HF    CM    LB
#>    time     0.907 1.859  2 .395 0.915 1.002 0.974 0.500
#> 
#> == 単純主効果と交互作用の分解 ==
#>  effect               at     SS    df df_error      F      p peta2 status
#>   group       time = pre  0.304 1.000   20.000  0.091   .766 0.005       
#>   group      time = post 34.800 1.000   20.000  9.277   .006 0.317       
#>   group    time = follow 39.527 1.000   20.000 10.447   .004 0.343       
#>    time  group = control  1.801 1.772   17.718  0.658   .512 0.062       
#>    time group = training 75.109 1.817   18.169 25.759 < .001 0.720       
#> 
#> == 多重比較 (調整の方法: shaffer) ==
#>  effect               at        pair   diff     t df      p  p_adj
#>    time                     pre-post -1.850 6.153 20 < .001 < .001
#>    time                   pre-follow -1.554 4.660 20 < .001 < .001
#>    time                  post-follow  0.296 0.760 20   .456   .456
#>    time group = training    pre-post -3.167 7.719 10 < .001 < .001
#>    time group = training  pre-follow -2.950 5.744 10 < .001 < .001
#>    time group = training post-follow  0.217 0.398 10   .699   .699
#> 下位検定は探索的な分解であり，検定の集まり全体の誤りの率は制御していない． 
#> 
#> == 取り出せる結果 ==
#>  id                                 forms         
#>  desc                               table,fig     
#>  anova                              table         
#>  anova/group                        stat,table,fig
#>  anova/sex                          stat,table,fig
#>  anova/group:sex                    stat,table,fig
#>  anova/time                         stat,table,fig
#>  anova/group:time                   stat,table,fig
#>  anova/sex:time                     stat,table,fig
#>  anova/group:sex:time               stat,table,fig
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
#>  diff/sex                           stat          
#>  diff/group@time=pre                stat          
#>  diff/group@time=post               stat          
#>  diff/group@time=follow             stat
```

1.  **記述統計**: 群 × 性別 × 時期の 12 の平均．
2.  **分散分析表**:
    上半分（`group`・`sex`・`group × sex`・`Error`）が被験者間の部分，下半分が被験者内の部分です．
    - 3 次の交互作用 `group × sex × time`
      は有意でありません．「訓練の効果が性別で違う」とは言えません．
    - 2 次の交互作用のうち `group × time` だけが有意です．そこで群 ×
      時期の単純主効果に進んでいます．
    - 性別は，有意な交互作用に入っていないので主効果を見ます（有意でありません）．
3.  **球面性の検定とイプシロン**: 時期（3 水準）を含む効果は
    Greenhouse-Geisser の方法で補正しています．
4.  **単純主効果**: 群 × 時期について，[2
    要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)と同じ形の分解が出ます．性別をならした（平均した）うえでの結果です．
5.  **多重比較**: 訓練群の中での時期の比較など．`at`
    が空の行は時期の主効果の多重比較です．

3 次の交互作用が有意だったときは，単純交互作用（例: 性別ごとの群 ×
時期）→ 単純単純主効果の順に分解されます（[3
要因の被験者間計画](https://yukiinouenakata.github.io/anovaflow/articles/design-3b.md)も参照）．

## 4. 論文に書く

### 何を書くか

**方法**（分析の節）に書くこと:

- 計画: 群（2 水準）× 性別（2 水準）× 時期（3 水準）の 3
  要因混合計画であること．群と性別が被験者間の要因，時期が被験者内の要因であること．
- 球面性の補正の方法（anovaflow の既定は Greenhouse-Geisser）．
- 多重比較の調整の方法（anovaflow の既定は Shaffer の方法）と有意水準．
- 使ったソフトウェアとその版（R と anovaflow）．

**結果**に書くこと:

1.  記述統計:
    条件ごとの平均と標準偏差（表か図．`anovaflow_table(res, "desc")`，`anovaflow_fig(res, "desc")`）．
2.  分散分析: 主効果 3 つ・2 次の交互作用 3 つ・3 次の交互作用 1
    つの，**7
    つすべて**の統計量．有意でない効果も書きます．交互作用が有意なときの主効果も，解釈はしなくても統計量は書いておくのが一般的です．
3.  有意な交互作用の分解（単純交互作用・単純主効果）と，水準が 3
    つ以上の有意な効果の多重比較．水準が 2
    つの効果は，多重比較の代わりに 2
    つの平均と差の信頼区間で，向きと大きさを示します．
4.  統計値は *F*（自由度 1，自由度
    2）・*MS*<sub>e</sub>・*p*・効果量（*η*<sub>p</sub>²）．補正した自由度は小数のまま書きます．

7
つの効果を本文に全部並べると読みにくいので，分散分析表を付けて，本文では有意な効果と仮説に関わる効果を述べる形がよく使われます．

### 数値の取り出し方

``` r

anovaflow_stat(res, "anova/group:sex:time")
#> [1] "*F*(1.83, 36.59) = 0.19, *MS*~e~ = 1.41, *p* = .809, *η*~p~^2^ = .01"
anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.83, 36.59) = 10.44, *MS*~e~ = 1.41, *p* < .001, *η*~p~^2^ = .34"
anovaflow_stat(res, "simple/time@group=training")
#> [1] "*F*(1.82, 18.17) = 25.76, *MS*~e~ = 1.46, *p* < .001, *η*~p~^2^ = .72"
anovaflow_stat(res, "simple/group@time=post")
#> [1] "*F*(1, 20) = 9.28, *MS*~e~ = 3.75, *p* = .006, *η*~p~^2^ = .32"
anovaflow_stat(res, "desc/group=training,time=post")
#> [1] "*M* = 12.68, *SD* = 1.93"
anovaflow_stat(res, "diff/group@time=post/training-control")
#> [1] "*M*~diff~ = 2.41, 95% CI [0.76, 4.06]"
```

最後の 2 つは，水準が 2 つの効果（事後の群の差）を書くときに使います．

| ID の形 | 出るもの |
|----|----|
| `desc/group=training,time=post` | その条件の平均と標準偏差．書かない要因（ここでは性別）は，ならします |
| `diff/group@time=post` | 2 水準の効果の平均の差と 95% 信頼区間．差は「前の水準 − 後の水準」で，`/training-control` を付けると向きを逆にできます．一覧は `anovaflow_list(res)` |

`diff/` の信頼区間は，その効果の *F*
検定と同じ誤差と自由度から求めています．このため，区間が 0
を含まないことと *p* \< .05 は必ず一致します．一般化 η² を書くときは
`anovaflow_stat(res, "anova/group:time", es = "geta2")` です．

R Markdown で書くなら，本文の中に
`` `r anovaflow_stat(res, "anova/group:time")` ``
と書けば数値が入ります．

### 書き方の例

**方法**

> 得点について，群（統制群・訓練群）× 性別（女性・男性）×
> 時期（事前・事後・追跡）の 3
> 要因混合計画の分散分析を行った．群と性別は被験者間の要因，時期は被験者内の要因である．時期を含む効果は
> Greenhouse-Geisser の方法で自由度を補正した．多重比較には Shaffer
> の方法を用い，有意水準は 5% とした．分析には R（バージョン 4.5.1）と
> anovaflow（バージョン 0.9.1）を用いた．

**結果**

> 各条件の得点の平均と標準偏差を表 1 に，分散分析の結果を表 2 に示す．群
> × 性別 × 時期の交互作用は有意でなかった（*F*(1.83, 36.59) = 0.19,
> *MS*<sub>e</sub> = 1.41, *p* = .809, *η*<sub>p</sub>² = .01）．2 次の交互作用では，群
> × 時期の交互作用が有意であった（*F*(1.83, 36.59) = 10.44, *MS*<sub>e</sub> =
> 1.41, *p* \< .001, *η*<sub>p</sub>² = .34）が，群 × 性別（*F*(1, 20) = 0.15,
> *MS*<sub>e</sub> = 8.06, *p* = .706, *η*<sub>p</sub>² = .01）と性別 × 時期（*F*(1.83,
> 36.59) = 2.81, *MS*<sub>e</sub> = 1.41, *p* = .078, *η*<sub>p</sub>² =
> .12）の交互作用は有意でなかった．主効果は，群（*F*(1, 20) = 5.60,
> *MS*<sub>e</sub> = 8.06, *p* = .028, *η*<sub>p</sub>² = .22）と時期（*F*(1.83, 36.59)
> = 16.78, *MS*<sub>e</sub> = 1.41, *p* \< .001, *η*<sub>p</sub>² =
> .46）が有意であり，性別（*F*(1, 20) = 0.70, *MS*<sub>e</sub> = 8.06, *p* =
> .412, *η*<sub>p</sub>² =
> .03）は有意でなかった．群と時期の主効果は有意であったが，群 ×
> 時期の交互作用が有意であったため，単純主効果を検定した．
>
> 時期の単純主効果は，訓練群で有意であった（*F*(1.82, 18.17) = 25.76,
> *MS*<sub>e</sub> = 1.46, *p* \< .001, *η*<sub>p</sub>² =
> .72）が，統制群では有意でなかった（*F*(1.77, 17.72) = 0.66, *MS*<sub>e</sub> =
> 1.37, *p* = .512, *η*<sub>p</sub>² =
> .06）．訓練群で多重比較を行ったところ，事後（*t*(10) = 7.72, *p*<sub>adj</sub>
> \< .001）と追跡（*t*(10) = 5.74, *p*<sub>adj</sub> \<
> .001）の得点は事前より高く，事後と追跡の間に差はなかった（*t*(10) =
> 0.40, *p*<sub>adj</sub> = .699）．
>
> 群の単純主効果は，事前では有意でなかった（*F*(1, 20) = 0.09, *MS*<sub>e</sub>
> = 3.35, *p* = .766, *η*<sub>p</sub>² = .00）．事後では有意であり（*F*(1, 20) =
> 9.28, *MS*<sub>e</sub> = 3.75, *p* = .006, *η*<sub>p</sub>² = .32），訓練群（*M* =
> 12.68, *SD* = 1.93）の得点が統制群（*M* = 10.27, *SD* =
> 1.80）より高かった（*M*<sub>diff</sub> = 2.41, 95% CI \[0.76,
> 4.06\]）．追跡でも同じく有意であり（*F*(1, 20) = 10.45, *MS*<sub>e</sub> =
> 3.78, *p* = .004, *η*<sub>p</sub>² = .34），訓練群の得点が高かった（*M*<sub>diff</sub>
> = 2.57, 95% CI \[0.91, 4.22\]）．

性別は，主効果も性別を含む交互作用も有意でなかったので，ここでは分解していません．「訓練の効果は性別で違うか」が仮説なら，3
次の交互作用が有意でなかったことを考察の中心にします（有意でないことは「違わない」証拠にはならない点に注意します）．

## 5. 表と図

``` r

anovaflow_table(res, "desc")
```

![group・sex・timeごとのscoreの平均値と標準偏差（N = 24）](design-3m-2b1w_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc")
```

![時期ごとの得点の平均を，群で線を分け，性別ごとにパネルを分けた図．](design-3m-2b1w_files/figure-html/unnamed-chunk-8-1.png)

## 自分のデータで使うとき

``` r

res <- anovaflow(mydata, dv = 従属変数の名前, between = c(要因1の列, 要因2の列),
                within = 最初の条件の列:最後の条件の列, id = 番号の列, within_names = "要因の名前")
```
