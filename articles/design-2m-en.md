# Two-way mixed design (1 between x 1 within)

## When to use it

This design has one **between-subjects factor** (the groups people were
divided into) and one **within-subjects factor** (conditions under which
the same people are measured several times). It is very common in
psychology experiments.

Example: dividing 24 people into a control group and a training group of
12 each, and measuring everyone’s score before practice (pre), right
after it (post), and some time later (follow-up). Whether “only the
training group’s scores went up” is examined with the group × time
interaction.

## Getting ready

``` r

library(anovaflow)
```

## The example data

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

`anovaflow_example` is a made-up practice dataset. Each row is one
person (wide).

| Column | Meaning |
|----|----|
| `id` | Participant number |
| `group` | Group (`control`, `training`). The between-subjects factor |
| `sex` | Sex (not used on this page) |
| `pre`, `post`, `follow` | Scores at pre, post, and follow-up. These three columns make up the within-subjects factor “time” |

## 1. Check the data

``` r

anovaflow_check(anovaflow_example, between = group, within = pre:follow, id = id, within_names = "time")
#> 
#> == Design ==
#> Between-subjects: group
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
#> group: control (12), training (12)
#> time: pre (24), post (24), follow (24)
#> 
#> == Values of the dependent variable ==
#> y: range  5.5 - 16.3, distinct 53, NA 0
#> 
#> == Participants per between-subjects cell (y) ==
#>     group  n
#>   control 12
#>  training 12
#> 
#> == Notes ==
#> No problems found.
```

| What you wrote | Meaning |
|----|----|
| `between = group` | The column of the between-subjects factor |
| `within = pre:follow` | The columns of the within-subjects conditions (from `pre` to `follow`) |
| `id = id` | The column of participant numbers |
| `within_names = "time"` | The name of the factor that brings the three columns together |

## 2. Run the analysis

``` r

res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

`dv = score` is the name you give to the dependent variable (in wide
data, it does not choose a column; if you leave it out, it becomes `y`).

## 3. Read the results

``` r

res
#> 
#> == Dependent variable: score ==
#> Between-subjects: group (control, training)
#> Within-subjects: time (pre, post, follow)
#> N used: 24
#> 
#> == Descriptive statistics ==
#>     group   time  n   mean    sd
#>   control    pre 12  9.733 2.004
#>   control   post 12 10.267 1.803
#>   control follow 12  9.892 2.312
#>  training    pre 12  9.508 1.466
#>  training   post 12 12.675 1.925
#>  training follow 12 12.458 1.647
#> 
#> == ANOVA table ==
#>         Source      SS     df     MS      F      p peta2 geta2
#>          group  45.125  1.000 45.125  5.910   .024 0.212 0.162
#>          Error 167.966 22.000  7.635                          
#>           time  47.404  1.734 27.335 16.045 < .001 0.422 0.169
#>  group × time  29.506  1.734 17.015  9.987 < .001 0.312 0.112
#>     Error:time  64.997 44.000  1.477                          
#> df and p corrected by: GG
#> 
#> == Sphericity test and epsilons ==
#>  effect statistic   chi df    p    GG    HF    CM    LB
#>    time     0.847 3.495  2 .174 0.867 0.935 0.913 0.500
#> 
#> == Simple effects and decomposition of interactions ==
#>  effect               at     SS    df df_error      F      p peta2 status
#>   group       time = pre  0.304 1.000   22.000  0.099   .757 0.004       
#>   group      time = post 34.800 1.000   22.000 10.002   .005 0.313       
#>   group    time = follow 39.527 1.000   22.000  9.813   .005 0.308       
#>    time  group = control  1.801 1.643   18.068  0.593   .531 0.051       
#>    time group = training 75.109 1.759   19.348 26.142 < .001 0.704       
#> 
#> == Multiple comparisons (Adjustment: shaffer) ==
#>  effect               at        pair   diff     t df      p  p_adj
#>    time                     pre-post -1.850 6.333 22 < .001 < .001
#>    time                   pre-follow -1.554 4.562 22 < .001 < .001
#>    time                  post-follow  0.296 0.722 22   .478   .478
#>    time group = training    pre-post -3.167 8.086 11 < .001 < .001
#>    time group = training  pre-follow -2.950 5.741 11 < .001 < .001
#>    time group = training post-follow  0.217 0.395 11   .700   .700
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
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
```

1.  **Descriptive statistics**: the six means of group × time. Only the
    training group’s scores are higher at post and follow-up.
2.  **ANOVA table**: the upper half (`group` and `Error`) is the
    between-subjects part, and the lower half (`time`, `group × time`,
    and `Error:time`) is the within-subjects part. Each part is tested
    with its own error. `group × time` (the interaction) is significant.
3.  **Sphericity test and epsilons**: effects that include time (3
    levels) are corrected with the Greenhouse-Geisser method.
4.  **Simple effects and decomposition of interactions**:
    - The `group` rows: the group difference at each time. There is no
      difference at pre, but there are differences at post and
      follow-up.
    - The `time` rows: the effect of time in each group. It is not
      significant in the control group and is significant in the
      training group.
5.  **Multiple comparisons**: within the training group, which times
    differ from which (the rows with `at` = `group = training`). The
    rows with an empty `at` compare the times for the main effect of
    time. When the interaction is significant, you usually interpret the
    comparisons within the simple effects.

## 4. Write it in your paper

``` r

anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/time@group=training")
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
anovaflow_stat(res, "simple/time@group=control")
#> [1] "*F*(1.64, 18.07) = 0.59, *MS*~e~ = 1.52, *p* = .531, *η*~p~^2^ = .05"
anovaflow_stat(res, "mc/time@group=training/pre-post")
#> [1] "*t*(11) = 8.09, *p*~adj~ < .001"
```

> The interaction between group and time was significant, *F*(1.73,
> 38.15) = 9.99, *MS*<sub>e</sub> = 1.48, *p* \< .001, *η*<sub>p</sub>² = .31. The
> simple effect of time was significant in the training group, *F*(1.76,
> 19.35) = 26.14, *MS*<sub>e</sub> = 1.44, *p* \< .001, *η*<sub>p</sub>² = .70, but not
> in the control group, *F*(1.64, 18.07) = 0.59, *MS*<sub>e</sub> = 1.52, *p* =
> .531, *η*<sub>p</sub>² = .05. In the training group, scores were higher at
> post-test than at pre-test, *t*(11) = 8.09, *p*<sub>adj</sub> \< .001.

## 5. Tables and figures

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Score by Group and Time (N = 24)](design-2m-en_files/tables/table-1.svg)

``` r

anovaflow_table(res, "anova")
```

![Analysis of Variance for Score (N = 24)](design-2m-en_files/tables/table-2.svg)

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

``` r

anovaflow_fig(res, "desc")
```

![Figure showing the mean score at each time, with separate lines for
each group.](design-2m-en_files/figure-html/unnamed-chunk-8-1.png)

``` r

anovaflow_fig(res, "mc/time@group=training", error = "cind")
```

![Mean scores of the training group at each time, with lines connecting
the pairs that differ
significantly.](design-2m-en_files/figure-html/unnamed-chunk-9-1.png)

The second figure shows the multiple comparisons for the training group.
Pairs that differ significantly are connected with lines and stars (you
can remove them with `sig_lines = FALSE`).

## Using your own data

``` r

res <- anovaflow(mydata, dv = dv_name, between = group_column, within = first_condition_column:last_condition_column,
                id = id_column, within_names = "factor_name")
```

For long data, use
`within = condition_column, dv = score_column, format = "long"` (see
“[Data shapes and reading
data](https://yukiinouenakata.github.io/anovaflow/articles/data-shape-en.md)”).
