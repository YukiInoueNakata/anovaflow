# Example data: between-subjects design (fictitious)

A data set with one row per participant and three between-subjects
factors: teaching `method`, `feedback` and `grade`. Used in the examples
of one-, two- and three-way between-subjects designs. Made with
`data-raw/make_examples_design.R`.

## 使用法

``` r
anovaflow_between
```

## 形式

A data frame with 72 rows and 5 columns:

- id:

  Participant ID.

- method:

  Teaching method: `lecture`, `discussion` or `self` (self-study).

- feedback:

  Feedback on the exercises: `no` or `yes`.

- grade:

  Year of study: `first` or `second`.

- score:

  Test score.

## 例

``` r
res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback))
anovaflow_stat(res, "anova/method:feedback")
#> [1] "*F*(2, 66) = 10.69, *MS*~e~ = 25.18, *p* < .001, *η*~p~^2^ = .24"
```
