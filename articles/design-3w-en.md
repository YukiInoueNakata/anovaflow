# Three-way within-subjects design

## When to use it

Use this design when you measure **the same people** in every condition
made by combining three factors.

Example: showing color words (for example, “red”) printed in colored
letters, and measuring reaction times for a task of reading the word
aloud and a task of naming the color of the letters (the Stroop task).
All 16 people take part in the 2 × 2 × 2 = 8 conditions of match between
word and color (congruent, incongruent) × task (reading, color naming) ×
responding hand (right, left).

If the three-way interaction is significant, anovaflow automatically
breaks it down in the order simple interactions → simple simple effects
(the idea is the same as in the [three-way between-subjects
design](https://yukiinouenakata.github.io/anovaflow/articles/design-3b-en.md)).

## Getting ready

``` r

library(anovaflow)
```

## The example data

``` r

head(anovaflow_within3)
#>    id congruent_read_right congruent_read_left congruent_name_right
#> 1 r01                  555                 569                  603
#> 2 r02                  579                 606                  700
#> 3 r03                  548                 546                  614
#> 4 r04                  514                 579                  657
#> 5 r05                  649                 597                  638
#> 6 r06                  581                 611                  672
#>   congruent_name_left incongruent_read_right incongruent_read_left
#> 1                 617                    546                   584
#> 2                 695                    647                   610
#> 3                 578                    550                   558
#> 4                 644                    591                   582
#> 5                 670                    595                   651
#> 6                 649                    637                   666
#>   incongruent_name_right incongruent_name_left
#> 1                    710                   715
#> 2                    766                   801
#> 3                    685                   760
#> 4                    700                   782
#> 5                    710                   746
#> 6                    782                   793
```

`anovaflow_within3` is made-up practice data. Each row is one person,
and the reaction times (milliseconds) in the 8 conditions are lined up
side by side. The column names have the form **“match_task_hand”** (for
example, `incongruent_name_left` means “incongruent, color naming, left
hand”).

## 1. Check the data

``` r

anovaflow_check(anovaflow_within3, within = -id, id = id, within_names = c("match", "task", "hand"))
#> 
#> == Design ==
#> Between-subjects: none
#> Within-subjects: match, task, hand
#> Dependent variable: y
#> N: 16
#> 
#> == Columns and conditions ==
#>                  column       match task  hand dv
#>    congruent_read_right   congruent read right  y
#>     congruent_read_left   congruent read  left  y
#>    congruent_name_right   congruent name right  y
#>     congruent_name_left   congruent name  left  y
#>  incongruent_read_right incongruent read right  y
#>   incongruent_read_left incongruent read  left  y
#>  incongruent_name_right incongruent name right  y
#>   incongruent_name_left incongruent name  left  y
#> 
#> == Values of factors (with counts) ==
#> match: congruent (16), incongruent (16)
#> task: read (16), name (16)
#> hand: right (16), left (16)
#> 
#> == Values of the dependent variable ==
#> y: range 514 - 820, distinct 98, NA 0
#> 
#> == Notes ==
#> No problems found.
```

| What you wrote | Meaning |
|----|----|
| `within = -id` | The columns of the within-subjects conditions. `-id` means “all columns except `id`”. Writing `congruent_read_right:incongruent_name_left` gives the same result |
| `id = id` | The column of participant numbers |
| `within_names = c("match", "task", "hand")` | The names of the first, second, and third factors when the column names are split into three at `_` |

Under “Columns and conditions”, check that the 8 columns are assigned
correctly.

## 2. Run the analysis

``` r

res <- anovaflow(anovaflow_within3, dv = rt, within = -id, id = id, within_names = c("match", "task", "hand"))
```

`dv = rt` is the name given to the dependent variable (rt stands for
reaction time).

## 3. Read the results

``` r

res
#> 
#> == Dependent variable: rt ==
#> Between-subjects: none
#> Within-subjects: match (congruent, incongruent); task (read, name); hand (right, left)
#> N used: 16
#> 
#> == Descriptive statistics ==
#>        match task  hand  n    mean     sd
#>    congruent read right 16 574.312 34.181
#>    congruent read  left 16 590.812 24.674
#>    congruent name right 16 643.000 37.486
#>    congruent name  left 16 654.938 34.118
#>  incongruent read right 16 599.688 36.046
#>  incongruent read  left 16 599.938 43.218
#>  incongruent name right 16 725.438 30.160
#>  incongruent name  left 16 771.000 30.047
#> 
#> == ANOVA table ==
#>                 Source         SS df         MS       F      p peta2 geta2
#>                  Error  81083.219 15   5405.548                           
#>                  match 108578.000  1 108578.000 254.968 < .001 0.944 0.437
#>            Error:match   6387.750 15    425.850                           
#>                   task 369155.281  1 369155.281 655.114 < .001 0.978 0.725
#>             Error:task   8452.469 15    563.498                           
#>                   hand  11026.125  1  11026.125  22.955 < .001 0.605 0.073
#>             Error:hand   7205.125 15    480.342                           
#>          match × task  53792.000  1  53792.000 112.886 < .001 0.883 0.278
#>       Error:match:task   7147.750 15    476.517                           
#>          match × hand    603.781  1    603.781   0.757   .398 0.048 0.004
#>       Error:match:hand  11964.469 15    797.631                           
#>           task × hand   3321.125  1   3321.125   7.869   .013 0.344 0.023
#>        Error:task:hand   6331.125 15    422.075                           
#>  match × task × hand   4975.031  1   4975.031   6.594   .021 0.305 0.034
#>  Error:match:task:hand  11317.219 15    754.481                           
#> df and p corrected by: GG
#> 
#> == Sphericity test and epsilons ==
#>           effect statistic    chi df    p    GG    HF    CM    LB
#>           Global     0.085 30.764 27 .305 0.614 0.891 0.847 0.143
#>            match     1.000  0.000  0      1.000 1.000 1.000 1.000
#>             task     1.000  0.000  0      1.000 1.000 1.000 1.000
#>             hand     1.000  0.000  0      1.000 1.000 1.000 1.000
#>       match:task     1.000  0.000  0      1.000 1.000 1.000 1.000
#>       match:hand     1.000  0.000  0      1.000 1.000 1.000 1.000
#>        task:hand     1.000  0.000  0      1.000 1.000 1.000 1.000
#>  match:task:hand     1.000  0.000  0      1.000 1.000 1.000 1.000
#> 
#> == Simple effects and decomposition of interactions ==
#>         effect                               at         SS df df_error        F
#>          match                      task = read   4761.000  1       15   12.146
#>          match                      task = name 157609.000  1       15  308.795
#>           task                match = congruent  70556.641  1       15  100.679
#>           task              match = incongruent 352390.641  1       15 1038.865
#>           task                     hand = right 151223.766  1       15  304.192
#>           task                      hand = left 221252.641  1       15  452.978
#>           hand                      task = read   1122.250  1       15    2.728
#>           hand                      task = name  13225.000  1       15   26.931
#>  match × task                     hand = right  13024.516  1       15   22.541
#>          match         task = read,hand = right   5151.125  1       15    6.859
#>          match         task = name,hand = right  54367.531  1       15  213.041
#>           task   match = congruent,hand = right  37743.781  1       15   41.167
#>           task match = incongruent,hand = right 126504.500  1       15  800.155
#>  match × task                      hand = left  45742.516  1       15   70.030
#>          match          task = read,hand = left    666.125  1       15    0.913
#>          match          task = name,hand = left 107764.031  1       15  149.902
#>           task    match = congruent,hand = left  32896.125  1       15   83.325
#>           task  match = incongruent,hand = left 234099.031  1       15  313.456
#>  match × hand                      task = read   1056.250  1       15    0.970
#>  match × hand                      task = name   4522.562  1       15    9.753
#>           hand    match = congruent,task = name   1140.031  1       15    2.288
#>           hand  match = incongruent,task = name  16607.531  1       15   36.372
#>   task × hand                match = congruent     83.266  1       15    0.136
#>   task × hand              match = incongruent   8212.891  1       15   14.517
#>           hand  match = incongruent,task = read      0.500  1       15    0.001
#>       p peta2 status
#>    .003 0.447       
#>  < .001 0.954       
#>  < .001 0.870       
#>  < .001 0.986       
#>  < .001 0.953       
#>  < .001 0.968       
#>    .119 0.154       
#>  < .001 0.642       
#>  < .001 0.600       
#>    .019 0.314       
#>  < .001 0.934       
#>  < .001 0.733       
#>  < .001 0.982       
#>  < .001 0.824       
#>    .354 0.057       
#>  < .001 0.909       
#>  < .001 0.847       
#>  < .001 0.954       
#>    .340 0.061       
#>    .007 0.394       
#>    .151 0.132       
#>  < .001 0.708       
#>    .717 0.009       
#>    .002 0.492       
#>    .981 0.000       
#> Follow-up tests are exploratory; the error rate across all of them is not controlled. 
#> 
#> == Results that can be extracted ==
#>  id                                       forms         
#>  desc                                     table,fig     
#>  anova                                    table         
#>  anova/match                              stat,table,fig
#>  anova/task                               stat,table,fig
#>  anova/hand                               stat,table,fig
#>  anova/match:task                         stat,table,fig
#>  anova/match:hand                         stat,table,fig
#>  anova/task:hand                          stat,table,fig
#>  anova/match:task:hand                    stat,table,fig
#>  simple/match@*                           table,fig     
#>  simple/task@*                            table,fig     
#>  simple/hand@*                            table,fig     
#>  simple/match:task@*                      table,fig     
#>  simple/match:hand@*                      table,fig     
#>  simple/task:hand@*                       table,fig     
#>  simple/match@task=read                   stat,table,fig
#>  simple/match@task=name                   stat,table,fig
#>  simple/task@match=congruent              stat,table,fig
#>  simple/task@match=incongruent            stat,table,fig
#>  simple/task@hand=right                   stat,table,fig
#>  simple/task@hand=left                    stat,table,fig
#>  simple/hand@task=read                    stat,table,fig
#>  simple/hand@task=name                    stat,table,fig
#>  simple/match:task@hand=right             stat,table,fig
#>  simple/match@task=read,hand=right        stat,table,fig
#>  simple/match@task=name,hand=right        stat,table,fig
#>  simple/task@match=congruent,hand=right   stat,table,fig
#>  simple/task@match=incongruent,hand=right stat,table,fig
#>  simple/match:task@hand=left              stat,table,fig
#>  simple/match@task=read,hand=left         stat,table,fig
#>  simple/match@task=name,hand=left         stat,table,fig
#>  simple/task@match=congruent,hand=left    stat,table,fig
#>  simple/task@match=incongruent,hand=left  stat,table,fig
#>  simple/match:hand@task=read              stat,table,fig
#>  simple/match:hand@task=name              stat,table,fig
#>  simple/hand@match=congruent,task=name    stat,table,fig
#>  simple/hand@match=incongruent,task=name  stat,table,fig
#>  simple/task:hand@match=congruent         stat,table,fig
#>  simple/task:hand@match=incongruent       stat,table,fig
#>  simple/hand@match=incongruent,task=read  stat,table,fig
#>  diff/match                               stat          
#>  diff/task                                stat          
#>  diff/hand                                stat          
#>  diff/match@task=read                     stat          
#>  diff/match@task=name                     stat          
#>  diff/task@match=congruent                stat          
#>  diff/task@match=incongruent              stat          
#>  diff/task@hand=right                     stat          
#>  diff/task@hand=left                      stat          
#>  diff/hand@task=read                      stat          
#>  diff/hand@task=name                      stat          
#>  diff/match@task=read,hand=right          stat          
#>  diff/match@task=name,hand=right          stat          
#>  diff/task@match=congruent,hand=right     stat          
#>  diff/task@match=incongruent,hand=right   stat          
#>  diff/match@task=read,hand=left           stat          
#>  diff/match@task=name,hand=left           stat          
#>  diff/task@match=congruent,hand=left      stat          
#>  diff/task@match=incongruent,hand=left    stat          
#>  diff/hand@match=congruent,task=name      stat          
#>  diff/hand@match=incongruent,task=name    stat          
#>  diff/hand@match=incongruent,task=read    stat
```

1.  **ANOVA table**: `match × task × hand` (the three-way interaction)
    is significant.
2.  **Sphericity**: in this example all three factors have 2 levels, so
    no sphericity correction is needed (the epsilons of all effects are
    1).
3.  **Simple effects and decomposition of interactions**:
    - The `match × task` rows (with `at` being `hand = right` and
      `hand = left`) are the simple interactions.
    - The `match` rows below them (with `at` such as
      `task = read,hand = left`) are the simple simple effects. Only
      when reading aloud and responding with the left hand is the
      difference between congruent and incongruent not significant.
4.  **Multiple comparisons**: every factor has 2 levels, so no multiple
    comparisons are needed (each simple simple effect is itself a
    comparison of two conditions).

## 4. Write it in your paper

``` r

anovaflow_stat(res, "anova/match:task:hand")
#> [1] "*F*(1, 15) = 6.59, *MS*~e~ = 754.48, *p* = .021, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/match@task=read,hand=right")
#> [1] "*F*(1, 15) = 6.86, *MS*~e~ = 750.99, *p* = .019, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/match@task=read,hand=left")
#> [1] "*F*(1, 15) = 0.91, *MS*~e~ = 729.39, *p* = .354, *η*~p~^2^ = .06"
```

> The three-way interaction of match, task, and hand was significant,
> *F*(1, 15) = 6.59, *MS*<sub>e</sub> = 754.48, *p* = .021, *η*<sub>p</sub>² = .31. In
> the reading task, the effect of match was significant when
> participants responded with the right hand, *F*(1, 15) = 6.86,
> *MS*<sub>e</sub> = 750.99, *p* = .019, *η*<sub>p</sub>² = .31, but not with the left
> hand, *F*(1, 15) = 0.91, *MS*<sub>e</sub> = 729.39, *p* = .354, *η*<sub>p</sub>² =
> .06.

## 5. Tables and figures

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Rt by Match, Task, and Hand (N = 16)](design-3w-en_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc", fig_x = task, fig_trace = match, fig_panel = hand, error = "cind")
```

![Figure showing the mean reaction time for each task, with separate
lines for congruent and incongruent and separate panels for each
hand.](design-3w-en_files/figure-html/unnamed-chunk-8-1.png)

## Using your own data

Name your columns in the form “level of factor 1_level of factor 2_level
of factor 3”.

``` r

res <- anovaflow(mydata, dv = dv_name, within = -id_column, id = id_column,
                within_names = c("factor1_name", "factor2_name", "factor3_name"))
```

If there are other columns besides the participant number (such as age),
select only the condition columns, as in
`within = first_column:last_column`, instead of `-id`.
