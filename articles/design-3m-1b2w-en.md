# Three-way mixed design (1 between x 2 within)

## When to use it

This design has one between-subjects factor and two within-subjects
factors.

Example: dividing 24 people into a group that memorizes by “repeating”
and a group that memorizes by “imagining”, having everyone memorize
concrete and abstract words, and counting how many they can recall
immediately, 1 day later, and 1 week later. This is memorization method
(between-subjects) × word type (within-subjects) × delay
(within-subjects).

## Getting ready

``` r

library(anovaflow)
```

## The example data

``` r

head(anovaflow_within2)
#>    id      group concrete_immediate concrete_day concrete_week
#> 1 m01 repetition                 14           13             9
#> 2 m02 repetition                 15           13            10
#> 3 m03 repetition                 13            8             8
#> 4 m04 repetition                 14            9             8
#> 5 m05 repetition                 14           11             7
#> 6 m06 repetition                 16           14            12
#>   abstract_immediate abstract_day abstract_week
#> 1                 12            7             5
#> 2                 14            7             8
#> 3                 13            6             4
#> 4                 12            9             6
#> 5                 13            9             5
#> 6                 15           11             8
```

| Column | Meaning |
|----|----|
| `id` | Participant number |
| `group` | Memorization method (`repetition`, `imagery`). Between-subjects |
| `concrete_immediate` to `abstract_week` | Number of words recalled in the 6 conditions of “word type_delay”. Within-subjects |

## 1. Check the data

``` r

anovaflow_check(anovaflow_within2, between = group, within = concrete_immediate:abstract_week, id = id,
          within_names = c("word", "delay"))
#> 
#> == Design ==
#> Between-subjects: group
#> Within-subjects: word, delay
#> Dependent variable: y
#> N: 24
#> 
#> == Columns and conditions ==
#>              column     word     delay dv
#>  concrete_immediate concrete immediate  y
#>        concrete_day concrete       day  y
#>       concrete_week concrete      week  y
#>  abstract_immediate abstract immediate  y
#>        abstract_day abstract       day  y
#>       abstract_week abstract      week  y
#> 
#> == Values of factors (with counts) ==
#> group: repetition (12), imagery (12)
#> word: concrete (24), abstract (24)
#> delay: immediate (24), day (24), week (24)
#> 
#> == Values of the dependent variable ==
#> y: range  2 - 19, distinct 18, NA 0
#> 
#> == Participants per between-subjects cell (y) ==
#>       group  n
#>  repetition 12
#>     imagery 12
#> 
#> == Notes ==
#> No problems found.
```

| What you wrote | Meaning |
|----|----|
| `between = group` | The column of the between-subjects factor |
| `within = concrete_immediate:abstract_week` | The 6 columns of the within-subjects conditions |
| `within_names = c("word", "delay")` | The part of the column name before `_` is `word`, and the part after it is `delay` |

## 2. Run the analysis

``` r

res <- anovaflow(anovaflow_within2, dv = recall, between = group, within = concrete_immediate:abstract_week,
                id = id, within_names = c("word", "delay"))
```

## 3. Read the results

