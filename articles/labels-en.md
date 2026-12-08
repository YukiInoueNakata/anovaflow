# Changing displayed names (label dictionary)

## What you can do

It is safest to give the columns and levels in your data short names
made of letters and numbers, such as `group` and `control`. But in the
tables and figures of a paper, you may want to write “Group” or “Control
group” instead.

If you pass a **label dictionary**, you can change only the names that
appear in tables and figures. You can change the following three kinds
of names:

- Factor names (e.g., `group` -\> Group)
- Level names (e.g., `control` -\> Control group)
- Dependent variable names (e.g., `score` -\> Test score)

The numbers and the IDs do not change. IDs are written with the original
names, as in `anovaflow_stat(res, "simple/time@group=training")`.

``` r

library(anovaflow)
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

There are three ways to pass the dictionary. All of them give the same
result.

| Method | When it suits you |
|----|----|
| A. Write a list in R | When there are only a few names, or when you want everything in R code |
| B. Write a CSV file and pass it | When there are many names, or when you want to write them while looking at a list in Excel |
| C. Pass a table (data frame) | When you use a table read in from another file (such as Excel) |

## A. Writing a list in R

``` r

lab <- list(
  group = list(name = "Group", levels = c(control = "Control group", training = "Training group")),
  time  = list(name = "Time", levels = c(pre = "Pretest", post = "Posttest", follow = "Follow-up")),
  score = list(dv = "Test score")
)
res_lab <- anovaflow_relabel(res, lab)
anovaflow_table(res_lab, "desc")
```

![Means and Standard Deviations of Test Score by Group and Time (N = 24)](labels-en_files/tables/table-1.svg)

``` r

anovaflow_fig(res_lab, "desc")
```

![A figure showing the mean scores at each time point, with a separate
line for each group. The axes and legend use the relabelled
names.](labels-en_files/figure-html/unnamed-chunk-3-1.png)

Rules for writing it:

- For each factor, write
  `original factor name = list(name = "name to display", levels = c(original level = "level to display", ...))`.
- For a dependent variable, write
  `original dependent variable name = list(dv = "name to display")`.
- If you change only the name of a factor, you can write it briefly, as
  in `group = "Group"`.
- Factors and levels you do not write appear with their original names.
- `anovaflow_relabel(res, lab)` returns new results with the labels
  attached. Here we received them under the name `res_lab` (you may also
  overwrite `res`).

To attach the labels at the same time as the analysis, add
`labels = lab` to
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md).

``` r

res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time", labels = lab)
```

## B. Writing a CSV file and passing it

### 1. Write out a template

``` r

anovaflow_label_template(res, "labels.csv")
```

A file `labels.csv` appears in the working folder. It lists all the
factors, levels and dependent variables, and the `label` column contains
the current names. Its contents are the same as the following table.

``` r

anovaflow_label_template(res)
#>     kind factor    level    label
#> 1     dv  score             score
#> 2 factor  group             group
#> 3  level  group  control  control
#> 4  level  group training training
#> 5 factor   time              time
#> 6  level   time      pre      pre
#> 7  level   time     post     post
#> 8  level   time   follow   follow
```

| Column | Meaning |
|----|----|
| `kind` | What the name is for: `dv` (dependent variable), `factor` (factor), `level` (level) |
| `factor` | The original name of the factor (for `dv` rows, the name of the dependent variable) |
| `level` | The original name of the level (only in `level` rows) |
| `label` | The name to display. **Edit only this column** |

### 2. Edit the `label` column in Excel

Open `labels.csv` in Excel and edit only the `label` column (e.g.,
change the `label` in the `control` row to “Control group”). Do not
change the `kind`, `factor` and `level` columns.

When you save, choosing “CSV UTF-8 (Comma delimited)” is recommended. A
file saved as ordinary “CSV (Comma delimited)” can also be read
(Japanese Windows Excel saves such a file as Shift-JIS, and anovaflow
reads it as well).

### 3. Read it in

``` r

res_lab <- anovaflow_relabel(res, "labels.csv")
```

A warning tells you when a name written in the dictionary is not in the
data (a spelling difference, for example), when a level name is missing,
or when two levels are given the same name. You can also check before
the analysis with `anovaflow_check(..., labels = "labels.csv")`.

## C. Passing a table (data frame)

A table with the same four columns as the CSV file (`kind`, `factor`,
`level`, `label`) can be passed as it is. Use this, for example, when
you have written the dictionary in an Excel file.

``` r

tab <- data.frame(
  kind   = c("factor", "level", "level"),
  factor = c("group", "group", "group"),
  level  = c("", "control", "training"),
  label  = c("Group", "Control group", "Training group")
)
res_g <- anovaflow_relabel(res, tab)
anovaflow_table(res_g, "anova")
```

![Analysis of Variance for Score (N = 24)](labels-en_files/tables/table-2.svg)

<details>
<summary>表の中身（文字）</summary>

| Table                                     |             |       |         |          |
|-------------------------------------------|-------------|-------|---------|----------|
| *Analysis of Variance for Score (N = 24)* |             |       |         |          |
| Source                                    | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| Group                                     | 1, 22       | 5.91  | .024    | .21      |
| time                                      | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| Group × time                              | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

``` r

tab <- readxl::read_excel("labels.xlsx")   # when reading from an Excel file
res_g <- anovaflow_relabel(res, tab)
```

## Labels in other languages

Labels are not limited to English. For a paper in another language, such
as Japanese, you can write the names in that language. The language of
the table and figure headings and so on (for example, whether it says
“Descriptive Statistics” or the Japanese equivalent) is decided not by
the labels but by `lang` (see [Frequently asked
questions](https://yukiinouenakata.github.io/anovaflow/articles/faq-en.md)).
