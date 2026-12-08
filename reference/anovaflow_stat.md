# Statistic for inline reporting

Returns an APA-style string such as F(1, 58) = 4.21, p = .045 with
partial eta squared, written in Pandoc Markdown (italic symbols,
subscripts and superscripts).

## Usage

``` r
anovaflow_stat(
  res,
  id = NULL,
  dv = NULL,
  effect = NULL,
  at = NULL,
  pair = NULL,
  es = c("peta2", "geta2", "eta2", "none"),
  style = c("markdown", "unicode"),
  mse = getOption("anovaflow.mse", TRUE)
)
```

## Arguments

- res:

  An `anovaflow` object.

- id:

  A result ID from
  [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md).
  Alternatively give `effect`, `at` and `pair`.

- dv, effect, at, pair:

  The result by structure, e.g.
  `effect = "time", at = list(group = "ctrl"), pair = c("pre", "post")`.

- es:

  Effect size: `"peta2"` (default), `"geta2"`, `"eta2"` or `"none"`.

- style:

  `"markdown"` (default) or `"unicode"`.

- mse:

  Add the mean square of the error term (*MS*e = error SS / error df, as
  in the ANOVA table) after *F*, as is common in Japanese journals
  (default). The default can be changed with
  `options(anovaflow.mse = FALSE)`. Ignored for multiple comparisons.

## Value

A character string.

## Details

Two more kinds of ID give the numbers that go with an effect of two
levels, which has no multiple comparisons:

- `"desc/group=training,time=post"`: the mean and SD of a condition (*M*
  = 12.68, *SD* = 1.93). Factors not written are averaged within each
  participant.

- `"diff/group@time=post"` (listed by
  [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md)):
  the difference between the two means (first level minus second; add
  `"/control-training"` to reverse it) and its 95% confidence interval.
  The means are unweighted means of the cells, and the interval uses the
  error term and degrees of freedom of the F test of the effect, so it
  excludes 0 exactly when p \< .05.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/time@group=training")
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
anovaflow_stat(res, effect = "time", at = list(group = "training"), style = "unicode")
#> [1] "F(1.76, 19.35) = 26.14, MSe = 1.44, p < .001, ηp² = .70"
```
