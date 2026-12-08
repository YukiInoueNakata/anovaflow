# Two-way between-subjects design

## When to use it

Use this design when you divide people into groups in two ways at the
same time and want to examine the effect of each factor and the effect
of the combination of the two factors (the **interaction**). Each person
belongs to only one combination.

Example: dividing students into the 3 × 2 = 6 combinations of teaching
method (lecture, discussion, self-study) and feedback (no, yes), and
comparing their test scores.

The ANOVA table shows three rows.

- **Main effect of teaching method**: ignoring feedback, do the means
  differ by teaching method?
- **Main effect of feedback**: ignoring teaching method, do the means
  differ by whether feedback was given?
- **Interaction**: does the way feedback works differ by teaching
  method? (For example, feedback helps with self-study but not with
  lectures.)

If the interaction is significant, you go on to **simple effects**
(looking at the effect of one factor at each level of the other factor).
anovaflow does this automatically.

## Getting ready

``` r

library(anovaflow)
```

## The example data

`anovaflow_between` is a made-up practice dataset (72 people).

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

| Column | Meaning |
|----|----|
| `id` | Student number |
| `method` | Teaching method (`lecture`, `discussion`, `self` for self-study) |
| `feedback` | Feedback (`no`, `yes`) |
| `grade` | School year (not used on this page) |
| `score` | Test score |

## 1. Check the data

``` r

anovaflow_check(anovaflow_between, dv = score, between = c(method, feedback))
#> 
#> == Design ==
#> Between-subjects: method, feedback
#> Within-subjects: none
#> Dependent variable: score
#> N: 72
#> 
#> == Values of factors (with counts) ==
#> method: lecture (24), discussion (24), self (24)
#> feedback: no (36), yes (36)
#> 
#> == Values of the dependent variable ==
#> score: range 51 - 84, distinct 29, NA 0
#> 
#> == Participants per between-subjects cell (score) ==
#>      method feedback  n
#>     lecture       no 12
#>  discussion       no 12
#>        self       no 12
#>     lecture      yes 12
#>  discussion      yes 12
#>        self      yes 12
#> 
#> == Notes ==
#> No problems found.
```

