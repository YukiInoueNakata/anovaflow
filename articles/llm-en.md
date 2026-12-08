# Asking an LLM (ChatGPT and others)

LLMs such as ChatGPT, Claude, and Gemini may not know how to use a new
package like anovaflow. If you let them answer without that knowledge,
they may make up functions or arguments that do not exist.

So we have prepared a single description of how to use anovaflow
(written for LLMs). If you **paste it before your question**, you are
more likely to get correct code in the answer.

## How to use it

1.  Copy the full text of “The description for LLMs” below (the copy
    button at the top right makes this easy).
2.  Paste it into a new conversation with the LLM, and then write your
    question.

Example questions:

> The text above describes the R package anovaflow. Please read it
> before answering. In my data, each row is one person, and the columns
> are id, condition (A or B), before_practice, and after_practice. I
> want to run a two-way analysis of variance with condition and time.
> Please tell me the code.

> Please read the description above before answering. I want to set the
> vertical axis of a figure made with anovaflow_fig() to run from 0 to
> 100, and set its title to “Accuracy”.

> Please read the description above before answering. I got the
> following error. How can I fix it? (paste the error message)

## Things to be careful about

- LLM answers can be wrong. Before running the code in an answer, check
  how the data are read (the match between columns and conditions) with
  [`anovaflow_check()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_check.md).
- Do not paste personal information such as names or student numbers, or
  unpublished research data, into an LLM. Column names and a few rows of
  made-up data are enough to ask your question.
- Also check statistical decisions (which analysis to use and how to
  interpret the results) against your course materials and your
  supervisor’s advice.

## Where to get the description for LLMs

- The full text is at the bottom of this page.
- In R, the following command copies the same file into your working
  folder.

``` r

file.copy(system.file("llm", "anovaflow-llm.md", package = "anovaflow"), "anovaflow-llm.md")
```

- There is also
  [llms.txt](https://yukiinouenakata.github.io/anovaflow/llms.txt),
  which collects all pages of this site for LLMs (useful when you give
  the URL to an LLM that can read the web).

## The description for LLMs (full text)

    # anovaflow: reference for AI assistants

    This file explains the R package **anovaflow** to an AI assistant (ChatGPT, Claude, etc.) so that it can help users write correct code. Answer in the language the user writes in (many users write in Japanese). Users are often undergraduates who are new to R: give complete, runnable code, explain each argument, and do not invent functions or arguments that are not listed here.

    ## What the package does

    anovaflow runs analyses of variance (between-subjects, within-subjects/repeated measures and mixed designs, any number of factors). One call to `anovaflow()` gives descriptive statistics, the ANOVA table, simple effects (and simple interactions / simple simple effects for higher-order interactions) and multiple comparisons. Results are addressed by IDs and turned into APA-style statistics for the text (`anovaflow_stat()`), tables (`anovaflow_table()`, gt), figures (`anovaflow_fig()`, ggplot2) and Word/Excel/image files (`anovaflow_save()`). The computations are written independently from published formulas.

    Install: `install.packages("remotes"); remotes::install_github("YukiInoueNakata/anovaflow")`. Optional packages for writing files: officer, zip, xml2 (Word), openxlsx2 (Excel), svglite (SVG, editable figures in Office), webshot2 (tables as PNG). Load with `library(anovaflow)`.

    ## Data shapes

    - **Wide (default)**: one row per participant. Each within-subject condition is a column. With two or more within-subject factors, column names carry the levels separated by `_` (e.g. `concrete_immediate`), and `within_names = c("word", "delay")` names the factors in that order.
    - **Long** (`format = "long"`): one row per participant x condition, with columns for participant, each within-subject factor, and the score. `id` is required.
    - Between-only data: one row per participant; there is no wide/long distinction.

    Important: in wide data with within-subject factors, `dv =` is **a name given to the dependent variable** (shown on the y axis and in titles), not a column; it may be omitted (then the name is `y`). In long data and between-only data, `dv =` is the score column.

    Column arguments (`dv`, `between`, `within`, `id`) take bare names or strings and tidyselect for `within` in wide data (`pre:follow`, `-id`, `c(a1_b1, a1_b2)`). Factor-name arguments elsewhere (`table_rows`, `table_cols`, `fig_x`, `fig_trace`, `fig_panel`, `measured`) take bare names or strings; a variable holding names must be wrapped as `all_of(v)`.

    ## Example data

    - `anovaflow_example`: 24 rows. `id`, `group` (control, training; between), `sex` (female, male; between), `pre`, `post`, `follow` (scores; within factor "time").
    - `anovaflow_between`: 72 rows, between only. `id`, `method` (lecture, discussion, self), `feedback` (no, yes), `grade` (first, second), `score`.
    - `anovaflow_within2`: 24 rows. `id`, `group` (repetition, imagery; between), and `concrete_immediate`, `concrete_day`, `concrete_week`, `abstract_immediate`, `abstract_day`, `abstract_week` (words recalled; within factors word x delay).
    - `anovaflow_within3`: 16 rows. `id` and eight columns `<match>_<task>_<hand>` (match: congruent/incongruent, task: read/name, hand: right/left), reaction times in ms.

    ## Calls for each design

    ```r
    library(anovaflow)
    # 1 between factor
    res <- anovaflow(anovaflow_between, dv = score, between = method)
    # 1 within factor (wide)
    res <- anovaflow(anovaflow_example, dv = score, within = pre:follow, id = id, within_names = "time")
    # 2 between factors
    res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback))
    # 2 within factors (wide, column names <word>_<delay>)
    res <- anovaflow(anovaflow_within2, dv = recall, within = concrete_immediate:abstract_week, id = id,
                    within_names = c("word", "delay"))
    # mixed: 1 between x 1 within
    res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                    within_names = "time")
    # 3 between
    res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback, grade))
    # 3 within
    res <- anovaflow(anovaflow_within3, dv = rt, within = -id, id = id, within_names = c("match", "task", "hand"))
    # mixed: 2 between x 1 within
    res <- anovaflow(anovaflow_example, dv = score, between = c(group, sex), within = pre:follow, id = id,
                    within_names = "time", measured = sex)
    # mixed: 1 between x 2 within
    res <- anovaflow(anovaflow_within2, dv = recall, between = group, within = concrete_immediate:abstract_week,
                    id = id, within_names = c("word", "delay"))
    # long data
    res <- anovaflow(long, dv = score, between = group, within = time, id = id, format = "long")
    ```

    `anovaflow_check()` takes the same data arguments, does not analyse, and reports the design, the mapping of columns to conditions, factor levels with counts, values that are not numbers, missing values and cell sizes. With wide data and no `within_names`, it prints an `anovaflow()` call to paste with real names.

    Printing `res` shows: descriptive statistics (n, mean, sd), the ANOVA table (SS, df, MS, F, p, peta2, geta2; within-subject effects have their own error rows such as `Error:time`), sphericity tests and epsilons, simple effects and decomposition, multiple comparisons (`diff` = mean of the left level minus the right level, `p_adj` = adjusted p), and the list of result IDs.

    ## anovaflow() arguments

    | Argument | Default | Meaning |
    |---|---|---|
    | data | required | data frame |
    | dv | NULL | score column (long / between-only) or a name (wide with within factors; default name `y`); several: `c(a, b)` (wide: column-name prefixes such as `anx_pre`) |
    | between | NULL | between-subjects factor column(s) |
    | within | NULL | wide: condition columns; long: within-factor column(s) |
    | id | NULL | participant column (required for long) |
    | format | "wide" | or "long" |
    | within_names | NULL | names of within factors (wide). If omitted, guessed and named within1, within2 with a message |
    | names_sep | "_" | separator of levels in wide column names |
    | names_pattern | NULL | regex with one group per factor, e.g. "(b[0-9])(c[0-9])" |
    | columns | NULL | table (data frame or CSV path) with column `column` and one column per factor giving the level |
    | within_levels | NULL | list of level names per factor; columns are assigned in order (last factor varies fastest) |
    | type | 3 | sums of squares type (3 or 2) |
    | measured | NULL | measured (not manipulated) factors, for generalized eta squared |
    | post_alpha | .05 | follow-up tests are run for effects with p below this. `1` runs them for all effects |
    | posthoc | "shaffer" | "holm", "bonferroni", "none" |
    | posthoc_welch | NULL | Welch-type comparisons; NULL follows `check` |
    | sphericity | "gg" | correction for within effects: "gg" (always Greenhouse-Geisser), "none" (no correction), "hf", "cm", "lb", "auto_gg" |
    | sph_test | "mauchly" | or "mendoza" (Mendoza's multisample test) |
    | sph_alpha | .05 | threshold for "auto_gg" |
    | check | FALSE | TRUE shows assumption checks and uses Welch-type comparisons when Brown-Forsythe p < .05 |
    | error_term | "auto" | error for simple effects in between-only designs: "auto" (overall) or "subset" |
    | min_n, small_cell | 2, "stop" | smallest between cell size; "warn" to continue |
    | na_strings | character(0) | strings treated as missing |
    | decimal_mark, big_mark | ".", "" | for numbers written as text |
    | non_numeric | "missing" | values that are not numbers: "missing" (with a warning) or "stop" |
    | labels | NULL | label dictionary (see below) |
    | lang | R's language | "ja" or "en" for tables, figures and reports; also `options(anovaflow.lang = )` |
    | y_range | NULL | range of the scale, e.g. `c(1, 7)`; becomes the default y axis of all figures |


    Participants with any missing value of a dependent variable are excluded from that dependent variable's analysis (listed in `res$results$<dv>$excluded`).

    ## Result IDs

    `anovaflow_list(res)` lists IDs with `forms` (stat = statistic line, table, fig).

    | ID | Meaning |
    |---|---|
    | `desc` | descriptive statistics |
    | `anova` | whole ANOVA table |
    | `anova/<effect>` | one row; interactions joined by `:` (e.g. `anova/group:time`) |
    | `simple/<effect>@<f>=<level>` | simple effect at a fixed condition (e.g. `simple/time@group=training`) |
    | `simple/<effect>@<f1>=<l1>,<f2>=<l2>` | simple simple effect; also simple interactions such as `simple/a:b@c=c1` |
    | `simple/<effect>@*` | that simple effect at all conditions (table, figure) |
    | `mc/<factor>` | multiple comparisons of a main effect (table, figure) |
    | `mc/<factor>@<conditions>` | multiple comparisons within a condition (table, figure) |
    | `mc/<factor>[@<conditions>]/<level1>-<level2>` | one pair (statistic, table) |
    | `diff/<factor>[@<conditions>][/<level1>-<level2>]` | effect with two levels: difference of the two means and its 95% CI (statistic only; listed by `anovaflow_list()`) |
    | `desc/<f>=<level>[,<f2>=<level2>]` | mean and SD of a condition (statistic only; not listed). Factors not written are averaged within each participant |

    With several dependent variables, IDs start with the dependent variable: `anx/anova/group:time`. IDs always use the original (unrelabelled) names. Instead of an ID, results can be addressed by structure: `effect = "time", at = list(group = "training"), pair = c("pre", "post")` (useful in loops).

    ## Functions for output

    **anovaflow_stat(res, id, dv, effect, at, pair, es = "peta2", style = "markdown", mse = TRUE)** returns one string, e.g. `*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31` (Markdown; `style = "unicode"` gives plain text `F(1.73, 38.15) = 9.99, MSe = 1.48, p < .001, ηp² = .31`). `es`: "peta2", "geta2", "eta2", "none". `mse = FALSE` (or `options(anovaflow.mse = FALSE)`) drops MSe. Multiple comparisons give `*t*(11) = 8.09, *p*~adj~ < .001`. `anovaflow_stat(res, "desc/group=training,time=post")` gives `*M* = 12.68, *SD* = 1.93`; `anovaflow_stat(res, "diff/group@time=post/training-control")` gives `*M*~diff~ = 2.41, 95% CI [0.83, 3.99]` (first level minus second; the CI uses the error term and df of the F test, so it excludes 0 exactly when p < .05). Effects with two levels have no multiple comparisons: report the two means (`desc/`) and the difference with its CI (`diff/`). Use inline in R Markdown: `` `r anovaflow_stat(res, "anova/group:time")` ``. Degrees of freedom are decimals when corrected for sphericity.

    **anovaflow_table(res, id = "desc", dv, effect, at, pair, show_n = TRUE, digits = 2, table_rows, table_cols, stats = "side", spanner_lines = TRUE, gap = 2, factor_heads = "side", title = NULL, title_n = TRUE, style = "jpa", number = TRUE, stub_label = NULL, font = c("Times New Roman", "Yu Mincho"))** returns a gt table in APA / Japanese Psychological Association style. `title = "..."` replaces, `title = FALSE` removes; `title_n = FALSE` drops (N = ...); `number = 2` gives "Table 2", `number = FALSE` removes the "Table" line (`options(anovaflow.number = FALSE)`); `style = "apa"` all rules thin (default "jpa" thick top rule); `stats = "stack"` (SD below M) or "cell" ("M (SD)"); `table_rows = time, table_cols = group` (when between factors are in both rows and columns, (n = ...) moves to a note as the per-condition n); `stub_label = "Source"`. Modify further with gt: `anovaflow_table(res, "anova") |> gt::tab_source_note("Note. ...")`.

    **anovaflow_fig(res, id = "desc", dv, effect, at, error = "sd", type = "auto", fig_x, fig_trace, fig_panel, show_n = TRUE, points = FALSE, sig_lines = TRUE, y_range)** returns a ggplot (black and white, APA style). `error`: "sd", "se", "ci", "cin" (Cousineau-Morey), "cind" (difference-adjusted normalized CI; recommended for within-subject comparisons). `type`: "auto" (default: a bar chart when the x axis is a between-subjects factor, a line graph when it is a within-subjects factor), "line", "bar", "box", "violin". `y_range = c(1, 7)` sets the y axis to the range of the scale: error bars beyond it are cut at its ends, and the caption gives the range and the observed minimum and maximum (default: `y_range` given to `anovaflow()`). `points = TRUE` overlays participants. `sig_lines = FALSE` removes significance brackets in multiple-comparison figures. When two or more between factors are shown, (n = ...) moves to the caption as the per-condition n. Modify with ggplot2: `+ ggplot2::labs(title = , x = , y = )`, `y_range = c(0, 20)` or `+ ggplot2::coord_cartesian(ylim = c(0, 20))` (prefer these to `scale_y_continuous(limits = )`, which drops error bars outside the range), `+ ggplot2::theme(legend.position = "bottom", text = ggplot2::element_text(size = 14))`.

    **anovaflow_report(res, level = 2, sections = c("desc", "anova", "followup", "check"), table = TRUE, fig = TRUE, fig_dir = "anovaflow_figs", fig_width = 5, fig_height = 3.5, split = "effect")** writes headings, tables, figures and statistics in an R Markdown chunk with `results = "asis"`.

    **anovaflow_save(res, id, file, what = NULL, width = 5, height = 3.5, dpi = 300, overwrite = FALSE, ...)** writes one result; the extension chooses the format: .docx, .xlsx, .png, .svg, .pdf, .html. `...` goes to `anovaflow_table()`/`anovaflow_fig()` (e.g. `error = "cind"`). A modified gt table or ggplot can be passed instead of `res` (no id): `anovaflow_save(p, file = "fig.png")`. Word keeps the package's rules and fonts (some gt styling is not kept in Word). Figures in Word/Excel can be edited in Office via right-click > Convert to Shape (needs svglite).

    **anovaflow_save_all(res, dir, format = c("docx", "png", "svg"), overwrite = FALSE, width = 5, height = 3.5, dpi = 300)** writes all tables and figures; `format = "xlsx"` gives one workbook (one sheet per table or figure).

    ## Labels (display names)

    Display names of factors, levels and dependent variables can be changed without changing numbers or IDs, with `anovaflow_relabel(res, labels)` or `anovaflow(..., labels = )`. Three forms:

    ```r
    # list
    lab <- list(group = list(name = "Group", levels = c(control = "Control", training = "Training")),
                time  = list(name = "Time", levels = c(pre = "Pretest", post = "Posttest", follow = "Follow-up")),
                score = list(dv = "Score"))      # a dependent variable uses dv =
    res2 <- anovaflow_relabel(res, lab)
    # CSV: write a template, edit only the label column in Excel, read it back (UTF-8 or Shift-JIS both work)
    anovaflow_label_template(res, "labels.csv")
    res2 <- anovaflow_relabel(res, "labels.csv")
    # data frame with columns kind ("dv", "factor", "level"), factor, level, label
    ```

    `group = "Group"` (a single string) renames only the factor.

    ## Options

    `options(anovaflow.lang = "en")`, `options(anovaflow.mse = FALSE)`, `options(anovaflow.number = FALSE)`, `options(anovaflow.title_case = FALSE)`. Messages and errors follow R's language: `Sys.setenv(LANGUAGE = "ja")` or `"en"`.

    ## Reading data

    `mydata <- read.csv("mydata.csv")`; Excel's Japanese "CSV" is Shift-JIS: `read.csv("mydata.csv", fileEncoding = "CP932")`; Excel files: `readxl::read_excel("mydata.xlsx")`. Column names should be ASCII letters, digits and `_`, not starting with a digit.

    ## Reading the results (what to look at first)

    What to read depends on the hypothesis. Two factors: look at the interaction first. If it is significant, read the simple effects in the direction that matches the hypothesis (e.g. `simple/time@group=training`), then multiple comparisons (3+ levels) or `desc/` and `diff/` (2 levels); main effects are reported but usually not interpreted. If it is not significant, read the main effects. Three factors: if the three-way interaction is significant, choose one direction of decomposition, read the simple interactions (`simple/a:b@c=c1`), then simple simple effects and comparisons; if not, read the two-way interactions as in two-factor designs. A significant interaction with no significant simple effect is possible (the interaction tests a difference of differences). A non-significant interaction is not evidence that the effects are equal. The automatic follow-up tests are exploratory; the family-wise error rate is not controlled.

    ## Common mistakes

    - Forgetting `within_names` in wide data (the factor is then called within1) or giving names in the wrong order for column names such as `word_delay`.
    - Using `within = -id` when the data have other non-condition columns (e.g. age): select only the condition columns.
    - Passing a variable holding a factor name to `fig_x` etc. without `all_of()`.
    - Expecting simple effects when the interaction is not significant: follow-ups run only for p < `post_alpha`.
    - Expecting integer df: within-subject effects are corrected by Greenhouse-Geisser by default.
    - Writing IDs with relabelled names: IDs always use the original names.
