# anovaflow_table()（gt）

make_res <- function(lang = "en") {
  set.seed(1)
  n <- 12
  w <- data.frame(pid = paste0("p", 1:n), group = rep(c("ctrl", "exp"), each = n / 2))
  base <- stats::rnorm(n)
  for (t in c("pre", "mid", "post")) {
    w[[t]] <- base + stats::rnorm(n) + ifelse(w$group == "exp", c(pre = 0, mid = 1.5, post = 3)[t], 0)
  }
  anovaflow(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time", lang = lang)
}

test_that("anovaflow_table() returns gt tables for every kind of ID", {
  res <- make_res()
  for (id in c("desc", "anova", "anova/group:time", "simple/time@*", "simple/time@group=exp", "mc/time@*",
               "mc/time", "mc/time/pre-post")) {
    expect_s3_class(anovaflow_table(res, id), "gt_tbl")
  }
})

test_that("the descriptive table has M and SD per within condition and n under groups", {
  res <- make_res()
  g <- anovaflow_table(res, "desc")
  d <- g[["_data"]]
  expect_equal(nrow(d), 2)
  expect_true(all(c("M_1", "SD_1", "M_3", "SD_3") %in% names(d)))
  expect_match(d$.r_group[1], "(<i>n</i> = 6)", fixed = TRUE)
  r <- res$results$score$desc
  expect_equal(d$M_3[2], sprintf("%.2f", r$mean[r$group == "exp" & r$time == "post"]))
})

test_that("the multiple-comparison table keeps adjusted p-values", {
  res <- make_res()
  g <- anovaflow_table(res, "mc/time@group=exp")
  d <- g[["_data"]]
  m <- res$results$score$mc
  m <- m[m$group_id == "mc/time@group=exp", ]
  expect_equal(d$p_adj, anovaflow:::.anovaflow_p_txt(m$p_adj))
})

test_that("table_rows, table_cols and stats change the layout of the descriptive table", {
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$ABsC232
  res <- anovaflow(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = "en")
  dsc <- res$results$y$desc
  # 既定: 行 = A・B，列 = C．M と SD を横に
  d <- anovaflow_table(res, "desc")[["_data"]]
  expect_equal(nrow(d), 6)
  expect_true(all(c(".r_A", ".r_B", "M_1", "SD_1", "M_2", "SD_2") %in% names(d)))
  expect_equal(d$.r_A[2], "")   # 外側の見出しの繰り返しは空欄
  # 行 = A，列 = C・B（C が外側）．1 つのセルに M (SD)
  g <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), stats = "cell")
  d <- g[["_data"]]
  expect_equal(nrow(d), 2)
  k <- which(dsc$A == "a2" & dsc$C == "c2" & dsc$B == "b1")
  expect_equal(d$V_4[2], sprintf("%.2f (%.2f)", dsc$mean[k], dsc$sd[k]))
  # 文字列でも同じ
  expect_equal(anovaflow_table(res, "desc", table_rows = "A", table_cols = c("C", "B"), stats = "cell")[["_data"]], d)
  # SD を次の行に
  d <- anovaflow_table(res, "desc", table_rows = c(B, C), stats = "stack")[["_data"]]
  expect_equal(nrow(d), 12)
  expect_true(startsWith(d$V_1[2], "("))
  expect_error(anovaflow_table(res, "desc", table_rows = A, table_cols = A), "both")
  expect_message(anovaflow_table(res, "desc", table_rows = A, table_cols = C), "added to the innermost")
  expect_s3_class(anovaflow_table(res, "desc", spanner_lines = FALSE), "gt_tbl")
})

