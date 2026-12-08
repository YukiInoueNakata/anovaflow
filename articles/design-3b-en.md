# Three-way between-subjects design

## When to use it

Use this design when you divide people into groups in three ways at the
same time. Each person belongs to only one combination.

Example: dividing students into the 12 combinations of teaching method
(3) × feedback (2) × school year (2), with 6 students in each, and
comparing their test scores.

The ANOVA table has 7 rows: 3 main effects, 3 two-way interactions, and
1 three-way interaction.

When the **three-way interaction** is significant, it means that “the
way a two-way interaction appears differs depending on the level of the
third factor”. anovaflow breaks it down automatically in the following
order.

1.  **Simple interactions**: at each level of the third factor, look at
    the interaction of the other two factors (for example, teaching
    method × feedback within each school year)
2.  **Simple simple effects**: at the levels where the simple
    interaction is significant, look further at the effect of the last
    factor at each level of one more factor
3.  **Multiple comparisons**: for factors with three or more levels, see
    which pairs differ

When a two-way interaction is significant, anovaflow goes on to simple
effects, just as in the [two-way between-subjects
design](https://yukiinouenakata.github.io/anovaflow/articles/design-2b-en.md).

## Getting ready

``` r

library(anovaflow)
```

## The example data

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
| `grade` | School year (`first` for first year, `second` for second year) |
| `score` | Test score |

## 1. Check the data

``` r

anovaflow_check(anovaflow_between, dv = score, between = c(method, feedback, grade))
#> 
#> == Design ==
#> Between-subjects: method, feedback, grade
#> Within-subjects: none
#> Dependent variable: score
#> N: 72
#> 
#> == Values of factors (with counts) ==
#> method: lecture (24), discussion (24), self (24)
#> feedback: no (36), yes (36)
#> grade: first (36), second (36)
#> 
#> == Values of the dependent variable ==
#> score: range 51 - 84, distinct 29, NA 0
#> 
#> == Participants per between-subjects cell (score) ==
#>      method feedback  grade n
#>     lecture       no  first 6
#>  discussion       no  first 6
#>        self       no  first 6
#>     lecture      yes  first 6
#>  discussion      yes  first 6
#>        self      yes  first 6
#>     lecture       no second 6
#>  discussion       no second 6
#>        self       no second 6
#>     lecture      yes second 6
#>  discussion      yes second 6
#>        self      yes second 6
#> 
#> == Notes ==
#> No problems found.
```

`between = c(method, feedback, grade)` specifies the columns of the
three factors. Check the number of people in each of the 12 cells.

## 2. Run the analysis

``` r

res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback, grade))
```

## 3. Read the results

The output is long, but the order in which to read it is fixed.

``` r

res
#> 
#> == Dependent variable: score ==
#> Between-subjects: method (lecture, discussion, self); feedback (no, yes); grade (first, second)
#> Within-subjects: none
#> N used: 72
#> 
#> == Descriptive statistics ==
#>      method feedback  grade n   mean    sd
#>     lecture       no  first 6 56.833 4.262
#>     lecture       no second 6 62.667 5.125
#>     lecture      yes  first 6 57.667 1.751
#>     lecture      yes second 6 59.500 1.049
#>  discussion       no  first 6 65.167 4.070
#>  discussion       no second 6 69.833 4.875
#>  discussion      yes  first 6 70.000 5.099
#>  discussion      yes second 6 72.500 6.892
#>        self       no  first 6 61.167 5.529
#>        self       no second 6 61.500 3.619
#>        self      yes  first 6 68.500 3.619
#>        self      yes second 6 78.333 3.983
#> 
#> == ANOVA table ==
#>                       Source       SS df      MS      F      p peta2 geta2
#>                       method 1404.694  2 702.347 35.854 < .001 0.544 0.544
#>                     feedback  430.222  1 430.222 21.963 < .001 0.268 0.268
#>                        grade  312.500  1 312.500 15.953 < .001 0.210 0.210
#>           method × feedback  538.361  2 269.181 13.741 < .001 0.314 0.314
#>              method × grade    7.750  2   3.875  0.198   .821 0.007 0.007
#>            feedback × grade    5.556  1   5.556  0.284   .596 0.005 0.005
#>  method × feedback × grade  160.861  2  80.431  4.106   .021 0.120 0.120
#>                        Error 1175.333 60  19.589                          
#> 
#> == Simple effects and decomposition of interactions ==
#>              effect                                 at       SS df df_error
#>              method                      feedback = no  402.389  2       60
#>              method                     feedback = yes 1540.667  2       60
#>            feedback                   method = lecture    8.167  1       60
#>            feedback                method = discussion   84.375  1       60
#>            feedback                      method = self  876.042  1       60
#>  method × feedback                      grade = first   64.500  2       60
#>  method × feedback                     grade = second  634.722  2       60
#>              method       feedback = no,grade = second  244.333  2       60
#>              method      feedback = yes,grade = second 1115.444  2       60
#>            feedback    method = lecture,grade = second   30.083  1       60
#>            feedback method = discussion,grade = second   21.333  1       60
#>            feedback       method = self,grade = second  850.083  1       60
#>     method × grade                      feedback = no   50.389  2       60
#>     method × grade                     feedback = yes  118.222  2       60
#>   feedback × grade                   method = lecture   24.000  1       60
#>   feedback × grade                method = discussion    7.042  1       60
#>   feedback × grade                      method = self  135.375  1       60
#>            feedback        method = self,grade = first  161.333  1       60
#>               grade        method = self,feedback = no    0.333  1       60
#>               grade       method = self,feedback = yes  290.083  1       60
#>       F      p peta2 status
#>  10.271 < .001 0.255       
#>  39.325 < .001 0.567       
#>   0.417   .521 0.007       
#>   4.307   .042 0.067       
#>  44.721 < .001 0.427       
#>   1.646   .201 0.052       
#>  16.201 < .001 0.351       
#>   6.237   .003 0.172       
#>  28.471 < .001 0.487       
#>   1.536   .220 0.025       
#>   1.089   .301 0.018       
#>  43.396 < .001 0.420       
#>   1.286   .284 0.041       
#>   3.018   .056 0.091       
#>   1.225   .273 0.020       
#>   0.359   .551 0.006       
#>   6.911   .011 0.103       
#>   8.236   .006 0.121       
#>   0.017   .897 0.000       
#>  14.809 < .001 0.198       
#> 
#> == Multiple comparisons (Adjustment: shaffer) ==
#>  effect                            at               pair    diff     t df
#>  method                               lecture-discussion -10.208 7.990 60
#>  method                                     lecture-self  -8.208 6.425 60
#>  method                                  discussion-self   2.000 1.565 60
#>  method                 feedback = no lecture-discussion  -7.750 4.289 60
#>  method                 feedback = no       lecture-self  -1.583 0.876 60
#>  method                 feedback = no    discussion-self   6.167 3.413 60
#>  method                feedback = yes lecture-discussion -12.667 7.010 60
#>  method                feedback = yes       lecture-self -14.833 8.209 60
#>  method                feedback = yes    discussion-self  -2.167 1.199 60
#>  method  feedback = no,grade = second lecture-discussion  -7.167 2.805 60
#>  method  feedback = no,grade = second       lecture-self   1.167 0.457 60
#>  method  feedback = no,grade = second    discussion-self   8.333 3.261 60
#>  method feedback = yes,grade = second lecture-discussion -13.000 5.087 60
#>  method feedback = yes,grade = second       lecture-self -18.833 7.370 60
#>  method feedback = yes,grade = second    discussion-self  -5.833 2.283 60
#>       p  p_adj
#>  < .001 < .001
#>  < .001 < .001
#>    .123   .123
#>  < .001 < .001
#>    .384   .384
#>    .001   .001
#>  < .001 < .001
#>  < .001 < .001
#>    .235   .235
#>    .007   .007
#>    .650   .650
#>    .002   .005
#>  < .001 < .001
#>  < .001 < .001
#>    .026   .026
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
#>  id                                                     forms         
#>  desc                                                   table,fig     
#>  anova                                                  table         
#>  anova/method                                           stat,table,fig
#>  anova/feedback                                         stat,table,fig
#>  anova/grade                                            stat,table,fig
#>  anova/method:feedback                                  stat,table,fig
#>  anova/method:grade                                     stat,table,fig
#>  anova/feedback:grade                                   stat,table,fig
#>  anova/method:feedback:grade                            stat,table,fig
#>  simple/method@*                                        table,fig     
#>  simple/feedback@*                                      table,fig     
#>  simple/method:feedback@*                               table,fig     
#>  simple/method:grade@*                                  table,fig     
#>  simple/feedback:grade@*                                table,fig     
#>  simple/grade@*                                         table,fig     
#>  simple/method@feedback=no                              stat,table,fig
#>  simple/method@feedback=yes                             stat,table,fig
#>  simple/feedback@method=lecture                         stat,table,fig
#>  simple/feedback@method=discussion                      stat,table,fig
#>  simple/feedback@method=self                            stat,table,fig
#>  simple/method:feedback@grade=first                     stat,table,fig
#>  simple/method:feedback@grade=second                    stat,table,fig
#>  simple/method@feedback=no,grade=second                 stat,table,fig
#>  simple/method@feedback=yes,grade=second                stat,table,fig
#>  simple/feedback@method=lecture,grade=second            stat,table,fig
#>  simple/feedback@method=discussion,grade=second         stat,table,fig
#>  simple/feedback@method=self,grade=second               stat,table,fig
#>  simple/method:grade@feedback=no                        stat,table,fig
#>  simple/method:grade@feedback=yes                       stat,table,fig
#>  simple/feedback:grade@method=lecture                   stat,table,fig
#>  simple/feedback:grade@method=discussion                stat,table,fig
#>  simple/feedback:grade@method=self                      stat,table,fig
#>  simple/feedback@method=self,grade=first                stat,table,fig
#>  simple/grade@method=self,feedback=no                   stat,table,fig
#>  simple/grade@method=self,feedback=yes                  stat,table,fig
#>  mc/method                                              table,fig     
#>  mc/method@feedback=no                                  table,fig     
#>  mc/method@feedback=yes                                 table,fig     
#>  mc/method@feedback=no,grade=second                     table,fig     
#>  mc/method@feedback=yes,grade=second                    table,fig     
#>  mc/method@*                                            table,fig     
#>  mc/method/lecture-discussion                           stat,table    
#>  mc/method/lecture-self                                 stat,table    
#>  mc/method/discussion-self                              stat,table    
#>  mc/method@feedback=no/lecture-discussion               stat,table    
#>  mc/method@feedback=no/lecture-self                     stat,table    
#>  mc/method@feedback=no/discussion-self                  stat,table    
#>  mc/method@feedback=yes/lecture-discussion              stat,table    
#>  mc/method@feedback=yes/lecture-self                    stat,table    
#>  mc/method@feedback=yes/discussion-self                 stat,table    
#>  mc/method@feedback=no,grade=second/lecture-discussion  stat,table    
#>  mc/method@feedback=no,grade=second/lecture-self        stat,table    
#>  mc/method@feedback=no,grade=second/discussion-self     stat,table    
#>  mc/method@feedback=yes,grade=second/lecture-discussion stat,table    
#>  mc/method@feedback=yes,grade=second/lecture-self       stat,table    
#>  mc/method@feedback=yes,grade=second/discussion-self    stat,table    
#>  diff/feedback                                          stat          
#>  diff/grade                                             stat          
#>  diff/feedback@method=lecture                           stat          
#>  diff/feedback@method=discussion                        stat          
#>  diff/feedback@method=self                              stat          
#>  diff/feedback@method=lecture,grade=second              stat          
#>  diff/feedback@method=discussion,grade=second           stat          
#>  diff/feedback@method=self,grade=second                 stat          
#>  diff/feedback@method=self,grade=first                  stat          
#>  diff/grade@method=self,feedback=no                     stat          
#>  diff/grade@method=self,feedback=yes                    stat
```

1.  **ANOVA table**: start from the effect at the bottom,
    `method × feedback × grade` (the three-way interaction). Here it is
    significant (*p* = .021).
2.  **Simple effects and decomposition of interactions**:
    - The `method × feedback` rows (with `at` being `grade = first` and
      `grade = second`) are the simple interactions. The interaction is
      not significant in the first year and is significant in the second
      year.
    - The rows below them, with `at` such as
      `feedback = no,grade = second`, are the simple simple effects
      within the second year. For example, the effect of teaching method
      in the second year when feedback was given
      (`feedback = yes,grade = second`).
    - Because the two-way interaction `method × feedback` is also
      significant, its simple effects (the rows whose `at` has a single
      condition, such as `feedback = no`) are also shown.
3.  **Multiple comparisons**: which pairs of teaching methods (3 levels)
    differ. Use the `at` column to check within which condition each
    comparison was made.

## 4. Write it in your paper

``` r

anovaflow_stat(res, "anova/method:feedback:grade")
#> [1] "*F*(2, 60) = 4.11, *MS*~e~ = 19.59, *p* = .021, *η*~p~^2^ = .12"
anovaflow_stat(res, "simple/method:feedback@grade=second")
#> [1] "*F*(2, 60) = 16.20, *MS*~e~ = 19.59, *p* < .001, *η*~p~^2^ = .35"
anovaflow_stat(res, "simple/method:feedback@grade=first")
#> [1] "*F*(2, 60) = 1.65, *MS*~e~ = 19.59, *p* = .201, *η*~p~^2^ = .05"
anovaflow_stat(res, "simple/method@feedback=yes,grade=second")
#> [1] "*F*(2, 60) = 28.47, *MS*~e~ = 19.59, *p* < .001, *η*~p~^2^ = .49"
```

How to read the IDs: `"simple/method:feedback@grade=second"` is “the
simple interaction of teaching method × feedback within the second year
(`grade=second`)”, and `"simple/method@feedback=yes,grade=second"` is
“the simple simple effect of teaching method within the second year with
feedback”. After `@`, the fixed conditions are joined with `,`.

> The three-way interaction was significant, *F*(2, 60) = 4.11, *MS*<sub>e</sub>
> = 19.59, *p* = .021, *η*<sub>p</sub>² = .12. The simple interaction of
> teaching method and feedback was significant in the second year,
> *F*(2, 60) = 16.20, *MS*<sub>e</sub> = 19.59, *p* \< .001, *η*<sub>p</sub>² = .35, but
> not in the first year, *F*(2, 60) = 1.65, *MS*<sub>e</sub> = 19.59, *p* =
> .201, *η*<sub>p</sub>² = .05.

## 5. Tables and figures

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Score by Method, Feedback, and Grade (N = 72)](design-3b-en_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc")
```

![Figure showing the mean score for each teaching method, with separate
lines for feedback and separate panels for each school
year.](design-3b-en_files/figure-html/unnamed-chunk-8-1.png)

The third factor (school year) is split into panels (small figures). You
can choose which factor goes on the horizontal axis, the lines, and the
panels with `fig_x`, `fig_trace`, and `fig_panel`.

## Using your own data

``` r

res <- anovaflow(mydata, dv = score_column, between = c(factor1_column, factor2_column, factor3_column))
```
