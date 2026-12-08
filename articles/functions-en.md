# Functions and arguments

This page summarizes the functions and arguments of anovaflow. A
detailed description of each function is under the function reference in
the menu at the top. In R, you can also see it by typing the function
name with `?` in front, as in
[`?anovaflow`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md).

## List of functions

| Function | What it does | When to use it |
|----|----|----|
| [`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md) | Checks the data (does not run the analysis) | Before the analysis |
| [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md) | Runs the analysis of variance and the follow-up tests all at once | Analysis |
| [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md) | Lists the IDs of the results you can extract | When you look up an ID |
| [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) | One line of statistics to write in your text | The text of a paper |
| [`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md) | A table (gt) | Tables in a paper |
| [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md) | A figure (ggplot) | Figures in a paper |
| [`anovaflow_report()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_report.md) | Prints tables, figures, and statistics in order, with headings | When you output everything at once in R Markdown |
| [`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md) | Saves one table or figure to a file | When you want Word, Excel, or an image |
| [`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md) | Saves all tables and figures at once | When you hand everything over at once |
| [`anovaflow_relabel()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_relabel.md) | Changes how factor names, level names, and dependent variable names are displayed | When you want names shown in another language, for example |
| [`anovaflow_label_template()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_label_template.md) | Writes out a template (CSV) for a label dictionary | When you write display names in Excel |

Practice data: `anovaflow_example` (2 between + 1 within),
`anovaflow_between` (3 between), `anovaflow_within2` (2 within + 1
between), `anovaflow_within3` (3 within).

## anovaflow() and anovaflow_check(): analysis and checking the data

[`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md)
takes the same arguments as
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
(except for the analysis settings).

### Data and design

