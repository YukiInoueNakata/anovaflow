# 表示の名前を変える（ラベル辞書）

## 何ができるか

データの列の名前や水準の名前は，`group`・`control`
のような半角の英数字にしておくのが安全です．でも，論文の表や図には「群」「統制群」のように書きたいことがあります．

**ラベル辞書**を渡すと，表と図に出る名前だけを付け替えられます．付け替えられるのは次の
3 つです．

- 要因の名前（例 `group` → 群）
- 水準の名前（例 `control` → 統制群）
- 従属変数の名前（例 `score` → 得点）

数値と ID
は変わりません．`anovaflow_stat(res, "simple/time@group=training")`
のように，ID は元の名前のまま書きます．

``` r

library(anovaflow)
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

辞書の渡し方は 3 通りあります．どれも結果は同じです．

| 方法 | 向いているとき |
|----|----|
| A. R の中にリストで書く | 名前が少ないとき．R のコードだけで完結させたいとき |
| B. CSV に書いて渡す | 名前が多いとき．Excel で一覧を見ながら書きたいとき |
| C. 表（データフレーム）で渡す | 別のファイル（Excel など）から読み込んだ表を使うとき |

## A. R の中にリストで書く

``` r

lab <- list(
  group = list(name = "群", levels = c(control = "統制群", training = "訓練群")),
  time  = list(name = "時期", levels = c(pre = "事前", post = "事後", follow = "追跡")),
  score = list(dv = "得点")
)
res_ja <- anovaflow_relabel(res, lab)
anovaflow_table(res_ja, "desc")
```

![群・時期ごとの得点の平均値と標準偏差（N = 24）](labels_files/tables/table-1.svg)

``` r

anovaflow_fig(res_ja, "desc")
```

![時期ごとの得点の平均を，群で線を分けて示した図．軸と凡例が日本語．](labels_files/figure-html/unnamed-chunk-3-1.png)

書き方の決まり:

- 1 つの要因につき
  `要因の元の名前 = list(name = "表示する名前", levels = c(元の水準 = "表示する水準", ...))`
  と書きます．
- 従属変数は `従属変数の元の名前 = list(dv = "表示する名前")`
  と書きます．
- 要因の名前だけ変えるなら `group = "群"` と短く書けます．
- 書かなかった要因・水準は，元の名前のまま出ます．
- `anovaflow_relabel(res, lab)`
  は，ラベルを付けた新しい結果を返します．ここでは `res_ja`
  という名前で受け取りました（`res` に上書きしても構いません）．

分析と同時に付けるなら，[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
に `labels = lab` を足します．

``` r

res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time", labels = lab)
```

## B. CSV に書いて渡す

### 1. ひな形を書き出す

``` r

anovaflow_label_template(res, "labels.csv")
```

作業フォルダに `labels.csv`
ができます．すべての要因・水準・従属変数が並んでいて，`label`
の列には今の名前が入っています．中身は次の表と同じです．

``` r

anovaflow_label_template(res)
#>     kind factor    level    label
#> 1     dv  score             score
#> 2 factor  group             group
#> 3  level  group  control  control
#> 4  level  group training training
#> 5 factor   time              time
#> 6  level   time      pre      pre
#> 7  level   time     post     post
#> 8  level   time   follow   follow
```

| 列       | 意味                                                            |
|----------|-----------------------------------------------------------------|
| `kind`   | 何の名前か．`dv`（従属変数），`factor`（要因），`level`（水準） |
| `factor` | 元の要因の名前（`dv` の行は従属変数の名前）                     |
| `level`  | 元の水準の名前（`level` の行だけ）                              |
| `label`  | 表示する名前．**ここだけを書き換えます**                        |

### 2. Excel で `label` の列を書き換える

`labels.csv` を Excel で開き，`label` の列だけを書き換えます（例:
`control` の行の `label` を「統制群」に）．`kind`・`factor`・`level`
の列は変えないでください．

保存するときは，「CSV
UTF-8（コンマ区切り）」を選ぶのがお勧めです．ふつうの「CSV（コンマ区切り）」で保存しても読めます．

### 3. 読み込む

``` r

res_ja <- anovaflow_relabel(res, "labels.csv")
```

辞書に書いた名前がデータに無い（綴りの違いなど），水準の名前が抜けている，2
つの水準に同じ名前を付けた，といったときは警告で知らせます．分析の前に
`anovaflow_check(..., labels = "labels.csv")` で確かめることもできます．

## C. 表（データフレーム）で渡す

CSV と同じ 4
つの列（`kind`・`factor`・`level`・`label`）を持つ表なら，そのまま渡せます．Excel
のファイルに辞書を書いたときなどに使います．

``` r

tab <- data.frame(
  kind   = c("factor", "level", "level"),
  factor = c("group", "group", "group"),
  level  = c("", "control", "training"),
  label  = c("群", "統制群", "訓練群")
)
res_g <- anovaflow_relabel(res, tab)
anovaflow_table(res_g, "anova")
```

![scoreの分散分析表（N = 24）](labels_files/tables/table-2.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                         |             |       |         |          |
|-------------------------------|-------------|-------|---------|----------|
| scoreの分散分析表（*N* = 24） |             |       |         |          |
| 要因                          | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| 群                            | 1, 22       | 5.91  | .024    | .21      |
| time                          | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| 群 × time                     | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

``` r

tab <- readxl::read_excel("labels.xlsx")   # Excel のファイルから読むとき
res_g <- anovaflow_relabel(res, tab)
```

## 英語の論文のとき

ラベルは日本語に限りません．英語の論文なら，`training` を `Training`
に，`pre` を `Pretest`
にするといった使い方ができます．表・図の見出しなどの言語（「記述統計」か
“Descriptive Statistics” か）は，ラベルではなく `lang`
で決まります（[よくある質問](https://yukiinouenakata.github.io/anovaflow/articles/faq.md)）．
