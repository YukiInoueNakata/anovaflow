# Table of a result

Returns an APA-style gt table for a result ID from
[`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md):
descriptive statistics (`"desc"`), the ANOVA table (`"anova"` or one
effect), simple effects (`"simple/time@*"` or one test) or multiple
comparisons (`"mc/time"`, one pair, ...).

## Usage

``` r
anovaflow_table(
  res,
  id = "desc",
  dv = NULL,
  effect = NULL,
  at = NULL,
  pair = NULL,
  show_n = TRUE,
  digits = 2,
  table_rows = NULL,
  table_cols = NULL,
  stats = c("side", "stack", "cell"),
  spanner_lines = TRUE,
  gap = 2,
  factor_heads = c("side", "combined", "each"),
  title = NULL,
  title_n = TRUE,
  style = c("jpa", "apa"),
  number = getOption("anovaflow.number", TRUE),
  stub_label = NULL,
  font = c("Times New Roman", "游明朝")
)
```

## Arguments

- res:

  An `anovaflow` object.

- id:

  A result ID from
  [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md).
  Alternatively give `effect`, `at` and `pair`.

- dv, effect, at, pair:

  The result by structure, e.g.
  `effect = "time", at = list(group = "ctrl"), pair = c("pre", "post")`.

- show_n:

  Show (n = ...) under between-subjects conditions in the descriptive
  table.

- digits:

  Number of decimals.

- table_rows, table_cols:

  Factors for the rows and the columns of the descriptive table (outer
  to inner; bare names or strings). By default between-subjects factors
  are rows and within-subject factors are columns.

- stats:

  Placement of M and SD: `"side"` (default), `"stack"` (SD in
  parentheses below) or `"cell"` (`3.25 (0.84)` in one cell).

- spanner_lines:

  Draw lines under grouped column headings.

- gap:

  Width (mm) of empty columns between groups of columns, so that the
  lines under neighbouring headings do not join: one number, or
  `c(outer = 3, inner = 1.5)`. The default is 2; 0 adds none.

- factor_heads:

  Headings of the factors over the columns of the descriptive table:
  `"side"` (default) puts each factor's name to the left of its row of
  levels, between the row headings and the numbers; `"combined"` puts
  all factor names in one top row (`C / B`); `"each"` puts each factor's
  name in its own row above its levels (`C`, then `c1 c2`, then `B`
  under each, then `b1 b2 b3`).

- title:

  Title of the table. `NULL` (default) makes one from the dependent
  variable, the factors and the kind of table; a string replaces it;
  `FALSE` gives no title.

- title_n:

  Add (*N* = ...) after the title (descriptive and ANOVA tables).

- style:

  Rules of the table: `"jpa"` (default; the samples of the Japanese
  Psychological Association's manual, 2022: a thick rule at the top and
  thin rules elsewhere) or `"apa"` (the APA Style samples: all rules
  equally thin).

- number:

  Table number line above the title (bold in `"apa"`), as in APA Style
  and the Japanese Psychological Association's manual. `TRUE` (default)
  gives "Table" without a number (to be numbered in the document), a
  number gives "Table 1", and `FALSE` gives no line. The default can be
  changed with `options(anovaflow.number = FALSE)`.

- stub_label:

  Heading of the effect or pair column (the leftmost column of
  descriptive tables), replacing the default (`"Source"` in ANOVA and
  simple-effect tables, `"Pair"` in multiple comparisons, the factor
  name in descriptive tables).

- font:

  Fonts: `c(latin, ja)`, the font for Latin letters and numbers and the
  font for Japanese. The default is Times New Roman and Yu Mincho.
  `NULL` keeps gt's fonts. Applied to HTML, PNG and Word files.

## Value

A `gt_tbl` object.

## Details

With several dependent variables, `"desc"` and `"anova"` without `dv`
(or with two or more names in `dv`) give one table for all of them: the
descriptive table puts the dependent variables as the outermost column
factor, and the ANOVA table groups the effects by dependent variable.
When N differs between dependent variables, it is given for each of them
(in the notes, or in the group headings of the ANOVA table), and the n
of the groups moves to the notes when it differs.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
anovaflow_table(res, "desc")


  














Table
```
