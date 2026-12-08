# 3 要因の混合計画（被験者間 1 × 被験者内 2）

## どんなときに使うか

被験者間の要因が 1 つ，被験者内の要因が 2 つの計画です．

例: 24
人を「繰り返して覚える」群と「イメージして覚える」群に分け，全員に具体語と抽象語を覚えてもらい，直後・1
日後・1 週間後に思い出せた数を数える．覚え方（被験者間）×
単語の種類（被験者内）× 遅延（被験者内）です．

## 準備

``` r

library(anovaflow)
```

## 例のデータ

``` r

head(anovaflow_within2)
#>    id      group concrete_immediate concrete_day concrete_week
#> 1 m01 repetition                 14           13             9
#> 2 m02 repetition                 15           13            10
#> 3 m03 repetition                 13            8             8
#> 4 m04 repetition                 14            9             8
#> 5 m05 repetition                 14           11             7
#> 6 m06 repetition                 16           14            12
#>   abstract_immediate abstract_day abstract_week
#> 1                 12            7             5
#> 2                 14            7             8
#> 3                 13            6             4
#> 4                 12            9             6
#> 5                 13            9             5
#> 6                 15           11             8
```

| 列 | 意味 |
|----|----|
| `id` | 参加者の番号 |
| `group` | 覚え方（`repetition` 反復，`imagery` イメージ）．被験者間 |
| `concrete_immediate` ～ `abstract_week` | 「単語の種類_遅延」の 6 つの条件の再生数．被験者内 |

## 1. データを確かめる

``` r

anovaflow_check(anovaflow_within2, between = group, within = concrete_immediate:abstract_week, id = id,
          within_names = c("word", "delay"))
#> 
#> == 計画 ==
#> 被験者間: group
#> 被験者内: word, delay
#> 従属変数: y
#> N: 24
#> 
#> == 列と条件の対応 ==
#>              column     word     delay dv
#>  concrete_immediate concrete immediate  y
#>        concrete_day concrete       day  y
#>       concrete_week concrete      week  y
#>  abstract_immediate abstract immediate  y
#>        abstract_day abstract       day  y
#>       abstract_week abstract      week  y
#> 
#> == 要因の値（人数つき） ==
#> group: repetition (12), imagery (12)
#> word: concrete (24), abstract (24)
#> delay: immediate (24), day (24), week (24)
#> 
#> == 従属変数の値 ==
#> y: range  2 - 19, distinct 18, NA 0
#> 
#> == 被験者間のセルの人数 (y) ==
#>       group  n
#>  repetition 12
#>     imagery 12
#> 
#> == 注意 ==
#> 問題は見つからなかった．
```

| 書いたもの | 意味 |
|----|----|
| `between = group` | 被験者間の要因の列 |
| `within = concrete_immediate:abstract_week` | 被験者内の条件の 6 列 |
| `within_names = c("word", "delay")` | 列の名前の `_` の前が `word`，後ろが `delay` |

## 2. 分析する

``` r

res <- anovaflow(anovaflow_within2, dv = recall, between = group, within = concrete_immediate:abstract_week,
                id = id, within_names = c("word", "delay"))
```

## 3. 結果を読む

### 読む順番

anovaflow
は，分散分析の後の検定（単純交互作用・単純主効果・多重比較）をまとめて出します．全部を読む必要はありません．3
要因では，まず 3 次の交互作用（3
つの要因すべての交互作用）を見て，次の順に枝を 1 本だけたどります．

![3 要因の混合計画（被験者間 1 × 被験者内 2）の結果を読む順番．3
次の交互作用が有意なら単純交互作用から単純単純主効果，多重比較へ．有意でなければ
2 次の交互作用を 2 要因と同じ流れで見る．](flow/design-3m-1b2w.svg)

### 読む順番（文章で）

見る所は，何を確かめたかったか（仮説）で変わります．3
次の交互作用を分解すると，分解の向きが何通りもあるので，結果がとても多く出ます．全部を読まず，仮説に合う向きを
1
つ決めて，その枝だけを読みます．ここでは「イメージの効果は単語の種類と時間の組み合わせで違うか」を確かめたいときの順番です（ID
は，その結果が出たときの形の例）．

