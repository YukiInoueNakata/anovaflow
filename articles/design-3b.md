# 3 要因の被験者間計画

## どんなときに使うか

人を 3 種類の分け方で同時にグループに分ける計画です．1 人は 1
つの組み合わせにしか入りません．

例: 教え方（3）× フィードバック（2）× 学年（2）= 12
通りの組み合わせに学生を 6 人ずつ分け，テストの得点を比べる．

分散分析表には，3 つの主効果，3 つの 2 要因の交互作用，1 つの 3
要因の交互作用の 7 つの行が出ます．

**3 要因の交互作用**が有意なときは，「2 要因の交互作用の現れ方が，3
つ目の要因の水準によって違う」という意味です．anovaflow
は次の順に自動で分解します．

1.  **単純交互作用**: 3 つ目の要因の水準ごとに，残り 2
    つの要因の交互作用を見る（例: 学年ごとの教え方 × フィードバック）
2.  **単純単純主効果**: 単純交互作用が有意な水準で，さらにもう 1
    つの要因の水準ごとに，最後の要因の効果を見る
3.  **多重比較**: 水準が 3 つ以上ある要因で，どの組に差があるかを見る

2 要因の交互作用が有意なときは，[2
要因の被験者間計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2b.md)と同じく単純主効果に進みます．

## 準備

``` r

library(anovaflow)
```

## 例のデータ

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
| `grade`    | 学年（`first` 1 年，`second` 2 年）                      |
| `score`    | テストの得点                                             |

## 1. データを確かめる

``` r

anovaflow_check(anovaflow_between, dv = score, between = c(method, feedback, grade))
#> 
#> == 計画 ==
#> 被験者間: method, feedback, grade
#> 被験者内: なし
#> 従属変数: score
#> N: 72
#> 
#> == 要因の値（人数つき） ==
#> method: lecture (24), discussion (24), self (24)
#> feedback: no (36), yes (36)
#> grade: first (36), second (36)
#> 
#> == 従属変数の値 ==
#> score: range 51 - 84, distinct 29, NA 0
#> 
#> == 被験者間のセルの人数 (score) ==
#>      method feedback  grade n
#>     lecture       no  first 6
#>  discussion       no  first 6
#>        self       no  first 6
#>     lecture      yes  first 6
#>  discussion      yes  first 6
#>        self      yes  first 6
#>     lecture       no second 6
#>  discussion       no second 6
#>        self       no second 6
#>     lecture      yes second 6
#>  discussion      yes second 6
#>        self      yes second 6
#> 
#> == 注意 ==
#> 問題は見つからなかった．
```

`between = c(method, feedback, grade)` で 3 つの要因の列を指定します．12
のセルそれぞれの人数を確かめます．

## 2. 分析する

``` r

res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback, grade))
```

## 3. 結果を読む

### 読む順番

anovaflow
は，分散分析の後の検定（単純交互作用・単純単純主効果・単純主効果・多重比較）をまとめて出します．全部を読む必要はありません．次の順に，枝を
1 本だけたどります．

![3 要因の被験者間計画の結果を読む順番．何を確かめたかったかを決め，3
次の交互作用が有意なら単純交互作用から単純単純主効果，多重比較へ，有意でなければ
2 次の交互作用と主効果を 2 要因と同じように見る．](flow/design-3b.svg)

### 読む順番（文章で）

見る所は，何を確かめたかったか（仮説）で変わります．3
次の交互作用を分解すると，分解の向きが何通りもあるので，結果がとても多く出ます．全部を読まず，仮説に合う向きを
1
つ決めて，その枝だけを読みます．ここでは「教え方とフィードバックの組み合わせの効果が学年で違うか」を確かめたいときの順番です（ID
は，その結果が出たときの形の例）．

