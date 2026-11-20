# 入口の関数 anovaflow()・anovaflow_list()・anovaflow_stat() と書式

ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))

make_wide <- function(seed = 1, n = 12) {
  set.seed(seed)
  w <- data.frame(pid = paste0("p", 1:n), group = rep(c("ctrl", "exp"), each = n / 2))
  base <- stats::rnorm(n)
  for (t in c("pre", "mid", "post")) {
    w[[t]] <- base + stats::rnorm(n) + ifelse(w$group == "exp", c(pre = 0, mid = 1.5, post = 3)[t], 0)
  }
  w
}

test_that("anovaflow() on wide data equals the core functions on long data", {
  w <- make_wide()
  res <- anovaflow(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time",
                  sphericity = "none")
  expect_s3_class(res, "anovaflow")
  r <- res$results$score
  long <- data.frame(s = rep(w$pid, 3), group = rep(w$group, 3), time = rep(c("pre", "mid", "post"), each = 12),
                     y = c(w$pre, w$mid, w$post))
  core <- anovaflow:::.anovaflow_anova_core(long, "s", "y", "group", list(time = c("pre", "mid", "post")))
  expect_equal(r$anova$f, core$f)
  expect_equal(r$anova$p_corr, core$p)   # 補正しない（sphericity = "none"）
  expect_equal(r$n, 12)
  fu <- anovaflow:::.anovaflow_followup(long, "s", "y", "group", list(time = c("pre", "mid", "post")))
  expect_equal(r$simple$id, fu$simple$id)
  expect_equal(r$mc$p_adj, fu$mc$p_adj)
})