- **1. 3 次の交互作用が有意なとき**（`anova/group:word:delay`）
  - **1.1** 分解の向きを 1 つ決める．例: 「単語の種類ごとに，群 × 遅延
    の交互作用を見る」．
  - **1.2** 単純交互作用を見る（`simple/group:delay@word=concrete`
    など）．
    - **1.2.1**
      有意なら，単純単純主効果を見る（`simple/delay@group=imagery,word=concrete`
      など）．
      - **1.2.1.1** 有意で，水準が 3
        つ以上なら，多重比較（`mc/delay@group=imagery,word=concrete`
        など）．
      - **1.2.1.2** 有意で，水準が 2 つなら，2
        つの平均（`desc/…`）と，平均の差と 95% 信頼区間（`diff/…`）．
      - **1.2.1.3**
        有意でなければ，「その条件では差があるとは言えない」と書く．
    - **1.2.2**
      有意でなければ，「その水準では，群と遅延の組み合わせの効果があるとは言えない」と書く．どれも有意でないときは，下の「よくある困りごと」を見る．
  - **1.3** 2
    次の交互作用と主効果は，統計量は書いておくが，解釈は控えることが多い．
- **2. 3 次の交互作用が有意でないとき**
  - **2.1** 2 次の交互作用を 3
    つ見る（`anova/group:word`，`anova/group:delay`，`anova/word:delay`）．
    - **2.1.1** 有意な交互作用は，2 要因の計画と同じ順で読む（単純主効果
      → 多重比較・平均の差）．
  - **2.2** 有意な交互作用に入っていない要因は，主効果を見る（水準が 3
    つ以上なら多重比較，2 つなら平均と差）．
  - **2.3** 有意でない効果は，「差があるとは言えない」と書く．
- **3 次の交互作用が有意なとき**: 「覚え方 ×
  遅延の交互作用の形が，単語の種類で違う」という意味です．単語の種類ごとの覚え方
  × 遅延の交互作用（**単純交互作用**）を見て，有意なものをさらに 1
  つの要因の効果（**単純単純主効果**）に分けます．
- **3 次の交互作用が有意でないとき**: 3 つの 2 次の交互作用（覚え方 ×
  単語・覚え方 × 遅延・単語 × 遅延）を，[2
  要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)や
  [2
  要因の被験者内計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2w.md)と同じ流れで見ます．このとき残りの
  1
  つの要因はならした（平均した）結果です．有意な交互作用に入っていない要因は，主効果を見ます．
- 水準が 2
  つの要因（覚え方・単語の種類）は，単純主効果や主効果が有意なら，それで「どちらが高いか」まで分かります．多重比較は要りません．報告には，2
  つの平均（`desc/`）と，平均の差とその 95%
  信頼区間（`diff/`）を添えます（下の「数値の取り出し方」）．
- anovaflow は，交互作用の *p* が .05
  未満なら分解を，分解した効果や主効果が有意なら多重比較を，自動で計算します．自分の結果の
  ID は `anovaflow_list(res)` で一覧できます．

**研究室や指導教員によって方針が分かれる所**（迷ったら指導教員に確かめてください）

- **交互作用が有意なとき，それに含まれる主効果を解釈するか**．解釈はしないことが多いですが，統計量は報告しておくのが一般的です（下の書き方の例）．
- **2
  次の交互作用がいくつも有意なとき，全部を分解して書くか**．仮説に関わるものを中心に書き，残りは表に任せる形もあります．
- **後の検定に進む基準**．anovaflow の既定は *p* \< .05 です．*p* \< .10
  にするなら `post_alpha = .10` です．

### よくある困りごと

**3 次の交互作用は有意なのに，単純交互作用がどれも有意でない**:
おかしな結果ではありません．3 次の交互作用は「覚え方 ×
遅延の交互作用の形が，具体語と抽象語で**違うか**」を調べ，単純交互作用は具体語・抽象語それぞれの中の交互作用を
1
つずつ調べます．向きの逆な小さな交互作用どうしを比べると，その違いは大きくなるので，3
次だけが有意になることがあります．結果をそのまま書き，単語の種類でパネルを分けた図を添えて，「単語の種類によって覚え方
× 遅延のパターンが違った」までを述べます．

**交互作用は有意なのに，単純主効果がどれも有意でない**: 理由と書き方は 2
要因と同じです（[2
要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)の「よくある困りごと」）．逆に，交互作用が有意でないのに「具体語でだけ有意だったから効果が違う」と書くのは誤りです．

