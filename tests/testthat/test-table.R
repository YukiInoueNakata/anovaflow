# asn_table()（gt）

make_res <- function(lang = "en") {
  set.seed(1)
  n <- 12
  w <- data.frame(pid = paste0("p", 1:n), group = rep(c("ctrl", "exp"), each = n / 2))
  base <- stats::rnorm(n)
  for (t in c("pre", "mid", "post")) {
    w[[t]] <- base + stats::rnorm(n) + ifelse(w$group == "exp", c(pre = 0, mid = 1.5, post = 3)[t], 0)
  }
  anovasan(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time", lang = lang)
}

test_that("asn_table() returns gt tables for every kind of ID", {
  res <- make_res()
  for (id in c("desc", "anova", "anova/group:time", "simple/time@*", "simple/time@group=exp", "mc/time@*",
               "mc/time", "mc/time/pre-post")) {
    expect_s3_class(asn_table(res, id), "gt_tbl")
  }
})

test_that("the descriptive table has M and SD per within condition and n under groups", {
  res <- make_res()
  g <- asn_table(res, "desc")
  d <- g[["_data"]]
  expect_equal(nrow(d), 2)
  expect_true(all(c("M_1", "SD_1", "M_3", "SD_3") %in% names(d)))
  expect_match(d$row[1], "(<i>n</i> = 6)", fixed = TRUE)
  r <- res$results$score$desc
  expect_equal(d$M_3[2], sprintf("%.2f", r$mean[r$group == "exp" & r$time == "post"]))
})

test_that("the multiple-comparison table keeps adjusted p-values", {
  res <- make_res()
  g <- asn_table(res, "mc/time@group=exp")
  d <- g[["_data"]]
  m <- res$results$score$mc
  m <- m[m$group_id == "mc/time@group=exp", ]
  expect_equal(d$p_adj, anovasan:::.asn_p_txt(m$p_adj))
})