- **1. 3 次の交互作用が有意なとき**（`anova/method:feedback:grade`）
  - **1.1** 分解の向きを 1 つ決める．例: 「学年ごとに，教え方 ×
    フィードバック の交互作用を見る」．
  - **1.2** 単純交互作用を見る（`simple/method:feedback@grade=second`
    など）．
    - **1.2.1**
      有意なら，単純単純主効果を見る（`simple/method@feedback=yes,grade=second`
      など）．
      - **1.2.1.1** 有意で，水準が 3
        つ以上なら，多重比較（`mc/method@feedback=yes,grade=second`
        など）．
      - **1.2.1.2** 有意で，水準が 2 つなら，2
        つの平均（`desc/…`）と，平均の差と 95% 信頼区間（`diff/…`）．
      - **1.2.1.3**
        有意でなければ，「その条件では差があるとは言えない」と書く．
    - **1.2.2**
      有意でなければ，「その水準では，教え方とフィードバックの組み合わせの効果があるとは言えない」と書く．どれも有意でないときは，下の「よくある困りごと」を見る．
  - **1.3** 2
    次の交互作用と主効果は，統計量は書いておくが，解釈は控えることが多い．
- **2. 3 次の交互作用が有意でないとき**
  - **2.1** 2 次の交互作用を 3
    つ見る（`anova/method:feedback`，`anova/method:grade`，`anova/feedback:grade`）．
    - **2.1.1** 有意な交互作用は，2 要因の計画と同じ順で読む（単純主効果
      → 多重比較・平均の差）．
  - **2.2** 有意な交互作用に入っていない要因は，主効果を見る（水準が 3
    つ以上なら多重比較，2 つなら平均と差）．
  - **2.3** 有意でない効果は，「差があるとは言えない」と書く．
- 3 次の交互作用が有意でないことは，「教え方 ×
  フィードバックの効果が学年で違わない」ことの証拠にはなりません．
- 単純交互作用は，3 つの要因のどれで分けるかで 3
  通りあります（学年ごと・フィードバックごと・教え方ごと）．anovaflow は
  3 通りとも計算します．仮説に近い分け方を 1
  つ選んで読みます．この例では「学年ごとの教え方 ×
  フィードバック」を読みます．
- 単純単純主効果は，有意な単純交互作用の中でだけ計算されます（この例では
  2 年の中だけ）．
- 水準が 2
  つの要因（フィードバック・学年）は，単純単純主効果や主効果が有意なら，それで「どちらが高いか」まで分かります．多重比較は要りません．報告には，2
  つの平均（`desc/`）と，平均の差とその 95%
  信頼区間（`diff/`）を添えます．
- 自分の結果の ID は `anovaflow_list(res)` で一覧できます．

**研究室や指導教員によって方針が分かれる所**（迷ったら指導教員に確かめてください）

- **高次の交互作用が有意なとき，それに含まれる 2
  次の交互作用や主効果を解釈するか**．3 次の交互作用があると，2
  次の交互作用や主効果は「残りの要因をならした効果」なので意味が薄れます．解釈はしないことが多いですが，統計量は報告しておくのが一般的です（下の書き方の例）．
- **後の検定に進む基準**．anovaflow の既定は *p* \< .05 です．*p* \< .10
  にするなら `post_alpha = .10` です．

### よくある困りごと: 3 次の交互作用は有意なのに，単純交互作用がどれも有意でない

おかしな結果ではありません．3 次の交互作用は「2
要因の交互作用の**違い**」を調べ，単純交互作用は 3
つ目の要因の水準ごとの 2 要因の交互作用を 1 つずつ調べます．例: 1
年では教え方 × フィードバックの交互作用が弱い正の向き，2
年では弱い逆の向き．どちらの水準でも交互作用が弱く，向きが逆なら，1
つずつは有意にならず，違いだけが有意になることがあります．

- 結果をそのまま書きます（「3
  要因の交互作用は有意であったが，単純交互作用はいずれの水準でも有意でなかった」）．単純単純主効果には進みません（anovaflow
  も計算しません）．
- 図を付けて，「3
  つ目の要因の水準によって組み合わせの効果の現れ方が違った」ことを読み手が見られるようにします．考察で言えるのはそこまでです．
- 2
  次の交互作用が有意なのに単純主効果がどれも有意でないことも，同じ理由で起こります（[2
  要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)の「よくある困りごと」）．

