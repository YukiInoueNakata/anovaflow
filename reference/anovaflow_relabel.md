# Replace the labels of an analysis

Replace the labels of an analysis

## 使用法

``` r
anovaflow_relabel(res, labels)
```

## 引数

- res:

  An `anovaflow` object.

- labels:

  A label dictionary (CSV path, data frame or list; see
  [`anovaflow()`](https://yukiinouenakata.github.io/anovaflow/reference/anovaflow.md)).

## 戻り値

The `anovaflow` object with new labels. Numbers and IDs do not change.

## 例

``` r
res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                within_names = "time")
lab <- list(group = list(name = "Group", levels = c(control = "Control", training = "Training")),
            time = list(name = "Time"))
res <- anovaflow_relabel(res, lab)
anovaflow_table(res, "desc")


  














Table
```
