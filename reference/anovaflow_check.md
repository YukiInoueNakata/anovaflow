# Check the input before the analysis

Takes the same arguments as
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
and reports the design, the mapping of columns to conditions, the values
of the factors with counts, the values of the dependent variable,
converted values, excluded participants and the number of participants
per between-subjects cell. Problems that would stop
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
are reported instead of raised.

## Usage

``` r
anovaflow_check(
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
  min_n = 2,
  small_cell = c("stop", "warn"),
  na_strings = character(0),
  decimal_mark = ".",
  big_mark = "",
  non_numeric = c("missing", "stop"),
  labels = NULL,
  show_all = FALSE,
  lang = NULL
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
  `within1`, `within2`, ... with a message; `anovaflow_check()` shows
  the call to paste with your own names.

- names_sep, names_pattern, columns, within_levels:

  How wide column names map to within-subject levels: a separator
  (default `"_"`), a regular expression with one group per factor, a
  table of columns and levels, or the order of levels.

- min_n, small_cell:

  Smallest acceptable between-subjects cell and what to do below it.

- na_strings, decimal_mark, big_mark:

  Conversion of character values of the dependent variable.

- non_numeric, labels:

  As in
  [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md):
  with `non_numeric = "stop"`, values that could not be read as numbers
  are reported as a problem; `labels` is checked against the data.

- show_all:

  If `TRUE`, also show the frequency table of the dependent variable.

- lang:

  Language of printed output: `"ja"` or `"en"`.

## Value

An object of class `anovaflow_check` (printed).

## Examples

``` r
anovaflow_check(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
          within_names = "time")
#> 
#> == 計画 ==
#> 被験者間: group
#> 被験者内: time
#> 従属変数: score
#> N: 24
#> 
#> == 列と条件の対応 ==
#>  column   time    dv
#>     pre    pre score
#>    post   post score
#>  follow follow score
#> 
#> == 要因の値（人数つき） ==
#> group: control (12), training (12)
#> time: pre (24), post (24), follow (24)
#> 
#> == 従属変数の値 ==
#> score: range  5.5 - 16.3, distinct 53, NA 0
#> 
#> == 被験者間のセルの人数 (score) ==
#>     group  n
#>   control 12
#>  training 12
#> 
#> == 注意 ==
#> 問題は見つからなかった． 
```
