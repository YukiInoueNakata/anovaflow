# Save all main tables and figures

Saves the descriptive statistics, the ANOVA table, the figures of the
effects, the simple effects and the multiple comparisons. A `docx`
gathers everything into one file; `png` and `svg` write one file per
result.

## Usage

``` r
anovaflow_save_all(
  res,
  dir,
  format = c("docx", "png", "svg"),
  overwrite = FALSE,
  width = 5,
  height = 3.5,
  dpi = 300
)
```

## Arguments

- res:

  An `anovaflow` object.

- dir:

  Output directory.

- format:

  One or more of `"docx"`, `"png"`, `"svg"`, `"xlsx"`. `"xlsx"` (not in
  the default; needs openxlsx2) writes one workbook with a sheet for
  each table and figure.

- overwrite:

  Overwrite existing files.

- width, height, dpi:

  Size of figures and resolution.

## Value

A data frame mapping IDs to files (also written as `files.csv`),
invisibly.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
# \donttest{
anovaflow_save_all(res, file.path(tempdir(), "anovaflow_out"), format = "svg", overwrite = TRUE)
# }
```
