# Factorial ANOVA with automatic follow-up tests

Runs a between-, within- or mixed-design analysis of variance with
automatic simple-effect tests, decomposition of higher-order
interactions and multiple comparisons, and returns tidy results that can
be listed and extracted by ID.

## Usage

``` r
anovaflow(
  data,
  dv = NULL,
  between = NULL,
  within = NULL,
  id = NULL,
  format = c("wide", "long"),
  within_names = NULL,
  names_sep = "_",
  names_pattern = NULL,
  columns = NULL,
  within_levels = NULL,
  type = 3,
  measured = NULL,
  post_alpha = 0.05,
  posthoc = c("shaffer", "holm", "bonferroni", "none"),
  posthoc_welch = NULL,
  sphericity = "gg",
  sph_test = c("mauchly", "mendoza"),
  sph_alpha = 0.05,
  check = FALSE,
  error_term = c("auto", "subset"),
  min_n = 2,
  small_cell = c("stop", "warn"),
  na_strings = character(0),
  decimal_mark = ".",
  big_mark = "",
  non_numeric = c("missing", "stop"),
  labels = NULL,
  lang = NULL,
  y_range = NULL
)
```

## Arguments

- data:

  A data frame (wide by default; see `format`).

- dv:

  Dependent variable(s). In wide data with within-subject factors this
  is a name (or the name prefixes of the columns when there are several
  dependent variables); otherwise a column. Bare names or strings.

- between:

  Between-subjects factor columns (tidyselect).

- within:

  In wide data, the measurement columns (tidyselect, e.g.
  `b1_c1:b2_c2`); in long data, the within-subject factor columns.

- id:

  Participant ID column. Required for long data; optional for wide data.

- format:

  `"wide"` (default) or `"long"`.

- within_names:

  Names of the within-subject factors (wide data). If omitted, they are
  guessed from the column names (split by `names_sep`) and named
  `within1`, `within2`, ... with a message;
  [`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
  shows the call to paste with your own names.

- names_sep, names_pattern, columns, within_levels:

  How wide column names map to within-subject levels: a separator
  (default `"_"`), a regular expression with one group per factor, a
  table of columns and levels, or the order of levels.

- type:

  Sums of squares: 3 (default) or 2.

- measured:

  Names of measured (not manipulated) factors for generalized eta
  squared (bare names or strings).

- post_alpha:

  Follow-up tests are run for effects with p below this value.

- posthoc:

  Adjustment of multiple comparisons: `"shaffer"`, `"holm"`,
  `"bonferroni"` or `"none"`.

- posthoc_welch:

  Use Welch-type statistics in multiple comparisons. `NULL` follows
  `check`.

- sphericity:

  Sphericity correction: `"gg"` (default; Greenhouse-Geisser for every
  within-subject effect), `"none"`, `"hf"`, `"cm"`, `"lb"` or
  `"auto_gg"` (GG only when the sphericity test has p \< `sph_alpha`).

- sph_test:

  Sphericity test: `"mauchly"` (default) or `"mendoza"` (Mendoza's
  multisample test).

- sph_alpha:

  Threshold of the sphericity test for `sphericity = "auto_gg"` (default
  .05).

- check:

  If `TRUE`, assumptions are shown and acted upon (Welch-type
  comparisons when the Brown-Forsythe test has p \< .05). The sphericity
  correction is set by `sphericity`.

- error_term:

  `"auto"` (overall error in between-only designs) or `"subset"`.

- min_n, small_cell:

  Smallest acceptable between-subjects cell and what to do below it.

- na_strings, decimal_mark, big_mark:

  Conversion of character values of the dependent variable.

- non_numeric:

  Values of the dependent variable that cannot be read as numbers:
  `"missing"` (default; treated as missing with a warning listing them)
  or `"stop"`.

- labels:

  A label dictionary for display (CSV path, data frame with columns
  kind, factor, level and label, or a list). See
  [`anovaflow_label_template()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_label_template.md).

- lang:

  Language of printed output: `"ja"` or `"en"`.

- y_range:

  The range of the scale, e.g. `c(1, 7)` for a 7-point rating. Figures
  use it as the y axis (see
  [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md)).
  The default `NULL` lets the axis follow the data.

## Value

An object of class `anovaflow`.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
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
#>          要因      SS     df     MS      F      p peta2 geta2
#>         group  45.125  1.000 45.125  5.910   .024 0.212 0.162
#>         Error 167.966 22.000  7.635                          
#>          time  47.404  1.734 27.335 16.045 < .001 0.422 0.169
#>  group × time  29.506  1.734 17.015  9.987 < .001 0.312 0.112
#>    Error:time  64.997 44.000  1.477                          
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

# long data
long <- data.frame(id = rep(anovaflow_example$id, 3), group = rep(anovaflow_example$group, 3),
                   time = rep(c("pre", "post", "follow"), each = 24),
                   score = c(anovaflow_example$pre, anovaflow_example$post,
                             anovaflow_example$follow))
res2 <- anovaflow(long, dv = score, between = group, within = time, id = id, format = "long")
```
