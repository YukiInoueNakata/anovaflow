# 計画ごとの例のデータ anovaflow_between・anovaflow_within2・anovaflow_within3 を作る（説明書の事例で使う．架空のデータ）
#
# 実行: パッケージの根で `Rscript data-raw/make_examples_design.R`

# 被験者間だけ: 教え方（3）× フィードバック（2）× 学年（2）．1 セル 6 人
set.seed(20261116)
cells <- expand.grid(rep = 1:6, grade = c("first", "second"), feedback = c("no", "yes"),
                     method = c("lecture", "discussion", "self"), stringsAsFactors = FALSE)
eff_method <- c(lecture = 0, discussion = 4, self = 1)
fb <- ifelse(cells$feedback == "yes", 1, 0)
mu <- 60 + eff_method[cells$method] + 7 * fb * (cells$method != "lecture") +
  2 * (cells$grade == "second") + 9 * fb * (cells$method == "self") * (cells$grade == "second")
anovaflow_between <- data.frame(
  id = sprintf("s%02d", seq_len(nrow(cells))),
  method = factor(cells$method, levels = c("lecture", "discussion", "self")),
  feedback = factor(cells$feedback, levels = c("no", "yes")),
  grade = factor(cells$grade, levels = c("first", "second")),
  score = round(mu + stats::rnorm(nrow(cells), 0, 4)),
  stringsAsFactors = FALSE
)
anovaflow_between <- anovaflow_between[order(anovaflow_between$id), ]
rownames(anovaflow_between) <- NULL

# 被験者内 2 要因＋群: 単語（具体・抽象）× 遅延（直後・1 日・1 週）の再生数．群は覚え方（反復・イメージ）
set.seed(20261117)
n <- 24
group <- factor(rep(c("repetition", "imagery"), each = n / 2), levels = c("repetition", "imagery"))
person <- stats::rnorm(n, 0, 1.5)
img <- ifelse(group == "imagery", 1, 0)
make <- function(base) pmax(0, pmin(20, round(base + person + stats::rnorm(n, 0, 1.2))))
anovaflow_within2 <- data.frame(
  id = sprintf("m%02d", seq_len(n)),
  group = group,
  concrete_immediate = make(14 + 2.0 * img),
  concrete_day = make(11 + 3.0 * img),
  concrete_week = make(9 + 4.0 * img),
  abstract_immediate = make(13 + 0.2 * img),
  abstract_day = make(9 + 0.2 * img),
  abstract_week = make(6 + 0.3 * img),
  stringsAsFactors = FALSE
)

# 被験者内 3 要因: 文字と色の一致（一致・不一致）× 課題（音読・色名）× 手（右・左）の反応時間（ms）
set.seed(20261118)
n <- 16
person <- stats::rnorm(n, 0, 40)
cond <- expand.grid(hand = c("right", "left"), task = c("read", "name"), match = c("congruent", "incongruent"),
                    stringsAsFactors = FALSE)
anovaflow_within3 <- data.frame(id = sprintf("r%02d", seq_len(n)), stringsAsFactors = FALSE)
for (k in seq_len(nrow(cond))) {
  c1 <- cond[k, ]
  m <- 550 + 60 * (c1$task == "name") + 20 * (c1$match == "incongruent") +
    70 * (c1$task == "name") * (c1$match == "incongruent") + 15 * (c1$hand == "left") +
    30 * (c1$task == "name") * (c1$match == "incongruent") * (c1$hand == "left")
  anovaflow_within3[[paste(c1$match, c1$task, c1$hand, sep = "_")]] <- round(m + person + stats::rnorm(n, 0, 25))
}

dir.create("data", showWarnings = FALSE)
save(anovaflow_between, file = "data/anovaflow_between.rda", compress = "xz")
save(anovaflow_within2, file = "data/anovaflow_within2.rda", compress = "xz")
save(anovaflow_within3, file = "data/anovaflow_within3.rda", compress = "xz")
cat("書き出し: data/anovaflow_between.rda, data/anovaflow_within2.rda, data/anovaflow_within3.rda\n")