test_that("gap inserts empty columns between column groups without splitting outer headings", {
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$ABsC232
  res <- anovaflow(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = "en")
  g <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), gap = c(outer = 4, inner = 1.5),
                 factor_heads = "combined")
  d <- g[["_data"]]
  gaps <- names(d)[startsWith(names(d), ".gap_")]
  expect_length(gaps, 5)                       # 6 つのまとまりの間
  sp <- g[["_spanners"]]
  expect_equal(sum(sp$spanner_level == 2), 2)  # c1・c2 の見出しは 1 つずつ（切れない）
  expect_equal(sum(sp$spanner_level == 3), 1)
  d0 <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), gap = 0)[["_data"]]
  expect_false(any(startsWith(names(d0), ".gap_")))
  d2 <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B))[["_data"]]   # 既定は 2 mm
  expect_length(names(d2)[startsWith(names(d2), ".gap_")], 5)
})

test_that("titles are made from the dependent variable and factors, with N in italics", {
  res <- make_res()
  g <- anovaflow_table(res, "desc")
  ttl <- tbl_title(g)
  expect_match(ttl, "Means and Standard Deviations of Score by Group and Time", fixed = TRUE)
  expect_match(ttl, "(N = 12)*", fixed = TRUE)
  expect_length(g[["_source_notes"]], 0)
  # N を付けない・タイトルを替える・付けない
  expect_false(grepl("N =", tbl_title(anovaflow_table(res, "desc", title_n = FALSE))))
  expect_match(tbl_title(anovaflow_table(res, "desc", title = "Table A")), "Table A", fixed = TRUE)
  expect_null(tbl_title(anovaflow_table(res, "desc", title = FALSE)))
  expect_match(tbl_title(anovaflow_table(res, "anova")), "Analysis of Variance for Score (N = 12)",
               fixed = TRUE)
  expect_match(tbl_title(anovaflow_table(res, "mc/time@group=exp")),
               "Multiple Comparisons of Time (Group = Exp) for Score", fixed = TRUE)
  # 日本語はタイトルを斜体にせず，N だけを斜体に
  ttl_ja <- tbl_title(anovaflow_table(make_res("ja"), "desc"))
  expect_match(ttl_ja, "*N* = 12", fixed = TRUE)
  expect_false(startsWith(ttl_ja, "*"))
})

test_that("no line is drawn above the title", {
  g <- anovaflow_table(make_res(), "desc")
  o <- g[["_options"]]
  expect_equal(o$value[[which(o$parameter == "table_border_top_style")]], "none")
  expect_equal(o$value[[which(o$parameter == "column_labels_border_top_style")]], "solid")
  # いちばん上だけ太く，ほかは細く．表の最後の線は注の上（表全体の下の枠は引かない）
  expect_equal(o$value[[which(o$parameter == "column_labels_border_top_width")]], "2px")
  expect_equal(o$value[[which(o$parameter == "column_labels_border_bottom_width")]], "1px")
  expect_equal(o$value[[which(o$parameter == "table_body_border_bottom_width")]], "1px")
  expect_equal(o$value[[which(o$parameter == "table_border_bottom_style")]], "none")
})

test_that("factor_heads = 'each' puts each factor name above its levels", {
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$ABsC232
  res <- anovaflow(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = "en")
  sp <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), factor_heads = "each")[["_spanners"]]
  lab <- vapply(sp$spanner_label, as.character, "")
  expect_equal(sort(unique(sp$spanner_level)), 1:4)
  expect_equal(sum(sp$spanner_level == 4 & lab == "C"), 1)   # いちばん上に C
  expect_equal(sum(sp$spanner_level == 2 & lab == "B"), 2)   # c1・c2 の下に B が 1 つずつ
  expect_false(any(grepl("/", lab, fixed = TRUE)))
  sp0 <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), factor_heads = "combined")[["_spanners"]]
  expect_true(any(vapply(sp0$spanner_label, as.character, "") == "C / B"))
})

