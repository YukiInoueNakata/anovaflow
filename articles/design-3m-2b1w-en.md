# Three-way mixed design (2 between x 1 within)

## When to use it

This design has two between-subjects factors and one within-subjects
factor.

Example: 24 people, divided into a control group and a training group
(group) and into women and men (sex), are measured three times: before,
after, and at follow-up. When you want to know “whether the effect of
training differs by sex”, you look at the three-way interaction of group
× sex × time.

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

| Column | Meaning |
|----|----|
| `id` | Participant number |
| `group` | Group (`control` for the control group, `training` for the training group). Between-subjects |
| `sex` | Sex (`female`, `male`). Between-subjects |
| `pre`, `post`, `follow` | Scores before, after, and at follow-up. The within-subjects factor “time” |

## 1. Check the data

``` r

anovaflow_check(anovaflow_example, between = c(group, sex), within = pre:follow, id = id, within_names = "time")
#> 
#> == Design ==
#> Between-subjects: group, sex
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
#> sex: female (12), male (12)
#> time: pre (24), post (24), follow (24)
#> 
#> == Values of the dependent variable ==
#> y: range  5.5 - 16.3, distinct 53, NA 0
#> 
#> == Participants per between-subjects cell (y) ==
#>     group    sex n
#>   control female 6
#>  training female 6
#>   control   male 6
#>  training   male 6
#> 
#> == Notes ==
#> No problems found.
```

There are two between-subjects factors, so write
`between = c(group, sex)`. Check the number of people in the 4 cells of
group × sex (here, 6 each).

## 2. Run the analysis

``` r

res <- anovaflow(anovaflow_example, dv = score, between = c(group, sex), within = pre:follow, id = id,
                within_names = "time", measured = sex)
```

`measured = sex` says that “sex is not a manipulated factor but a
measured one (one that cannot be assigned)”. It is used only to
calculate the effect size generalized η² (`geta2`). Add it when you
report generalized η² with factors such as sex or age group.

## 3. Read the results

``` r

res
#> 
#> == Dependent variable: score ==
#> Between-subjects: group (control, training); sex (female, male)
#> Within-subjects: time (pre, post, follow)
#> N used: 24
#> 
#> == Descriptive statistics ==
#>     group    sex   time n   mean    sd
#>   control female    pre 6  9.800 2.136
#>   control female   post 6  9.967 1.976
#>   control female follow 6 10.583 2.608
#>   control   male    pre 6  9.667 2.064
#>   control   male   post 6 10.567 1.742
#>   control   male follow 6  9.200 1.951
#>  training female    pre 6  9.767 0.831
#>  training female   post 6 12.867 2.099
#>  training female follow 6 13.233 1.998
#>  training   male    pre 6  9.250 1.969
#>  training   male   post 6 12.483 1.914
#>  training   male follow 6 11.683 0.731
#> 
#> == ANOVA table ==
#>                Source      SS     df     MS      F      p peta2 geta2
#>                 group  45.125  1.000 45.125  5.601   .028 0.219 0.162
#>                   sex   5.667  1.000  5.667  0.703   .412 0.034 0.024
#>          group × sex   1.176  1.000  1.176  0.146   .706 0.007 0.005
#>                 Error 161.123 20.000  8.056                          
#>                  time  47.404  1.829 25.911 16.775 < .001 0.456 0.169
#>         group × time  29.506  1.829 16.128 10.441 < .001 0.343 0.112
#>           sex × time   7.944  1.829  4.342  2.811   .078 0.123 0.034
#>  group × sex × time   0.537  1.829  0.293  0.190   .809 0.009 0.002
#>            Error:time  56.517 40.000  1.413                          
#> df and p corrected by: GG
#> 
#> == Sphericity test and epsilons ==
#>  effect statistic   chi df    p    GG    HF    CM    LB
#>    time     0.907 1.859  2 .395 0.915 1.002 0.974 0.500
#> 
#> == Simple effects and decomposition of interactions ==
#>  effect               at     SS    df df_error      F      p peta2 status
#>   group       time = pre  0.304 1.000   20.000  0.091   .766 0.005       
#>   group      time = post 34.800 1.000   20.000  9.277   .006 0.317       
#>   group    time = follow 39.527 1.000   20.000 10.447   .004 0.343       
#>    time  group = control  1.801 1.772   17.718  0.658   .512 0.062       
#>    time group = training 75.109 1.817   18.169 25.759 < .001 0.720       
#> 
#> == Multiple comparisons (Adjustment: shaffer) ==
#>  effect               at        pair   diff     t df      p  p_adj
#>    time                     pre-post -1.850 6.153 20 < .001 < .001
#>    time                   pre-follow -1.554 4.660 20 < .001 < .001
#>    time                  post-follow  0.296 0.760 20   .456   .456
#>    time group = training    pre-post -3.167 7.719 10 < .001 < .001
#>    time group = training  pre-follow -2.950 5.744 10 < .001 < .001
#>    time group = training post-follow  0.217 0.398 10   .699   .699
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
#>  id                                 forms         
#>  desc                               table,fig     
#>  anova                              table         
#>  anova/group                        stat,table,fig
#>  anova/sex                          stat,table,fig
#>  anova/group:sex                    stat,table,fig
#>  anova/time                         stat,table,fig
#>  anova/group:time                   stat,table,fig
#>  anova/sex:time                     stat,table,fig
#>  anova/group:sex:time               stat,table,fig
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
#>  diff/sex                           stat          
#>  diff/group@time=pre                stat          
#>  diff/group@time=post               stat          
#>  diff/group@time=follow             stat
```