test_that("the same analysis from long data", {
  w <- make_wide()
  long <- data.frame(pid = rep(w$pid, 3), group = rep(w$group, 3), time = rep(c("pre", "mid", "post"), each = 12),
                     score = c(w$pre, w$mid, w$post))
  a <- anovaflow(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time")
  b <- anovaflow(long, dv = score, between = group, within = time, id = pid, format = "long")
  expect_equal(a$results$score$anova$f, b$results$score$anova$f)
  expect_equal(anovaflow_list(a)$id, anovaflow_list(b)$id)
})

test_that("anovaflow_stat() formats F and t and accepts IDs or structure", {
  w <- make_wide()
  res <- anovaflow(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time",
                  sphericity = "none")
  a <- res$results$score$anova
  k <- which(a$effect == "group:time")
  expected <- sprintf("*F*(2, 20) = %.2f, *MS*~e~ = %.2f, *p* = %s, *η*~p~^2^ = %s", a$f[k],
                      a$ss_error[k] / a$df_error[k],
                      sub("^0", "", sprintf("%.3f", a$p[k])), sub("^0", "", sprintf("%.2f", a$peta2[k])))
  expect_equal(anovaflow_stat(res, "anova/group:time"), expected)
  expect_equal(anovaflow_stat(res, effect = c("group", "time")), expected)
  expect_equal(anovaflow_stat(res, "simple/time@group=exp"), anovaflow_stat(res, effect = "time", at = list(group = "exp")))
  expect_match(anovaflow_stat(res, "mc/time@group=exp/pre-post"), "^\\*t\\*\\(5\\) = ")
  expect_match(anovaflow_stat(res, "anova/time", style = "unicode"), "^F\\(2, 20\\)")
  expect_error(anovaflow_stat(res, "anova"), "no single statistic")
  expect_error(anovaflow_stat(res, "anova/nothing"), "No result")
})

test_that("the default corrects every within-subject effect by GG; check does not change it", {
  case <- ref_s$AsBC232
  d <- case$data
  for (ck in c(FALSE, TRUE)) {
    res <- anovaflow(d, dv = y, between = A, within = c(B, C), id = s, format = "long", check = ck)
    r <- res$results$y
    expect_equal(r$sphericity_method, "gg")
    expect_true(all(r$sphericity$test == "mauchly"))
    a <- r$anova
    for (k in which(a$type == "effect" & grepl("B|C", a$effect))) {
      j <- match(a$error_id[k], r$sphericity$effect_id)
      expect_equal(a$epsilon[k], min(1, r$sphericity$gg[j]))
    }
  }
})

test_that("sphericity = 'auto_gg' corrects by GG only when the test has p < .05", {
  case <- ref_s$AsBC232
  d <- case$data
  res <- anovaflow(d, dv = y, between = A, within = c(B, C), id = s, format = "long", sphericity = "auto_gg")
  r <- res$results$y
  sph <- r$sphericity
  a <- r$anova
  for (k in which(a$type == "effect" & grepl("B|C", a$effect))) {
    j <- match(a$error_id[k], sph$effect_id)
    if (!is.na(sph$p[j]) && sph$p[j] < 0.05) {
      expect_equal(a$epsilon[k], min(1, sph$gg[j]))
    } else {
      expect_equal(a$epsilon[k], 1)
    }
  }
  expect_equal(r$sphericity_method, "auto_gg")
  res2 <- anovaflow(d, dv = y, between = A, within = c(B, C), id = s, format = "long", check = TRUE, sphericity = "none")
  expect_true(all(res2$results$y$anova$epsilon[res2$results$y$anova$type == "effect"] == 1))
})

test_that("several dependent variables get their own analyses and ID prefixes", {
  set.seed(3)
  w <- data.frame(id = 1:10, g = rep(c("a", "b"), each = 5))
  for (v in c("s1", "s2")) for (t in c("pre", "post")) w[[paste0(v, "_", t)]] <- stats::rnorm(10) + (t == "post") * 2
  w$s2_post[3] <- NA
  res <- anovaflow(w, dv = c(s1, s2), between = g, within = s1_pre:s2_post, id = id, within_names = "time")
  expect_equal(names(res$results), c("s1", "s2"))
  expect_equal(res$results$s1$n, 10)
  expect_equal(res$results$s2$n, 9)   # 欠損は従属変数ごとに除く
  l <- anovaflow_list(res)
  expect_true(all(c("s1/anova/time", "s2/anova/time") %in% l$id))
  expect_equal(anovaflow_stat(res, "s2/anova/time"), anovaflow_stat(res, dv = "s2", effect = "time"))
  expect_error(anovaflow_stat(res, effect = "time"), "Give 'dv'")
})

test_that("p, df and effect-size formatting rules", {
  expect_equal(anovaflow:::.anovaflow_fmt_p(c(0.0004, 0.001, 0.0449, 0.05, 0.9996, NA)),
               c("< .001", "= .001", "= .045", "= .050", "> .999", "= NA"))
  expect_equal(anovaflow:::.anovaflow_fmt_df(c(2, 20, 1.5432, 19.999999999)), c("2", "20", "1.54", "20"))
  expect_equal(anovaflow:::.anovaflow_fmt_es(c(0.071, 0.0051, -0.12)), c(".07", ".01", "-.12"))
})

test_that("a one-line note is kept for severe violations when check = FALSE", {
  set.seed(8)
  n <- 20
  w <- data.frame(id = 1:n)
  base <- stats::rnorm(n)
  w$t1 <- base + stats::rnorm(n, 0, 0.1)
  w$t2 <- base + stats::rnorm(n, 0, 0.1)
  w$t3 <- stats::rnorm(n, 0, 5)   # 球面性が大きく崩れる
  res <- anovaflow(w, dv = y, within = t1:t3, id = id, within_names = "time", sphericity = "none")
  expect_true(any(grepl("^sphericity:time", res$results$y$notes)))
  res <- anovaflow(w, dv = y, within = t1:t3, id = id, within_names = "time", sphericity = "none", check = TRUE)
  expect_length(res$results$y$notes, 0)
  # 補正するとき（既定の GG）は球面性の注意を出さない
  res <- anovaflow(w, dv = y, within = t1:t3, id = id, within_names = "time")
  expect_false(any(grepl("^sphericity", res$results$y$notes)))
})

test_that("print() shows the tables and the list in Japanese and English", {
  w <- make_wide()
  res <- anovaflow(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time", lang = "en",
                  check = TRUE)
  out <- paste(utils::capture.output(print(res)), collapse = "\n")
  expect_match(out, "ANOVA table")
  expect_match(out, "Multiple comparisons")
  expect_match(out, "mc/time@group=exp/pre-post", fixed = TRUE)
  out_ja <- paste(utils::capture.output(print(res, lang = "ja")), collapse = "\n")
  expect_match(out_ja, "分散分析表")   # 分散分析表
})

test_that("input mistakes give clear messages", {
  ex <- anovaflow_example
  e <- ex
  e$id[2] <- e$id[1]
  expect_error(anovaflow(e, dv = pre, between = group, id = id), "duplicated values")
  expect_error(anovaflow(ex, dv = score, between = group, within = c(group, pre), id = id, within_names = "t"),
               "two roles")
  expect_error(anovaflow(ex, dv = pre, between = group, id = id, labels = "no_such_file.csv"), "does not exist")
  e <- ex
  e$pre <- as.character(e$pre)
  e$pre[1:2] <- c("abc", "3,5")
  expect_warning(anovaflow(e, dv = pre, between = group, id = id), "could not be read as numbers")
  expect_error(anovaflow(e, dv = pre, between = group, id = id, non_numeric = "stop"), "could not be read")
  e <- ex
  e$group[3] <- NA
  expect_message(res <- anovaflow(e, dv = pre, between = group, id = id), "Excluded participants")
  expect_equal(res$results$pre$excluded$reason, "missing_between:group")
})