### この例の出力

``` r

res
#> 
#> == 従属変数: score ==
#> 被験者間: method (lecture, discussion, self); feedback (no, yes); grade (first, second)
#> 被験者内: なし
#> 分析した人数: 72
#> 
#> == 記述統計 ==
#>      method feedback  grade n   mean    sd
#>     lecture       no  first 6 56.833 4.262
#>     lecture       no second 6 62.667 5.125
#>     lecture      yes  first 6 57.667 1.751
#>     lecture      yes second 6 59.500 1.049
#>  discussion       no  first 6 65.167 4.070
#>  discussion       no second 6 69.833 4.875
#>  discussion      yes  first 6 70.000 5.099
#>  discussion      yes second 6 72.500 6.892
#>        self       no  first 6 61.167 5.529
#>        self       no second 6 61.500 3.619
#>        self      yes  first 6 68.500 3.619
#>        self      yes second 6 78.333 3.983
#> 
#> == 分散分析表 ==
#>                         要因       SS df      MS      F      p peta2 geta2
#>                       method 1404.694  2 702.347 35.854 < .001 0.544 0.544
#>                     feedback  430.222  1 430.222 21.963 < .001 0.268 0.268
#>                        grade  312.500  1 312.500 15.953 < .001 0.210 0.210
#>           method × feedback  538.361  2 269.181 13.741 < .001 0.314 0.314
#>              method × grade    7.750  2   3.875  0.198   .821 0.007 0.007
#>            feedback × grade    5.556  1   5.556  0.284   .596 0.005 0.005
#>  method × feedback × grade  160.861  2  80.431  4.106   .021 0.120 0.120
#>                        Error 1175.333 60  19.589                          
#> 
#> == 単純主効果と交互作用の分解 ==
#>              effect                                 at       SS df df_error
#>              method                      feedback = no  402.389  2       60
#>              method                     feedback = yes 1540.667  2       60
#>            feedback                   method = lecture    8.167  1       60
#>            feedback                method = discussion   84.375  1       60
#>            feedback                      method = self  876.042  1       60
#>  method × feedback                      grade = first   64.500  2       60
#>  method × feedback                     grade = second  634.722  2       60
#>              method       feedback = no,grade = second  244.333  2       60
#>              method      feedback = yes,grade = second 1115.444  2       60
#>            feedback    method = lecture,grade = second   30.083  1       60
#>            feedback method = discussion,grade = second   21.333  1       60
#>            feedback       method = self,grade = second  850.083  1       60
#>     method × grade                      feedback = no   50.389  2       60
#>     method × grade                     feedback = yes  118.222  2       60
#>   feedback × grade                   method = lecture   24.000  1       60
#>   feedback × grade                method = discussion    7.042  1       60
#>   feedback × grade                      method = self  135.375  1       60
#>            feedback        method = self,grade = first  161.333  1       60
#>               grade        method = self,feedback = no    0.333  1       60
#>               grade       method = self,feedback = yes  290.083  1       60
#>       F      p peta2 status
#>  10.271 < .001 0.255       
#>  39.325 < .001 0.567       
#>   0.417   .521 0.007       
#>   4.307   .042 0.067       
#>  44.721 < .001 0.427       
#>   1.646   .201 0.052       
#>  16.201 < .001 0.351       
#>   6.237   .003 0.172       
#>  28.471 < .001 0.487       
#>   1.536   .220 0.025       
#>   1.089   .301 0.018       
#>  43.396 < .001 0.420       
#>   1.286   .284 0.041       
#>   3.018   .056 0.091       
#>   1.225   .273 0.020       
#>   0.359   .551 0.006       
#>   6.911   .011 0.103       
#>   8.236   .006 0.121       
#>   0.017   .897 0.000       
#>  14.809 < .001 0.198       
#> 
#> == 多重比較 (調整の方法: shaffer) ==
#>  effect                            at               pair    diff     t df
#>  method                               lecture-discussion -10.208 7.990 60
#>  method                                     lecture-self  -8.208 6.425 60
#>  method                                  discussion-self   2.000 1.565 60
#>  method                 feedback = no lecture-discussion  -7.750 4.289 60
#>  method                 feedback = no       lecture-self  -1.583 0.876 60
#>  method                 feedback = no    discussion-self   6.167 3.413 60
#>  method                feedback = yes lecture-discussion -12.667 7.010 60
#>  method                feedback = yes       lecture-self -14.833 8.209 60
#>  method                feedback = yes    discussion-self  -2.167 1.199 60
#>  method  feedback = no,grade = second lecture-discussion  -7.167 2.805 60
#>  method  feedback = no,grade = second       lecture-self   1.167 0.457 60
#>  method  feedback = no,grade = second    discussion-self   8.333 3.261 60
#>  method feedback = yes,grade = second lecture-discussion -13.000 5.087 60
#>  method feedback = yes,grade = second       lecture-self -18.833 7.370 60
#>  method feedback = yes,grade = second    discussion-self  -5.833 2.283 60
#>       p  p_adj
#>  < .001 < .001
#>  < .001 < .001
#>    .123   .123
#>  < .001 < .001
#>    .384   .384
#>    .001   .001
#>  < .001 < .001
#>  < .001 < .001
#>    .235   .235
#>    .007   .007
#>    .650   .650
#>    .002   .005
#>  < .001 < .001
#>  < .001 < .001
#>    .026   .026
#> 下位検定は探索的な分解であり，検定の集まり全体の誤りの率は制御していない． 
#> 
#> == 取り出せる結果 ==
#>  id                                                     forms         
#>  desc                                                   table,fig     
#>  anova                                                  table         
#>  anova/method                                           stat,table,fig
#>  anova/feedback                                         stat,table,fig
#>  anova/grade                                            stat,table,fig
#>  anova/method:feedback                                  stat,table,fig
#>  anova/method:grade                                     stat,table,fig
#>  anova/feedback:grade                                   stat,table,fig
#>  anova/method:feedback:grade                            stat,table,fig
#>  simple/method@*                                        table,fig     
#>  simple/feedback@*                                      table,fig     
#>  simple/method:feedback@*                               table,fig     
#>  simple/method:grade@*                                  table,fig     
#>  simple/feedback:grade@*                                table,fig     
#>  simple/grade@*                                         table,fig     
#>  simple/method@feedback=no                              stat,table,fig
#>  simple/method@feedback=yes                             stat,table,fig
#>  simple/feedback@method=lecture                         stat,table,fig
#>  simple/feedback@method=discussion                      stat,table,fig
#>  simple/feedback@method=self                            stat,table,fig
#>  simple/method:feedback@grade=first                     stat,table,fig
#>  simple/method:feedback@grade=second                    stat,table,fig
#>  simple/method@feedback=no,grade=second                 stat,table,fig
#>  simple/method@feedback=yes,grade=second                stat,table,fig
#>  simple/feedback@method=lecture,grade=second            stat,table,fig
#>  simple/feedback@method=discussion,grade=second         stat,table,fig
#>  simple/feedback@method=self,grade=second               stat,table,fig
#>  simple/method:grade@feedback=no                        stat,table,fig
#>  simple/method:grade@feedback=yes                       stat,table,fig
#>  simple/feedback:grade@method=lecture                   stat,table,fig
#>  simple/feedback:grade@method=discussion                stat,table,fig
#>  simple/feedback:grade@method=self                      stat,table,fig
#>  simple/feedback@method=self,grade=first                stat,table,fig
#>  simple/grade@method=self,feedback=no                   stat,table,fig
#>  simple/grade@method=self,feedback=yes                  stat,table,fig
#>  mc/method                                              table,fig     
#>  mc/method@feedback=no                                  table,fig     
#>  mc/method@feedback=yes                                 table,fig     
#>  mc/method@feedback=no,grade=second                     table,fig     
#>  mc/method@feedback=yes,grade=second                    table,fig     
#>  mc/method@*                                            table,fig     
#>  mc/method/lecture-discussion                           stat,table    
#>  mc/method/lecture-self                                 stat,table    
#>  mc/method/discussion-self                              stat,table    
#>  mc/method@feedback=no/lecture-discussion               stat,table    
#>  mc/method@feedback=no/lecture-self                     stat,table    
#>  mc/method@feedback=no/discussion-self                  stat,table    
#>  mc/method@feedback=yes/lecture-discussion              stat,table    
#>  mc/method@feedback=yes/lecture-self                    stat,table    
#>  mc/method@feedback=yes/discussion-self                 stat,table    
#>  mc/method@feedback=no,grade=second/lecture-discussion  stat,table    
#>  mc/method@feedback=no,grade=second/lecture-self        stat,table    
#>  mc/method@feedback=no,grade=second/discussion-self     stat,table    
#>  mc/method@feedback=yes,grade=second/lecture-discussion stat,table    
#>  mc/method@feedback=yes,grade=second/lecture-self       stat,table    
#>  mc/method@feedback=yes,grade=second/discussion-self    stat,table    
#>  diff/feedback                                          stat          
#>  diff/grade                                             stat          
#>  diff/feedback@method=lecture                           stat          
#>  diff/feedback@method=discussion                        stat          
#>  diff/feedback@method=self                              stat          
#>  diff/feedback@method=lecture,grade=second              stat          
#>  diff/feedback@method=discussion,grade=second           stat          
#>  diff/feedback@method=self,grade=second                 stat          
#>  diff/feedback@method=self,grade=first                  stat          
#>  diff/grade@method=self,feedback=no                     stat          
#>  diff/grade@method=self,feedback=yes                    stat
```

