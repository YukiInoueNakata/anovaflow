# よくある質問

このページの例は，次の結果 `res` を使います（[2
要因の混合計画](https://yukiinouenakata.github.io/anovaflow/articles/design-2m.md)の例）．

``` r

library(anovaflow)
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

[`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md)
が返す表は gt
の表，[`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md)
が返す図は ggplot の図です．どちらも，後ろに関数を足して直せます（図は
`+`，表は `|>`）．直したものは
[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md)
でそのまま保存できます．

## 表について

### 表のタイトルを変えたい・消したい

``` r

anovaflow_table(res, "anova", title = "得点の分散分析表")
```

![得点の分散分析表（N = 24）](faq_files/tables/table-1.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                        |             |       |         |          |
|------------------------------|-------------|-------|---------|----------|
| 得点の分散分析表（*N* = 24） |             |       |         |          |
| 要因                         | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| group                        | 1, 22       | 5.91  | .024    | .21      |
| time                         | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| group × time                 | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

- `title = "..."`: タイトルを差し替える
- `title = FALSE`: タイトルを消す
- `title_n = FALSE`: タイトルの後ろの (*N* = 24) だけを消す

### 「Table」の行を「Table 2」にしたい・消したい

``` r

anovaflow_table(res, "desc", number = 2)
```

![group・timeごとのscoreの平均値と標準偏差（N = 24）](faq_files/tables/table-2.svg)

`number = FALSE` で消えます．いつも消すなら，最初に
`options(anovaflow.number = FALSE)` を実行しておきます．

### 小数の桁を変えたい

``` r

anovaflow_table(res, "desc", digits = 1)
```

![group・timeごとのscoreの平均値と標準偏差（N = 24）](faq_files/tables/table-3.svg)

### SD を平均の下に置きたい・1 つのセルに入れたい

`stats = "stack"` で SD を平均の下の行に括弧付きで，`stats = "cell"`
で「10.27 (1.80)」のように 1 つのセルに入れます．列が多くて Word
の横幅に収まらないときにも使えます．

``` r

anovaflow_table(res, "desc", stats = "cell")
```

![group・timeごとのscoreの平均値と標準偏差（N = 24）](faq_files/tables/table-4.svg)

### 行と列に置く要因を入れ替えたい

``` r

anovaflow_table(res, "desc", table_rows = time, table_cols = group)
```

![group・timeごとのscoreの平均値と標準偏差（N = 24）](faq_files/tables/table-5.svg)

既定では，被験者間の要因が行，被験者内の要因が列です．

### 左上の見出し（「要因」など）を変えたい

``` r

anovaflow_table(res, "anova", stub_label = "変動因")
```

![scoreの分散分析表（N = 24）](faq_files/tables/table-6.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                         |             |       |         |          |
|-------------------------------|-------------|-------|---------|----------|
| scoreの分散分析表（*N* = 24） |             |       |         |          |
| 変動因                        | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| group                         | 1, 22       | 5.91  | .024    | .21      |
| time                          | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| group × time                  | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

### 罫線を APA の見本どおり（すべて同じ細さ）にしたい

`style = "apa"` です．既定の `"jpa"`
は日本心理学会の手びきの見本どおり，一番上の線だけ太くします．

### (n = 12) を消したい

`anovaflow_table(res, "desc", show_n = FALSE)` です．図も
`anovaflow_fig(res, "desc", show_n = FALSE)` で消えます．

### 表に注を足したい

``` r

anovaflow_table(res, "anova") |>
  gt::tab_source_note("注）自由度は Greenhouse-Geisser の方法で補正した．")
```

![scoreの分散分析表（N = 24）](faq_files/tables/table-7.svg)

<details>
<summary>表の中身（文字）</summary>

| Table |  |  |  |  |
|----|----|----|----|----|
| scoreの分散分析表（*N* = 24） |  |  |  |  |
| 要因 | *df* | *F* | *p* | *η*<sub>p</sub>² |
| group | 1, 22 | 5.91 | .024 | .21 |
| time | 1.73, 38.15 | 16.04 | \< .001 | .42 |
| group × time | 1.73, 38.15 | 9.99 | \< .001 | .31 |
| 注）自由度は Greenhouse-Geisser の方法で補正した． |  |  |  |  |

</details>

## 図について

### 図にタイトルを付けたい・軸の名前を変えたい

``` r

anovaflow_fig(res, "desc") +
  ggplot2::labs(title = "得点の変化", y = "得点（点）", x = "時期")
```

![タイトルと縦軸の名前を付けた，時期ごとの得点の平均の図．](faq_files/figure-html/unnamed-chunk-9-1.png)

要因名・水準名を日本語にするなら，ラベル辞書のほうが表と図の両方に効くので便利です（[表示の名前を変える](https://yukiinouenakata.github.io/anovaflow/articles/labels.md)）．

### 縦軸の範囲を決めたい（尺度の範囲にしたい）

``` r

anovaflow_fig(res, "desc", y_range = c(0, 20))
```

![縦軸を 0 から 20
にした，時期ごとの得点の平均の図．](faq_files/figure-html/unnamed-chunk-10-1.png)

`y_range` に尺度の範囲（例: 7 件法なら
`c(1, 7)`）を書くと，縦軸がその範囲になります．

- `anovaflow(..., y_range = c(1, 7))`
  と分析のときに書けば，すべての図（[`anovaflow_report()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_report.md)・[`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md)
  の図も）に効きます．
- 範囲を超えるエラーバーは，範囲の端で切ります．天井効果・床効果のときに，ありえない値までバーが伸びないようにするためです．
- 図の注に，範囲と，実際の得点の最小値・最大値が入ります．
- 多重比較の線と星は，範囲の上に描きます．目盛りは範囲の中だけに打ちます．

範囲を決めずに見た目だけを変えるなら，`anovaflow_fig(res, "desc") + ggplot2::coord_cartesian(ylim = c(0, 20))`
でもできます（`scale_y_continuous(limits = …)`
は範囲の外にかかるエラーバーが消えるので避けます）．

### 水準が 2 つの効果は，どう報告すればよいか

水準が 2 つなら，主効果や単純主効果が有意な時点で「2
つの平均に差がある」ことが分かるので，多重比較は要りません．2
つの平均と，差の 95% 信頼区間を添えて，向きと大きさを書きます．

> 事後では，訓練群（*M* = 12.68, *SD* = 1.93）の得点が統制群（*M* =
> 10.27, *SD* = 1.80）より高かった（*F*(1, 22) = 10.00, *MS*<sub>e</sub> = 3.48,
> *p* = .005, *η*<sub>p</sub>² = .31; *M*<sub>diff</sub> = 2.41, 95% CI \[0.83,
> 3.99\]）．

数値は `anovaflow_stat(res, "desc/…")` と
`anovaflow_stat(res, "diff/…")`
で取り出せます（「[結果を本文・表・図にする](https://yukiinouenakata.github.io/anovaflow/articles/results.md)」）．

### 横軸と線（凡例）を入れ替えたい

``` r

anovaflow_fig(res, "desc", fig_x = group, fig_trace = time)
```

![群ごとの得点の平均を，時期で線を分けて示した図．](faq_files/figure-html/unnamed-chunk-11-1.png)

`fig_panel =` でパネル（小さな図）に分ける要因も選べます．

### 図の形（折れ線・棒グラフ・箱ひげ図）を変えたい

既定では，横軸が被験者間の要因（別々のグループ）なら棒グラフ，被験者内の要因（同じ人の条件）なら折れ線になります．別々のグループを線でつなぐと，続いた量のように見えるためです．

`type = "bar"`（棒グラフ），`type = "box"`（箱ひげ図），`type = "violin"`（バイオリンプロット）です．`points = TRUE`
で一人ひとりの値を重ねられます．

``` r

anovaflow_fig(res, "desc", type = "bar")
```

![時期ごとの得点の平均の棒グラフ．](faq_files/figure-html/unnamed-chunk-12-1.png)

### エラーバーを標準誤差や信頼区間にしたい

`error = "se"`（標準誤差），`error = "ci"`（95%
信頼区間），`error = "cind"`（差分調整した正規化信頼区間）です．被験者内の条件を比べる図には
`"cind"` がお勧めです．

### 多重比較の図の線と星を消したい

`anovaflow_fig(res, "mc/time@group=training", sig_lines = FALSE)` です．

### 凡例を下に置きたい・文字を大きくしたい

``` r

anovaflow_fig(res, "desc") +
  ggplot2::theme(legend.position = "bottom", text = ggplot2::element_text(size = 14))
```

![凡例を下に置き，文字を大きくした図．](faq_files/figure-html/unnamed-chunk-13-1.png)

### 図の大きさを変えて保存したい

``` r

anovaflow_save(res, "desc", "desc.png", width = 6, height = 4)   # 単位はインチ
```

### Word に貼った図を直したい

[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md)
で Word（.docx）に保存した図は，Word の中で図を右クリック
→「図形に変換」を選ぶと，線や文字を 1 つずつ直せます（Microsoft
365・Office 2016 以降．svglite パッケージが要ります）．

## 本文の統計値について

### MSe を外したい

`anovaflow_stat(res, "anova/time", mse = FALSE)` です．いつも外すなら
`options(anovaflow.mse = FALSE)` を最初に実行します．

### 一般化 η² を書きたい

``` r

anovaflow_stat(res, "anova/group:time", es = "geta2")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~G~^2^ = .11"
```

性別や年齢のような，操作していない（測っただけの）要因があるときは，分析のときに
`measured = sex` のように指定します．一般化 η² の計算に使われます．

### R Markdown を使わずに Word に貼りたい

`style = "unicode"` にすると，斜体の記号などを使わない文字になります．

``` r

anovaflow_stat(res, "anova/group:time", style = "unicode")
#> [1] "F(1.73, 38.15) = 9.99, MSe = 1.48, p < .001, ηp² = .31"
```

### どんな ID があるか分からない

`anovaflow_list(res)` で一覧が出ます．`res`
を表示したときの最後にも出ます．ID
の読み方は「[結果を本文・表・図にする](https://yukiinouenakata.github.io/anovaflow/articles/results.md)」．

## 分析の設定について

### 交互作用が有意でないのに，単純主効果も見たい

下位検定は，*p* が `post_alpha`（既定
.05）より小さい効果だけで行います．すべての効果で行うなら
`post_alpha = 1` にします．

``` r

res_all <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                    within_names = "time", post_alpha = 1)
```

### 下位検定の基準や球面性の扱いを変えたい

``` r

