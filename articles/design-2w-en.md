# Two-way within-subjects design

## When to use it

Use this design when you measure **the same people** under every
condition made by combining two factors.

Example: 24 people memorize concrete words (for example, “apple”) and
abstract words (for example, “freedom”), and you count how many they can
recall right away, after 1 day, and after 1 week. Everyone takes part in
all 6 conditions: word type (2) × delay (3).

The ANOVA table shows two main effects and the interaction. If the
interaction is significant, you go on to simple effects (the same idea
as in the [two-way between-subjects
design](https://yukiinouenakata.github.io/anovaflow/articles/design-2b-en.md)).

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

`anovaflow_within2` is a made-up practice dataset. Each row is one
person, and the numbers of words recalled in the six conditions are
lined up side by side (wide).

| Column | Meaning |
|----|----|
| `id` | Participant number |
| `group` | Memorization strategy (not used on this page) |
| `concrete_immediate` | Concrete words, recalled right away |
| `concrete_day` | Concrete words, after 1 day |
| `concrete_week` | Concrete words, after 1 week |
| `abstract_immediate`, `abstract_day`, `abstract_week` | Abstract words, right away, after 1 day, and after 1 week |

What matters is that the column names have the form
**“wordtype_delay”**. anovaflow splits each column name into two at `_`,
and reads the first part as a level of the first factor and the second
part as a level of the second factor.

## 1. Check the data

``` r

anovaflow_check(anovaflow_within2, within = concrete_immediate:abstract_week, id = id,
          within_names = c("word", "delay"))
#> 
#> == Design ==
#> Between-subjects: none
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
#> word: concrete (24), abstract (24)
#> delay: immediate (24), day (24), week (24)
#> 
#> == Values of the dependent variable ==
#> y: range  2 - 19, distinct 18, NA 0
#> 
#> == Notes ==
#> No problems found.
```

| What you wrote | Meaning |
|----|----|
| `within = concrete_immediate:abstract_week` | The columns of the within-subjects conditions (the 6 columns from `concrete_immediate` to `abstract_week`) |
| `id = id` | The column of participant numbers |
| `within_names = c("word", "delay")` | The names of the factors. The part of the column name before `_` is `word` (word type), and the part after it is `delay`. The order matches the order of the parts in the column names |

In the “Columns and conditions” table, be sure to check which
combination of `word` and `delay` each of the six columns became.

If the column names have no `_`, or follow no rule, you can specify the
correspondence with `names_pattern =` or `columns =` (see
“[FAQ](https://yukiinouenakata.github.io/anovaflow/articles/faq-en.md)”).

## 2. Run the analysis

``` r

res <- anovaflow(anovaflow_within2, dv = recall, within = concrete_immediate:abstract_week, id = id,
                within_names = c("word", "delay"))
```

`dv = recall` is the name you give to the dependent variable (in wide
data, it does not choose a column; if you leave it out, it becomes `y`).

## 3. Read the results

``` r

res
#> 
#> == Dependent variable: recall ==
#> Between-subjects: none
#> Within-subjects: word (concrete, abstract); delay (immediate, day, week)
#> N used: 24
#> 
#> == Descriptive statistics ==
#>      word     delay  n   mean    sd
#>  concrete immediate 24 15.083 2.185
#>  concrete       day 24 12.625 2.732
#>  concrete      week 24 10.917 2.733
#>  abstract immediate 24 13.042 1.681
#>  abstract       day 24  8.417 2.041
#>  abstract      week 24  5.792 1.615
#> 
#> == ANOVA table ==
#>            Source      SS     df      MS       F      p peta2 geta2
#>             Error 401.771 23.000  17.468                           
#>              word 517.563  1.000 517.563 113.438 < .001 0.831 0.434
#>        Error:word 104.938 23.000   4.563                           
#>             delay 797.167  1.894 420.898 293.357 < .001 0.927 0.542
#>       Error:delay  62.500 46.000   1.359                           
#>     word × delay  60.167  1.651  36.442  13.200 < .001 0.365 0.082
#>  Error:word:delay 104.833 46.000   2.279                           
#> df and p corrected by: GG
#> 
#> == Sphericity test and epsilons ==
#>      effect statistic    chi df    p    GG    HF    CM    LB
#>      Global     0.221 31.848 14 .004 0.672 0.801 0.784 0.200
#>        word     1.000  0.000  0      1.000 1.000 1.000 1.000
#>       delay     0.944  1.268  2 .531 0.947 1.029 1.007 0.500
#>  word:delay     0.789  5.224  2 .073 0.826 0.881 0.862 0.500
#> 
#> == Simple effects and decomposition of interactions ==
#>  effect                at      SS    df df_error       F      p peta2 status
#>    word delay = immediate  50.021 1.000   23.000  26.460 < .001 0.535       
#>    word       delay = day 212.521 1.000   23.000  61.889 < .001 0.729       
#>    word      delay = week 315.188 1.000   23.000  83.027 < .001 0.783       
#>   delay   word = concrete 210.583 1.868   42.964  45.372 < .001 0.664       
#>   delay   word = abstract 646.750 1.559   35.856 245.534 < .001 0.914       
#> 
#> == Multiple comparisons (Adjustment: shaffer) ==
#>  effect              at           pair  diff      t df      p  p_adj
#>   delay                  immediate-day 3.542 13.876 23 < .001 < .001
#>   delay                 immediate-week 5.708 27.400 23 < .001 < .001
#>   delay                       day-week 2.167  8.752 23 < .001 < .001
#>   delay word = concrete  immediate-day 2.458  6.090 23 < .001 < .001
#>   delay word = concrete immediate-week 4.167 10.026 23 < .001 < .001
#>   delay word = concrete       day-week 1.708  3.455 23   .002   .002
#>   delay word = abstract  immediate-day 4.625 13.414 23 < .001 < .001
#>   delay word = abstract immediate-week 7.250 30.843 23 < .001 < .001
#>   delay word = abstract       day-week 2.625  6.665 23 < .001 < .001
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
#>  id                                    forms         
#>  desc                                  table,fig     
#>  anova                                 table         
#>  anova/word                            stat,table,fig
#>  anova/delay                           stat,table,fig
#>  anova/word:delay                      stat,table,fig
#>  simple/word@*                         table,fig     
#>  simple/delay@*                        table,fig     
#>  simple/word@delay=immediate           stat,table,fig
#>  simple/word@delay=day                 stat,table,fig
#>  simple/word@delay=week                stat,table,fig
#>  simple/delay@word=concrete            stat,table,fig
#>  simple/delay@word=abstract            stat,table,fig
#>  mc/delay                              table,fig     
#>  mc/delay@word=concrete                table,fig     
#>  mc/delay@word=abstract                table,fig     
#>  mc/delay@*                            table,fig     
#>  mc/delay/immediate-day                stat,table    
#>  mc/delay/immediate-week               stat,table    
#>  mc/delay/day-week                     stat,table    
#>  mc/delay@word=concrete/immediate-day  stat,table    
#>  mc/delay@word=concrete/immediate-week stat,table    
#>  mc/delay@word=concrete/day-week       stat,table    
#>  mc/delay@word=abstract/immediate-day  stat,table    
#>  mc/delay@word=abstract/immediate-week stat,table    
#>  mc/delay@word=abstract/day-week       stat,table    
#>  diff/word                             stat          
#>  diff/word@delay=immediate             stat          
#>  diff/word@delay=day                   stat          
#>  diff/word@delay=week                  stat
```

1.  **Descriptive statistics**: the means of the six conditions of word
    type × delay. Recall falls over time for both kinds of words, and
    more steeply for abstract words.
2.  **ANOVA table**: all three of `word`, `delay`, and `word × delay`
    are significant. In a within-subjects design, each effect has its
    own error (such as `Error:word`).
3.  **Sphericity test and epsilons**: effects that include `delay`,
    which has three levels, have their degrees of freedom corrected with
    the Greenhouse-Geisser method (so `df` has decimals). `word` has two
    levels and needs no correction, so its epsilon is 1. The first row,
    `Global`, is a test over all within-subject conditions, shown for
    reference.
4.  **Simple effects and decomposition of interactions**: the effect of
    word type at each delay (concrete words are recalled better at every
    delay), and the effect of delay for each word type.
5.  **Multiple comparisons**: for delay (3 levels), which pairs differ.

## 4. Write it in your paper

``` r

anovaflow_stat(res, "anova/word:delay")
#> [1] "*F*(1.65, 37.97) = 13.20, *MS*~e~ = 2.28, *p* < .001, *η*~p~^2^ = .36"
anovaflow_stat(res, "simple/word@delay=week")
#> [1] "*F*(1, 23) = 83.03, *MS*~e~ = 3.80, *p* < .001, *η*~p~^2^ = .78"
```

> The interaction between word type and delay was significant, *F*(1.65,
> 37.97) = 13.20, *MS*<sub>e</sub> = 2.28, *p* \< .001, *η*<sub>p</sub>² = .36. After 1
> week, concrete words were recalled more than abstract words, *F*(1,
> 23) = 83.03, *MS*<sub>e</sub> = 3.80, *p* \< .001, *η*<sub>p</sub>² = .78.

## 5. Tables and figures

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Recall by Word and Delay (N = 24)](design-2w-en_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc", fig_x = delay, error = "cind")
```

![Figure showing the mean number of words recalled at each delay, with
separate lines for word
type.](design-2w-en_files/figure-html/unnamed-chunk-8-1.png)

`fig_x = delay` puts delay on the horizontal axis. In figures that
compare within-subjects conditions, we recommend `error = "cind"`.

## Using your own data

The easiest way is to name your columns in the form “level of factor
1_level of factor 2” (for example, `a1_b1`, `a1_b2`, `a2_b1`, `a2_b2`).

``` r

res <- anovaflow(mydata, dv = dv_name, within = first_column:last_column, id = id_column,
                within_names = c("factor1_name", "factor2_name"))
```
