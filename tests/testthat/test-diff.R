# 本文用の平均と SD（desc/），2 水準の効果の平均の差と 95% 信頼区間（diff/）

ci_of <- function(s) as.numeric(regmatches(s, gregexpr("-?[0-9]+[.][0-9]+", s))[[1]])

test_that("desc/ gives the mean and SD of a condition and of a margin", {
  res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time")
  x <- asn_example$post[asn_example$group == "training"]
  expect_equal(asn_stat(res, "desc/group=training,time=post"),
               sprintf("*M* = %.2f, *SD* = %.2f", mean(x), sd(x)))
  # 書いていない被験者内の要因は，被験者ごとにならす
  m <- rowMeans(asn_example[asn_example$group == "training", c("pre", "post", "follow")])
  expect_equal(asn_stat(res, "desc/group=training", style = "unicode"),
               sprintf("M = %.2f, SD = %.2f", mean(m), sd(m)))
  expect_error(asn_stat(res, "desc/group=nope"), "Unknown level")
  expect_error(asn_stat(res, "desc/size=big"), "Unknown factor")
})

test_that("diff/ for a two-level simple effect matches the t test with pooled variance", {
  res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time")
  a <- asn_example$post[asn_example$group == "control"]
  b <- asn_example$post[asn_example$group == "training"]
  ci <- t.test(a, b, var.equal = TRUE)$conf.int
  v <- ci_of(asn_stat(res, "diff/group@time=post"))
  expect_equal(v, round(c(mean(a) - mean(b), as.numeric(ci)), 2))
  # 向きを逆にする
  v2 <- ci_of(asn_stat(res, "diff/group@time=post/training-control"))
  expect_equal(v2, round(c(mean(b) - mean(a), -rev(as.numeric(ci))), 2))
  expect_error(asn_stat(res, "diff/group@time=post/training-x"), "not a pair")
  expect_true("diff/group@time=post" %in% asn_list(res)$id)
})

test_that("diff/ for a between main effect matches the t test on participants' means", {
  res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time")
  m <- rowMeans(asn_example[, c("pre", "post", "follow")])
  ci <- t.test(m[asn_example$group == "control"], m[asn_example$group == "training"], var.equal = TRUE)$conf.int
  v <- ci_of(asn_stat(res, "diff/group"))
  expect_equal(v[2:3], round(as.numeric(ci), 2))
})

test_that("diff/ for a two-level within effect matches the paired t test", {
  res <- anovasan(asn_example, dv = score, within = pre:post, id = id, within_names = "time")
  tt <- t.test(asn_example$pre, asn_example$post, paired = TRUE)
  v <- ci_of(asn_stat(res, "diff/time"))
  expect_equal(v, round(c(unname(tt$estimate), tt$conf.int), 2))
  # 区間が 0 を含まない ⇔ p < .05（F 検定と同じ誤差と自由度）
  expect_equal(prod(sign(v[2:3])) > 0, tt$p.value < 0.05)
})

test_that("effects with three levels have no diff/", {
  res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time")
  expect_false(any(grepl("^diff/time", asn_list(res)$id)))
})

test_that("y_range sets the axis, cuts error bars and adds a note", {
  res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time",
                  lang = "en")
  p <- asn_fig(res, "desc", y_range = c(8, 13))
  b <- ggplot2::ggplot_build(p)
  has_bar <- vapply(b$data, function(z) all(c("ymin", "ymax") %in% names(z)), TRUE)
  eb <- b$data[[which(has_bar)[1]]]
  expect_true(all(eb$ymax <= 13 + 1e-9) && all(eb$ymin >= 8 - 1e-9))
  expect_match(p$labels$caption, "range of the scale \\(8 to 13\\)")
  expect_match(p$labels$caption, "cut at the ends")
  # anovasan() に渡した範囲が既定になる
  res2 <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time",
                   lang = "en", y_range = c(0, 20))
  expect_match(asn_fig(res2, "desc")$labels$caption, "0 to 20")
  expect_false(grepl("cut at the ends", asn_fig(res2, "desc")$labels$caption))
  expect_false(grepl("range of the scale", asn_fig(res2, "desc", y_range = NULL)$labels$caption))
  # 有意の線は範囲の上に描ける
  expect_s3_class(asn_fig(res2, "mc/time@group=training", y_range = c(0, 14)), "ggplot")
  expect_error(asn_fig(res, "desc", y_range = c(7, 1)), "smallest first")
})
