# データの形と読み込み

``` r

library(anovaflow)
```

## 1. データの 2 つの形: wide と long

分散分析のデータには，大きく 2 つの形があります．anovaflow
はどちらも受け付け，同じデータなら同じ結果を返します．

- **wide（横長）**: 1 行が 1 人．被験者内の条件（例:
  事前・事後・追跡）が列に並びます．1 人分が 1
  行に収まるので入力と見渡しが楽で，Excel・SPSS と同じ形です．anovaflow
  の既定です．
- **long（縦長）**: 1 行が「1 人 × 1
  条件」．被験者・条件・得点がそれぞれ列になります．条件が増えても列は増えず，tidyverse・ggplot2・afex・混合モデルはこの形を使います（tidy
  なデータとも呼ばれます）．

被験者間の要因だけの計画（1 人を 1 回だけ測る）では，1 行が 1
人なので，wide と long の区別はありません．

### 同じデータを 2 つの形で

例のデータ `anovaflow_example` は wide の形です．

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

同じデータを long の形にすると，次のようになります（1 人が 3
行になります）．

``` r

long <- data.frame(
  id    = rep(anovaflow_example$id, times = 3),
  group = rep(anovaflow_example$group, times = 3),
  time  = rep(c("pre", "post", "follow"), each = nrow(anovaflow_example)),
  score = c(anovaflow_example$pre, anovaflow_example$post, anovaflow_example$follow)
)
head(long[order(long$id), ])
#>     id   group   time score
#> 1  p01 control    pre   6.9
#> 25 p01 control   post   9.0
#> 49 p01 control follow   5.5
#> 2  p02 control    pre  12.8
#> 26 p02 control   post  12.0
#> 50 p02 control follow  11.5
```

tidyr を使うなら
`tidyr::pivot_longer(anovaflow_example, cols = pre:follow, names_to = "time", values_to = "score")`
でも同じ形になります．

wide と long のどちらで渡しても，分析の結果は同じです．

``` r

res_wide <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                     within_names = "time")
res_long <- anovaflow(long, dv = score, between = group, within = time, id = id,
                     format = "long")
anovaflow_stat(res_wide, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_stat(res_long, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
```

### 指定の違い

| 引数 | wide（既定） | long（`format = "long"`） |
|----|----|----|
| `within =` | 被験者内の条件の**列**（例 `pre:follow`） | 被験者内の要因の**列**（例 `time`．要因が 2 つなら `c(word, delay)`） |
| `within_names =` | 列をまとめた要因の名前（例 `"time"`） | 要らない（列の名前が要因の名前になる） |
| `dv =` | 従属変数に付ける**名前**（省くと `y`） | 得点の**列** |
| `id =` | 参加者の番号の列（省いてもよい） | 参加者の番号の列（必須） |

水準の並びは，wide では列の順，long ではデータに出てきた順です．

## 2. 自分のデータを読み込む

### Excel で作るときの決まり

- 1 行目は列の名前にします．列の名前は半角の英数字と `_`
  にしておくと安心です（`id`，`group`，`pre`
  など）．数字で始めないでください．
