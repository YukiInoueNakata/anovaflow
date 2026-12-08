# Data shapes and reading data

``` r

library(anovaflow)
```

## 1. Two shapes of data: wide and long

Data for an analysis of variance come in two broad shapes. anovaflow
accepts both, and for the same data it returns the same results.

- **Wide**: one row is one person. The within-subjects conditions (e.g.,
  pretest, posttest, follow-up) are laid out as columns. Because each
  person fits on one row, the data are easy to enter and to look over,
  and this is the same shape as in Excel and SPSS. It is the default in
  anovaflow.
- **Long**: one row is “one person x one condition”. Participant,
  condition and score are each a column. Adding conditions does not add
  columns, and this is the shape used by the tidyverse, ggplot2, afex
  and mixed models (it is also called tidy data).

In a design with only between-subjects factors (each person is measured
only once), one row is one person, so there is no difference between
wide and long.

### The same data in two shapes

The example data `anovaflow_example` are in the wide shape.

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

The same data in the long shape look like this (each person takes up 3
rows).

``` r

long <- data.frame(
  id    = rep(anovaflow_example$id, times = 3),
  group = rep(anovaflow_example$group, times = 3),
  time  = rep(c("pre", "post", "follow"), each = nrow(anovaflow_example)),
  score = c(anovaflow_example$pre, anovaflow_example$post, anovaflow_example$follow)
)
head(long[order(long$id), ])
#>     id   group   time score
#> 1  p01 control    pre   6.9
#> 25 p01 control   post   9.0
#> 49 p01 control follow   5.5
#> 2  p02 control    pre  12.8
#> 26 p02 control   post  12.0
#> 50 p02 control follow  11.5
```

If you use tidyr,
`tidyr::pivot_longer(anovaflow_example, cols = pre:follow, names_to = "time", values_to = "score")`
gives the same shape.

Whether you pass the data as wide or long, the results of the analysis
are the same.

``` r

res_wide <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                     within_names = "time")
res_long <- anovaflow(long, dv = score, between = group, within = time, id = id,
                     format = "long")
anovaflow_stat(res_wide, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_stat(res_long, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
```

### How the arguments differ

| Argument | Wide (default) | Long (`format = "long"`) |
|----|----|----|
| `within =` | The **columns** for the within-subjects conditions (e.g., `pre:follow`) | The **column** for the within-subjects factor (e.g., `time`; with two factors, `c(word, delay)`) |
| `within_names =` | The name of the factor made from the columns (e.g., `"time"`) | Not needed (the column name becomes the factor name) |
| `dv =` | The **name** given to the dependent variable (if left out, `y`) | The **column** with the scores |
| `id =` | The column with the participant numbers (may be left out) | The column with the participant numbers (required) |

The order of the levels is the order of the columns for wide data, and
the order in which they appear in the data for long data.

## 2. Reading in your own data

### Rules when making the data in Excel

- Use the first row for the column names. It is safest to use only
  letters, numbers and `_` in the column names (`id`, `group`, `pre`,
  etc.). Do not start a name with a number.
- Put one person in each row (wide), or one person x one condition in
  each row (long).