res2 <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                  within_names = "time", post_alpha = .10, sphericity = "none", sph_test = "mendoza")
```

| 引数 | 既定 | ほかの選び方の例 |
|----|----|----|
| `post_alpha`（下位検定に進む基準） | .05 | .10 |
| `sphericity`（球面性の補正） | `"gg"`（いつも Greenhouse-Geisser） | `"none"`（補正しない） |
| `sph_test`（球面性の検定） | `"mauchly"` | `"mendoza"`（Mendoza の多標本の検定） |

### 自由度が 1.73 のような小数になっている

被験者内の要因の水準が 3
つ以上あると，球面性の補正（Greenhouse-Geisser）で自由度を小さくします．そのため小数になります．論文にも小数のまま書き，補正の方法を書き添えます．補正しないなら
`sphericity = "none"` です．

### 多重比較の方法を変えたい

`posthoc = "holm"`（Holm），`"bonferroni"`（Bonferroni），`"none"`（調整しない）です．既定は
Shaffer の方法です．

### 平方和のタイプを変えたい

既定はタイプ III です．`type = 2` でタイプ II
になります．各セルの人数が同じなら，どちらでも同じ結果です．

### 群の分散がそろっていないかもしれない

`check = TRUE`
にすると，前提（等分散性・球面性）の確認の結果を表示し，等分散性の検定（Brown-Forsythe）が
*p* \< .05 なら Welch 型の多重比較にします．

## データとエラーについて

### 「数値に変えられない値」と言われた

得点の列に，数字として読めない値（全角の数字，「欠席」などの文字，`1,234`
のようなカンマ）があります．[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
で場所を確かめて，元のデータを直してください．既定では，そうした値は欠損として扱い，警告で知らせます．止めたいときは
`non_numeric = "stop"` です．

### 「セルの人数が少ない」と言われて止まる

被験者間の組み合わせ（セル）に 1
人以下しかいないと止まります．[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
の「被験者間のセルの人数」で確かめてください．続けたいときは
`small_cell = "warn"` で警告だけにできます．

### 欠損のある人はどう扱われるか

ある従属変数の値が 1
つでも欠けている人は，その従属変数の分析から除きます．除いた人は
`res$results$score$excluded` で見られます（`score`
の所は従属変数の名前）．

### 表や図を英語で出したい

``` r

res_en <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                   within_names = "time", lang = "en")
```

R を起動するたびに英語にするなら `options(anovaflow.lang = "en")`
を最初に実行します．

### エラーの文を日本語（英語）にしたい

エラーと警告の文は，R
の言語の設定に従います．`Sys.setenv(LANGUAGE = "ja")`
で日本語，`Sys.setenv(LANGUAGE = "en")` で英語になります．

### 論文に anovaflow を使ったことを書きたい

`citation("anovaflow")` で，引用の書き方が出ます．使ったバージョンは
`packageVersion("anovaflow")` で分かります．