1.  **ANOVA table**: the upper half (`group`, `sex`, `group × sex`,
    `Error`) is the between-subjects part, and the lower half is the
    within-subjects part.
    - The three-way interaction `group × sex × time` is not significant.
      In other words, you cannot say that “the effect of training
      differs by sex”.
    - The two-way interaction `group × time` is significant, so
      anovaflow goes on to its simple effects.
2.  **Simple effects**: for group × time, you get the same kind of
    breakdown as in the [two-way mixed
    design](https://yukiinouenakata.github.io/anovaflow/articles/design-2m-en.md).
    These results combine (average over) the sexes.
3.  **Multiple comparisons**: for example, the comparisons of time
    points within the training group.

When the three-way interaction is significant, it is broken down in the
order simple interactions (for example, group × time for each sex) →
simple simple effects (see the [three-way between-subjects
design](https://yukiinouenakata.github.io/anovaflow/articles/design-3b-en.md)).

## 4. Write it in your paper

``` r

anovaflow_stat(res, "anova/group:sex:time")
#> [1] "*F*(1.83, 36.59) = 0.19, *MS*~e~ = 1.41, *p* = .809, *η*~p~^2^ = .01"
anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.83, 36.59) = 10.44, *MS*~e~ = 1.41, *p* < .001, *η*~p~^2^ = .34"
anovaflow_stat(res, "simple/time@group=training")
#> [1] "*F*(1.82, 18.17) = 25.76, *MS*~e~ = 1.46, *p* < .001, *η*~p~^2^ = .72"
```

> The three-way interaction was not significant, *F*(1.83, 36.59) =
> 0.19, *MS*<sub>e</sub> = 1.41, *p* = .809, *η*<sub>p</sub>² = .01. Because the
> interaction between group and time was significant, *F*(1.83, 36.59) =
> 10.44, *MS*<sub>e</sub> = 1.41, *p* \< .001, *η*<sub>p</sub>² = .34, we examined the
> simple effects; the effect of time was significant in the training
> group, *F*(1.82, 18.17) = 25.76, *MS*<sub>e</sub> = 1.46, *p* \< .001,
> *η*<sub>p</sub>² = .72.

To write generalized η², use
`anovaflow_stat(res, "anova/group:time", es = "geta2")`.

## 5. Tables and figures

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Score by Group, Sex, and Time (N = 24)](design-3m-2b1w-en_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc")
```

![Figure showing the mean score at each time point, with separate lines
for each group and separate panels for each
sex.](design-3m-2b1w-en_files/figure-html/unnamed-chunk-8-1.png)

## Using your own data

``` r

res <- anovaflow(mydata, dv = dv_name, between = c(factor1_column, factor2_column),
                within = first_condition_column:last_condition_column, id = id_column, within_names = "factor_name")
```
