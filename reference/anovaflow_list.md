# List the results that can be extracted

List the results that can be extracted

## Usage

``` r
anovaflow_list(res)
```

## Arguments

- res:

  An `anovaflow` object.

## Value

A tibble with one row per result: `id`, `dv`, `kind`, `effect`, `at`,
`forms` (which of stat, table and fig are available) and `usage`.

## Examples

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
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
