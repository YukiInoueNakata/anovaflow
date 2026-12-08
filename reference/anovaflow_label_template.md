# Write a template of the label dictionary

Lists every factor, level and dependent variable of an analysis with its
current name as the label, so that the labels can be edited (e.g. in
Excel) and read back with `labels =` in
[`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)
or
[`anovaflow_relabel()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow_relabel.md).
The CSV is written in UTF-8 with a byte order mark so that Excel shows
Japanese correctly.

## Usage

``` r
anovaflow_label_template(res, file = NULL)
```

## Arguments

- res:

  An `anovaflow` object.

- file:

  Path of the CSV to write, or `NULL` to only return the table.

## Value

The template (a data frame), invisibly when written.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
f <- tempfile(fileext = ".csv")
anovaflow_label_template(res, f)
```
