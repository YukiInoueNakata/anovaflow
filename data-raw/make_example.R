# 例のデータ anovaflow_example を作る（説明書と関数の例で使う．架空のデータ）
#
# 実行: パッケージの根で `Rscript data-raw/make_example.R`

set.seed(20261115)
n_per <- 12
group <- rep(c("control", "training"), each = n_per)
sex <- rep(c("female", "male"), times = n_per)
n <- length(group)
person <- stats::rnorm(n, 0, 1.5)
gain <- ifelse(group == "training", 1, 0)
anovaflow_example <- data.frame(
  id = sprintf("p%02d", seq_len(n)),
  group = factor(group, levels = c("control", "training")),
  sex = factor(sex, levels = c("female", "male")),
  pre = round(10 + person + stats::rnorm(n, 0, 1), 1),
  post = round(10.5 + person + 2.5 * gain + stats::rnorm(n, 0, 1.2), 1),
  follow = round(10.3 + person + 1.8 * gain + stats::rnorm(n, 0, 1.4), 1),
  stringsAsFactors = FALSE
)
dir.create("data", showWarnings = FALSE)
save(anovaflow_example, file = "data/anovaflow_example.rda", compress = "xz")
cat("書き出し: data/anovaflow_example.rda\n")