1.  **分散分析表**: 一番下の効果 `method × feedback × grade`（3
    要因の交互作用）から見ます．ここでは有意です（*p* = .021）．
2.  **単純主効果と交互作用の分解**:
    - `method × feedback` の行（`at` が `grade = first` と
      `grade = second`）が単純交互作用です．1 年では有意でなく，2
      年では有意です．
    - その下の `at` が `feedback = no,grade = second` のような行が，2
      年の中での単純単純主効果です．たとえば，2
      年でフィードバックありのとき（`feedback = yes,grade = second`）の教え方の効果．
    - 2 要因の交互作用 `method × feedback`
      も有意なので，その単純主効果（`at` が `feedback = no` など 1
      つの条件の行）も出ています．
3.  **多重比較**: 教え方（3 水準）について，どの組に差があるか．`at`
    の欄で，どの条件の中の比較かを確かめます．

## 4. 論文に書く

### 何を書くか

**方法**（分析の節）に書くこと:

- 計画: 教え方（3 水準）× フィードバック（2 水準）× 学年（2 水準）の 3
  要因被験者間計画であること．
- 多重比較の調整の方法（anovaflow の既定は Shaffer の方法）と有意水準．
- 使ったソフトウェアとその版（R と anovaflow）．

**結果**に書くこと:

1.  記述統計:
    条件ごとの平均と標準偏差（表か図．`anovaflow_table(res, "desc")`，`anovaflow_fig(res, "desc")`）．
2.  分散分析: 3 つの主効果・3 つの 2 次の交互作用・3 次の交互作用の **7
    つすべて**の統計量．有意でない効果も書きます．3
    次の交互作用が有意なときの 2
    次の交互作用や主効果も，解釈はしなくても統計量は書いておくのが一般的です．
3.  3
    次の交互作用が有意なら単純交互作用，有意な単純交互作用の中で単純単純主効果，水準が
    3 つ以上なら多重比較．水準が 2 つの効果は，多重比較の代わりに 2
    つの平均と差の信頼区間で，向きと大きさを示します．
4.  統計値は *F*（自由度 1，自由度
    2）・*MS*<sub>e</sub>・*p*・効果量（*η*<sub>p</sub>²）．

本文には全部の数値を並べず，分散分析表と記述統計の表を付けて，本文では大事な効果を述べる形もよく使われます．

### 数値の取り出し方

``` r

anovaflow_stat(res, "anova/method:feedback:grade")
#> [1] "*F*(2, 60) = 4.11, *MS*~e~ = 19.59, *p* = .021, *η*~p~^2^ = .12"
anovaflow_stat(res, "simple/method:feedback@grade=second")
#> [1] "*F*(2, 60) = 16.20, *MS*~e~ = 19.59, *p* < .001, *η*~p~^2^ = .35"
anovaflow_stat(res, "simple/method@feedback=yes,grade=second")
#> [1] "*F*(2, 60) = 28.47, *MS*~e~ = 19.59, *p* < .001, *η*~p~^2^ = .49"
anovaflow_stat(res, "mc/method@feedback=yes,grade=second/lecture-self")
#> [1] "*t*(60) = 7.37, *p*~adj~ < .001"
anovaflow_stat(res, "desc/method=self,feedback=yes,grade=second")
#> [1] "*M* = 78.33, *SD* = 3.98"
anovaflow_stat(res, "diff/feedback@method=self,grade=second/yes-no")
#> [1] "*M*~diff~ = 16.83, 95% CI [11.72, 21.94]"
```