**効果によって誤差が違う**:
覚え方（被験者間）の主効果は人と人のあいだのばらつき（`Error`）を，単語や遅延を含む効果は同じ人の中のばらつき（`Error:word`
など）を誤差にして検定します．このため，*MS*<sub>e</sub>
と自由度は効果によって違い，同じくらいの差でも被験者間の効果のほうが有意になりにくいことがあります．

### この例の出力

``` r

res
#> 
#> == 従属変数: recall ==
#> 被験者間: group (repetition, imagery)
#> 被験者内: word (concrete, abstract); delay (immediate, day, week)
#> 分析した人数: 24
#> 
#> == 記述統計 ==
#>       group     word     delay  n   mean    sd
#>  repetition concrete immediate 12 14.167 1.992
#>  repetition concrete       day 12 11.000 2.558
#>  repetition concrete      week 12  9.000 1.651
#>  repetition abstract immediate 12 13.000 1.595
#>  repetition abstract       day 12  7.833 1.801
#>  repetition abstract      week 12  5.667 1.875
#>     imagery concrete immediate 12 16.000 2.045
#>     imagery concrete       day 12 14.250 1.815
#>     imagery concrete      week 12 12.833 2.209
#>     imagery abstract immediate 12 13.083 1.832
#>     imagery abstract       day 12  9.000 2.174
#>     imagery abstract      week 12  5.917 1.379
#> 
#> == 分散分析表 ==
#>                    要因      SS     df      MS       F      p peta2 geta2
#>                   group 108.507  1.000 108.507   8.140   .009 0.270 0.180
#>                   Error 293.264 22.000  13.330                           
#>                    word 517.563  1.000 517.563 228.044 < .001 0.912 0.512
#>           group × word  55.007  1.000  55.007  24.237 < .001 0.524 0.100
#>              Error:word  49.931 22.000   2.270                           
#>                   delay 797.167  1.751 455.369 340.905 < .001 0.939 0.618
#>          group × delay  11.056  1.751   6.315   4.728   .018 0.177 0.022
#>             Error:delay  51.444 44.000   1.169                           
#>           word × delay  60.167  1.621  37.110  13.355 < .001 0.378 0.109
#>  group × word × delay   5.722  1.621   3.529   1.270   .287 0.055 0.011
#>        Error:word:delay  99.111 44.000   2.253                           
#> 自由度と p を補正した方法: GG
#> 
#> == 球面性の検定とイプシロン ==
#>      effect statistic    chi df    p    GG    HF    CM    LB
#>      Global     0.356 20.777 14 .110 0.746 0.918 0.896 0.200
#>        word     1.000  0.000  0      1.000 1.000 1.000 1.000
#>       delay     0.858  3.228  2 .199 0.875 0.945 0.922 0.500
#>  word:delay     0.766  5.586  2 .061 0.811 0.866 0.845 0.500
#> 
#> == 単純主効果と交互作用の分解 ==
#>  effect                 at      SS    df df_error       F      p peta2 status
#>   group    word = concrete 159.014 1.000   22.000  18.655 < .001 0.459       
#>   group    word = abstract   4.500 1.000   22.000   0.636   .434 0.028       
#>    word group = repetition 117.556 1.000   11.000 109.792 < .001 0.909       
#>    word    group = imagery 455.014 1.000   11.000 131.187 < .001 0.923       
#>   group  delay = immediate  11.021 1.000   22.000   2.016   .170 0.084       
#>   group        delay = day  58.521 1.000   22.000   9.907   .005 0.310       
#>   group       delay = week  50.021 1.000   22.000  11.650   .002 0.346       
#>   delay group = repetition 486.111 1.893   20.825 288.174 < .001 0.963       
#>   delay    group = imagery 322.111 1.641   18.047 107.733 < .001 0.907       
#>    word  delay = immediate  50.021 1.000   22.000  32.091 < .001 0.593       
#>    word        delay = day 212.521 1.000   22.000  70.885 < .001 0.763       
#>    word       delay = week 315.188 1.000   22.000 142.117 < .001 0.866       
#>   delay    word = concrete 210.583 1.706   37.532  49.256 < .001 0.691       
#>   delay    word = abstract 646.750 1.581   34.782 251.832 < .001 0.920       
#> 
#> == 多重比較 (調整の方法: shaffer) ==
#>  effect                 at           pair  diff      t df      p  p_adj
#>   delay                     immediate-day 3.542 15.784 22 < .001 < .001
#>   delay                    immediate-week 5.708 31.891 22 < .001 < .001
#>   delay                          day-week 2.167  8.580 22 < .001 < .001
#>   delay group = repetition  immediate-day 4.167 16.261 11 < .001 < .001
#>   delay group = repetition immediate-week 6.250 25.794 11 < .001 < .001
#>   delay group = repetition       day-week 2.083  7.084 11 < .001 < .001
#>   delay    group = imagery  immediate-day 2.917  7.917 11 < .001 < .001
#>   delay    group = imagery immediate-week 5.167 19.606 11 < .001 < .001
#>   delay    group = imagery       day-week 2.250  5.480 11 < .001 < .001
#>   delay    word = concrete  immediate-day 2.458  6.399 22 < .001 < .001
#>   delay    word = concrete immediate-week 4.167 11.336 22 < .001 < .001
#>   delay    word = concrete       day-week 1.708  3.405 22   .003   .003
#>   delay    word = abstract  immediate-day 4.625 13.885 22 < .001 < .001
#>   delay    word = abstract immediate-week 7.250 30.248 22 < .001 < .001
#>   delay    word = abstract       day-week 2.625  6.719 22 < .001 < .001
#> 下位検定は探索的な分解であり，検定の集まり全体の誤りの率は制御していない． 
#> 
#> == 取り出せる結果 ==
#>  id                                       forms         
#>  desc                                     table,fig     
#>  anova                                    table         
#>  anova/group                              stat,table,fig
#>  anova/word                               stat,table,fig
#>  anova/group:word                         stat,table,fig
#>  anova/delay                              stat,table,fig
#>  anova/group:delay                        stat,table,fig
#>  anova/word:delay                         stat,table,fig
#>  anova/group:word:delay                   stat,table,fig
#>  simple/group@*                           table,fig     
#>  simple/word@*                            table,fig     
#>  simple/delay@*                           table,fig     
#>  simple/group@word=concrete               stat,table,fig
#>  simple/group@word=abstract               stat,table,fig
#>  simple/word@group=repetition             stat,table,fig
#>  simple/word@group=imagery                stat,table,fig
#>  simple/group@delay=immediate             stat,table,fig
#>  simple/group@delay=day                   stat,table,fig
#>  simple/group@delay=week                  stat,table,fig
#>  simple/delay@group=repetition            stat,table,fig
#>  simple/delay@group=imagery               stat,table,fig
#>  simple/word@delay=immediate              stat,table,fig
#>  simple/word@delay=day                    stat,table,fig
#>  simple/word@delay=week                   stat,table,fig
#>  simple/delay@word=concrete               stat,table,fig
#>  simple/delay@word=abstract               stat,table,fig
#>  mc/delay                                 table,fig     
#>  mc/delay@group=repetition                table,fig     
#>  mc/delay@group=imagery                   table,fig     
#>  mc/delay@word=concrete                   table,fig     
#>  mc/delay@word=abstract                   table,fig     
#>  mc/delay@*                               table,fig     
#>  mc/delay/immediate-day                   stat,table    
#>  mc/delay/immediate-week                  stat,table    
#>  mc/delay/day-week                        stat,table    
#>  mc/delay@group=repetition/immediate-day  stat,table    
#>  mc/delay@group=repetition/immediate-week stat,table    
#>  mc/delay@group=repetition/day-week       stat,table    
#>  mc/delay@group=imagery/immediate-day     stat,table    
#>  mc/delay@group=imagery/immediate-week    stat,table    
#>  mc/delay@group=imagery/day-week          stat,table    
#>  mc/delay@word=concrete/immediate-day     stat,table    
#>  mc/delay@word=concrete/immediate-week    stat,table    
#>  mc/delay@word=concrete/day-week          stat,table    
#>  mc/delay@word=abstract/immediate-day     stat,table    
#>  mc/delay@word=abstract/immediate-week    stat,table    
#>  mc/delay@word=abstract/day-week          stat,table    
#>  diff/group                               stat          
#>  diff/word                                stat          
#>  diff/group@word=concrete                 stat          
#>  diff/group@word=abstract                 stat          
#>  diff/word@group=repetition               stat          
#>  diff/word@group=imagery                  stat          
#>  diff/group@delay=immediate               stat          
#>  diff/group@delay=day                     stat          
#>  diff/group@delay=week                    stat          
#>  diff/word@delay=immediate                stat          
#>  diff/word@delay=day                      stat          
#>  diff/word@delay=week                     stat
```

