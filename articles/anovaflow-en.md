# Getting started with anovaflow

## What anovaflow can do

anovaflow is a package for running the **analysis of variance** (ANOVA),
which is widely used in psychology experiments and surveys, in R. The
computations are written from the formulas in published papers.

With a single command, it does all of the following:

- Descriptive statistics (the mean, standard deviation and number of
  participants for each condition)
- The ANOVA table
- **Simple effects** when an interaction is significant (with three
  factors, down to simple interactions and simple simple effects)
- **Multiple comparisons** for factors with three or more levels

From the results you can make the statistics you write in the text of a
paper (e.g., *F*(1, 22) = 10.00, *MS*<sub>e</sub> = 3.48, *p* = .005, *η*<sub>p</sub>² =
.31), tables and figures in the APA and Japanese Psychological
Association styles, and Word and Excel files.

## Map of the guide

| What you want to know | Page to read |
|----|----|
| From setting up R to your first analysis | This page |
| The shape of your data (wide and long) and how to read it in | [Data shapes and reading data](https://yukiinouenakata.github.io/anovaflow/articles/data-shape-en.md) |
| How to write the analysis for your design and how to read the results | The “Usage by design” table below |
| Statistics for the text, tables, figures and saving to Word | [Turning results into text, tables and figures](https://yukiinouenakata.github.io/anovaflow/articles/results-en.md) |
| Changing the names of factors and levels | [Changing displayed names](https://yukiinouenakata.github.io/anovaflow/articles/labels-en.md) |
| Problems such as “I want to change the table title” | [Frequently asked questions](https://yukiinouenakata.github.io/anovaflow/articles/faq-en.md) |
| An overview of the functions and arguments | [Functions and arguments](https://yukiinouenakata.github.io/anovaflow/articles/functions-en.md) |
| Asking ChatGPT or another LLM how to use the package | [When asking an LLM](https://yukiinouenakata.github.io/anovaflow/articles/llm-en.md) |

### Usage by design

A **between-subjects** factor is “groups that people are divided into”
(each person belongs to only one group). A **within-subjects** factor is
“conditions in which the same person is measured several times”
(everyone takes part in every condition). Open the page that matches
your design.

| Number of factors | Between-subjects only | Within-subjects only | Mixed (both between and within) |
|----|----|----|----|
| 1 | [One between-subjects factor](https://yukiinouenakata.github.io/anovaflow/articles/design-1b-en.md) | [One within-subjects factor](https://yukiinouenakata.github.io/anovaflow/articles/design-1w-en.md) | None |
| 2 | [Two between-subjects factors](https://yukiinouenakata.github.io/anovaflow/articles/design-2b-en.md) | [Two within-subjects factors](https://yukiinouenakata.github.io/anovaflow/articles/design-2w-en.md) | [1 between x 1 within](https://yukiinouenakata.github.io/anovaflow/articles/design-2m-en.md) |
| 3 | [Three between-subjects factors](https://yukiinouenakata.github.io/anovaflow/articles/design-3b-en.md) | [Three within-subjects factors](https://yukiinouenakata.github.io/anovaflow/articles/design-3w-en.md) | [2 between x 1 within](https://yukiinouenakata.github.io/anovaflow/articles/design-3m-2b1w-en.md), [1 between x 2 within](https://yukiinouenakata.github.io/anovaflow/articles/design-3m-1b2w-en.md) |

Designs with four or more factors can be analysed in the same way.

## 1. Setting up (only the first time)

### Install R and RStudio

1.  Install **R**: go to <https://cran.r-project.org/> and download and
    install the version for your computer (Windows or Mac).
2.  Install **RStudio**: go to
    <https://posit.co/download/rstudio-desktop/> and download and
    install the free version (RStudio Desktop). RStudio is a window that
    makes R easier to use.
3.  Open RStudio. If you type a command into the pane labelled “Console”
    (bottom left, or left) and press Enter, the command runs.

### Install anovaflow

Type the following two lines into the Console (press Enter after each
line).

``` r

install.packages("remotes")
remotes::install_github("YukiInoueNakata/anovaflow")
```

The first line installs a tool for installing packages from GitHub
(remotes), and the second line installs anovaflow. If you are asked
“Update all/some/none?” along the way, it is fine to type `3` (None) and
press Enter.

To export to Word, Excel or image files, you need some additional
packages. To install them all at once, use the following line.

``` r

install.packages(c("officer", "zip", "xml2", "openxlsx2", "svglite", "webshot2"))
```

## 2. What to do each time

Each time you start R (RStudio), run the following line. It is the
command that makes the package ready to use.

``` r

library(anovaflow)
```

## 3. Your first analysis (5 minutes)

Let’s try everything once with the practice data that come with the
package.

### Look at the data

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

`anovaflow_example` is the name of fictitious practice data.
[`head()`](https://rdrr.io/r/utils/head.html) is a command that shows
the first 6 rows. Each row is one person, and there are the following
columns.

| Column | Meaning |
|----|----|
| `id` | Participant number |
| `group` | Group (`control` = control group, `training` = training group) |
| `sex` | Sex |
| `pre`, `post`, `follow` | Scores before the practice (pretest), right after it (posttest) and some time later (follow-up) |

This is a two-factor mixed design with group (2 levels) and time (3
occasions). We want to find out “whether scores improved only in the
training group”.

### Check the data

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
| `anovaflow_check(` | The function that checks the data. It does not run the analysis; it checks the factors, the numbers of participants, missing values, values that are not numbers, and so on |
| `anovaflow_example` | The name of the data to use |
| `between = group` | The column for the between-subjects factor (groups that people are divided into). Here, `group` |
| `within = pre:follow` | The columns for the within-subjects conditions. `pre:follow` means “the columns from `pre` to `follow`” |
| `id = id` | The column with the participant numbers (the left side is the name of the argument, the right side is the name of the column) |
| `within_names = "time"` | The name given to the within-subjects factor made from the three columns |

If the “Notes” at the end say “No problems found.”, you can go on to the
analysis.

### Run the analysis

``` r

res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

Pass the same things as for
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md),
plus `dv = score`, to
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md).

- `dv = score`: the **name** given to the dependent variable (the score
  you want to compare). When the conditions are laid out side by side,
  as in these data, the scores are split across three columns, so `dv =`
  does not choose a column; it gives a name. This name appears on the
  vertical axis of figures and in table titles (if you leave it out, the
  name is `y`). You can leave it out in
  [`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md).
  For data with only between-subjects factors, and for long data, `dv =`
  points to the column with the scores.
- `res <-`: this means “store the results under the name `res`”. Any
  name will do.

### Look at the results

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

From the top, you see the descriptive statistics, the ANOVA table, the
test of sphericity, the simple effects, the multiple comparisons and a
list of the results you can extract. How to read each of them is
explained on the page for each design (for this example, [the two-factor
mixed
design](https://yukiinouenakata.github.io/anovaflow/articles/design-2m-en.md)).

### Statistics for the text, tables and figures

``` r

anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Score by Group and Time (N = 24)](anovaflow-en_files/tables/table-1.svg)

``` r

anovaflow_fig(res, "desc")
```

![A figure showing the mean scores at each time point, with a separate
line for each
group.](anovaflow-en_files/figure-html/unnamed-chunk-9-1.png)

- `anovaflow_stat(res, "anova/group:time")`: turns the row of the ANOVA
  table for the group x time interaction into the form you write in a
  paper.
- `anovaflow_table(res, "desc")`: the table of descriptive statistics.
- `anovaflow_fig(res, "desc")`: the figure of the means.

`"anova/group:time"` and `"desc"` are the **IDs** (name tags) of the
results. You can see the list of IDs at the end of the output when you
print `res`, or with `anovaflow_list(res)`. For details, see “[Turning
results into text, tables and
figures](https://yukiinouenakata.github.io/anovaflow/articles/results-en.md)”.

## 4. Analysing your own data

1.  Make your data in Excel or a similar program. Put one person in each
    row and one variable (number, group, score in each condition) in
    each column, and use the first row for the column names. It is
    safest to use only letters, numbers and `_` in the column names
    (e.g., `id`, `group`, `pre`, `post`).
2.  Read the data into R (see “[Data shapes and reading
    data](https://yukiinouenakata.github.io/anovaflow/articles/data-shape-en.md)”).

``` r

mydata <- read.csv("mydata.csv")
```

3.  Look at “Using your own data” on the page for your design, replace
    the column names with your own, and run it.

## Main default settings

- The threshold for going on to follow-up tests is *p* \< .05 (change it
  with `post_alpha`).
- The correction for sphericity is always Greenhouse-Geisser (no
  correction with `sphericity = "none"`). The test of sphericity is
  Mauchly’s test (Mendoza’s multisample test with
  `sph_test = "mendoza"`).
- In Mendoza’s multisample sphericity test, anovaflow follows the
  formulas of the paper also when the group sizes are unequal.
- Interactions of three or more factors are also decomposed
  automatically, down to simple interactions, simple simple effects and
  multiple comparisons.
- The automatic follow-up tests are an exploratory decomposition, and
  the error rate across the whole family of tests is not controlled. If
  needed, correct the raw *p* values of the results with
  [`p.adjust()`](https://rdrr.io/r/stats/p.adjust.html).