``` r

res
#> 
#> == Dependent variable: recall ==
#> Between-subjects: group (repetition, imagery)
#> Within-subjects: word (concrete, abstract); delay (immediate, day, week)
#> N used: 24
#> 
#> == Descriptive statistics ==
#>       group     word     delay  n   mean    sd
#>  repetition concrete immediate 12 14.167 1.992
#>  repetition concrete       day 12 11.000 2.558
#>  repetition concrete      week 12  9.000 1.651
#>  repetition abstract immediate 12 13.000 1.595
#>  repetition abstract       day 12  7.833 1.801
#>  repetition abstract      week 12  5.667 1.875
#>     imagery concrete immediate 12 16.000 2.045
#>     imagery concrete       day 12 14.250 1.815
#>     imagery concrete      week 12 12.833 2.209
#>     imagery abstract immediate 12 13.083 1.832
#>     imagery abstract       day 12  9.000 2.174
#>     imagery abstract      week 12  5.917 1.379
#> 
#> == ANOVA table ==
#>                  Source      SS     df      MS       F      p peta2 geta2
#>                   group 108.507  1.000 108.507   8.140   .009 0.270 0.180
#>                   Error 293.264 22.000  13.330                           
#>                    word 517.563  1.000 517.563 228.044 < .001 0.912 0.512
#>           group × word  55.007  1.000  55.007  24.237 < .001 0.524 0.100
#>              Error:word  49.931 22.000   2.270                           
#>                   delay 797.167  1.751 455.369 340.905 < .001 0.939 0.618
#>          group × delay  11.056  1.751   6.315   4.728   .018 0.177 0.022
#>             Error:delay  51.444 44.000   1.169                           
#>           word × delay  60.167  1.621  37.110  13.355 < .001 0.378 0.109
#>  group × word × delay   5.722  1.621   3.529   1.270   .287 0.055 0.011
#>        Error:word:delay  99.111 44.000   2.253                           
#> df and p corrected by: GG
#> 
#> == Sphericity test and epsilons ==
#>      effect statistic    chi df    p    GG    HF    CM    LB
#>      Global     0.356 20.777 14 .110 0.746 0.918 0.896 0.200
#>        word     1.000  0.000  0      1.000 1.000 1.000 1.000
#>       delay     0.858  3.228  2 .199 0.875 0.945 0.922 0.500
#>  word:delay     0.766  5.586  2 .061 0.811 0.866 0.845 0.500
#> 
#> == Simple effects and decomposition of interactions ==
#>  effect                 at      SS    df df_error       F      p peta2 status
#>   group    word = concrete 159.014 1.000   22.000  18.655 < .001 0.459       
#>   group    word = abstract   4.500 1.000   22.000   0.636   .434 0.028       
#>    word group = repetition 117.556 1.000   11.000 109.792 < .001 0.909       
#>    word    group = imagery 455.014 1.000   11.000 131.187 < .001 0.923       
#>   group  delay = immediate  11.021 1.000   22.000   2.016   .170 0.084       
#>   group        delay = day  58.521 1.000   22.000   9.907   .005 0.310       
#>   group       delay = week  50.021 1.000   22.000  11.650   .002 0.346       
#>   delay group = repetition 486.111 1.893   20.825 288.174 < .001 0.963       
#>   delay    group = imagery 322.111 1.641   18.047 107.733 < .001 0.907       
#>    word  delay = immediate  50.021 1.000   22.000  32.091 < .001 0.593       
#>    word        delay = day 212.521 1.000   22.000  70.885 < .001 0.763       
#>    word       delay = week 315.188 1.000   22.000 142.117 < .001 0.866       
#>   delay    word = concrete 210.583 1.706   37.532  49.256 < .001 0.691       
#>   delay    word = abstract 646.750 1.581   34.782 251.832 < .001 0.920       
#> 
#> == Multiple comparisons (Adjustment: shaffer) ==
#>  effect                 at           pair  diff      t df      p  p_adj
#>   delay                     immediate-day 3.542 15.784 22 < .001 < .001
#>   delay                    immediate-week 5.708 31.891 22 < .001 < .001
#>   delay                          day-week 2.167  8.580 22 < .001 < .001
#>   delay group = repetition  immediate-day 4.167 16.261 11 < .001 < .001
#>   delay group = repetition immediate-week 6.250 25.794 11 < .001 < .001
#>   delay group = repetition       day-week 2.083  7.084 11 < .001 < .001
#>   delay    group = imagery  immediate-day 2.917  7.917 11 < .001 < .001
#>   delay    group = imagery immediate-week 5.167 19.606 11 < .001 < .001
#>   delay    group = imagery       day-week 2.250  5.480 11 < .001 < .001
#>   delay    word = concrete  immediate-day 2.458  6.399 22 < .001 < .001
#>   delay    word = concrete immediate-week 4.167 11.336 22 < .001 < .001
#>   delay    word = concrete       day-week 1.708  3.405 22   .003   .003
#>   delay    word = abstract  immediate-day 4.625 13.885 22 < .001 < .001
#>   delay    word = abstract immediate-week 7.250 30.248 22 < .001 < .001
#>   delay    word = abstract       day-week 2.625  6.719 22 < .001 < .001
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
#>  id                                       forms         
#>  desc                                     table,fig     
#>  anova                                    table         
#>  anova/group                              stat,table,fig
#>  anova/word                               stat,table,fig
#>  anova/group:word                         stat,table,fig
#>  anova/delay                              stat,table,fig
#>  anova/group:delay                        stat,table,fig
#>  anova/word:delay                         stat,table,fig
#>  anova/group:word:delay                   stat,table,fig
#>  simple/group@*                           table,fig     
#>  simple/word@*                            table,fig     
#>  simple/delay@*                           table,fig     
#>  simple/group@word=concrete               stat,table,fig
#>  simple/group@word=abstract               stat,table,fig
#>  simple/word@group=repetition             stat,table,fig
#>  simple/word@group=imagery                stat,table,fig
#>  simple/group@delay=immediate             stat,table,fig
#>  simple/group@delay=day                   stat,table,fig
#>  simple/group@delay=week                  stat,table,fig
#>  simple/delay@group=repetition            stat,table,fig
#>  simple/delay@group=imagery               stat,table,fig
#>  simple/word@delay=immediate              stat,table,fig
#>  simple/word@delay=day                    stat,table,fig
#>  simple/word@delay=week                   stat,table,fig
#>  simple/delay@word=concrete               stat,table,fig
#>  simple/delay@word=abstract               stat,table,fig
#>  mc/delay                                 table,fig     
#>  mc/delay@group=repetition                table,fig     
#>  mc/delay@group=imagery                   table,fig     
#>  mc/delay@word=concrete                   table,fig     
#>  mc/delay@word=abstract                   table,fig     
#>  mc/delay@*                               table,fig     
#>  mc/delay/immediate-day                   stat,table    
#>  mc/delay/immediate-week                  stat,table    
#>  mc/delay/day-week                        stat,table    
#>  mc/delay@group=repetition/immediate-day  stat,table    
#>  mc/delay@group=repetition/immediate-week stat,table    
#>  mc/delay@group=repetition/day-week       stat,table    
#>  mc/delay@group=imagery/immediate-day     stat,table    
#>  mc/delay@group=imagery/immediate-week    stat,table    
#>  mc/delay@group=imagery/day-week          stat,table    
#>  mc/delay@word=concrete/immediate-day     stat,table    
#>  mc/delay@word=concrete/immediate-week    stat,table    
#>  mc/delay@word=concrete/day-week          stat,table    
#>  mc/delay@word=abstract/immediate-day     stat,table    
#>  mc/delay@word=abstract/immediate-week    stat,table    
#>  mc/delay@word=abstract/day-week          stat,table    
#>  diff/group                               stat          
#>  diff/word                                stat          
#>  diff/group@word=concrete                 stat          
#>  diff/group@word=abstract                 stat          
#>  diff/word@group=repetition               stat          
#>  diff/word@group=imagery                  stat          
#>  diff/group@delay=immediate               stat          
#>  diff/group@delay=day                     stat          
#>  diff/group@delay=week                    stat          
#>  diff/word@delay=immediate                stat          
#>  diff/word@delay=day                      stat          
#>  diff/word@delay=week                     stat
```