| What you wrote | Meaning |
|----|----|
| `dv = score` | The column of the dependent variable (the scores you want to compare) |
| `between = c(method, feedback)` | The columns of the between-subjects factors. When there are two or more, put them together with [`c( )`](https://rdrr.io/r/base/c.html) |

Under “Participants per between-subjects cell”, check the number of
people in each of the six combinations (cells). If any cell has one
person or fewer, the analysis stops.

## 2. Run the analysis

``` r

res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback))
```

## 3. Read the results

``` r

res
#> 
#> == Dependent variable: score ==
#> Between-subjects: method (lecture, discussion, self); feedback (no, yes)
#> Within-subjects: none
#> N used: 72
#> 
#> == Descriptive statistics ==
#>      method feedback  n   mean    sd
#>     lecture       no 12 59.750 5.429
#>     lecture      yes 12 58.583 1.676
#>  discussion       no 12 67.500 4.927
#>  discussion      yes 12 71.250 5.926
#>        self       no 12 61.333 4.459
#>        self      yes 12 73.417 6.288
#> 
#> == ANOVA table ==
#>              Source       SS df      MS      F      p peta2 geta2
#>              method 1404.694  2 702.347 27.891 < .001 0.458 0.458
#>            feedback  430.222  1 430.222 17.085 < .001 0.206 0.206
#>  method × feedback  538.361  2 269.181 10.689 < .001 0.245 0.245
#>               Error 1662.000 66  25.182                          
#> 
#> == Simple effects and decomposition of interactions ==
#>    effect                  at       SS df df_error      F      p peta2 status
#>    method       feedback = no  402.389  2       66  7.990 < .001 0.195       
#>    method      feedback = yes 1540.667  2       66 30.591 < .001 0.481       
#>  feedback    method = lecture    8.167  1       66  0.324   .571 0.005       
#>  feedback method = discussion   84.375  1       66  3.351   .072 0.048       
#>  feedback       method = self  876.042  1       66 34.789 < .001 0.345       
#> 
#> == Multiple comparisons (Adjustment: shaffer) ==
#>  effect             at               pair    diff     t df      p  p_adj
#>  method                lecture-discussion -10.208 7.047 66 < .001 < .001
#>  method                      lecture-self  -8.208 5.666 66 < .001 < .001
#>  method                   discussion-self   2.000 1.381 66   .172   .172
#>  method  feedback = no lecture-discussion  -7.750 3.783 66 < .001   .001
#>  method  feedback = no       lecture-self  -1.583 0.773 66   .442   .442
#>  method  feedback = no    discussion-self   6.167 3.010 66   .004   .004
#>  method feedback = yes lecture-discussion -12.667 6.183 66 < .001 < .001
#>  method feedback = yes       lecture-self -14.833 7.241 66 < .001 < .001
#>  method feedback = yes    discussion-self  -2.167 1.058 66   .294   .294
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
#>  id                                        forms         
#>  desc                                      table,fig     
#>  anova                                     table         
#>  anova/method                              stat,table,fig
#>  anova/feedback                            stat,table,fig
#>  anova/method:feedback                     stat,table,fig
#>  simple/method@*                           table,fig     
#>  simple/feedback@*                         table,fig     
#>  simple/method@feedback=no                 stat,table,fig
#>  simple/method@feedback=yes                stat,table,fig
#>  simple/feedback@method=lecture            stat,table,fig
#>  simple/feedback@method=discussion         stat,table,fig
#>  simple/feedback@method=self               stat,table,fig
#>  mc/method                                 table,fig     
#>  mc/method@feedback=no                     table,fig     
#>  mc/method@feedback=yes                    table,fig     
#>  mc/method@*                               table,fig     
#>  mc/method/lecture-discussion              stat,table    
#>  mc/method/lecture-self                    stat,table    
#>  mc/method/discussion-self                 stat,table    
#>  mc/method@feedback=no/lecture-discussion  stat,table    
#>  mc/method@feedback=no/lecture-self        stat,table    
#>  mc/method@feedback=no/discussion-self     stat,table    
#>  mc/method@feedback=yes/lecture-discussion stat,table    
#>  mc/method@feedback=yes/lecture-self       stat,table    
#>  mc/method@feedback=yes/discussion-self    stat,table    
#>  diff/feedback                             stat          
#>  diff/feedback@method=lecture              stat          
#>  diff/feedback@method=discussion           stat          
#>  diff/feedback@method=self                 stat
```

1.  **Descriptive statistics**: the mean and standard deviation for each
    of the six combinations.
2.  **ANOVA table**: look at `p` in the three rows `method`, `feedback`,
    and `method × feedback` (the interaction). Here, all three are
    significant.
3.  **Simple effects and decomposition of interactions**: because the
    interaction was significant, this analysis was done automatically.
    - The `method` rows (where `at` is `feedback = no` and
      `feedback = yes`): whether teaching method has an effect without
      feedback and with feedback.
    - The `feedback` rows (where `at` is `method = ...`): whether
      feedback has an effect for each teaching method. You can read that
      it is significant for self-study (`self`) and not significant for
      lecture.
4.  **Multiple comparisons**: for factors whose simple effect was
    significant and that have three or more levels (here, teaching
    method), which pairs differ. The `at` column shows within which
    condition the comparison was made.

Multiple comparisons for the main effects (rows with an empty `at`) are
also shown, but when the interaction is significant, you usually
interpret the simple effects instead.

## 4. Write it in your paper

``` r

anovaflow_stat(res, "anova/method:feedback")
#> [1] "*F*(2, 66) = 10.69, *MS*~e~ = 25.18, *p* < .001, *η*~p~^2^ = .24"
anovaflow_stat(res, "simple/feedback@method=self")
#> [1] "*F*(1, 66) = 34.79, *MS*~e~ = 25.18, *p* < .001, *η*~p~^2^ = .35"
anovaflow_stat(res, "simple/feedback@method=lecture")
#> [1] "*F*(1, 66) = 0.32, *MS*~e~ = 25.18, *p* = .571, *η*~p~^2^ = .00"
```

How to read the IDs:

- `"anova/method:feedback"`: the interaction row of the ANOVA table (`:`
  stands for an interaction)
- `"simple/feedback@method=self"`: the simple effect of `feedback` when
  `method` is `self` (what comes after `@` means “within which
  condition”)

> The interaction between teaching method and feedback was significant,
> *F*(2, 66) = 10.69, *MS*<sub>e</sub> = 25.18, *p* \< .001, *η*<sub>p</sub>² = .24.
> Simple effects analyses showed that the effect of feedback was
> significant for self-study, *F*(1, 66) = 34.79, *MS*<sub>e</sub> = 25.18, *p*
> \< .001, *η*<sub>p</sub>² = .35, but not for lecture, *F*(1, 66) = 0.32,
> *MS*<sub>e</sub> = 25.18, *p* = .571, *η*<sub>p</sub>² = .00.

## 5. Tables and figures

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Score by Method and Feedback (N = 72)](design-2b-en_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc")
```

![Figure showing the mean score for each teaching method, with separate
lines for no feedback and
feedback.](design-2b-en_files/figure-html/unnamed-chunk-8-1.png)

To swap the horizontal axis and the lines, use
`anovaflow_fig(res, "desc", fig_x = feedback, fig_trace = method)`. You
can get a table of the simple effects with
`anovaflow_table(res, "simple/feedback@*")` (`*` means “all
conditions”).

## Using your own data

``` r

anovaflow_check(mydata, dv = score_column, between = c(factor1_column, factor2_column))
res <- anovaflow(mydata, dv = score_column, between = c(factor1_column, factor2_column))
res
```