1.  **記述統計**: 覚え方 × 単語の種類 × 遅延の 12 の平均．
2.  **分散分析表**: 3 次の交互作用 `group × word × delay`
    は有意でありません．2 次の交互作用は 3 つとも有意です．
    - `group × word`: イメージで覚える効果は，具体語で大きい
    - `group × delay`: 覚え方の差は，時間が経つほど大きい
    - `word × delay`: 抽象語のほうが早く忘れる
3.  **球面性の検定とイプシロン**: 遅延（3 水準）を含む効果は
    Greenhouse-Geisser の方法で補正しています．
4.  **単純主効果**: 有意だった 2
    次の交互作用ごとに，単純主効果が出ます．たとえば `group` の行（`at`
    が
    `word = concrete`・`word = abstract`）は，単語の種類ごとの覚え方の差です．具体語では有意で，抽象語では有意でありません．
5.  **多重比較**: 遅延（3 水準）について，どの組に差があるか．`at`
    が空の行は遅延の主効果の多重比較です．

## 4. 論文に書く

### 何を書くか

**方法**（分析の節）に書くこと:

- 計画: 覚え方（2 水準）× 単語の種類（2 水準）× 遅延（3 水準）の 3
  要因混合計画であること．覚え方が被験者間の要因，単語の種類と遅延が被験者内の要因であること．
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

