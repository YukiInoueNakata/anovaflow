# Save a table or figure

Save a table or figure

## Usage

``` r
anovaflow_save(
  res,
  id,
  file,
  what = NULL,
  width = 5,
  height = 3.5,
  dpi = 300,
  overwrite = FALSE,
  ...
)
```

## Arguments

- res:

  An `anovaflow` object, or a table from
  [`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md)
  or a figure from
  [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md)
  that you have modified (then `id` is not needed). Word files keep the
  package's rules, spacing and fonts, which may override some changes
  made with gt (see the vignette).

- id:

  A result ID from
  [`anovaflow_list()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_list.md).

- file:

  Output file. The extension chooses the format: `png`, `svg`, `pdf`
  (figures; `png` also for tables), `html`, `docx` or `xlsx` (tables;
  `docx` and `xlsx` also for figures, which are pasted into Excel as
  images).

- what:

  `"table"` or `"fig"`. By default a figure for `png`/`svg`/`pdf` when
  the result has one, otherwise a table.

- width, height, dpi:

  Size of figures (inches) and resolution.

- overwrite:

  Overwrite an existing file.

- ...:

  Passed to
  [`anovaflow_table()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_table.md)
  or
  [`anovaflow_fig()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_fig.md).

## Value

The path, invisibly.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
# \donttest{
anovaflow_save(res, "anova", file.path(tempdir(), "anova.html"), overwrite = TRUE)
anovaflow_save(res, "desc", file.path(tempdir(), "desc.png"), overwrite = TRUE)
# }
```
