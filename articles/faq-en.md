# Frequently asked questions

The examples on this page use the following results `res` (the example
of [the two-factor mixed
design](https://yukiinouenakata.github.io/anovaflow/articles/design-2m-en.md)).

``` r

library(anovaflow)
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

The table returned by
[`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md)
is a gt table, and the figure returned by
[`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md)
is a ggplot figure. Both can be adjusted by adding functions after them
(`+` for figures, `|>` for tables). You can save the adjusted result
directly with
[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md).

## Tables

### I want to change or remove the table title

``` r

anovaflow_table(res, "anova", title = "Analysis of Variance of Scores")
```

![Analysis of Variance of Scores (N = 24)](faq-en_files/tables/table-1.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                                     |             |       |         |          |
|-------------------------------------------|-------------|-------|---------|----------|
| *Analysis of Variance of Scores (N = 24)* |             |       |         |          |
| Source                                    | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| group                                     | 1, 22       | 5.91  | .024    | .21      |
| time                                      | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| group × time                              | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

- `title = "..."`: replace the title
- `title = FALSE`: remove the title
- `title_n = FALSE`: remove only the (*N* = 24) at the end of the title

### I want to change the “Table” line to “Table 2”, or remove it

``` r

anovaflow_table(res, "desc", number = 2)
```

![Means and Standard Deviations of Score by Group and Time (N = 24)](faq-en_files/tables/table-2.svg)

`number = FALSE` removes it. To always remove it, run
`options(anovaflow.number = FALSE)` first.

### I want to change the number of decimal places

``` r

anovaflow_table(res, "desc", digits = 1)
```

![Means and Standard Deviations of Score by Group and Time (N = 24)](faq-en_files/tables/table-3.svg)

### I want to put the SD under the mean, or in the same cell

`stats = "stack"` puts the SD in parentheses on the line below the mean,
and `stats = "cell"` puts both in one cell, as in “10.27 (1.80)”. This
is also useful when there are many columns and the table does not fit
the width of a Word page.

``` r

anovaflow_table(res, "desc", stats = "cell")
```

![Means and Standard Deviations of Score by Group and Time (N = 24)](faq-en_files/tables/table-4.svg)

### I want to swap the factors placed in the rows and columns

``` r

anovaflow_table(res, "desc", table_rows = time, table_cols = group)
```

![Means and Standard Deviations of Score by Group and Time (N = 24)](faq-en_files/tables/table-5.svg)

By default, between-subjects factors are in the rows and within-subjects
factors are in the columns.

### I want to change the heading in the top left corner (such as “Factor”)

``` r

anovaflow_table(res, "anova", stub_label = "Source")
```

![Analysis of Variance for Score (N = 24)](faq-en_files/tables/table-6.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                                     |             |       |         |          |
|-------------------------------------------|-------------|-------|---------|----------|
| *Analysis of Variance for Score (N = 24)* |             |       |         |          |
| Source                                    | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| group                                     | 1, 22       | 5.91  | .024    | .21      |
| time                                      | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| group × time                              | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

### I want the rules as in the APA examples (all the same thickness)

Use `style = "apa"`. The default `"jpa"` makes only the top rule thick,
as in the examples in the Japanese Psychological Association’s manual.

### I want to remove the (n = 12)

Use `anovaflow_table(res, "desc", show_n = FALSE)`. In figures,
`anovaflow_fig(res, "desc", show_n = FALSE)` removes it.

### I want to add a note to the table

``` r

anovaflow_table(res, "anova") |>
  gt::tab_source_note("Note. Degrees of freedom were corrected with the Greenhouse-Geisser method.")
```

![Analysis of Variance for Score (N = 24)](faq-en_files/tables/table-7.svg)

<details>
<summary>表の中身（文字）</summary>

| Table |  |  |  |  |
|----|----|----|----|----|
| *Analysis of Variance for Score (N = 24)* |  |  |  |  |
| Source | *df* | *F* | *p* | *η*<sub>p</sub>² |
| group | 1, 22 | 5.91 | .024 | .21 |
| time | 1.73, 38.15 | 16.04 | \< .001 | .42 |
| group × time | 1.73, 38.15 | 9.99 | \< .001 | .31 |
| Note. Degrees of freedom were corrected with the Greenhouse-Geisser method. |  |  |  |  |

</details>

## Figures

### I want to add a title to the figure or change the axis names

``` r

anovaflow_fig(res, "desc") +
  ggplot2::labs(title = "Change in scores", y = "Score (points)", x = "Time")
```

![A figure of the mean scores at each time point, with a title and a
vertical axis name
added.](faq-en_files/figure-html/unnamed-chunk-9-1.png)

To change factor names and level names, a label dictionary is more
convenient because it works on both tables and figures (see [Changing
displayed
names](https://yukiinouenakata.github.io/anovaflow/articles/labels-en.md)).

### I want to set the range of the vertical axis

``` r

anovaflow_fig(res, "desc") + ggplot2::coord_cartesian(ylim = c(0, 20))
```

![A figure of the mean scores at each time point, with the vertical axis
running from 0 to 20.](faq-en_files/figure-html/unnamed-chunk-10-1.png)

`ggplot2::scale_y_continuous(limits = c(0, 20))` also sets the range,
but error bars that extend outside the range disappear.
`coord_cartesian()` is safer.

### I want to swap the horizontal axis and the lines (legend)

``` r

anovaflow_fig(res, "desc", fig_x = group, fig_trace = time)
```

![A figure showing the mean scores for each group, with a separate line
for each time point.](faq-en_files/figure-html/unnamed-chunk-11-1.png)

With `fig_panel =` you can also choose a factor for splitting the figure
into panels (small figures).

### I want a bar graph or a box plot

Use `type = "bar"` (bar graph), `type = "box"` (box plot) or
`type = "violin"` (violin plot). With `points = TRUE` you can overlay
each person’s values.

``` r

anovaflow_fig(res, "desc", type = "bar")
```

![A bar graph of the mean scores at each time
point.](faq-en_files/figure-html/unnamed-chunk-12-1.png)

### I want the error bars to show the standard error or a confidence interval

Use `error = "se"` (standard error), `error = "ci"` (95% confidence
interval) or `error = "cind"` (difference-adjusted normalized confidence
interval). For figures that compare within-subjects conditions, `"cind"`
is recommended.

### I want to remove the lines and stars in a multiple comparison figure

Use `anovaflow_fig(res, "mc/time@group=training", sig_lines = FALSE)`.

### I want to put the legend at the bottom, or make the text larger

``` r

anovaflow_fig(res, "desc") +
  ggplot2::theme(legend.position = "bottom", text = ggplot2::element_text(size = 14))
```

![A figure with the legend at the bottom and larger
text.](faq-en_files/figure-html/unnamed-chunk-13-1.png)

### I want to save the figure in a different size

``` r

anovaflow_save(res, "desc", "desc.png", width = 6, height = 4)   # in inches
```

### I want to edit a figure pasted into Word

For a figure saved to Word (.docx) with
[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md),
right-click the figure in Word and choose “Convert to Shape”; you can
then edit the lines and text one by one (Microsoft 365 and Office 2016
or later; the svglite package is required).

## Statistics for the text

### I want to remove the MSe

Use `anovaflow_stat(res, "anova/time", mse = FALSE)`. To always remove
it, run `options(anovaflow.mse = FALSE)` first.

### I want to report generalized η²

``` r

anovaflow_stat(res, "anova/group:time", es = "geta2")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~G~^2^ = .11"
```

When there are factors that were not manipulated (only measured), such
as sex or age, specify them in the analysis, as in `measured = sex`.
They are used in computing the generalized η².

### I want to paste into Word without using R Markdown

With `style = "unicode"`, you get text that does not use italic markup
and the like.

``` r

anovaflow_stat(res, "anova/group:time", style = "unicode")
#> [1] "F(1.73, 38.15) = 9.99, MSe = 1.48, p < .001, ηp² = .31"
```

### I do not know which IDs there are

`anovaflow_list(res)` gives the list. It is also shown at the end when
you print `res`. For how to read IDs, see “[Turning results into text,
tables and
figures](https://yukiinouenakata.github.io/anovaflow/articles/results-en.md)”.

## Analysis settings

### The interaction is not significant, but I also want to see the simple effects

Follow-up tests are run only for effects whose *p* is smaller than
`post_alpha` (default .05). To run them for all effects, use
`post_alpha = 1`.

``` r

res_all <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                    within_names = "time", post_alpha = 1)
```

### I want to change the threshold for follow-up tests or the handling of sphericity

``` r

res2 <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                  within_names = "time", post_alpha = .10, sphericity = "none", sph_test = "mendoza")
```

| Argument | Default | Another choice |
|----|----|----|
| `post_alpha` (threshold for follow-up tests) | .05 | .10 |
| `sphericity` (correction for sphericity) | `"gg"` (always Greenhouse-Geisser) | `"none"` (no correction) |
| `sph_test` (test of sphericity) | `"mauchly"` | `"mendoza"` (Mendoza’s multisample test) |

### The degrees of freedom are decimals, such as 1.73

When a within-subjects factor has three or more levels, the correction
for sphericity (Greenhouse-Geisser) makes the degrees of freedom
smaller. That is why they are decimals. Report them as decimals in your
paper too, and state the correction method. For no correction, use
`sphericity = "none"`.

### I want to change the method of multiple comparisons

Use `posthoc = "holm"` (Holm), `"bonferroni"` (Bonferroni) or `"none"`
(no adjustment). The default is Shaffer’s method.

### I want to change the type of sums of squares

The default is Type III. `type = 2` gives Type II. If the number of
people in each cell is the same, both give the same results.

### The variances of the groups may not be equal

With `check = TRUE`, the results of the checks of the assumptions
(homogeneity of variance and sphericity) are shown, and if the test of
homogeneity of variance (Brown-Forsythe) gives *p* \< .05, Welch-type
multiple comparisons are used.

## Data and errors

### I was told there are “Values that could not be read as numbers”

A score column contains values that cannot be read as numbers
(full-width digits, words such as “absent”, or commas as in `1,234`).
Use
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
to find where they are, and correct the original data. By default, such
values are treated as missing and a warning tells you about them. To
stop instead, use `non_numeric = "stop"`.

### The analysis stops, saying “Some between-subjects cells have fewer than … participants”

The analysis stops when a combination of between-subjects levels (a
cell) has one person or fewer. Check it in the “Participants per
between-subjects cell” section in the output of
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md).
To continue anyway, `small_cell = "warn"` gives only a warning.

### How are people with missing values handled?

A person with even one missing value on a dependent variable is excluded
from the analysis of that dependent variable. You can see the excluded
people with `res$results$score$excluded` (`score` is the name of the
dependent variable).

### I want the tables and figures in English

``` r

res_en <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                   within_names = "time", lang = "en")
```

To use English every time you start R, run
`options(anovaflow.lang = "en")` first.

### I want the error messages in English (or Japanese)

Error and warning messages follow R’s language setting.
`Sys.setenv(LANGUAGE = "en")` gives English and
`Sys.setenv(LANGUAGE = "ja")` gives Japanese.

### I want to report in my paper that I used anovaflow

`citation("anovaflow")` shows how to cite it. You can find the version
you used with `packageVersion("anovaflow")`.