- 1 行に 1 人（wide）か，1 行に 1 人 × 1 条件（long）にします．
- 欠けた値は空のセルにします．`NA` と書いても構いません．
- 得点のセルには数字だけを入れます．全角の数字・「欠席」などの文字・`1,234`
  のようなカンマは，[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
  が見つけて知らせます．

### CSV を読み込む

Excel で「CSV
UTF-8（コンマ区切り）」の形で保存したら，次のように読み込みます．`mydata`
は自分で付ける名前です．

``` r

mydata <- read.csv("mydata.csv")
```

ファイルは，RStudio の作業フォルダ（Session → Set Working Directory
で選べます）に置くか，`read.csv("C:/Users/.../mydata.csv")`
のように場所を書きます．

日本語の Windows の Excel
で「CSV（コンマ区切り）」で保存したファイルは，文字コードが Shift-JIS
です．日本語が化けるときは次のように読みます．

``` r

mydata <- read.csv("mydata.csv", fileEncoding = "CP932")
```

### Excel のファイルをそのまま読み込む

``` r

install.packages("readxl")   # 最初の 1 回だけ
mydata <- readxl::read_excel("mydata.xlsx", sheet = 1)
```

### 読み込めたかを確かめる

``` r

head(mydata)   # 最初の 6 行
str(mydata)    # 列の名前と種類（数値は num か int，文字は chr）
```

得点の列が
`chr`（文字）になっていたら，どこかに数字でない値が混ざっています．[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
で場所を確かめてください．

## 3. 被験者内の要因が 2 つ以上のとき（wide）

wide のデータでは，列の名前に水準を書いておくと，anovaflow
が要因と水準を読み取ります．

### 列の名前を `_` で区切る（いちばん簡単）

要因が 2 つ（例: 単語の種類 ×
遅延）なら，列の名前を「要因1の水準_要因2の水準」にします．

``` r

names(anovaflow_within2)
#> [1] "id"                 "group"              "concrete_immediate"
#> [4] "concrete_day"       "concrete_week"      "abstract_immediate"
#> [7] "abstract_day"       "abstract_week"
```

``` r

anovaflow(anovaflow_within2, dv = recall, within = concrete_immediate:abstract_week, id = id,
         within_names = c("word", "delay"))
```

`within_names` の 1 つ目が `_` の前，2 つ目が `_`
の後ろの要因の名前です．区切りの文字が `_` でないときは
`names_sep = "."` のように指定します．

### 区切りの無い列の名前: `names_pattern`

列の名前が `b1c1`，`b1c2`，`b2c1`，`b2c2`
のように区切り無しでつながっているときは，正規表現で分け方を書きます．`( )`
で囲んだ部分が，それぞれの要因の水準になります．

``` r

anovaflow(mydata, within = b1c1:b2c2, id = id, within_names = c("B", "C"),
         names_pattern = "(b[0-9])(c[0-9])")
```

### 規則の無い列の名前: `columns`

列の名前に規則が無いとき（例:
`q1`，`q2`，`q3`，`q4`）は，列と水準の対応表を渡します．表は R
の中で作っても，CSV に書いて渡しても構いません．

``` r

tab <- data.frame(column = c("q1", "q2", "q3", "q4"),
                  word   = c("concrete", "concrete", "abstract", "abstract"),
                  delay  = c("immediate", "week", "immediate", "week"))
anovaflow(mydata, within = q1:q4, id = id, within_names = c("word", "delay"), columns = tab)
# CSV に書いたときは columns = "対応表.csv"
```

### 列の並び順で決める: `within_levels`

列が「要因1 の水準ごとに，要因2
の水準を順に」並んでいるなら，水準の名前だけを渡す方法もあります．

``` r

anovaflow(mydata, within = q1:q4, id = id,
         within_levels = list(word = c("concrete", "abstract"), delay = c("immediate", "week")))
```

この場合，`q1` = concrete・immediate，`q2` = concrete・week，`q3` =
abstract・immediate，`q4` = abstract・week
です．どの方法でも，[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
の「列と条件の対応」で必ず確かめてください．

## 4. 従属変数が 2 つ以上のとき

従属変数ごとに同じ分析を繰り返したいときは，`dv =`
に複数の名前を書きます．

- **wide**: 列の名前の頭に従属変数の名前を付けます（例
  `anx_pre`，`anx_post`，`dep_pre`，`dep_post`）．`dv = c(anx, dep)`，`within = anx_pre:dep_post`，`within_names = "time"`
  と書くと，`anx` と `dep` のそれぞれで分析します．
- **long・被験者間だけ**: 得点の列を `dv = c(anx, dep)`
  のように並べます．

結果は従属変数ごとにまとめられ，ID の頭に従属変数の名前が付きます（例
`"anx/anova/group:time"`）．1
つの従属変数で分析できなかったときは，ほかの従属変数の結果を残して知らせます．

## 5. 欠けた値（欠損）があるとき

ある従属変数の値が 1
つでも欠けている人は，その従属変数の分析から除きます（どの人を除いたかをメッセージで知らせます）．除いた人は
`res$results$<従属変数の名前>$excluded` で見られます．