test_that("factor_heads = 'side' (default) puts factor names between row headings and numbers", {
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$ABsC232
  res <- anovaflow(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = "en")
  g <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B))
  expect_equal(names(g[["_data"]])[1:2], c(".r_A", ".fh"))
  sp <- g[["_spanners"]]
  lab <- vapply(sp$spanner_label, as.character, "")
  expect_equal(lab[sp$spanner_id == "fh_1"], "C")   # 外側の要因の名前は c1・c2 の段（level 2）
  expect_equal(sp$spanner_level[sp$spanner_id == "fh_1"], 2)
  expect_equal(lab[sp$spanner_id == "fh_2"], "B")
  expect_equal(sp$spanner_level[sp$spanner_id == "fh_2"], 1)
  expect_false(any(grepl("/", lab, fixed = TRUE)))
  expect_equal(anovaflow:::.anovaflow_table_side_col(g), 2L)
  expect_true(anovaflow:::.anovaflow_table_spanner_lines(g))   # 要因名の列の線を消す CSS は，全部の線を消す印ではない
  expect_false(anovaflow:::.anovaflow_table_spanner_lines(anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B),
                                                             spanner_lines = FALSE)))
  # 行に 2 要因: 要因名の列は 3 列目．外側の要因の水準が変わる行（本文の 4 行目）の上を空ける
  g2 <- anovaflow_table(res, "desc", table_rows = c(A, B), table_cols = C)
  expect_equal(anovaflow:::.anovaflow_table_side_col(g2), 3L)
  expect_equal(anovaflow:::.anovaflow_table_row_gap(g2), 4L)
  expect_length(anovaflow:::.anovaflow_table_row_gap(g), 0)
})

test_that("stacked M and SD keep each SD right under its M", {
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$ABsC232
  res <- anovaflow(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = "en")
  g <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), stats = "stack")
  d <- g[["_data"]]
  expect_equal(nrow(d), 4)
  expect_false(any(grepl("<br>", d$.r_A, fixed = TRUE)))        # M の行の見出しは 1 行
  expect_equal(d$.r_A[c(1, 3)], c("a1", "a2"))
  # 被験者間の要因が行（A）と列（B）の両方にあるので，見出しに n は書かず，条件ごとの n を注に書く
  expect_false(any(grepl("<i>n</i>", d$.r_A, fixed = TRUE)))
  expect_match(gt::as_raw_html(g, inline_css = FALSE), "per condition", fixed = TRUE)
  expect_true(startsWith(d$V_1[2], "("))
  # 列に要因があっても，数値の列の見出しに M (SD) を出す
  lab <- vapply(g[["_boxhead"]]$column_label[g[["_boxhead"]]$var == "V_1"], as.character, "")
  expect_match(lab, "*M* (*SD*)", fixed = TRUE)
  lab_c <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), stats = "cell")[["_boxhead"]]
  expect_match(as.character(lab_c$column_label[lab_c$var == "V_1"][[1]]), "*M* (*SD*)", fixed = TRUE)
  # 行に 2 要因: 空きは a2 の M の行（本文の 7 行目）の上
  g2 <- anovaflow_table(res, "desc", table_rows = c(A, B), table_cols = C, stats = "stack")
  expect_equal(anovaflow:::.anovaflow_table_row_gap(g2), 7L)
  d2 <- g2[["_data"]]
  expect_equal(d2$.r_B[1:2], c("b1", "(<i>n</i> = 5)"))
})

test_that("style switches the rules and number adds a table number line", {
  res <- make_res()
  o_j <- anovaflow_table(res, "desc")[["_options"]]
  o_a <- anovaflow_table(res, "desc", style = "apa")[["_options"]]
  w <- function(o) o$value[[which(o$parameter == "column_labels_border_top_width")]]
  expect_equal(w(o_j), "2px")
  expect_equal(w(o_a), "1px")
  h <- anovaflow_table(res, "anova", style = "apa", number = 2)[["_heading"]]
  expect_match(as.character(h$title), "**Table 2**", fixed = TRUE)
  expect_match(as.character(h$subtitle), "Analysis of Variance for Score", fixed = TRUE)
  h_j <- anovaflow_table(res, "anova", number = 2)[["_heading"]]
  expect_equal(as.character(h_j$title), "Table 2")
  expect_null(anovaflow_table(res, "anova", number = FALSE)[["_heading"]]$subtitle)
  expect_equal(as.character(anovaflow_table(res, "anova")[["_heading"]]$title), "Table")
  expect_equal(as.character(anovaflow_table(res, "anova", title = FALSE, number = 4)[["_heading"]]$title), "Table 4")
})

