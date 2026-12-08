# Figure of a result

Plots means with error bars for a result ID from
[`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md):
the whole design (`"desc"`), an effect (`"anova/group:time"`), simple
effects (`"simple/time@*"`, `"simple/time@group=ctrl"`) or the means
compared in multiple comparisons.

## Usage

``` r
anovaflow_fig(
  res,
  id = "desc",
  dv = NULL,
  effect = NULL,
  at = NULL,
  error = c("sd", "se", "ci", "cin", "cind"),
  type = c("auto", "line", "bar", "box", "violin"),
  fig_x = NULL,
  fig_trace = NULL,
  fig_panel = NULL,
  show_n = TRUE,
  points = FALSE,
  sig_lines = TRUE,
  y_range = res$settings$y_range
)
```

## Arguments

- res:

  An `anovaflow` object.

- id:

  A result ID from
  [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md).
  Alternatively give `effect`, `at` and `pair`.

- dv, effect, at:

  The result by structure (see
  [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md)).

- error:

  Error bars: `"sd"` (default), `"se"`, `"ci"` (95% CI), `"cin"`
  (Cousineau-Morey normalized CI) or `"cind"` (difference-adjusted
  normalized CI; Baguley, 2012).

- type:

  `"auto"` (default), `"line"`, `"bar"`, `"box"` (box plot) or
  `"violin"`. `"auto"` draws a bar chart when the x axis is a
  between-subjects factor (separate groups, which a line would suggest
  are continuous) and a line graph when it is a within-subjects factor.
  Box and violin plots show participants' scores (averaged over omitted
  within-subject factors) with the mean as a diamond.

- fig_x, fig_trace, fig_panel:

  Factors for the x axis, the lines and the panels (bare names or
  strings).

- show_n:

  Show (n = ...) under between-subjects conditions.

- points:

  Overlay participants' scores.

- sig_lines:

  For multiple comparisons of one factor, draw lines with asterisks
  between pairs whose adjusted p is below .05 (\* p \< .05, \*\* p \<
  .01, \*\*\* p \< .001).

- y_range:

  The range of the scale, e.g. `c(1, 7)`, used as the y axis. Error bars
  beyond the range are cut at its ends, and the note gives the range and
  the observed minimum and maximum. Lines for significant pairs are
  drawn above the range. The default is the `y_range` given to
  [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md);
  `NULL` lets the axis follow the data.

## Value

A ggplot object, or a list of them when some factors are split into
separate figures.

## Details

With several dependent variables, `"desc"` without `dv` (or with two or
more names in `dv`) gives one figure with a panel for each dependent
variable (each with its own y scale). The (n = ...) labels are dropped
when the group sizes differ between dependent variables.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
anovaflow_fig(res, "desc")
#> 被験者内の条件どうしの比較には error = cind（差分調整した正規化信頼区間）が向いている．

anovaflow_fig(res, "desc", error = "cind", points = TRUE)

anovaflow_fig(res, "mc/time@group=training")
```