ID の読み方: `"simple/method:feedback@grade=second"` は「2
年（`grade=second`）の中での教え方 ×
フィードバックの単純交互作用」，`"simple/method@feedback=yes,grade=second"`
は「フィードバックありで 2 年の中での教え方の単純単純主効果」です．`@`
の後ろに，固定した条件を `,` でつなぎます．

| ID の形 | 出るもの |
|----|----|
| `desc/method=self,feedback=yes,grade=second` | その条件の平均と標準偏差．書かない要因はならします（`desc/method=self` なら自習の全員） |
| `diff/feedback@method=self,grade=second` | 2 水準の効果の平均の差と 95% 信頼区間．差は「前の水準 − 後の水準」で，`/yes-no` を付けると向きを逆にできます．一覧は `anovaflow_list(res)` |

`diff/` の信頼区間は，その効果の *F*
検定と同じ誤差と自由度から求めています．このため，区間が 0
を含まないことと *p* \< .05 は必ず一致します．

R Markdown で書くなら，本文の中に
`` `r anovaflow_stat(res, "anova/method:feedback:grade")` ``
と書けば数値が入ります．手で写さないので，写し間違いが起きません．

### 書き方の例

**方法**

> 得点について，教え方（講義・討論・自習）×
> フィードバック（なし・あり）× 学年（1 年・2 年）の 3
> 要因被験者間計画の分散分析を行った．多重比較には Shaffer
> の方法を用い，有意水準は 5% とした．分析には R（バージョン 4.5.1）と
> anovaflow（バージョン 0.9.1）を用いた．

**結果**