test_that("stub columns have headings", {
  res <- make_res()
  lb <- function(g, col) {
    b <- g[["_boxhead"]]
    as.character(b$column_label[[which(b$var == col)]])
  }
  expect_equal(lb(anovaflow_table(res, "anova"), "effect"), "Source")
  g <- anovaflow_table(res, "simple/time@*")
  expect_equal(lb(g, "at"), "Condition")
  expect_equal(lb(anovaflow_table(res, "mc/time@group=exp"), "pair"), "Pair")
  expect_equal(lb(anovaflow_table(make_res("ja"), "anova"), "effect"), anovaflow:::.anovaflow_tr("source", "ja"))
  expect_equal(lb(anovaflow_table(res, "anova", stub_label = "Effect"), "effect"), "Effect")
  expect_equal(lb(anovaflow_table(res, "mc/time@group=exp", stub_label = "Comparison"), "pair"), "Comparison")
})

test_that("English automatic titles use APA title case; user titles and Japanese are left alone", {
  expect_equal(.anovaflow_title_case("means and standard deviations of anx by g and time"),
               "Means and Standard Deviations of Anx by G and Time")
  expect_equal(.anovaflow_title_case("multiple comparisons of time (group = training) for score"),
               "Multiple Comparisons of Time (Group = Training) for Score")
  expect_equal(.anovaflow_title_case("ratings of self-report on pH: a test of the iPhone"),
               "Ratings of Self-Report on pH: A Test of the iPhone")
  expect_equal(.anovaflow_title_case("of x", "ja"), "of x")
  old <- options(anovaflow.title_case = FALSE)
  on.exit(options(old), add = TRUE)
  expect_equal(.anovaflow_title_case("analysis of variance for score"), "analysis of variance for score")
})

test_that("names in English titles are capitalized even when they look like minor words (factor 'a')", {
  expect_equal(.anovaflow_title_case(paste("Means of", .anovaflow_tn("score"), "by", .anovaflow_join_names(.anovaflow_tn(c("a", "in")), "en")), "en"),
               "Means of Score by A and In")
  expect_equal(.anovaflow_title_case(paste("x", .anovaflow_tn("a")), "ja"), "x a")       # 日本語は印を外すだけ
  old <- options(anovaflow.title_case = FALSE)
  on.exit(options(old), add = TRUE)
  expect_equal(.anovaflow_title_case(paste("of", .anovaflow_tn("a b"))), "of a b")
  options(old)
  set.seed(4)
  w <- data.frame(id = 1:8, a = rep(c("x", "y"), 4), t1 = rnorm(8), t2 = rnorm(8))
  r <- suppressMessages(anovaflow(w, dv = score, between = a, within = t1:t2, id = id, within_names = "time", lang = "en"))
  expect_match(tbl_title(anovaflow_table(r, "desc")), "of Score by A and Time", fixed = TRUE)
  expect_false(grepl("\001", tbl_title(anovaflow_table(r, "anova")), fixed = TRUE))
})

test_that("Title Case keeps small words in multi-word names lower case", {
  expect_equal(.anovaflow_title_case(paste("Means of", .anovaflow_tn("number of errors"), "by", .anovaflow_tn("a")), "en"),
               "Means of Number of Errors by A")
})

test_that("between factors in both rows and columns move the n of the cells to the note", {
  res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback, grade), id = id, lang = "en")
  h <- gt::as_raw_html(anovaflow_table(res, "desc", table_rows = c(method, feedback), table_cols = grade),
                       inline_css = FALSE)
  expect_false(grepl("= 12)", h, fixed = TRUE))
  expect_match(h, "per condition")
  # 被験者間の要因が行だけなら，これまでどおり行の見出しに書く
  h2 <- gt::as_raw_html(anovaflow_table(res, "desc"), inline_css = FALSE)
  expect_match(h2, "= 6)", fixed = TRUE)
  expect_false(grepl("per condition", h2, fixed = TRUE))
})
