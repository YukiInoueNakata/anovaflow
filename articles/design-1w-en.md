# One-way within-subjects design

## When to use it

Use this design when you measure **the same people** under two or more
conditions and want to know whether the means differ between the
conditions. Everyone takes part in every condition (this is also called
“repeated measures”).

Example: measuring the scores of the same 24 people three times, before
practice (pre), right after it (post), and some time later (follow-up),
and comparing them.

Because the same people are measured several times, you can remove the
differences in how high or low each person scores (individual
differences) and look at the differences between conditions. If there
are only two conditions, you reach the same conclusion as a paired *t*
test.

## Getting ready

``` r

library(anovaflow)
```

Run [`library(anovaflow)`](https://github.com/YukiInoueNakata/anovaflow)
once each time you start R. If you have not installed the package yet,
see “[Getting
started](https://yukiinouenakata.github.io/anovaflow/articles/anovaflow-en.md)”.

## The example data

`anovaflow_example` is a made-up practice dataset that comes with this
package.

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

Each row is one person, and the three measurements are lined up side by
side (this shape is called **wide**).

| Column   | Meaning                           |
|----------|-----------------------------------|
| `id`     | Participant number                |
| `group`  | Group (not used on this page)     |
| `sex`    | Sex (not used on this page)       |
| `pre`    | Score before practice (pre)       |
| `post`   | Score right after practice (post) |
| `follow` | Score some time later (follow-up) |

On this page, we examine whether the scores change across the three
times `pre`, `post`, and `follow`. These three columns are the three
levels of one factor, “time”.

## 1. Check the data

``` r

anovaflow_check(anovaflow_example, within = pre:follow, id = id, within_names = "time")
#> 
#> == Design ==
#> Between-subjects: none
#> Within-subjects: time
#> Dependent variable: y
#> N: 24
#> 
#> == Columns and conditions ==
#>  column   time dv
#>     pre    pre  y
#>    post   post  y
#>  follow follow  y
#> 
#> == Values of factors (with counts) ==
#> time: pre (24), post (24), follow (24)
#> 
#> == Values of the dependent variable ==
#> y: range  5.5 - 16.3, distinct 53, NA 0
#> 
#> == Notes ==
#> No problems found.
```

| What you wrote | Meaning |
|----|----|
| `anovaflow_example` | The name of the data to use |
| `within = pre:follow` | The columns of the within-subjects conditions. `pre:follow` means “the columns from `pre` to `follow`”. Writing them one by one as `c(pre, post, follow)` does the same |
| `id = id` | The column of participant numbers (the `id` on the left is the argument name, and the `id` on the right is the column name) |
| `within_names = "time"` | The name given to the factor that brings the three columns together. Here, `time`. This name appears in tables and figures |

Under “Columns and conditions”, check which column became which level.
If you leave out `within_names`, the temporary name `within1` is used,
and
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
shows you a call with a name filled in that you can paste back in.

## 2. Run the analysis

``` r

res <- anovaflow(anovaflow_example, dv = score, within = pre:follow, id = id, within_names = "time")
```

We added `dv = score` to what we gave
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md).
In wide data, the scores are split across three columns, so `dv =` does
not choose a column; it is **the name you give to the dependent
variable**. Here we named it `score`. This name appears on the vertical
axis of figures and in table titles (if you leave it out, it becomes
`y`). `res <-` means “store the result under the name `res`”.

## 3. Read the results

``` r

res
#> 
#> == Dependent variable: score ==
#> Between-subjects: none
#> Within-subjects: time (pre, post, follow)
#> N used: 24
#> 
#> == Descriptive statistics ==
#>    time  n   mean    sd
#>     pre 24  9.621 1.721
#>    post 24 11.471 2.200
#>  follow 24 11.175 2.360
#> 
#> == ANOVA table ==
#>      Source      SS     df     MS      F      p peta2 geta2
#>       Error 213.091 23.000  9.265                          
#>        time  47.404  1.959 24.192 11.537 < .001 0.334 0.134
#>  Error:time  94.503 46.000  2.054                          
#> df and p corrected by: GG
#> 
#> == Sphericity test and epsilons ==
#>  effect statistic   chi df    p    GG    HF    CM    LB
#>    time     0.979 0.460  2 .795 0.980 1.070 1.047 0.500
#> 
#> == Multiple comparisons (Adjustment: shaffer) ==
#>  effect at        pair   diff     t df      p  p_adj
#>    time       pre-post -1.850 4.669 23 < .001 < .001
#>    time     pre-follow -1.554 3.513 23   .002   .002
#>    time    post-follow  0.296 0.738 23   .468   .468
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
#>  id                  forms         
#>  desc                table,fig     
#>  anova               table         
#>  anova/time          stat,table,fig
#>  mc/time             table,fig     
#>  mc/time/pre-post    stat,table    
#>  mc/time/pre-follow  stat,table    
#>  mc/time/post-follow stat,table
```

1.  **Descriptive statistics**: the mean (`mean`) and standard deviation
    (`sd`) for each time. You can see that the scores after practice and
    at follow-up are higher than before practice.
2.  **ANOVA table**: `p` in the `time` row is smaller than .05, so the
    scores differ significantly by time.
    - `Error` in the first row is the variation between people
      (individual differences), and it is not used to test
      within-subjects effects. `Error:time` is the error used to test
      `time`.
    - `df` has decimals, such as `1.959`, because a correction for
      **sphericity** was made (see the next section of the output).
3.  **Sphericity test and epsilons**: when a within-subjects factor has
    three or more levels, the analysis assumes that “the differences
    between any two conditions vary about equally” (sphericity). By
    default, anovaflow always corrects for this by making the degrees of
    freedom smaller with the Greenhouse-Geisser (GG) method. The `GG`
    column is that coefficient (epsilon), and the degrees of freedom are
    multiplied by it.
4.  **Multiple comparisons**: which times differ from which. `diff` is
    the mean of the left time minus the mean of the right time. Pre and
    post, and pre and follow-up, differ (`p_adj` \< .05), while post and
    follow-up do not.

## 4. Write it in your paper

``` r

anovaflow_stat(res, "anova/time")
#> [1] "*F*(1.96, 45.07) = 11.54, *MS*~e~ = 2.05, *p* < .001, *η*~p~^2^ = .33"
anovaflow_stat(res, "mc/time/pre-post")
#> [1] "*t*(23) = 4.67, *p*~adj~ < .001"
```

If you write `` `r anovaflow_stat(res, "anova/time")` `` in the text of
an R Markdown document, the numbers are filled in like this.

> The main effect of time was significant, *F*(1.96, 45.07) = 11.54,
> *MS*<sub>e</sub> = 2.05, *p* \< .001, *η*<sub>p</sub>² = .33. Multiple comparisons
> showed that scores were higher at post-test (*t*(23) = 4.67, *p*<sub>adj</sub>
> \< .001) and at follow-up than at pre-test.

`MS`_(e) is the mean square of the error (it is often reported in
Japanese papers; you can leave it out with
`anovaflow_stat(res, "anova/time", mse = FALSE)`). The degrees of
freedom have decimals because of the sphericity correction, and you
report them as they are in your paper. Also state the correction method
(Greenhouse-Geisser) in your text.

## 5. Tables and figures

``` r

anovaflow_table(res, "anova")
```

![Analysis of Variance for Score (N = 24)](design-1w-en_files/tables/table-1.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                                     |             |       |         |          |
|-------------------------------------------|-------------|-------|---------|----------|
| *Analysis of Variance for Score (N = 24)* |             |       |         |          |
| Source                                    | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| time                                      | 1.96, 45.07 | 11.54 | \< .001 | .33      |

</details>

``` r

anovaflow_fig(res, "desc", error = "cind")
```

![Figure showing the mean score at each time. Error bars show
difference-adjusted normalized confidence
intervals.](design-1w-en_files/figure-html/unnamed-chunk-8-1.png)

In figures that compare within-subjects conditions, we recommend error
bars with `error = "cind"` (difference-adjusted normalized confidence
intervals). Standard deviations (the default) include individual
differences, which makes the differences between conditions hard to see.

## Using your own data

If your conditions are columns lined up side by side (wide), all you
need to do is replace the column names.

``` r

anovaflow_check(mydata, within = first_condition_column:last_condition_column, id = id_column, within_names = "factor_name")
res <- anovaflow(mydata, dv = dv_name, within = first_condition_column:last_condition_column, id = id_column,
                within_names = "factor_name")
res
```

If your data are long, with one row for “one person × one condition”,
write it as follows (for details, see “[Data shapes and reading
data](https://yukiinouenakata.github.io/anovaflow/articles/data-shape-en.md)”).

``` r

res <- anovaflow(mydata, dv = score_column, within = condition_column, id = id_column, format = "long")
```
