# asn_report()

test_that("asn_report() writes headings, tables, figures and statistics", {
  set.seed(1)
  n <- 12
  w <- data.frame(pid = paste0("p", 1:n), group = rep(c("ctrl", "exp"), each = n / 2))
  base <- stats::rnorm(n)
  for (t in c("pre", "mid", "post")) {
    w[[t]] <- base + stats::rnorm(n) + ifelse(w$group == "exp", c(pre = 0, mid = 1.5, post = 3)[t], 0)
  }
  res <- anovasan(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time", lang = "en")
  dir <- file.path(tempdir(), "asn_report_figs")
  txt <- NULL
  utils::capture.output(txt <- asn_report(res, level = 2, fig_dir = dir))
  expect_match(txt, "## score", fixed = TRUE)
  expect_match(txt, "### ANOVA table", fixed = TRUE)
  expect_match(txt, "#### group:time|#### group × time")
  expect_match(txt, asn_stat(res, "anova/group:time"), fixed = TRUE)
  expect_true(length(list.files(dir, pattern = "png$")) >= 1)
  # 見出しの深さを変えても階層は 3 つ
  utils::capture.output(txt3 <- asn_report(res, level = 3, fig = FALSE, table = FALSE))
  expect_match(txt3, "##### group")
  expect_false(grepl("######", txt3))
})
