# 2 要因の被験者内計画

## どんなときに使うか

**同じ人たち**を，2
つの要因を組み合わせたすべての条件で測るときに使います．

例: 24
人に具体的な単語（例「りんご」）と抽象的な単語（例「自由」）を覚えてもらい，直後・1
日後・1 週間後に思い出せた数を数える．単語の種類（2）× 遅延（3）= 6
つの条件を全員が受けます．

分散分析表には，2
つの主効果と交互作用が出ます．交互作用が有意なら単純主効果に進みます（[2
要因の被験者間計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2b.md)と同じ考え方です）．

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

`anovaflow_within2` は練習用の架空のデータです．1 行が 1 人で，6
つの条件の再生数が横に並んでいます（wide）．

| 列 | 意味 |
|----|----|
| `id` | 参加者の番号 |
| `group` | 覚え方（このページでは使いません） |
| `concrete_immediate` | 具体語・直後の再生数 |
| `concrete_day` | 具体語・1 日後 |
| `concrete_week` | 具体語・1 週間後 |
| `abstract_immediate`，`abstract_day`，`abstract_week` | 抽象語の直後・1 日後・1 週間後 |

列の名前が **「単語の種類_遅延」**
の形になっている点が大切です．anovaflow は列の名前を `_` で 2
つに分けて，1 つ目を 1 つ目の要因の水準，2 つ目を 2
つ目の要因の水準として読みます．

## 1. データを確かめる

``` r

anovaflow_check(anovaflow_within2, within = concrete_immediate:abstract_week, id = id,
          within_names = c("word", "delay"))
#> 
#> == 計画 ==
#> 被験者間: なし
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
#> word: concrete (24), abstract (24)
#> delay: immediate (24), day (24), week (24)
#> 
#> == 従属変数の値 ==
#> y: range  2 - 19, distinct 18, NA 0
#> 
#> == 注意 ==
#> 問題は見つからなかった．
```

| 書いたもの | 意味 |
|----|----|
| `within = concrete_immediate:abstract_week` | 被験者内の条件の列（`concrete_immediate` から `abstract_week` までの 6 列） |
| `id = id` | 参加者の番号の列 |
| `within_names = c("word", "delay")` | 要因の名前．列の名前の `_` の前が `word`（単語の種類），後ろが `delay`（遅延）．順番が列の名前の並びと対応します |

「列と条件の対応」の表で，6 つの列が `word` と `delay`
のどの組み合わせになったかを必ず確かめてください．