anovaflow_stat(res, "anova/group:word:delay")
#> [1] "*F*(1.62, 35.67) = 1.27, *MS*~e~ = 2.25, *p* = .287, *η*~p~^2^ = .05"
anovaflow_stat(res, "anova/group:word")
#> [1] "*F*(1, 22) = 24.24, *MS*~e~ = 2.27, *p* < .001, *η*~p~^2^ = .52"
anovaflow_stat(res, "simple/group@word=concrete")
#> [1] "*F*(1, 22) = 18.65, *MS*~e~ = 8.52, *p* < .001, *η*~p~^2^ = .46"
anovaflow_stat(res, "simple/group@word=abstract")
#> [1] "*F*(1, 22) = 0.64, *MS*~e~ = 7.08, *p* = .434, *η*~p~^2^ = .03"
anovaflow_stat(res, "desc/group=imagery,word=concrete")
#> [1] "*M* = 14.36, *SD* = 1.51"
anovaflow_stat(res, "diff/group@word=concrete/imagery-repetition")
#> [1] "*M*~diff~ = 2.97, 95% CI [1.55, 4.40]"
```

最後の 2 つは，水準が 2
つの効果（具体語での覚え方の差）を書くときに使います．

| ID の形 | 出るもの |
|----|----|
| `desc/group=imagery,word=concrete` | その条件の平均と標準偏差．書かない要因（ここでは遅延）は，人ごとにならします |
| `diff/group@word=concrete` | 2 水準の効果の平均の差と 95% 信頼区間．差は「前の水準 − 後の水準」（ここでは反復 − イメージ）で，`/imagery-repetition` を付けると向きを逆にできます．一覧は `anovaflow_list(res)` |

`diff/` の信頼区間は，その効果の *F*
検定と同じ誤差と自由度から求めています．このため，区間が 0
を含まないことと *p* \< .05 は必ず一致します．

R Markdown で書くなら，本文の中に
`` `r anovaflow_stat(res, "anova/group:word")` ``
と書けば数値が入ります．

### 書き方の例

**方法**

> 再生数について，覚え方（反復・イメージ）×
> 単語の種類（具体語・抽象語）× 遅延（直後・1 日後・1 週間後）の 3
> 要因混合計画の分散分析を行った．覚え方は被験者間の要因，単語の種類と遅延は被験者内の要因である．遅延を含む効果は
> Greenhouse-Geisser の方法で自由度を補正した．多重比較には Shaffer
> の方法を用い，有意水準は 5% とした．分析には R（バージョン 4.5.1）と
> anovaflow（バージョン 0.9.1）を用いた．

**結果**

> 各条件の再生数の平均と標準偏差を表 1 に，分散分析の結果を表 2
> に示す．覚え方 × 単語の種類 ×
> 遅延の交互作用は有意でなかった（*F*(1.62, 35.67) = 1.27, *MS*<sub>e</sub> =
> 2.25, *p* = .287, *η*<sub>p</sub>² = .05）．2 次の交互作用は，覚え方 ×
> 単語の種類（*F*(1, 22) = 24.24, *MS*<sub>e</sub> = 2.27, *p* \< .001, *η*<sub>p</sub>²
> = .52），覚え方 × 遅延（*F*(1.75, 38.51) = 4.73, *MS*<sub>e</sub> = 1.17, *p*
> = .018, *η*<sub>p</sub>² = .18），単語の種類 × 遅延（*F*(1.62, 35.67) = 13.36,
> *MS*<sub>e</sub> = 2.25, *p* \< .001, *η*<sub>p</sub>² =
> .38）のいずれも有意であった．主効果も，覚え方（*F*(1, 22) = 8.14,
> *MS*<sub>e</sub> = 13.33, *p* = .009, *η*<sub>p</sub>² = .27），単語の種類（*F*(1, 22)
> = 228.04, *MS*<sub>e</sub> = 2.27, *p* \< .001, *η*<sub>p</sub>² =
> .91），遅延（*F*(1.75, 38.51) = 340.90, *MS*<sub>e</sub> = 1.17, *p* \< .001,
> *η*<sub>p</sub>² =
> .94）のいずれも有意であったが，交互作用が有意であったため，単純主効果を検定した．
>
> 覚え方の単純主効果は，具体語で有意であり（*F*(1, 22) = 18.65, *MS*<sub>e</sub>
> = 8.52, *p* \< .001, *η*<sub>p</sub>² = .46），イメージ群（*M* = 14.36, *SD* =
> 1.51）の再生数が反復群（*M* = 11.39, *SD* =
> 1.84）より多かった（*M*<sub>diff</sub> = 2.97, 95% CI \[1.55,
> 4.40\]）．抽象語では有意でなかった（*F*(1, 22) = 0.64, *MS*<sub>e</sub> =
> 7.08, *p* = .434, *η*<sub>p</sub>² = .03）．
>
> 遅延ごとに見ると，覚え方の単純主効果は直後では有意でなかった（*F*(1,
> 22) = 2.02, *MS*<sub>e</sub> = 5.47, *p* = .170, *η*<sub>p</sub>² = .08）が，1
> 日後（*F*(1, 22) = 9.91, *MS*<sub>e</sub> = 5.91, *p* = .005, *η*<sub>p</sub>² =
> .31）と 1 週間後（*F*(1, 22) = 11.65, *MS*<sub>e</sub> = 4.29, *p* = .002,
> *η*<sub>p</sub>² = .35）では有意であり，イメージ群の再生数が多かった（1
> 週間後: *M*<sub>diff</sub> = 2.04, 95% CI \[0.80, 3.28\]）．
>
> 単語の種類の単純主効果は，どの遅延でも有意であり，具体語と抽象語の差は直後（*M*<sub>diff</sub>
> = 2.04, 95% CI \[1.29, 2.79\]）より 1 週間後（*M*<sub>diff</sub> = 5.13, 95%
> CI \[4.23, 6.02\]）で大きかった．

2 次の交互作用が 3 つとも有意なので，この例は 3
つとも分解して書いています．仮説に関わる交互作用（例: 覚え方 ×
単語の種類）を中心に書き，残りは表に任せる形もあります．

## 5. 表と図

``` r

anovaflow_table(res, "desc")
```

![group・word・delayごとのrecallの平均値と標準偏差（N = 24）](design-3m-1b2w_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc", fig_x = delay, fig_trace = group, fig_panel = word)
```

![遅延ごとの再生数の平均を，覚え方で線を分け，単語の種類ごとにパネルを分けた図．](design-3m-1b2w_files/figure-html/unnamed-chunk-8-1.png)

## 自分のデータで使うとき

``` r

res <- anovaflow(mydata, dv = 従属変数の名前, between = 群の列, within = 最初の条件の列:最後の条件の列,
                id = 番号の列, within_names = c("要因1の名前", "要因2の名前"))
```
