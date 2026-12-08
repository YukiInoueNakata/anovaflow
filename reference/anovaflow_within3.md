# Example data: three within-subject factors (fictitious)

A wide data set from a Stroop-like task: reaction times (ms) for `match`
of word and colour (congruent, incongruent) x `task` (read the word,
name the colour) x `hand` used to respond (right, left). Column names
are `<match>_<task>_<hand>`. Made with
`data-raw/make_examples_design.R`.

## Usage

``` r
anovaflow_within3
```

## Format

A data frame with 16 rows and 9 columns:

- id:

  Participant ID.

- congruent_read_right, congruent_read_left, congruent_name_right,
  congruent_name_left, incongruent_read_right, incongruent_read_left,
  incongruent_name_right, incongruent_name_left:

  Reaction times in milliseconds.

## Examples

``` r
res <- anovaflow(anovaflow_within3, dv = rt, within = -id, id = id,
                within_names = c("match", "task", "hand"))
anovaflow_stat(res, "anova/match:task:hand")
#> [1] "*F*(1, 15) = 6.59, *MS*~e~ = 754.48, *p* = .021, *η*~p~^2^ = .31"
```
