# Turning results into text, tables and figures

This page explains how to make, from the results of
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md),
the statistics you write in the text of a paper, tables, figures, and
Word and Excel files. The examples use the data of [the two-factor mixed
design](https://yukiinouenakata.github.io/anovaflow/articles/design-2m-en.md).

``` r

library(anovaflow)
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
```

## 1. Extracting results (IDs)

Every result is referred to by an ID. You get the list with
[`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md).

``` r

anovaflow_list(res)
#> # A tibble: 25 × 7
#>    id                       dv    kind   effect       at            forms  usage
#>    <chr>                    <chr> <chr>  <chr>        <chr>         <chr>  <chr>
#>  1 desc                     score desc   ""           ""            table… "ano…
#>  2 anova                    score anova  ""           ""            table  "ano…
#>  3 anova/group              score anova  "group"      ""            stat,… "ano…
#>  4 anova/time               score anova  "time"       ""            stat,… "ano…
#>  5 anova/group:time         score anova  "group:time" ""            stat,… "ano…
#>  6 simple/group@*           score simple "group"      "*"           table… "ano…
#>  7 simple/time@*            score simple "time"       "*"           table… "ano…
#>  8 simple/group@time=pre    score simple "group"      "time=pre"    stat,… "ano…
#>  9 simple/group@time=post   score simple "group"      "time=post"   stat,… "ano…
#> 10 simple/group@time=follow score simple "group"      "time=follow" stat,… "ano…
#> # ℹ 15 more rows
```

### How to read an ID

An ID is a name tag that joins “which result it is” with `/` and `@`.

| Form of the ID | Meaning | Example |
|----|----|----|
| `desc` | Descriptive statistics | `"desc"` |
| `anova` | The whole ANOVA table | `"anova"` |
| `anova/effect` | One row of the ANOVA table. Interactions are joined with `:` | `"anova/time"`, `"anova/group:time"` |
| `simple/effect@condition` | A simple effect (after the `@` is the fixed condition) | `"simple/time@group=training"` |
| `simple/effect@condition1,condition2` | A simple simple effect (fixed conditions are joined with `,`) | `"simple/a@b=b1,c=c2"` |
| `simple/effect@*` | That simple effect gathered over all conditions (tables and figures only) | `"simple/time@*"` |
| `mc/factor` | All the multiple comparisons for a main effect (tables and figures) | `"mc/time"` |
| `mc/factor@condition` | All the multiple comparisons for a simple effect (tables and figures) | `"mc/time@group=training"` |
| `mc/factor@condition/level1-level2` | One pair in the multiple comparisons | `"mc/time@group=training/pre-post"` |

When there are two or more dependent variables, the ID starts with the
name of the dependent variable (e.g., `"anx/anova/group:time"`). The
`forms` column of `anovaflow_list(res)` shows what you can make with
that ID (`stat` = statistics for the text, `table` = a table, `fig` = a
figure).

### Statistics for the text

[`anovaflow_stat()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_stat.md)
returns a string of statistics for the text (Markdown in APA style).

``` r

anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
anovaflow_stat(res, "simple/time@group=training")
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
anovaflow_stat(res, "mc/time@group=training/pre-post")
#> [1] "*t*(11) = 8.09, *p*~adj~ < .001"
```

If you write `` `r anovaflow_stat(res, "anova/group:time")` `` in the
text of an R Markdown document, the numbers are filled in as follows:

> The interaction between group and time was significant, *F*(1.73,
> 38.15) = 9.99, *MS*<sub>e</sub> = 1.48, *p* \< .001, *η*<sub>p</sub>² = .31.

Because you do not copy the numbers by hand, copying mistakes cannot
happen.

### Changing the line of statistics

| Argument | Default | Meaning |
|----|----|----|
| `mse` | `TRUE` | Put the error mean square *MS*<sub>e</sub> after *F*. `FALSE` removes it (you can also change the default with `options(anovaflow.mse = FALSE)`) |
| `es` | `"peta2"` | The effect size. `"geta2"` (generalized η²), `"eta2"` (η²), `"none"` (not written) |
| `style` | `"markdown"` | `"unicode"` gives characters (`F(1, 22) = ...`) that you can paste into Word and so on without using R Markdown |

``` r

anovaflow_stat(res, "anova/group:time", mse = FALSE, es = "geta2", style = "unicode")
#> [1] "F(1.73, 38.15) = 9.99, p < .001, ηG² = .11"
```

### Pointing to “which effect, in which condition” instead of an ID

An ID is a single string such as `"simple/time@group=training"`. You can
also point to the same result with arguments that split it into parts.

| Argument | Meaning | Example |
|----|----|----|
| `effect =` | The effect you want to see (the name of a factor; an interaction is `"group:time"`) | `effect = "time"` |
| `at =` | At which levels the other factors are fixed (a named list). If left out, the effect in the ANOVA table | `at = list(group = "training")` |
| `pair =` | The two levels compared in the multiple comparisons | `pair = c("pre", "post")` |

For example, the following two lines point to the same result. Both mean
“looking only at the training group, do scores differ by time (pretest,
posttest, follow-up)?”, that is, the simple effect of time within the
training group.

``` r

anovaflow_stat(res, "simple/time@group=training")                      # pointing with an ID
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
anovaflow_stat(res, effect = "time", at = list(group = "training"))    # pointing with the structure
#> [1] "*F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70"
```

If you leave out `at`, you get the main effect of time without fixing
the group (the row `anova/time` of the ANOVA table). Adding `pair` gives
the multiple comparison between the pretest and the posttest within the
training group.

``` r

anovaflow_stat(res, effect = "time")
#> [1] "*F*(1.73, 38.15) = 16.04, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .42"
anovaflow_stat(res, effect = "time", at = list(group = "training"), pair = c("pre", "post"))
#> [1] "*t*(11) = 8.09, *p*~adj~ < .001"
```

Pointing with the structure is convenient because you can pass the
levels as variables. With an ID you have to build the string, as in
`paste0("simple/time@group=", g)`, but with the structure you only swap
the level, so you can line up the same statistics for each group.

``` r

for (g in levels(anovaflow_example$group)) {
  cat(g, ": ", anovaflow_stat(res, effect = "time", at = list(group = g)), "\n", sep = "")
}
#> control: *F*(1.64, 18.07) = 0.59, *MS*~e~ = 1.52, *p* = .531, *η*~p~^2^ = .05
#> training: *F*(1.76, 19.35) = 26.14, *MS*~e~ = 1.44, *p* < .001, *η*~p~^2^ = .70
```

This reads as: the difference across time was not significant in the
control group, but was significant in the training group. Internally,
the arguments are rebuilt into an ID and looked up, so if you point to a
combination that was not computed, an error tells you the matching IDs
(the list of IDs is in
[`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md)).

## 2. Tables and figures

Tables are made with gt and figures with ggplot, in APA style.

``` r

anovaflow_table(res, "desc")
```

![Means and Standard Deviations of Score by Group and Time (N = 24)](results-en_files/tables/table-1.svg)

``` r

anovaflow_table(res, "mc/time@group=training")
```

![Multiple Comparisons of Time (Group = Training) for Score](results-en_files/tables/table-2.svg)

<details>
<summary>表の中身（文字）</summary>

| Table |  |  |  |  |  |  |
|----|----|----|----|----|----|----|
| *Multiple Comparisons of Time (Group = Training) for Score* |  |  |  |  |  |  |
| Condition | Pair | Diff. | *t* | *df* | *p* | *p*<sub>adj</sub> |
| group = training | pre - post | -3.17 | 8.09 | 11 | \< .001 | \< .001 |
| group = training | pre - follow | -2.95 | 5.74 | 11 | \< .001 | \< .001 |
| group = training | post - follow | 0.22 | 0.39 | 11 | .700 | .700 |
| Adjustment: Shaffer's method |  |  |  |  |  |  |

</details>

``` r

anovaflow_fig(res, "desc")
```

![A line graph showing the mean scores by time for each group. Error
bars are standard
deviations.](results-en_files/figure-html/unnamed-chunk-9-1.png)

``` r

anovaflow_fig(res, "mc/time@group=training", error = "cind")
```

![A figure showing the mean scores by time in the training group. Error
bars are difference-adjusted normalized confidence
intervals.](results-en_files/figure-html/unnamed-chunk-9-2.png)

Choose the error bars with `error =`. The default is the standard
deviation (`"sd"`); the other choices are the standard error (`"se"`),
the 95% confidence interval (`"ci"`), the Cousineau-Morey normalized
confidence interval (`"cin"`) and the difference-adjusted normalized
confidence interval (`"cind"`). For figures that compare within-subjects
conditions, `"cind"` is suitable. With `type =` you can choose the kind
of figure from a line graph, a bar graph, a box plot and a violin plot,
and with `points = TRUE` you can overlay the individual values.

You can change the layout of the descriptive statistics table with
`table_rows`, `table_cols` and `stats`.

``` r

anovaflow_table(res, "desc", stats = "cell")
```

![Means and Standard Deviations of Score by Group and Time (N = 24)](results-en_files/tables/table-3.svg)

The format of the tables follows the Japanese Psychological
Association’s manual for writing and submission (2022 edition) and the
7th edition of the APA manual.

- The title is made automatically from the dependent variable, the
  factors and the kind of table. (*N* = …) is added at the end
  (`title_n = FALSE` removes it). You can replace it with
  `title = "..."` and remove it with `title = FALSE`.
- “Table” is added on the line above the title (the number is added on
  the document side). `number = 2` gives “Table 2”, and `number = FALSE`
  or `options(anovaflow.number = FALSE)` removes it.
- Only horizontal rules are used, and none is drawn above the title.
  `style = "jpa"` (default) makes only the top rule thick, as in the
  example in the manual; `style = "apa"` makes them all the same
  thickness.
- The heading of the leftmost column can be replaced with `stub_label =`
  (e.g., `stub_label = "Source"`).
- The name of a column factor is placed between the row headings and the
  numbers, at the same height as the tier of that factor’s levels
  (`factor_heads = "side"`; default). `factor_heads = "combined"` puts
  them together in one tier at the very top, as “C / B”, and `"each"`
  shows the factor name above its levels, tier by tier.
- A 2 mm gap is put between groups of columns, and the rule under the
  headings is broken for each group (`gap = 2`; `gap = 0` for no gap).
- When two or more factors are placed in the rows, a little space is
  left above the row where the level of the outermost factor changes.
- When there are several dependent variables and you do not specify a
  dependent variable, as in `anovaflow_table(res, "desc")` or
  `anovaflow_table(res, "anova")`, they are combined in one table. In
  the descriptive statistics, the dependent variable becomes the
  outermost tier of the columns; in the ANOVA table, a group of rows is
  made for each dependent variable and the effect rows are indented by
  one character. When the people excluded for missing values differ
  between dependent variables and the numbers of people are not equal, N
  (and n for each group) is written in a note to the table or in the
  heading of each group. For a table of one dependent variable, specify
  it, as in `dv = "anx"` or `"anx/desc"`. Figures work the same way:
  `anovaflow_fig(res, "desc")` gives one figure with a separate panel
  for each dependent variable (the scale of the vertical axis is set for
  each dependent variable; if the group sizes differ between dependent
  variables, (n = …) is not shown).
- When a table with many columns is exported to Word and does not fit on
  a portrait page, the page is turned to landscape (A4). If it does not
  fit in landscape either, a warning appears. In that case, put the SD
  on the line below the M (`stats = "stack"`) or put some of the factors
  in the rows (`table_rows`). Because the Word output of
  [`anovaflow_save_all()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save_all.md)
  puts everything into one document, the page stays portrait and only
  the warning appears.

``` r

anovaflow_table(res, "anova", number = 2, style = "apa")
```

![Analysis of Variance for Score (N = 24)](results-en_files/tables/table-4.svg)

<details>
<summary>表の中身（文字）</summary>

| **Table 2**                               |             |       |         |          |
|-------------------------------------------|-------------|-------|---------|----------|
| *Analysis of Variance for Score (N = 24)* |             |       |         |          |
| Source                                    | *df*        | *F*   | *p*     | *η*<sub>p</sub>² |
| group                                     | 1, 22       | 5.91  | .024    | .21      |
| time                                      | 1.73, 38.15 | 16.04 | \< .001 | .42      |
| group × time                              | 1.73, 38.15 | 9.99  | \< .001 | .31      |

</details>

When you export to Word (`anovaflow_save(res, "desc", "desc.docx")`),
you get the same rules and title.

## 3. Output with headings in R Markdown

If you call `anovaflow_report(res)` in a chunk with `results = "asis"`,
it prints the tables, figures and statistics in order, with headings for
the dependent variables, the sections (descriptive statistics, ANOVA,
follow-up tests) and the significant effects.

    ```{r, results = "asis"}
    anovaflow_report(res)
    ```

## 4. Exporting to Word, Excel and images

``` r

anovaflow_save(res, "desc", "desc.png")            # figure
anovaflow_save(res, "anova", "anova.docx")         # table (Word)
anovaflow_save(res, "anova", "anova.xlsx")         # table (Excel)
anovaflow_save_all(res, "out", format = c("docx", "svg"))   # everything at once
anovaflow_save_all(res, "out", format = "xlsx")    # one Excel file (one table or figure per sheet)
```

In Excel, tables are written with their tiers of headings, merged cells
and APA rules intact. Numbers are written as number cells, and the
decimal places are kept by the display format (values without the
leading 0, such as “.045” for *p*, stay as text). The italics of *M*,
*SD* and (*n* = …) are also kept, and Japanese characters are written in
Yu Mincho and letters and numbers in Times New Roman. Exporting to Excel
requires the openxlsx2 package.

Figures pasted into Word and Excel can be edited inside Office. If you
right-click a figure and choose “Convert to Shape”, the lines, points,
axes and text become separate shapes, and you can change colours,
thicknesses and text (in Microsoft 365 and other versions from Office
2016 onwards. The figure is stored as SVG, and older versions of Office
that cannot read SVG show a PNG of the same figure. This requires the
svglite package; without it, only the PNG is pasted). The figure does
not become a chart that holds the numbers (an Excel chart).

When you draw a figure with Japanese text to a PDF from Rscript, you may
get a warning that a font is missing. In that case, export to PNG or
SVG, or use `lang = "en"` for English output.

## 5. Fine-tuning tables and figures

[`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md)
returns a gt table and
[`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md)
returns a ggplot figure. Both are R lists, so you can read out which
settings they have and change them by adding functions on top. It is
also a good idea to show the settings you read out to an LLM and ask
“how do I remove this line?”.

**Figures (ggplot)**

- Reading: `p$labels` (axis names, legend titles, notes), `p$theme`
  (appearance), `p$scales` (scales and legends), `p$layers` (lines,
  points, error bars and their sizes), `ggplot2::ggplot_build(p)$data`
  (values after computation).
- Changing: whatever you add with `+` takes priority over the earlier
  settings.

``` r

p <- anovaflow_fig(res, "desc")
p$labels
p + ggplot2::labs(y = "Score") +
  ggplot2::scale_y_continuous(limits = c(0, 20)) +
  ggplot2::theme(legend.position = "bottom")
```

Values fixed in a layer (such as `geom_line()`), like the thickness of a
line, do not change just by adding something. In that case, edit inside
the layer, as in `p$layers[[1]]$aes_params$linewidth <- 1`.

**Tables (gt)**

- Reading: `g[["_options"]]` (a table of all the appearance options and
  their values), `g[["_styles"]]` (the formatting of each cell),
  `g[["_heading"]]` (the number line and the title), `g[["_spanners"]]`
  (the headings over groups of columns), `g[["_data"]]` (the text of the
  contents).
- Changing: add
  [`gt::tab_options()`](https://gt.rstudio.com/reference/tab_options.html),
  [`gt::tab_style()`](https://gt.rstudio.com/reference/tab_style.html),
  [`gt::cols_label()`](https://gt.rstudio.com/reference/cols_label.html),
  [`gt::tab_footnote()`](https://gt.rstudio.com/reference/tab_footnote.html)
  and so on.

``` r

g <- anovaflow_table(res, "anova")
subset(g[["_options"]], grepl("border", parameter))[, c("parameter", "value")]
g <- g |> gt::tab_style(gt::cell_text(weight = "bold"), gt::cells_body(rows = 1))
```

**Exporting what you have changed**

You can pass a table or figure you have changed directly to
[`anovaflow_save()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_save.md)
(no ID is needed).

``` r

anovaflow_save(g, file = "anova.docx")
anovaflow_save(p + ggplot2::labs(y = "Score"), file = "desc.png")
```

Word tables are reset to the anovaflow format when they are exported.
Therefore the following items changed with gt are not kept in Word:
rules (thickness and position), cell padding and paragraph spacing,
typeface (what you specified with `font =`), and the colour and size of
the title. Because of how gt exports to Word, the font size of the body
is 10 pt. Bold, italics, heading text, the text of the contents and
notes are kept. In HTML and PNG, what you changed with gt appears as it
is.

Examples of fine-tuning are collected in “[Frequently asked
questions](https://yukiinouenakata.github.io/anovaflow/articles/faq-en.md)”.
