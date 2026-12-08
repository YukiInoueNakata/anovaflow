# Example data: two within-subject factors and a group (fictitious)

A wide data set from a memory study: the number of words recalled (0 to
20) for two kinds of `word` (concrete, abstract) at three delays
(immediate, after a day, after a week). Column names are
`<word>_<delay>`. `group` is the way of learning (between subjects).
Made with `data-raw/make_examples_design.R`.

## Usage

``` r
anovaflow_within2
```

## Format

A data frame with 24 rows and 8 columns:

- id:

  Participant ID.

- group:

  Way of learning: `repetition` or `imagery`.

- concrete_immediate, concrete_day, concrete_week, abstract_immediate,
  abstract_day, abstract_week:

  Words recalled.

## Examples

``` r
res <- anovaflow(anovaflow_within2, dv = recall, within = concrete_immediate:abstract_week, id = id,
                within_names = c("word", "delay"))
anovaflow_stat(res, "anova/word:delay")
#> [1] "*F*(1.65, 37.97) = 13.20, *MS*~e~ = 2.28, *p* < .001, *η*~p~^2^ = .36"
```