| Argument | Default | Meaning |
|----|----|----|
| `data` | (required) | The name of the data |
| `dv` | none | The dependent variable. For between-subjects-only or long data, the column of scores. For wide data with within-subjects factors, the name to give the dependent variable (`y` if omitted). For several, `c(a, b)` |
| `between` | none | The columns of between-subjects factors. For several, `c(group, sex)` |
| `within` | none | Wide: the columns of the within-subjects conditions (as a range such as `pre:follow`, or as “all except id” such as `-id`). Long: the columns of the within-subjects factors |
| `id` | none | The column of participant numbers. Required for long data |
| `format` | `"wide"` | The shape of the data. `"long"` for long data |
| `within_names` | none | The names of the within-subjects factors for wide data (for example, `"time"`, `c("word", "delay")`). If omitted, temporary names are guessed from the column names |
| `names_sep` | `"_"` | The character that separates levels in wide column names |
| `names_pattern` | none | A regular expression for splitting column names that have no separator (each `( )` is one factor) |
| `columns` | none | A table matching columns to levels (a data frame or the name of a CSV file) |
| `within_levels` | none | Level names when levels are determined by the order of the columns (for example, `list(B = c("b1", "b2"), C = c("c1", "c2"))`) |
| `labels` | none | A label dictionary for display ([Changing display names](https://yukiinouenakata.github.io/anovaflow/articles/labels-en.md)) |
| `lang` | R’s language | The language of tables, figures, and reports. `"ja"` or `"en"`. You can also set it with `options(anovaflow.lang = )` |

### How values are read

| Argument | Default | Meaning |
|----|----|----|
| `na_strings` | none | Strings to treat as missing (for example, `c("absent", "-")`) |
| `decimal_mark` | `"."` | The decimal mark. `","` for data written like `"1,5"` |
| `big_mark` | `""` | The thousands separator. `","` for data written like `"1,234"` |
| `non_numeric` | `"missing"` | How to handle values that cannot be turned into numbers. `"missing"` makes them missing with a warning; `"stop"` stops |
| `min_n` | 2 | The minimum number of people needed in a between-subjects cell |
| `small_cell` | `"stop"` | What to do when a cell has fewer people than `min_n`. `"stop"` stops; `"warn"` only warns |

### Analysis settings (`anovaflow()` only)

| Argument | Default | Meaning |
|----|----|----|
| `type` | 3 | The type of sums of squares. 3 or 2 |
| `post_alpha` | .05 | The *p* threshold for going on to follow-up tests (simple effects and multiple comparisons). Use 1 to run follow-up tests for all effects |
| `posthoc` | `"shaffer"` | The *p* adjustment for multiple comparisons. `"holm"`, `"bonferroni"`, `"none"` |
| `posthoc_welch` | none | Whether to use Welch-type multiple comparisons. If none (`NULL`), it follows `check` |
| `sphericity` | `"gg"` | The sphericity correction. `"gg"` (always Greenhouse-Geisser), `"none"` (no correction), `"hf"` (Huynh-Feldt), `"cm"` (Chi-Muller), `"lb"` (lower bound), `"auto_gg"` (GG only for effects whose test is significant) |
| `sph_test` | `"mauchly"` | The sphericity test. `"mendoza"` is Mendoza’s multisample test |
| `sph_alpha` | .05 | The test threshold when `sphericity = "auto_gg"` |
| `check` | `FALSE` | `TRUE` shows checks of the assumptions, and uses Welch-type multiple comparisons if the test of equal variances gives *p* \< .05 |
| `measured` | none | Factors that were only measured (not manipulated) (for example, `sex`). Used to calculate generalized η² |
| `error_term` | `"auto"` | The error term for simple effects in between-subjects-only designs. `"auto"` uses the overall error; `"subset"` uses the error from only the data in that condition |

### Arguments for anovaflow_check() only

| Argument | Default | Meaning |
|----|----|----|
| `show_all` | `FALSE` | `TRUE` also shows a frequency table of the values of the dependent variable |

## anovaflow_list(): the list of results

It has only one form, `anovaflow_list(res)`. It returns the columns `id`
(the ID of the result), `kind` (the type), `forms` (what can be made:
`stat` statistics for the text, `table` a table, `fig` a figure), and
`usage` (an example of how to call it).

## anovaflow_stat(): statistics for the text

| Argument | Default | Meaning |
|----|----|----|
| `res` | (required) | The result of [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md) |
| `id` | none | The ID of the result (for example, `"anova/group:time"`) |
| `effect`, `at`, `pair` | none | Point to a result by its parts instead of an ID (for example, `effect = "time", at = list(group = "training")`) |
| `dv` | none | The name of the dependent variable when there are two or more |
| `es` | `"peta2"` | The effect size. `"geta2"` (generalized η²), `"eta2"`, `"none"` |
| `mse` | `TRUE` | Include *MS*<sub>e</sub> (the mean square of the error). You can change the default with `options(anovaflow.mse = FALSE)` |
| `style` | `"markdown"` | `"unicode"` gives characters that do not need R Markdown |

## anovaflow_table(): tables

| Argument | Default | Meaning |
|----|----|----|
| `res`, `id` | `id = "desc"` | The result and the ID. `"desc"` (descriptive statistics), `"anova"` (ANOVA table), `"simple/..."`, `"mc/..."` |
| `dv`, `effect`, `at`, `pair` | none | Same as in [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) |
| `title` | automatic | The title. Replace it with text, or remove it with `FALSE` |
| `title_n` | `TRUE` | Add (*N* = …) after the title |
| `number` | `TRUE` | The “Table” line above the title. A number gives “Table 2”; `FALSE` removes it |
| `style` | `"jpa"` | The rules (lines). `"jpa"` (the Japanese Psychological Association sample; the top line is thick), `"apa"` (all lines the same thickness) |
| `digits` | 2 | The number of decimal places |
| `show_n` | `TRUE` | Show (*n* = …) in the table of descriptive statistics |
| `table_rows`, `table_cols` | automatic | The factors placed in the rows and columns of the table of descriptive statistics |
| `stats` | `"side"` | How the mean and SD are placed. `"stack"` (SD below), `"cell"` (in one cell) |
| `factor_heads` | `"side"` | How the factor names of the columns are placed. `"combined"`, `"each"` |
| `gap` | 2 | The gap between groups of columns (mm). 0 for no gap |
| `spanner_lines` | `TRUE` | Draw a line under the headings of column groups |
| `stub_label` | automatic | The heading of the leftmost column |
| `font` | Times New Roman and Yu Mincho | The fonts for Latin letters and digits and for Japanese. `NULL` for the gt default |

## anovaflow_fig(): figures

| Argument | Default | Meaning |
|----|----|----|
| `res`, `id` | `id = "desc"` | The result and the ID |
| `dv`, `effect`, `at` | none | Same as in [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) |
| `error` | `"sd"` | The error bars. `"se"` (standard error), `"ci"` (95% confidence interval), `"cin"` (normalized confidence interval), `"cind"` (difference-adjusted normalized confidence interval) |
| `type` | `"line"` | The type of figure. `"bar"` (bars), `"box"` (box plots), `"violin"` (violin plots) |
| `fig_x`, `fig_trace`, `fig_panel` | automatic | The factors placed on the horizontal axis, the lines (legend), and the panels |
| `points` | `FALSE` | Overlay the values of each individual |
| `show_n` | `TRUE` | Show (*n* = …) for between-subjects levels |
| `sig_lines` | `TRUE` | In figures of multiple comparisons, connect significant pairs with lines and stars |

## anovaflow_report(): output with headings (R Markdown)

| Argument | Default | Meaning |
|----|----|----|
| `res` | (required) | The result |
| `level` | 2 | The heading level for each dependent variable (2 gives `##`) |
| `sections` | all | The sections to output. `"desc"`, `"anova"`, `"followup"`, `"check"` |
| `table`, `fig` | `TRUE` | Output tables and figures |
| `fig_dir` | `"anovaflow_figs"` | The folder for the figure files |
| `fig_width`, `fig_height` | 5, 3.5 | The size of the figures (inches) |
| `split` | `"effect"` | How the tables of follow-up tests are split. `"none"`, `"condition"` |

Use it in a chunk with `results = "asis"`.

## anovaflow_save() and anovaflow_save_all(): saving

| Argument | Default | Meaning |
|----|----|----|
| `res` | (required) | The result. You can also pass a table or figure that you have modified directly to [`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md) |
| `id` | (required for [`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md)) | The ID of the result to save |
| `file` | (required for [`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md)) | The file name. The extension decides the format: `.docx` (Word), `.xlsx` (Excel), `.png`, `.svg`, `.pdf`, `.html` |
| `what` | automatic | `"table"` or `"fig"`. Use `"table"` to save a table as an image |
| `width`, `height`, `dpi` | 5, 3.5, 300 | The size (inches) and resolution of figures |
| `overwrite` | `FALSE` | Overwrite a file with the same name |
| `...` |  | Arguments passed to [`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md) or [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md) (for example, `error = "cind"`) |
| `dir` | (required for [`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md)) | The folder to save into |
| `format` | `c("docx", "png", "svg")` | The formats for [`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md). `"xlsx"` gives a single Excel file |

## anovaflow_relabel() and anovaflow_label_template(): display names

| Function and arguments | Meaning |
|----|----|
| `anovaflow_relabel(res, labels)` | `labels` is a list, the name of a CSV file, or a table (columns `kind`, `factor`, `level`, `label`) |
| `anovaflow_label_template(res, file)` | A template listing all factors, levels, and dependent variables. If `file` is omitted, it only returns the table |

## Settings that change things all at once (options)

If you run these first after starting R, they change the defaults from
then on.

| Setting | Meaning |
|----|----|
| `options(anovaflow.lang = "en")` | The language of tables, figures, and reports |
| `options(anovaflow.mse = FALSE)` | Do not show *MS*<sub>e</sub> in [`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md) |
| `options(anovaflow.number = FALSE)` | Do not show the “Table” line in tables |
| `options(anovaflow.title_case = FALSE)` | Do not capitalize the first letters of English titles |
