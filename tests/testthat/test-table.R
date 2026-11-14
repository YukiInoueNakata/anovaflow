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
  expect_match(d$.r_group[1], "(<i>n</i> = 6)", fixed = TRUE)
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

test_that("table_rows, table_cols and stats change the layout of the descriptive table", {
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$ABsC232
  res <- anovasan(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = "en")
  dsc <- res$results$y$desc
  # 既定: 行 = A・B，列 = C．M と SD を横に
  d <- asn_table(res, "desc")[["_data"]]
  expect_equal(nrow(d), 6)
  expect_true(all(c(".r_A", ".r_B", "M_1", "SD_1", "M_2", "SD_2") %in% names(d)))
  expect_equal(d$.r_A[2], "")   # 外側の見出しの繰り返しは空欄
  # 行 = A，列 = C・B（C が外側）．1 つのセルに M (SD)
  g <- asn_table(res, "desc", table_rows = A, table_cols = c(C, B), stats = "cell")
  d <- g[["_data"]]
  expect_equal(nrow(d), 2)
  k <- which(dsc$A == "a2" & dsc$C == "c2" & dsc$B == "b1")
  expect_equal(d$V_4[2], sprintf("%.2f (%.2f)", dsc$mean[k], dsc$sd[k]))
  # 文字列でも同じ
  expect_equal(asn_table(res, "desc", table_rows = "A", table_cols = c("C", "B"), stats = "cell")[["_data"]], d)
  # SD を次の行に
  d <- asn_table(res, "desc", table_rows = c(B, C), stats = "stack")[["_data"]]
  expect_equal(nrow(d), 12)
  expect_true(startsWith(d$V_1[2], "("))
  expect_error(asn_table(res, "desc", table_rows = A, table_cols = A), "both")
  expect_message(asn_table(res, "desc", table_rows = A, table_cols = C), "added to the innermost")
  expect_s3_class(asn_table(res, "desc", spanner_lines = FALSE), "gt_tbl")
})

test_that("gap inserts empty columns between column groups without splitting outer headings", {
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$ABsC232
  res <- anovasan(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = "en")
  g <- asn_table(res, "desc", table_rows = A, table_cols = c(C, B), gap = c(outer = 4, inner = 1.5))
  d <- g[["_data"]]
  gaps <- names(d)[startsWith(names(d), ".gap_")]
  expect_length(gaps, 5)                       # 6 つのまとまりの間
  sp <- g[["_spanners"]]
  expect_equal(sum(sp$spanner_level == 2), 2)  # c1・c2 の見出しは 1 つずつ（切れない）
  expect_equal(sum(sp$spanner_level == 3), 1)
  d0 <- asn_table(res, "desc", table_rows = A, table_cols = c(C, B))[["_data"]]
  expect_false(any(startsWith(names(d0), ".gap_")))
})