- Leave missing values as empty cells. Writing `NA` is also fine.
- Put only numbers in the score cells. Full-width digits (a character
  type used in Japanese text), words such as “absent”, and commas as in
  `1,234` are found and reported by
  [`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md).

### Reading a CSV file

After saving in Excel as “CSV UTF-8 (Comma delimited)”, read the file as
follows. `mydata` is a name you choose yourself.

``` r

mydata <- read.csv("mydata.csv")
```

Put the file in RStudio’s working folder (you can choose it with Session
-\> Set Working Directory), or write its location, as in
`read.csv("C:/Users/.../mydata.csv")`.

Japanese Windows Excel saves CSV as Shift-JIS when you choose “CSV
(Comma delimited)”. If Japanese characters come out garbled, read the
file as follows.

``` r

mydata <- read.csv("mydata.csv", fileEncoding = "CP932")
```

### Reading an Excel file directly

``` r

install.packages("readxl")   # only the first time
mydata <- readxl::read_excel("mydata.xlsx", sheet = 1)
```

### Checking that the data were read correctly

``` r

head(mydata)   # the first 6 rows
str(mydata)    # column names and types (numbers are num or int, text is chr)
```

If a score column is `chr` (text), a value that is not a number is mixed
in somewhere. Use
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
to find where it is.

## 3. When there are two or more within-subjects factors (wide)

In wide data, if you write the levels in the column names, anovaflow
reads the factors and levels from them.

### Separating the column names with `_` (the easiest way)

With two factors (e.g., word type x delay), name the columns “level of
factor 1_level of factor 2”.

``` r

names(anovaflow_within2)
#> [1] "id"                 "group"              "concrete_immediate"
#> [4] "concrete_day"       "concrete_week"      "abstract_immediate"
#> [7] "abstract_day"       "abstract_week"
```

``` r

anovaflow(anovaflow_within2, dv = recall, within = concrete_immediate:abstract_week, id = id,
         within_names = c("word", "delay"))
```

The first name in `within_names` is the name of the factor before the
`_`, and the second is the name of the factor after it. If the separator
is not `_`, specify it, as in `names_sep = "."`.

### Column names without a separator: `names_pattern`

When the column names run together without a separator, as in `b1c1`,
`b1c2`, `b2c1`, `b2c2`, write how to split them with a regular
expression. Each part enclosed in `( )` becomes the level of one factor.

``` r

anovaflow(mydata, within = b1c1:b2c2, id = id, within_names = c("B", "C"),
         names_pattern = "(b[0-9])(c[0-9])")
```

### Column names without a pattern: `columns`

When the column names have no pattern (e.g., `q1`, `q2`, `q3`, `q4`),
pass a table that matches columns to levels. You can make the table in R
or write it in a CSV file and pass that.

``` r

tab <- data.frame(column = c("q1", "q2", "q3", "q4"),
                  word   = c("concrete", "concrete", "abstract", "abstract"),
                  delay  = c("immediate", "week", "immediate", "week"))
anovaflow(mydata, within = q1:q4, id = id, within_names = c("word", "delay"), columns = tab)
# If you wrote it in a CSV file: columns = "column_map.csv"
```

### Deciding by the order of the columns: `within_levels`

If the columns are arranged “for each level of factor 1, the levels of
factor 2 in order”, you can also pass just the names of the levels.

``` r

anovaflow(mydata, within = q1:q4, id = id,
         within_levels = list(word = c("concrete", "abstract"), delay = c("immediate", "week")))
```

In this case, `q1` = concrete, immediate; `q2` = concrete, week; `q3` =
abstract, immediate; and `q4` = abstract, week. Whichever method you
use, always check the “Columns and conditions” section in the output of
[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md).

## 4. When there are two or more dependent variables

When you want to repeat the same analysis for each dependent variable,
write several names in `dv =`.

- **Wide**: put the name of the dependent variable at the start of each
  column name (e.g., `anx_pre`, `anx_post`, `dep_pre`, `dep_post`). If
  you write `dv = c(anx, dep)`, `within = anx_pre:dep_post`,
  `within_names = "time"`, the analysis is run for each of `anx` and
  `dep`.
- **Long, or between-subjects only**: list the score columns, as in
  `dv = c(anx, dep)`.

The results are grouped by dependent variable, and the IDs start with
the name of the dependent variable (e.g., `"anx/anova/group:time"`). If
the analysis cannot be run for one dependent variable, the results for
the other dependent variables are kept and you are told about it.

## 5. When there are missing values

A person with even one missing value on a dependent variable is excluded
from the analysis of that dependent variable (a message tells you which
people were excluded). You can see the excluded people with
`res$results$<name of the dependent variable>$excluded`.
