# Example data: a training study (fictitious)

A wide data set with one row per participant: a between-subjects factor
(`group`), a measured factor (`sex`) and scores at three times (`pre`,
`post`, `follow`) that form a within-subject factor. Made with
`data-raw/make_example.R`.

## Usage

``` r
anovaflow_example
```

## Format

A data frame with 24 rows and 6 columns:

- id:

  Participant ID.

- group:

  `control` or `training`.

- sex:

  `female` or `male`.

- pre, post, follow:

  Scores before, after and some time after the training.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
anovaflow_stat(res, "anova/group:time")
#> [1] "*F*(1.73, 38.15) = 9.99, *MS*~e~ = 1.48, *p* < .001, *η*~p~^2^ = .31"
```