> 各条件の得点の平均と標準偏差を表 1 に示す．分散分析の結果，3
> 要因の交互作用が有意であった（*F*(2, 60) = 4.11, *MS*<sub>e</sub> = 19.59, *p*
> = .021, *η*<sub>p</sub>² = .12）．教え方の主効果（*F*(2, 60) = 35.85, *MS*<sub>e</sub>
> = 19.59, *p* \< .001, *η*<sub>p</sub>² = .54），フィードバックの主効果（*F*(1,
> 60) = 21.96, *MS*<sub>e</sub> = 19.59, *p* \< .001, *η*<sub>p</sub>² =
> .27），学年の主効果（*F*(1, 60) = 15.95, *MS*<sub>e</sub> = 19.59, *p* \<
> .001, *η*<sub>p</sub>² = .21），教え方とフィードバックの交互作用（*F*(2, 60) =
> 13.74, *MS*<sub>e</sub> = 19.59, *p* \< .001, *η*<sub>p</sub>² =
> .31）も有意であった．教え方と学年の交互作用（*F*(2, 60) = 0.20,
> *MS*<sub>e</sub> = 19.59, *p* = .821, *η*<sub>p</sub>² =
> .01）と，フィードバックと学年の交互作用（*F*(1, 60) = 0.28, *MS*<sub>e</sub> =
> 19.59, *p* = .596, *η*<sub>p</sub>² = .00）は有意でなかった．3
> 要因の交互作用が有意であったため，学年ごとに教え方とフィードバックの単純交互作用を検定した．
>
> 単純交互作用は，2 年では有意であった（*F*(2, 60) = 16.20, *MS*<sub>e</sub> =
> 19.59, *p* \< .001, *η*<sub>p</sub>² = .35）が，1 年では有意でなかった（*F*(2,
> 60) = 1.65, *MS*<sub>e</sub> = 19.59, *p* = .201, *η*<sub>p</sub>² = .05）．そこで 2
> 年について，フィードバックの有無ごとに教え方の単純単純主効果を検定したところ，フィードバックなし（*F*(2,
> 60) = 6.24, *MS*<sub>e</sub> = 19.59, *p* = .003, *η*<sub>p</sub>² =
> .17）でもあり（*F*(2, 60) = 28.47, *MS*<sub>e</sub> = 19.59, *p* \< .001,
> *η*<sub>p</sub>² = .49）でも有意であった．
>
> 多重比較を行ったところ，フィードバックありの 2
> 年では，自習の得点が講義（*t*(60) = 7.37, *p*<sub>adj</sub> \<
> .001）と討論（*t*(60) = 2.28, *p*<sub>adj</sub> =
> .026）より高く，討論の得点は講義より高かった（*t*(60) = 5.09,
> *p*<sub>adj</sub> \< .001）．フィードバックなしの 2
> 年では，討論の得点が講義（*t*(60) = 2.80, *p*<sub>adj</sub> =
> .007）と自習（*t*(60) = 3.26, *p*<sub>adj</sub> =
> .005）より高く，講義と自習の間に差はなかった（*t*(60) = 0.46,
> *p*<sub>adj</sub> = .650）．
>
> また，2 年の自習では，フィードバックありの得点（*M* = 78.33, *SD* =
> 3.98）がなし（*M* = 61.50, *SD* = 3.62）より高かった（*F*(1, 60) =
> 43.40, *MS*<sub>e</sub> = 19.59, *p* \< .001, *η*<sub>p</sub>² = .42，*M*<sub>diff</sub> =
> 16.83, 95% CI \[11.72, 21.94\]）．

最後の段落は，水準が 2
つの効果（フィードバックの有無）の書き方の例です．多重比較の代わりに，2
つの平均と差の信頼区間を添えています．

## 5. 表と図

``` r

anovaflow_table(res, "desc")
```

![method・feedback・gradeごとのscoreの平均値と標準偏差（N = 72）](design-3b_files/tables/table-1.svg)

3 要因では行が 12 になり，縦に長くなります．学年を列に移すと，1 年と 2
年を横に並べて見比べられます．

``` r

anovaflow_table(res, "desc", table_rows = c(method, feedback), table_cols = grade)
```

![method・feedback・gradeごとのscoreの平均値と標準偏差（N = 72）](design-3b_files/tables/table-2.svg)

`table_rows` と `table_cols`
には，置く要因を外側から順に書きます．被験者間の要因を行と列の両方に置くと，(*n*
= ●)
は見出しではなく，表の注に条件ごとの人数として出ます．見出しに書くと，列をまたいだ合計の人数になって，1
つのセルの人数と合わないためです．

``` r

anovaflow_fig(res, "desc")
```

![教え方ごとの得点の平均を，フィードバックの有無で棒を分け，学年ごとにパネルを分けた図．](design-3b_files/figure-html/unnamed-chunk-9-1.png)

横軸が被験者間の要因なので，図は棒グラフになります（折れ線は
`type = "line"`）．3
つ目の要因（学年）はパネル（小さな図）に分かれます．どの要因を横軸・線・パネルにするかは
`fig_x`・`fig_trace`・`fig_panel` で選べます．

## 自分のデータで使うとき

``` r

res <- anovaflow(mydata, dv = 得点の列, between = c(要因1の列, 要因2の列, 要因3の列))
```