列の名前に `_` が無いときや，規則が無いときは，`names_pattern =` や
`columns =`
で対応を指定できます（「[よくある質問](https://yukiinouenakata.github.io/anovaflow/articles/faq.md)」）．

## 2. 分析する

``` r

res <- anovaflow(anovaflow_within2, dv = recall, within = concrete_immediate:abstract_week, id = id,
                within_names = c("word", "delay"))
```

`dv = recall` は従属変数に付ける名前です（wide
では列を選ぶものではありません．省くと `y`）．

## 3. 結果を読む

### 読む順番

anovaflow
は，分散分析の後の検定（単純主効果・多重比較）をまとめて出します．全部を読む必要はありません．次の順に，枝を
1 本だけたどります．

![2
要因の被験者内計画の結果を読む順番．何を確かめたかったかを決め，交互作用が有意なら単純主効果から多重比較（2
水準なら平均の差）へ，有意でなければ主効果から多重比較（2
水準なら平均の差）へ進む．](flow/design-2w.svg)

### 読む順番（文章で）

見る所は，何を確かめたかったか（仮説）で変わります．この例のように「時間が経って忘れる程度は単語の種類で違うか」を確かめたいなら，答えは交互作用にあります．「単語の種類によって再生が違うか」のように主効果を確かめたいときも，先に交互作用を見ます．交互作用が有意なら，主効果だけでは答えにならないからです．

- **1. 交互作用が有意なとき**（`anova/word:delay`）
  - **1.1** 単純主効果を見る．分解の向きは 2
    通りあるので，仮説に合う向きを 1 つ選んで読む．
    - 例: 単語の種類ごとの遅延の効果（`simple/delay@word=abstract`
      など）．もう一方の向き（遅延ごとの単語の種類の差（`simple/word@delay=week`
      など））は，必要なときだけ読む．
    - **1.1.1** 単純主効果が有意で，水準が 3
      つ以上なら，多重比較（`mc/delay@word=abstract` など）．
    - **1.1.2** 単純主効果が有意で，水準が 2 つなら，2
      つの平均（`desc/…`）と，平均の差と 95%
      信頼区間（`diff/word@delay=week` など）．
    - **1.1.3**
      単純主効果が有意でなければ，「その条件では差があるとは言えない」と書く．どれも有意でないときは，下の「よくある困りごと」を見る．
  - **1.2**
    主効果は，統計量は書いておくが，解釈は控えることが多い（下の「方針が分かれる所」）．
- **2. 交互作用が有意でないとき**
  - **2.1** 主効果を見る（`anova/word`，`anova/delay`）．
    - **2.1.1** 有意で，水準が 3 つ以上なら，多重比較（`mc/delay`）．
    - **2.1.2** 有意で，水準が 2 つなら，2 つの平均と，平均の差と 95%
      信頼区間（`diff/word`）．
    - **2.1.3** 有意でなければ，「差があるとは言えない」と書く．
  - **2.2**
    「交互作用が無い（忘れる程度は単語の種類で同じ）」とは書かない．有意でないことは，違わないことの証拠にならないため．
- 交互作用が有意でないことは，「単語の種類によって忘れ方が違わない」ことの証拠にはなりません．
- 水準が 2
  つの要因（この例の単語の種類）は，単純主効果や主効果が有意なら，それで「どちらが多いか」まで分かります．多重比較は要りません．報告には，2
  つの平均（`desc/`）と，平均の差とその 95%
  信頼区間（`diff/`）を添えます（下の「数値の取り出し方」）．
- 水準が 3
  つ以上の被験者内の要因（この例の遅延）を含む効果は，球面性の補正（既定は
  Greenhouse-Geisser）で自由度が小数になります（例: *F*(1.65,
  37.97)）．単純主効果も，その中で補正しています．水準が 2
  つの効果は補正が要らないので，自由度は整数のままです．
- anovaflow は，交互作用の *p* が .05
  未満なら単純主効果を，単純主効果や主効果が有意なら多重比較を，自動で計算します．
- 自分の結果の ID は `anovaflow_list(res)` で一覧できます．

**研究室や指導教員によって方針が分かれる所**（迷ったら指導教員に確かめてください）

- **交互作用が有意なとき，主効果を解釈するか**．主効果は「もう一方の要因をならした効果」なので，交互作用があると意味が薄れます．解釈はしないことが多いですが，主効果の統計量は報告しておくのが一般的です（下の書き方の例）．
- **後の検定に進む基準**．anovaflow の既定は *p* \< .05 です．*p* \< .10
  にするなら `post_alpha = .10` です．
- **球面性の補正のしかた**．anovaflow の既定は，被験者内の効果をいつも
  Greenhouse-Geisser
  で補正します．球面性の検定が有意なときだけ補正する（`sphericity = "auto_gg"`），補正しない（`sphericity = "none"`）などの方針もあります．

### よくある困りごと: 交互作用は有意なのに，単純主効果がどれも有意でない

おかしな結果ではありません．2 つの検定は，別のことを調べているからです．

- **交互作用**は「差の**違い**」を調べます．例: 具体語では 1
  週間後のほうが少し少なく，抽象語では 1 週間後のほうが少し多い．
- **単純主効果**は，それぞれの単語の種類の中の差を 1
  つずつ調べます．上の例では，どちらの差も小さいので，1
  つずつ見ると有意になりません．
- 逆向きの小さな差どうしを比べると，その違いは大きくなります．このため，交互作用だけが有意になることがあります．

**書き方**: 結果をそのまま書きます．

> 単語の種類と遅延の交互作用は有意であったが（*F*(…) =
> …），遅延の単純主効果は，具体語（*F*(…) = …）と抽象語（*F*(…) =
> …）のいずれでも有意でなかった．

- 図を付けて，「単語の種類によって時間による変化の向きが違った」ことを読み手が見られるようにします．
- 考察では，「単語の種類によって変化のしかたが違った」までは言えます．「抽象語は時間が経つと忘れられた」とは言えません．
- 単純主効果を有意にするために，検定の基準や方法を後から変えることはしません．

**逆の場合にも注意**:
交互作用が有意でないのに，「抽象語では遅延の効果が有意で，具体語では有意でなかったので，抽象語のほうが忘れやすい」と書くのは誤りです．「有意な差」と「有意でない差」の違いそのものは，検定されていないからです．単語の種類で忘れ方が違うと言えるのは，交互作用が有意なときです．anovaflow
は，交互作用が有意でないときは単純主効果を計算しません．

### この例の出力

``` r

res
#> 
#> == 従属変数: recall ==
#> 被験者間: なし
#> 被験者内: word (concrete, abstract); delay (immediate, day, week)
#> 分析した人数: 24
#> 
#> == 記述統計 ==
#>      word     delay  n   mean    sd
#>  concrete immediate 24 15.083 2.185
#>  concrete       day 24 12.625 2.732
#>  concrete      week 24 10.917 2.733
#>  abstract immediate 24 13.042 1.681
#>  abstract       day 24  8.417 2.041
#>  abstract      week 24  5.792 1.615
#> 
#> == 分散分析表 ==
#>              要因      SS     df      MS       F      p peta2 geta2
#>             Error 401.771 23.000  17.468                           
#>              word 517.563  1.000 517.563 113.438 < .001 0.831 0.434
#>        Error:word 104.938 23.000   4.563                           
#>             delay 797.167  1.894 420.898 293.357 < .001 0.927 0.542
#>       Error:delay  62.500 46.000   1.359                           
#>     word × delay  60.167  1.651  36.442  13.200 < .001 0.365 0.082
#>  Error:word:delay 104.833 46.000   2.279                           
#> 自由度と p を補正した方法: GG
#> 
#> == 球面性の検定とイプシロン ==
#>      effect statistic    chi df    p    GG    HF    CM    LB
#>      Global     0.221 31.848 14 .004 0.672 0.801 0.784 0.200
#>        word     1.000  0.000  0      1.000 1.000 1.000 1.000
#>       delay     0.944  1.268  2 .531 0.947 1.029 1.007 0.500
#>  word:delay     0.789  5.224  2 .073 0.826 0.881 0.862 0.500
#> 
#> == 単純主効果と交互作用の分解 ==
#>  effect                at      SS    df df_error       F      p peta2 status
#>    word delay = immediate  50.021 1.000   23.000  26.460 < .001 0.535       
#>    word       delay = day 212.521 1.000   23.000  61.889 < .001 0.729       
#>    word      delay = week 315.188 1.000   23.000  83.027 < .001 0.783       
#>   delay   word = concrete 210.583 1.868   42.964  45.372 < .001 0.664       
#>   delay   word = abstract 646.750 1.559   35.856 245.534 < .001 0.914       
#> 
#> == 多重比較 (調整の方法: shaffer) ==
#>  effect              at           pair  diff      t df      p  p_adj
#>   delay                  immediate-day 3.542 13.876 23 < .001 < .001
#>   delay                 immediate-week 5.708 27.400 23 < .001 < .001
#>   delay                       day-week 2.167  8.752 23 < .001 < .001
#>   delay word = concrete  immediate-day 2.458  6.090 23 < .001 < .001
#>   delay word = concrete immediate-week 4.167 10.026 23 < .001 < .001
#>   delay word = concrete       day-week 1.708  3.455 23   .002   .002
#>   delay word = abstract  immediate-day 4.625 13.414 23 < .001 < .001
#>   delay word = abstract immediate-week 7.250 30.843 23 < .001 < .001
#>   delay word = abstract       day-week 2.625  6.665 23 < .001 < .001
#> 下位検定は探索的な分解であり，検定の集まり全体の誤りの率は制御していない． 
#> 
#> == 取り出せる結果 ==
#>  id                                    forms         
#>  desc                                  table,fig     
#>  anova                                 table         
#>  anova/word                            stat,table,fig
#>  anova/delay                           stat,table,fig
#>  anova/word:delay                      stat,table,fig
#>  simple/word@*                         table,fig     
#>  simple/delay@*                        table,fig     
#>  simple/word@delay=immediate           stat,table,fig
#>  simple/word@delay=day                 stat,table,fig
#>  simple/word@delay=week                stat,table,fig
#>  simple/delay@word=concrete            stat,table,fig
#>  simple/delay@word=abstract            stat,table,fig
#>  mc/delay                              table,fig     
#>  mc/delay@word=concrete                table,fig     
#>  mc/delay@word=abstract                table,fig     
#>  mc/delay@*                            table,fig     
#>  mc/delay/immediate-day                stat,table    
#>  mc/delay/immediate-week               stat,table    
#>  mc/delay/day-week                     stat,table    
#>  mc/delay@word=concrete/immediate-day  stat,table    
#>  mc/delay@word=concrete/immediate-week stat,table    
#>  mc/delay@word=concrete/day-week       stat,table    
#>  mc/delay@word=abstract/immediate-day  stat,table    
#>  mc/delay@word=abstract/immediate-week stat,table    
#>  mc/delay@word=abstract/day-week       stat,table    
#>  diff/word                             stat          
#>  diff/word@delay=immediate             stat          
#>  diff/word@delay=day                   stat          
#>  diff/word@delay=week                  stat
```

1.  **記述統計**: 単語の種類 × 遅延の 6
    つの条件の平均．どちらの単語も時間が経つと減り，抽象語のほうが大きく減っています．
2.  **分散分析表**: `word`・`delay`・`word × delay` の 3
    つとも有意です．被験者内の計画では，効果ごとに専用の誤差（`Error:word`
    など）があります．
3.  **球面性の検定とイプシロン**: 水準が 3 つの `delay`
    を含む効果は，Greenhouse-Geisser
    の方法で自由度を補正しています（`df` が小数になります）．水準が 2
    つの `word` は補正が要らないので，イプシロンは 1 です．1 行目の
    `Global`
    は，被験者内の条件全体についての検定で，参考に出しています．
4.  **単純主効果**:
    遅延ごとの単語の種類の効果（どの遅延でも具体語のほうがよく思い出せる）と，単語の種類ごとの遅延の効果．
5.  **多重比較**: 遅延（3 水準）について，どの組に差があるか（`at` が
    `word = concrete` と `word = abstract` の行）．`at`
    が空の行は遅延の主効果の多重比較です．交互作用が有意なので，ここでは単純主効果のほうの多重比較を読みます．

## 4. 論文に書く

### 何を書くか

**方法**（分析の節）に書くこと:

- 計画: 単語の種類（2 水準）× 遅延（3 水準）の 2
  要因被験者内計画であること．
- 球面性の補正の方法（anovaflow の既定は Greenhouse-Geisser）．
- 多重比較の調整の方法（anovaflow の既定は Shaffer の方法）と有意水準．
- 使ったソフトウェアとその版（R と anovaflow）．

**結果**に書くこと:

1.  記述統計:
    条件ごとの平均と標準偏差（表か図．`anovaflow_table(res, "desc")`，`anovaflow_fig(res, "desc")`）．
2.  分散分析: 単語の種類の主効果・遅延の主効果・交互作用の **3
    つすべて**の統計量．有意でない効果も書きます．交互作用が有意なときの主効果も，解釈はしなくても統計量は書いておくのが一般的です．
3.  交互作用が有意なら単純主効果，有意な単純主効果で水準が 3
    つ以上なら多重比較．水準が 2 つの効果は，多重比較の代わりに 2
    つの平均と差の信頼区間で，向きと大きさを示します．
4.  統計値は *F*（自由度 1，自由度
    2）・*MS*<sub>e</sub>・*p*・効果量（*η*<sub>p</sub>²）．補正した自由度は小数のまま書きます（例:
    *F*(1.65,
    37.97)）．被験者内の計画では効果ごとに誤差が違うので，*MS*<sub>e</sub>
    も効果ごとに違います．

本文には全部の数値を並べず，分散分析表と記述統計の表を付けて，本文では大事な効果を述べる形もよく使われます．球面性の検定の値や，分散分析表の
`Global` の行は，書かないことが多いです．

### 数値の取り出し方

``` r

anovaflow_stat(res, "anova/word:delay")
#> [1] "*F*(1.65, 37.97) = 13.20, *MS*~e~ = 2.28, *p* < .001, *η*~p~^2^ = .36"
anovaflow_stat(res, "simple/delay@word=abstract")
#> [1] "*F*(1.56, 35.86) = 245.53, *MS*~e~ = 1.32, *p* < .001, *η*~p~^2^ = .91"
anovaflow_stat(res, "simple/word@delay=week")
#> [1] "*F*(1, 23) = 83.03, *MS*~e~ = 3.80, *p* < .001, *η*~p~^2^ = .78"
anovaflow_stat(res, "mc/delay@word=abstract/day-week")
#> [1] "*t*(23) = 6.66, *p*~adj~ < .001"
anovaflow_stat(res, "desc/word=concrete,delay=week")
#> [1] "*M* = 10.92, *SD* = 2.73"
anovaflow_stat(res, "diff/word@delay=week")
#> [1] "*M*~diff~ = 5.12, 95% CI [3.96, 6.29]"
```

最後の 2 つは，水準が 2 つの効果（1
週間後の単語の種類の差）を書くときに使います．

| ID の形 | 出るもの |
|----|----|
| `desc/word=concrete,delay=week` | その条件の平均と標準偏差．書かない要因は，人ごとにならします（`desc/word=concrete` なら具体語の 3 つの遅延の平均） |
| `diff/word@delay=week` | 2 水準の効果の平均の差と 95% 信頼区間．差は「前の水準 − 後の水準」（ここでは concrete − abstract）で，`/abstract-concrete` を付けると向きを逆にできます．一覧は `anovaflow_list(res)` |

`diff/` の信頼区間は，その効果の *F*
検定と同じ誤差と自由度から求めています（被験者内の 2
水準の効果なら，対応のある *t*
検定の信頼区間と同じです）．このため，区間が 0 を含まないことと *p* \<
.05 は必ず一致します．

R Markdown で書くなら，本文の中に
`` `r anovaflow_stat(res, "anova/word:delay")` ``
と書けば数値が入ります．手で写さないので，写し間違いが起きません．

### 書き方の例

**方法**

> 再生数について，単語の種類（具体語・抽象語）× 遅延（直後・1 日後・1
> 週間後）の 2 要因被験者内計画の分散分析を行った．遅延を含む効果は
> Greenhouse-Geisser の方法で自由度を補正した．多重比較には Shaffer
> の方法を用い，有意水準は 5% とした．分析には R（バージョン 4.5.1）と
> anovaflow（バージョン 0.9.1）を用いた．

**結果**

> 各条件の再生数の平均と標準偏差を表 1
> に示す．分散分析の結果，単語の種類と遅延の交互作用が有意であった（*F*(1.65,
> 37.97) = 13.20, *MS*<sub>e</sub> = 2.28, *p* \< .001, *η*<sub>p</sub>² =
> .36）．単語の種類の主効果（*F*(1, 23) = 113.44, *MS*<sub>e</sub> = 4.56, *p*
> \< .001, *η*<sub>p</sub>² = .83）と遅延の主効果（*F*(1.89, 43.56) = 293.36,
> *MS*<sub>e</sub> = 1.36, *p* \< .001, *η*<sub>p</sub>² =
> .93）も有意であったが，交互作用が有意であったため，単純主効果を検定した．
>
> 遅延の単純主効果は，具体語（*F*(1.87, 42.96) = 45.37, *MS*<sub>e</sub> = 2.32,
> *p* \< .001, *η*<sub>p</sub>² = .66）と抽象語（*F*(1.56, 35.86) = 245.53,
> *MS*<sub>e</sub> = 1.32, *p* \< .001, *η*<sub>p</sub>² =
> .91）のいずれでも有意であった．多重比較を行ったところ，どちらの単語でも，直後より
> 1 日後（具体語: *t*(23) = 6.09, *p*<sub>adj</sub> \< .001，抽象語: *t*(23) =
> 13.41, *p*<sub>adj</sub> \< .001），1 日後より 1 週間後（具体語: *t*(23) =
> 3.45, *p*<sub>adj</sub> = .002，抽象語: *t*(23) = 6.66, *p*<sub>adj</sub> \<
> .001）の再生数が少なかった．
>
> 単語の種類の単純主効果は，直後（*F*(1, 23) = 26.46, *MS*<sub>e</sub> = 1.89,
> *p* \< .001, *η*<sub>p</sub>² = .53），1 日後（*F*(1, 23) = 61.89, *MS*<sub>e</sub> =
> 3.43, *p* \< .001, *η*<sub>p</sub>² = .73），1 週間後（*F*(1, 23) = 83.03,
> *MS*<sub>e</sub> = 3.80, *p* \< .001, *η*<sub>p</sub>² =
> .78）のいずれでも有意であり，具体語の再生数が抽象語より多かった．具体語と抽象語の差は，直後で
> *M*<sub>diff</sub> = 2.04, 95% CI \[1.22, 2.86\]，1 週間後で *M*<sub>diff</sub> =
> 5.12, 95% CI \[3.96, 6.29\] であった（1 週間後: 具体語 *M* = 10.92,
> *SD* = 2.73，抽象語 *M* = 5.79, *SD* = 1.61）．

この例は，交互作用の分解を「遅延の効果を単語の種類ごとに」と「単語の種類の差を遅延ごとに」の両方で書いています．仮説に近いほう（この例なら「忘れる程度が単語の種類で違うか」なので遅延の効果）だけを書く形もあります．

## 5. 表と図

``` r

anovaflow_table(res, "desc")
```

![word・delayごとのrecallの平均値と標準偏差（N = 24）](design-2w_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc", fig_x = delay, error = "cind")
```

![遅延ごとの再生数の平均を，単語の種類で線を分けて示した図．](design-2w_files/figure-html/unnamed-chunk-8-1.png)

`fig_x = delay` で横軸を遅延にしました．被験者内の条件を比べる図では
`error = "cind"` がお勧めです．

## 自分のデータで使うとき

列の名前を「要因1の水準_要因2の水準」にそろえておくのがいちばん簡単です（例:
`a1_b1`, `a1_b2`, `a2_b1`, `a2_b2`）．

``` r

res <- anovaflow(mydata, dv = 従属変数の名前, within = 最初の列:最後の列, id = 番号の列,
                within_names = c("要因1の名前", "要因2の名前"))
```
