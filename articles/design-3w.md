# 3 要因の被験者内計画

## どんなときに使うか

**同じ人たち**を，3 つの要因を組み合わせたすべての条件で測る計画です．

例:
色の名前の単語（例「あか」）を色の付いた文字で見せ，単語を読む課題と文字の色を答える課題の反応時間を測る（ストループ課題）．文字と色の一致（一致・不一致）×
課題（音読・色名）× 答える手（右・左）の 2 × 2 × 2 = 8 条件を，16
人全員が受けます．

3 要因の交互作用が有意なら，単純交互作用 →
単純単純主効果の順に自動で分解します（考え方は[3
要因の被験者間計画](https://yukiinouenakata.github.io/anovaflow/articles/design-3b.md)と同じです）．

## 準備

``` r

library(anovaflow)
```

## 例のデータ

``` r

head(anovaflow_within3)
#>    id congruent_read_right congruent_read_left congruent_name_right
#> 1 r01                  555                 569                  603
#> 2 r02                  579                 606                  700
#> 3 r03                  548                 546                  614
#> 4 r04                  514                 579                  657
#> 5 r05                  649                 597                  638
#> 6 r06                  581                 611                  672
#>   congruent_name_left incongruent_read_right incongruent_read_left
#> 1                 617                    546                   584
#> 2                 695                    647                   610
#> 3                 578                    550                   558
#> 4                 644                    591                   582
#> 5                 670                    595                   651
#> 6                 649                    637                   666
#>   incongruent_name_right incongruent_name_left
#> 1                    710                   715
#> 2                    766                   801
#> 3                    685                   760
#> 4                    700                   782
#> 5                    710                   746
#> 6                    782                   793
```

`anovaflow_within3` は練習用の架空のデータです．1 行が 1 人で，8
つの条件の反応時間（ミリ秒）が横に並んでいます．列の名前は
**「一致_課題_手」** の形です（例 `incongruent_name_left`
は「不一致・色名・左手」）．

## 1. データを確かめる

``` r

anovaflow_check(anovaflow_within3, within = -id, id = id, within_names = c("match", "task", "hand"))
#> 
#> == 計画 ==
#> 被験者間: なし
#> 被験者内: match, task, hand
#> 従属変数: y
#> N: 16
#> 
#> == 列と条件の対応 ==
#>                  column       match task  hand dv
#>    congruent_read_right   congruent read right  y
#>     congruent_read_left   congruent read  left  y
#>    congruent_name_right   congruent name right  y
#>     congruent_name_left   congruent name  left  y
#>  incongruent_read_right incongruent read right  y
#>   incongruent_read_left incongruent read  left  y
#>  incongruent_name_right incongruent name right  y
#>   incongruent_name_left incongruent name  left  y
#> 
#> == 要因の値（人数つき） ==
#> match: congruent (16), incongruent (16)
#> task: read (16), name (16)
#> hand: right (16), left (16)
#> 
#> == 従属変数の値 ==
#> y: range 514 - 820, distinct 98, NA 0
#> 
#> == 注意 ==
#> 問題は見つからなかった．
```

| 書いたもの | 意味 |
|----|----|
| `within = -id` | 被験者内の条件の列．`-id` は「`id` 以外のすべての列」という意味です．`congruent_read_right:incongruent_name_left` と書いても同じです |
| `id = id` | 参加者の番号の列 |
| `within_names = c("match", "task", "hand")` | 列の名前を `_` で 3 つに分けたときの，1 つ目・2 つ目・3 つ目の要因の名前 |

「列と条件の対応」で，8 つの列が正しく割り当てられているかを確かめます．

## 2. 分析する

``` r

res <- anovaflow(anovaflow_within3, dv = rt, within = -id, id = id, within_names = c("match", "task", "hand"))
```

`dv = rt` は従属変数に付ける名前です（rt は reaction time．反応時間）．

## 3. 結果を読む

### 読む順番

anovaflow
は，分散分析の後の検定（単純交互作用・単純単純主効果・単純主効果）をまとめて出します．全部を読む必要はありません．次の順に，枝を
1 本だけたどります．

![3 要因の被験者内計画の結果を読む順番．何を確かめたかったかを決め，3
次の交互作用が有意なら単純交互作用から単純単純主効果へ，有意でなければ 2
次の交互作用と主効果を 2 要因と同じように見る．どの要因も 2
水準なので多重比較は要らない．](flow/design-3w.svg)

### 読む順番（文章で）

見る所は，何を確かめたかったか（仮説）で変わります．3
次の交互作用を分解すると，分解の向きが何通りもあるので，結果がとても多く出ます．全部を読まず，仮説に合う向きを
1
つ決めて，その枝だけを読みます．ここでは「一致と課題の組み合わせの効果が答える手で違うか」を確かめたいときの順番です（ID
は，その結果が出たときの形の例）．

- **1. 3 次の交互作用が有意なとき**（`anova/match:task:hand`）
  - **1.1** 分解の向きを 1 つ決める．例: 「答える手ごとに，一致 × 課題
    の交互作用を見る」．
  - **1.2** 単純交互作用を見る（`simple/match:task@hand=right` など）．
    - **1.2.1**
      有意なら，単純単純主効果を見る（`simple/match@task=read,hand=left`
      など）．
      - **1.2.1.1** この例はどの要因も 2 水準なので，多重比較は出ない．
      - **1.2.1.2** 有意で，水準が 2 つなら，2
        つの平均（`desc/…`）と，平均の差と 95% 信頼区間（`diff/…`）．
      - **1.2.1.3**
        有意でなければ，「その条件では差があるとは言えない」と書く．
    - **1.2.2**
      有意でなければ，「その水準では，一致と課題の組み合わせの効果があるとは言えない」と書く．どれも有意でないときは，下の「よくある困りごと」を見る．
  - **1.3** 2
    次の交互作用と主効果は，統計量は書いておくが，解釈は控えることが多い．
- **2. 3 次の交互作用が有意でないとき**
  - **2.1** 2 次の交互作用を 3
    つ見る（`anova/match:task`，`anova/match:hand`，`anova/task:hand`）．
    - **2.1.1** 有意な交互作用は，2 要因の計画と同じ順で読む（単純主効果
      → 多重比較・平均の差）．
  - **2.2** 有意な交互作用に入っていない要因は，主効果を見る（水準が 3
    つ以上なら多重比較，2 つなら平均と差）．
  - **2.3** 有意でない効果は，「差があるとは言えない」と書く．
- 3 次の交互作用が有意でないことは，「一致 ×
  課題の効果が手で違わない」ことの証拠にはなりません．
- 単純交互作用は，3 つの要因のどれで分けるかで 3
  通りあります（手ごと・課題ごと・一致ごと）．anovaflow は 3
  通りとも計算します．仮説に近い分け方を 1
  つ選んで読みます．この例では「手ごとの一致 × 課題」を読みます．
- この例はどの要因も 2
  水準なので，多重比較は要りません．単純単純主効果が有意なら，それで「どちらが長いか」まで分かります．報告には，2
  つの平均（`desc/`）と，平均の差とその 95%
  信頼区間（`diff/`）を添えます．3 水準以上の要因があれば，[3
  要因の被験者間計画](https://yukiinouenakata.github.io/anovaflow/articles/design-3b.md)と同じく多重比較に進みます．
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
つ目の要因の水準ごとの 2 要因の交互作用を 1 つずつ調べます．例:
右手では一致 ×
課題の交互作用が弱い正の向き，左手では弱い逆の向き．どちらの水準でも交互作用が弱く，向きが逆なら，1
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
#> == 従属変数: rt ==
#> 被験者間: なし
#> 被験者内: match (congruent, incongruent); task (read, name); hand (right, left)
#> 分析した人数: 16
#> 
#> == 記述統計 ==
#>        match task  hand  n    mean     sd
#>    congruent read right 16 574.312 34.181
#>    congruent read  left 16 590.812 24.674
#>    congruent name right 16 643.000 37.486
#>    congruent name  left 16 654.938 34.118
#>  incongruent read right 16 599.688 36.046
#>  incongruent read  left 16 599.938 43.218
#>  incongruent name right 16 725.438 30.160
#>  incongruent name  left 16 771.000 30.047
#> 
#> == 分散分析表 ==
#>                   要因         SS df         MS       F      p peta2 geta2
#>                  Error  81083.219 15   5405.548                           
#>                  match 108578.000  1 108578.000 254.968 < .001 0.944 0.437
#>            Error:match   6387.750 15    425.850                           
#>                   task 369155.281  1 369155.281 655.114 < .001 0.978 0.725
#>             Error:task   8452.469 15    563.498                           
#>                   hand  11026.125  1  11026.125  22.955 < .001 0.605 0.073
#>             Error:hand   7205.125 15    480.342                           
#>          match × task  53792.000  1  53792.000 112.886 < .001 0.883 0.278
#>       Error:match:task   7147.750 15    476.517                           
#>          match × hand    603.781  1    603.781   0.757   .398 0.048 0.004
#>       Error:match:hand  11964.469 15    797.631                           
#>           task × hand   3321.125  1   3321.125   7.869   .013 0.344 0.023
#>        Error:task:hand   6331.125 15    422.075                           
#>  match × task × hand   4975.031  1   4975.031   6.594   .021 0.305 0.034
#>  Error:match:task:hand  11317.219 15    754.481                           
#> 自由度と p を補正した方法: GG
#> 
#> == 球面性の検定とイプシロン ==
#>           effect statistic    chi df    p    GG    HF    CM    LB
#>           Global     0.085 30.764 27 .305 0.614 0.891 0.847 0.143
#>            match     1.000  0.000  0      1.000 1.000 1.000 1.000
#>             task     1.000  0.000  0      1.000 1.000 1.000 1.000
#>             hand     1.000  0.000  0      1.000 1.000 1.000 1.000
#>       match:task     1.000  0.000  0      1.000 1.000 1.000 1.000
#>       match:hand     1.000  0.000  0      1.000 1.000 1.000 1.000
#>        task:hand     1.000  0.000  0      1.000 1.000 1.000 1.000
#>  match:task:hand     1.000  0.000  0      1.000 1.000 1.000 1.000
#> 
#> == 単純主効果と交互作用の分解 ==
#>         effect                               at         SS df df_error        F
#>          match                      task = read   4761.000  1       15   12.146
#>          match                      task = name 157609.000  1       15  308.795
#>           task                match = congruent  70556.641  1       15  100.679
#>           task              match = incongruent 352390.641  1       15 1038.865
#>           task                     hand = right 151223.766  1       15  304.192
#>           task                      hand = left 221252.641  1       15  452.978
#>           hand                      task = read   1122.250  1       15    2.728
#>           hand                      task = name  13225.000  1       15   26.931
#>  match × task                     hand = right  13024.516  1       15   22.541
#>          match         task = read,hand = right   5151.125  1       15    6.859
#>          match         task = name,hand = right  54367.531  1       15  213.041
#>           task   match = congruent,hand = right  37743.781  1       15   41.167
#>           task match = incongruent,hand = right 126504.500  1       15  800.155
#>  match × task                      hand = left  45742.516  1       15   70.030
#>          match          task = read,hand = left    666.125  1       15    0.913
#>          match          task = name,hand = left 107764.031  1       15  149.902
#>           task    match = congruent,hand = left  32896.125  1       15   83.325
#>           task  match = incongruent,hand = left 234099.031  1       15  313.456
#>  match × hand                      task = read   1056.250  1       15    0.970
#>  match × hand                      task = name   4522.562  1       15    9.753
#>           hand    match = congruent,task = name   1140.031  1       15    2.288
#>           hand  match = incongruent,task = name  16607.531  1       15   36.372
#>   task × hand                match = congruent     83.266  1       15    0.136
#>   task × hand              match = incongruent   8212.891  1       15   14.517
#>           hand  match = incongruent,task = read      0.500  1       15    0.001
#>       p peta2 status
#>    .003 0.447       
#>  < .001 0.954       
#>  < .001 0.870       
#>  < .001 0.986       
#>  < .001 0.953       
#>  < .001 0.968       
#>    .119 0.154       
#>  < .001 0.642       
#>  < .001 0.600       
#>    .019 0.314       
#>  < .001 0.934       
#>  < .001 0.733       
#>  < .001 0.982       
#>  < .001 0.824       
#>    .354 0.057       
#>  < .001 0.909       
#>  < .001 0.847       
#>  < .001 0.954       
#>    .340 0.061       
#>    .007 0.394       
#>    .151 0.132       
#>  < .001 0.708       
#>    .717 0.009       
#>    .002 0.492       
#>    .981 0.000       
#> 下位検定は探索的な分解であり，検定の集まり全体の誤りの率は制御していない． 
#> 
#> == 取り出せる結果 ==
#>  id                                       forms         
#>  desc                                     table,fig     
#>  anova                                    table         
#>  anova/match                              stat,table,fig
#>  anova/task                               stat,table,fig
#>  anova/hand                               stat,table,fig
#>  anova/match:task                         stat,table,fig
#>  anova/match:hand                         stat,table,fig
#>  anova/task:hand                          stat,table,fig
#>  anova/match:task:hand                    stat,table,fig
#>  simple/match@*                           table,fig     
#>  simple/task@*                            table,fig     
#>  simple/hand@*                            table,fig     
#>  simple/match:task@*                      table,fig     
#>  simple/match:hand@*                      table,fig     
#>  simple/task:hand@*                       table,fig     
#>  simple/match@task=read                   stat,table,fig
#>  simple/match@task=name                   stat,table,fig
#>  simple/task@match=congruent              stat,table,fig
#>  simple/task@match=incongruent            stat,table,fig
#>  simple/task@hand=right                   stat,table,fig
#>  simple/task@hand=left                    stat,table,fig
#>  simple/hand@task=read                    stat,table,fig
#>  simple/hand@task=name                    stat,table,fig
#>  simple/match:task@hand=right             stat,table,fig
#>  simple/match@task=read,hand=right        stat,table,fig
#>  simple/match@task=name,hand=right        stat,table,fig
#>  simple/task@match=congruent,hand=right   stat,table,fig
#>  simple/task@match=incongruent,hand=right stat,table,fig
#>  simple/match:task@hand=left              stat,table,fig
#>  simple/match@task=read,hand=left         stat,table,fig
#>  simple/match@task=name,hand=left         stat,table,fig
#>  simple/task@match=congruent,hand=left    stat,table,fig
#>  simple/task@match=incongruent,hand=left  stat,table,fig
#>  simple/match:hand@task=read              stat,table,fig
#>  simple/match:hand@task=name              stat,table,fig
#>  simple/hand@match=congruent,task=name    stat,table,fig
#>  simple/hand@match=incongruent,task=name  stat,table,fig
#>  simple/task:hand@match=congruent         stat,table,fig
#>  simple/task:hand@match=incongruent       stat,table,fig
#>  simple/hand@match=incongruent,task=read  stat,table,fig
#>  diff/match                               stat          
#>  diff/task                                stat          
#>  diff/hand                                stat          
#>  diff/match@task=read                     stat          
#>  diff/match@task=name                     stat          
#>  diff/task@match=congruent                stat          
#>  diff/task@match=incongruent              stat          
#>  diff/task@hand=right                     stat          
#>  diff/task@hand=left                      stat          
#>  diff/hand@task=read                      stat          
#>  diff/hand@task=name                      stat          
#>  diff/match@task=read,hand=right          stat          
#>  diff/match@task=name,hand=right          stat          
#>  diff/task@match=congruent,hand=right     stat          
#>  diff/task@match=incongruent,hand=right   stat          
#>  diff/match@task=read,hand=left           stat          
#>  diff/match@task=name,hand=left           stat          
#>  diff/task@match=congruent,hand=left      stat          
#>  diff/task@match=incongruent,hand=left    stat          
#>  diff/hand@match=congruent,task=name      stat          
#>  diff/hand@match=incongruent,task=name    stat          
#>  diff/hand@match=incongruent,task=read    stat
```

1.  **分散分析表**: `match × task × hand`（3
    要因の交互作用）が有意です．
2.  **球面性**: この例は 3 つの要因がすべて 2
    水準なので，球面性の補正は要りません（各効果の行のイプシロンがすべて
    1．1 行目の `Global` は被験者内の条件全体についての参考の検定）．
3.  **単純主効果と交互作用の分解**:
    - `match × task` の行（`at` が
      `hand = right`・`hand = left`）が単純交互作用です．どちらの手でも有意で，左手のほうが大きく出ています．3
      次の交互作用は，この大きさの違いを表しています．
    - その下の `match` の行（`at` が `task = read,hand = left`
      など）が単純単純主効果です．左手で音読するときだけ，一致・不一致の差が有意でありません．
4.  **多重比較**: どの要因も 2
    水準なので，多重比較は要りません（単純単純主効果がそのまま 2
    つの条件の比較になります）．

## 4. 論文に書く

### 何を書くか

**方法**（分析の節）に書くこと:

- 計画: 一致（2 水準）× 課題（2 水準）× 手（2 水準）の 3
  要因被験者内計画であること．
- 球面性の補正の方法（anovaflow の既定は
  Greenhouse-Geisser）．この例はすべて 2 水準なので補正は効きませんが，3
  水準以上の要因があれば書きます．
- 多重比較をしたなら，その調整の方法（anovaflow の既定は Shaffer
  の方法）と有意水準．
- 使ったソフトウェアとその版（R と anovaflow）．

**結果**に書くこと:

1.  記述統計:
    条件ごとの平均と標準偏差（表か図．`anovaflow_table(res, "desc")`，`anovaflow_fig(res, "desc")`）．
2.  分散分析: 3 つの主効果・3 つの 2 次の交互作用・3 次の交互作用の **7
    つすべて**の統計量．有意でない効果も書きます．3
    次の交互作用が有意なときの 2
    次の交互作用や主効果も，解釈はしなくても統計量は書いておくのが一般的です．
3.  3
    次の交互作用が有意なら単純交互作用，有意な単純交互作用の中で単純単純主効果．水準が
    2 つの効果は，2 つの平均と差の信頼区間で，向きと大きさを示します．
4.  統計値は *F*（自由度 1，自由度
    2）・*MS*<sub>e</sub>・*p*・効果量（*η*<sub>p</sub>²）．

本文には全部の数値を並べず，分散分析表と記述統計の表を付けて，本文では大事な効果を述べる形もよく使われます．球面性の検定の値や，分散分析表の
`Global` の行は，書かないことが多いです．

### 数値の取り出し方

``` r

anovaflow_stat(res, "anova/match:task:hand")
#> [1] "*F*(1, 15) = 6.59, *MS*~e~ = 754.48, *p* = .021, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/match:task@hand=right")
#> [1] "*F*(1, 15) = 22.54, *MS*~e~ = 577.82, *p* < .001, *η*~p~^2^ = .60"
anovaflow_stat(res, "simple/match@task=read,hand=right")
#> [1] "*F*(1, 15) = 6.86, *MS*~e~ = 750.99, *p* = .019, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/match@task=read,hand=left")
#> [1] "*F*(1, 15) = 0.91, *MS*~e~ = 729.39, *p* = .354, *η*~p~^2^ = .06"
anovaflow_stat(res, "desc/match=incongruent,task=read,hand=right")
#> [1] "*M* = 599.69, *SD* = 36.05"
anovaflow_stat(res, "diff/match@task=read,hand=right/incongruent-congruent")
#> [1] "*M*~diff~ = 25.38, 95% CI [4.72, 46.03]"
```

| ID の形 | 出るもの |
|----|----|
| `desc/match=incongruent,task=read,hand=right` | その条件の平均と標準偏差．書かない要因は，人ごとにならします（`desc/match=incongruent` なら不一致の 4 条件の平均） |
| `diff/match@task=read,hand=right` | 2 水準の効果の平均の差と 95% 信頼区間．差は「前の水準 − 後の水準」で，`/incongruent-congruent` を付けると向きを逆にできます．一覧は `anovaflow_list(res)` |

`diff/` の信頼区間は，その効果の *F*
検定と同じ誤差と自由度から求めています．このため，区間が 0
を含まないことと *p* \< .05 は必ず一致します．

R Markdown で書くなら，本文の中に
`` `r anovaflow_stat(res, "anova/match:task:hand")` ``
と書けば数値が入ります．手で写さないので，写し間違いが起きません．

### 書き方の例

**方法**

> 反応時間について，一致（一致・不一致）× 課題（音読・色名）×
> 手（右・左）の 3 要因被験者内計画の分散分析を行った．有意水準は 5%
> とした．分析には R（バージョン 4.5.1）と anovaflow（バージョン
> 0.9.1）を用いた．

**結果**

> 各条件の反応時間の平均と標準偏差を表 1 に示す．分散分析の結果，3
> 要因の交互作用が有意であった（*F*(1, 15) = 6.59, *MS*<sub>e</sub> = 754.48,
> *p* = .021, *η*<sub>p</sub>² = .31）．一致の主効果（*F*(1, 15) = 254.97,
> *MS*<sub>e</sub> = 425.85, *p* \< .001, *η*<sub>p</sub>² = .94），課題の主効果（*F*(1,
> 15) = 655.11, *MS*<sub>e</sub> = 563.50, *p* \< .001, *η*<sub>p</sub>² =
> .98），手の主効果（*F*(1, 15) = 22.95, *MS*<sub>e</sub> = 480.34, *p* \< .001,
> *η*<sub>p</sub>² = .60），一致と課題の交互作用（*F*(1, 15) = 112.89, *MS*<sub>e</sub>
> = 476.52, *p* \< .001, *η*<sub>p</sub>² = .88），課題と手の交互作用（*F*(1,
> 15) = 7.87, *MS*<sub>e</sub> = 422.08, *p* = .013, *η*<sub>p</sub>² =
> .34）も有意であった．一致と手の交互作用は有意でなかった（*F*(1, 15) =
> 0.76, *MS*<sub>e</sub> = 797.63, *p* = .398, *η*<sub>p</sub>² = .05）．3
> 要因の交互作用が有意であったため，手ごとに一致と課題の単純交互作用を検定した．
>
> 単純交互作用は，右手（*F*(1, 15) = 22.54, *MS*<sub>e</sub> = 577.82, *p* \<
> .001, *η*<sub>p</sub>² = .60）でも左手（*F*(1, 15) = 70.03, *MS*<sub>e</sub> = 653.18,
> *p* \< .001, *η*<sub>p</sub>² =
> .82）でも有意であり，左手のほうが大きかった．そこで手と課題の組み合わせごとに，一致の単純単純主効果を検定した．色名課題では，右手（*F*(1,
> 15) = 213.04, *MS*<sub>e</sub> = 255.20, *p* \< .001, *η*<sub>p</sub>² =
> .93）でも左手（*F*(1, 15) = 149.90, *MS*<sub>e</sub> = 718.90, *p* \< .001,
> *η*<sub>p</sub>² =
> .91）でも一致の効果が有意であった．音読課題では，右手では有意であった（*F*(1,
> 15) = 6.86, *MS*<sub>e</sub> = 750.99, *p* = .019, *η*<sub>p</sub>² =
> .31）が，左手では有意でなかった（*F*(1, 15) = 0.91, *MS*<sub>e</sub> = 729.39,
> *p* = .354, *η*<sub>p</sub>² = .06）．
>
> 右手の音読課題では，不一致の反応時間（*M* = 599.69, *SD* =
> 36.05）が一致（*M* = 574.31, *SD* = 34.18）より長かった（*M*<sub>diff</sub> =
> 25.38, 95% CI \[4.72, 46.03\]）．

最後の段落は，水準が 2
つの効果の向きと大きさの書き方の例です．多重比較の代わりに，2
つの平均と差の信頼区間を添えています．

## 5. 表と図

``` r

anovaflow_table(res, "desc")
```

![match・task・handごとのrtの平均値と標準偏差（N = 16）](design-3w_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc", fig_x = task, fig_trace = match, fig_panel = hand, error = "cind")
```

![課題ごとの反応時間の平均を，一致・不一致で線を分け，手ごとにパネルを分けた図．](design-3w_files/figure-html/unnamed-chunk-8-1.png)

## 自分のデータで使うとき

列の名前を「要因1の水準_要因2の水準_要因3の水準」にそろえておきます．

``` r

res <- anovaflow(mydata, dv = 従属変数の名前, within = -番号の列, id = 番号の列,
                within_names = c("要因1の名前", "要因2の名前", "要因3の名前"))
```

番号の列のほかにも列がある（年齢など）ときは，`-id` ではなく
`within = 最初の列:最後の列` のように条件の列だけを選んでください．
