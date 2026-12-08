# One-way between-subjects design

## When to use it

Use this design when you divide **different people** into two or more
groups (conditions) and want to know whether the group means differ.
Each person belongs to only one group.

Example: comparing the test scores of students who learned with one of
three teaching methods: lecture, discussion, or self-study.

If there are only two groups, you reach the same conclusion as a *t*
test. When there are three or more, an analysis of variance first tells
you whether there is a difference somewhere, and multiple comparisons
then tell you which groups differ from which. anovaflow does both steps
at once.

## Getting ready

``` r

library(anovaflow)
```

Run [`library(anovaflow)`](https://github.com/YukiInoueNakata/anovaflow)
once each time you start R (it is the command that makes the package
ready to use). If you have not installed the package yet, see “[Getting
started](https://yukiinouenakata.github.io/anovaflow/articles/anovaflow-en.md)”.

## The example data

`anovaflow_between` is a made-up practice dataset that comes with this
package. It contains the scores of 72 students.

``` r

head(anovaflow_between)
#>    id  method feedback grade score
#> 1 s01 lecture       no first    51
#> 2 s02 lecture       no first    58
#> 3 s03 lecture       no first    60
#> 4 s04 lecture       no first    52
#> 5 s05 lecture       no first    61
#> 6 s06 lecture       no first    59
```

[`head()`](https://rdrr.io/r/utils/head.html) is a command that shows
the first 6 rows of the data. Each row is one person, and the columns
mean the following.

| Column | Meaning |
|----|----|
| `id` | Student number |
| `method` | Teaching method (`lecture`, `discussion`, `self` for self-study) |
| `feedback` | Whether feedback was given on exercises (not used on this page) |
| `grade` | School year (not used on this page) |
| `score` | Test score |

On this page, we examine whether `score` differs by `method` (teaching
method).

## 1. Check the data

Before the analysis, use
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
to check that the data have no problems.

``` r

anovaflow_check(anovaflow_between, dv = score, between = method)
#> 
#> == Design ==
#> Between-subjects: method
#> Within-subjects: none
#> Dependent variable: score
#> N: 72
#> 
#> == Values of factors (with counts) ==
#> method: lecture (24), discussion (24), self (24)
#> 
#> == Values of the dependent variable ==
#> score: range 51 - 84, distinct 29, NA 0
#> 
#> == Participants per between-subjects cell (score) ==
#>      method  n
#>     lecture 24
#>  discussion 24
#>        self 24
#> 
#> == Notes ==
#> No problems found.
```

Here is what each part you wrote means.

| What you wrote | Meaning |
|----|----|
| `anovaflow_check(` | The function that checks the data |
| `anovaflow_between` | The name of the data to use |
| `dv = score` | The column of the dependent variable (the scores you want to compare). Here, the `score` column |
| `between = method` | The column of the between-subjects factor (the groups people were divided into). Here, the `method` column |

Check the factor and the number of people under “Design”, and the number
of people in each group under “Values of factors (with counts)”. If
“Notes” says “No problems found.”, you can go on to the analysis. If
values that are not numbers (such as full-width digits or words like
“absent”) are mixed in, this step tells you.

## 2. Run the analysis

Give
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
the same things you gave
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md).

``` r

res <- anovaflow(anovaflow_between, dv = score, between = method)
```

`res <-` means “store the result under the name `res`”. Any name will do
(`result` or `kekka` also work). You will use this name later to make
tables and figures.

## 3. Read the results

Type `res` to see the results.

``` r

res
#> 
#> == Dependent variable: score ==
#> Between-subjects: method (lecture, discussion, self)
#> Within-subjects: none
#> N used: 72
#> 
#> == Descriptive statistics ==
#>      method  n   mean    sd
#>     lecture 24 59.167 3.975
#>  discussion 24 69.375 5.663
#>        self 24 67.375 8.155
#> 
#> == ANOVA table ==
#>  Source       SS df      MS      F      p peta2 geta2
#>  method 1404.694  2 702.347 18.423 < .001 0.348 0.348
#>   Error 2630.583 69  38.124                          
#> 
#> == Multiple comparisons (Adjustment: shaffer) ==
#>  effect at               pair    diff     t df      p  p_adj
#>  method    lecture-discussion -10.208 5.727 69 < .001 < .001
#>  method          lecture-self  -8.208 4.605 69 < .001 < .001
#>  method       discussion-self   2.000 1.122 69   .266   .266
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
#>  id                           forms         
#>  desc                         table,fig     
#>  anova                        table         
#>  anova/method                 stat,table,fig
#>  mc/method                    table,fig     
#>  mc/method/lecture-discussion stat,table    
#>  mc/method/lecture-self       stat,table    
#>  mc/method/discussion-self    stat,table
```

From top to bottom, the output shows the following.

1.  **Descriptive statistics**: the number of people (`n`), the mean
    (`mean`), and the standard deviation (`sd`) for each group. Look
    here first to see which group has a higher mean.
2.  **ANOVA table**: look at `p` in the `method` row. If `p` is smaller
    than .05, you can say that “the scores differ significantly by
    teaching method”. `F` is the test statistic, `df` is the degrees of
    freedom, and `peta2` (partial η²) is the effect size.
3.  **Multiple comparisons**: because the analysis of variance found a
    difference, these results show which groups differ from which.
    `pair` is the pair compared, `diff` is the difference in means (the
    mean of the left level minus the mean of the right level), and
    `p_adj` is the adjusted *p* value. Pairs with `p_adj` smaller than
    .05 can be said to differ. The adjustment uses Shaffer’s method (you
    can change it with `posthoc =`).
4.  **Results that can be extracted**: a list of results you can turn
    into tables, figures, and numbers in your text. You extract them
    using the `id` on the left (next section).

In this example, you can read that scores were higher with discussion
and self-study than with lecture, and that discussion and self-study did
not differ from each other.

## 4. Write it in your paper

Give
[`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md)
the `id` of a result, and it gives you the statistics in the form you
write in a paper.

``` r

anovaflow_stat(res, "anova/method")
#> [1] "*F*(2, 69) = 18.42, *MS*~e~ = 38.12, *p* < .001, *η*~p~^2^ = .35"
anovaflow_stat(res, "mc/method/lecture-discussion")
#> [1] "*t*(69) = 5.73, *p*~adj~ < .001"
```

- `"anova/method"` means “the `method` row of the ANOVA table”.
- `"mc/method/lecture-discussion"` means “the pair of `lecture` and
  `discussion` in the multiple comparisons (mc) of `method`”.

If you write in R Markdown, writing
`` `r anovaflow_stat(res, "anova/method")` `` in your text puts the
numbers right there. The following sentence was written that way.

> The main effect of teaching method was significant, *F*(2, 69) =
> 18.42, *MS*<sub>e</sub> = 38.12, *p* \< .001, *η*<sub>p</sub>² = .35.

Because you do not copy the numbers by hand, you cannot make copying
mistakes.

## 5. Tables and figures

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Score by Method (N = 72)](design-1b-en_files/tables/table-1.svg)

``` r

anovaflow_table(res, "anova")
```

![Analysis of Variance for Score (N = 72)](design-1b-en_files/tables/table-2.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                                     |       |       |         |          |
|-------------------------------------------|-------|-------|---------|----------|
| *Analysis of Variance for Score (N = 72)* |       |       |         |          |
| Source                                    | *df*  | *F*   | *p*     | *η*<sub>p</sub>² |
| method                                    | 2, 69 | 18.42 | \< .001 | .35      |

</details>

``` r

anovaflow_fig(res, "desc")
```

![Figure showing the mean score for each teaching method. Error bars
show standard
deviations.](design-1b-en_files/figure-html/unnamed-chunk-8-1.png)

- `anovaflow_table(res, "desc")`: the table of descriptive statistics
  (description)
- `anovaflow_table(res, "anova")`: the ANOVA table
- `anovaflow_fig(res, "desc")`: the figure of the means. The error bars
  are standard deviations (`error = "se"` gives standard errors, and
  `error = "ci"` gives 95% confidence intervals).

For a bar chart, use `anovaflow_fig(res, "desc", type = "bar")`. To save
to Word, do the following.

``` r

anovaflow_save(res, "anova", "anova.docx")   # ANOVA table to Word
anovaflow_save(res, "desc", "desc.png")      # figure to an image
```

## Using your own data

Once you have read your data in under the name `mydata` (for how to read
data, see “[Data shapes and reading
data](https://yukiinouenakata.github.io/anovaflow/articles/data-shape-en.md)”),
all you need to do is replace the column names with your own.

``` r

anovaflow_check(mydata, dv = score_column, between = group_column)
res <- anovaflow(mydata, dv = score_column, between = group_column)
res
```

To show the group names in Japanese (or under other names), see
“[Changing display
names](https://yukiinouenakata.github.io/anovaflow/articles/labels-en.md)”.
For fine-tuning tables and figures, see
“[FAQ](https://yukiinouenakata.github.io/anovaflow/articles/faq-en.md)”.