1.  **ANOVA table**: the three-way interaction `group × word × delay` is
    not significant. All three two-way interactions are significant.
    - `group × word`: the benefit of memorizing with imagery is larger
      for concrete words
    - `group × delay`: the difference between memorization methods grows
      larger as time passes
    - `word × delay`: abstract words are forgotten faster
2.  **Simple effects**: simple effects are shown for each significant
    two-way interaction. For example, the `group` rows (with `at` being
    `word = concrete` and `word = abstract`) are the differences between
    memorization methods for each word type. The difference is
    significant for concrete words and not significant for abstract
    words.
3.  **Multiple comparisons**: which pairs of delays (3 levels) differ.

## 4. Write it in your paper

``` r

anovaflow_stat(res, "anova/group:word")
#> [1] "*F*(1, 22) = 24.24, *MS*~e~ = 2.27, *p* < .001, *η*~p~^2^ = .52"
anovaflow_stat(res, "simple/group@word=concrete")
#> [1] "*F*(1, 22) = 18.65, *MS*~e~ = 8.52, *p* < .001, *η*~p~^2^ = .46"
anovaflow_stat(res, "simple/group@word=abstract")
#> [1] "*F*(1, 22) = 0.64, *MS*~e~ = 7.08, *p* = .434, *η*~p~^2^ = .03"
```

> The interaction between memorization method and word type was
> significant, *F*(1, 22) = 24.24, *MS*<sub>e</sub> = 2.27, *p* \< .001,
> *η*<sub>p</sub>² = .52. Analyses of simple effects showed that, for concrete
> words, the imagery group recalled more words than the repetition
> group, *F*(1, 22) = 18.65, *MS*<sub>e</sub> = 8.52, *p* \< .001, *η*<sub>p</sub>² =
> .46, whereas for abstract words the groups did not differ, *F*(1, 22)
> = 0.64, *MS*<sub>e</sub> = 7.08, *p* = .434, *η*<sub>p</sub>² = .03.

## 5. Tables and figures

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Recall by Group, Word, and Delay (N = 24)](design-3m-1b2w-en_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc", fig_x = delay, fig_trace = group, fig_panel = word)
```

![Figure showing the mean number of words recalled at each delay, with
separate lines for each memorization method and separate panels for each
word type.](design-3m-1b2w-en_files/figure-html/unnamed-chunk-8-1.png)

## Using your own data

``` r

res <- anovaflow(mydata, dv = dv_name, between = group_column, within = first_condition_column:last_condition_column,
                id = id_column, within_names = c("factor1_name", "factor2_name"))
```
