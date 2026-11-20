# 入力の準備（.anovaflow_prepare・.anovaflow_complete_cases・.anovaflow_to_numeric）

q <- rlang::quo
prep <- function(data, dv = NULL, between = NULL, within = NULL, id = NULL, ...) {
  anovaflow:::.anovaflow_prepare(data, rlang::enquo(dv), rlang::enquo(between), rlang::enquo(within), rlang::enquo(id), ...)
}

wide2x2 <- data.frame(pid = paste0("p", 1:6), group = rep(c("ctrl", "exp"), each = 3),
                      b1_c1 = 1:6, b1_c2 = 2:7, b2_c1 = 3:8, b2_c2 = c(4, 5, 6, 7, 8, 10))

test_that("wide data split by a separator", {
  x <- prep(wide2x2, between = group, within = b1_c1:b2_c2, id = pid, within_names = c("B", "C"))
  expect_equal(x$design$within_levels, list(B = c("b1", "b2"), C = c("c1", "c2")))
  expect_equal(nrow(x$long), 24)
  expect_equal(x$long$y[x$long$.id == "p6" & x$long$B == "b2" & x$long$C == "c2"], 10)
  expect_equal(x$map$column, c("b1_c1", "b1_c2", "b2_c1", "b2_c2"))
  # 文字列でも同じ
  x2 <- prep(wide2x2, between = "group", within = c("b1_c1", "b1_c2", "b2_c1", "b2_c2"), id = "pid",
             within_names = c("B", "C"))
  expect_equal(x2$long, x$long)
})

test_that("wide data by a pattern, a column table, or the order of levels", {
  w <- wide2x2
  names(w)[3:6] <- c("b1c1", "b1c2", "b2c1", "b2c2")
  x <- prep(w, between = group, within = b1c1:b2c2, id = pid, within_names = c("B", "C"),
            names_pattern = "(b\\d)(c\\d)")
  expect_equal(x$design$within_levels, list(B = c("b1", "b2"), C = c("c1", "c2")))
  tab <- data.frame(column = c("b1c1", "b1c2", "b2c1", "b2c2"), B = c("x", "x", "y", "y"), C = c("u", "v", "u", "v"))
  x <- prep(w, between = group, within = b1c1:b2c2, id = pid, within_names = c("B", "C"), columns = tab)
  expect_equal(x$design$within_levels, list(B = c("x", "y"), C = c("u", "v")))
  x <- prep(w, between = group, within = b1c1:b2c2, id = pid,
            within_levels = list(B = c("p", "q"), C = c("r", "s")))
  expect_equal(x$long$y[x$long$.id == "p6" & x$long$B == "q" & x$long$C == "s"], 10)
})

test_that("multiple dependent variables in wide data", {
  w <- data.frame(id = 1:4, g = c("a", "a", "b", "b"), s1_pre = 1:4, s1_post = 2:5, s2_pre = 11:14, s2_post = 12:15)
  x <- prep(w, dv = c(s1, s2), between = g, within = s1_pre:s2_post, id = id, within_names = "time")
  expect_equal(x$design$dv, c("s1", "s2"))
  expect_equal(x$long$s2[x$long$.id == "4" & x$long$time == "post"], 15)
})

test_that("wide map errors: wrong number of parts, duplicates, missing combinations", {
  w <- wide2x2
  names(w)[3] <- "pre_test_c1"
  expect_error(prep(w, between = group, within = 3:6, id = pid, within_names = c("B", "C")), "must give 2 parts")
  w <- wide2x2
  names(w)[3:6] <- c("b1_c1", "b1_c2", "b2_c1", "b1_c1x")
  expect_error(prep(w, between = group, within = 3:6, id = pid, within_names = c("B", "C")), "no column")
})

test_that("without within_names, the within-subject factors are guessed from the column names (within1, within2)", {
  x <- prep(wide2x2, between = group, within = b1_c1:b2_c2, id = pid)
  expect_equal(names(x$design$within_levels), c("within1", "within2"))
  expect_equal(x$within_guessed, c("within1", "within2"))
  expect_equal(x$design$within_levels$within2, c("c1", "c2"))
  # 全列で同じ部分（score）は数えない．分け方がそろわなければ列ごとに 1 水準の 1 要因
  w <- data.frame(id = 1:3, score_pre = 1:3, score_post = 2:4)
  expect_equal(prep(w, within = 2:3, id = id)$design$within_levels, list(within1 = c("pre", "post")))
  w <- data.frame(id = 1:3, pre = 1:3, post_x = 2:4, fu = 3:5)
  expect_equal(prep(w, within = 2:4, id = id)$design$within_levels, list(within1 = c("pre", "post_x", "fu")))
  # 抜けのある組み合わせも 1 要因に
  w <- wide2x2
  names(w)[3:6] <- c("b1_c1", "b1_c2", "b2_c1", "b3_c3")
  expect_equal(length(prep(w, between = group, within = 3:6, id = pid)$design$within_levels), 1)
  # 名前を書けば今までどおり．推し量りの記録は残らない
  expect_null(prep(wide2x2, between = group, within = b1_c1:b2_c2, id = pid, within_names = c("B", "C"))$within_guessed)
  # anovaflow() は知らせて進める．anovaflow_check() は貼れる呼び出しを示す
  expect_message(r <- anovaflow(wide2x2, between = group, within = b1_c1:b2_c2, id = pid, lang = "en"),
                 "within_names = c(\"within1\", \"within2\")", fixed = TRUE)
  expect_s3_class(r, "anovaflow")
  ck <- anovaflow_check(wide2x2, between = group, within = b1_c1:b2_c2, id = pid, lang = "en")
  expect_match(ck$next_call, "anovaflow(data = wide2x2", fixed = TRUE)
  expect_match(ck$next_call, "within_names = c(\"within1\", \"within2\")", fixed = TRUE)
  expect_output(print(ck), "within1 (b1, b2)", fixed = TRUE)
})

test_that("bare-name factors in long data, and numeric factors become factors", {
  long <- data.frame(s = rep(1:4, each = 2), grp = rep(c(1, 2), each = 4), t = rep(c("pre", "post"), 4), y = 1:8)
  x <- prep(long, dv = y, between = grp, within = t, id = s, format = "long")
  expect_equal(x$design$within_levels, list(t = c("pre", "post")))
  expect_true(is.factor(x$long$grp))
  expect_equal(x$factor_conversions, "grp")
})

test_that("character values are converted and logged", {
  r <- anovaflow:::.anovaflow_to_numeric(c(" 3 ", "４", "NA", "-", "欠損", "3,5", "1,000", "abc", "2.5"))
  expect_equal(r$value, c(3, 4, NA, NA, NA, NA, NA, NA, 2.5))
  expect_equal(r$log$kind, c("normalized", "normalized", "missing_token", "missing_token", "comma_ambiguous",
                             "comma_ambiguous", "non_numeric"))
  r <- anovaflow:::.anovaflow_to_numeric(c("3,5", "1,25"), decimal_mark = ",")
  expect_equal(r$value, c(3.5, 1.25))
  r <- anovaflow:::.anovaflow_to_numeric(c("1,000", "12,500"), big_mark = ",")
  expect_equal(r$value, c(1000, 12500))
})

test_that("complete cases: missing values remove whole participants", {
  w <- wide2x2
  w$b2_c1[2] <- NA
  x <- prep(w, between = group, within = b1_c1:b2_c2, id = pid, within_names = c("B", "C"))
  cc <- anovaflow:::.anovaflow_complete_cases(x, "y")
  expect_equal(cc$excluded$.id, "p2")
  expect_equal(cc$excluded$reason, "missing_dv")
  expect_false("p2" %in% cc$data$.id)
  expect_equal(cc$cell_n$n, c(2L, 3L))
})

test_that("missing rows in long data remove the participant; duplicates and shared IDs stop", {
  long <- data.frame(s = c(1, 1, 2, 3, 3, 4, 4), g = c("a", "a", "a", "b", "b", "b", "b"),
                     t = c("pre", "post", "pre", "pre", "post", "pre", "post"), y = 1:7)
  x <- prep(long, dv = y, between = g, within = t, id = s, format = "long")
  cc <- anovaflow:::.anovaflow_complete_cases(x, "y", min_n = 1)
  expect_equal(cc$excluded$.id, "2")
  expect_equal(cc$excluded$reason, "missing_rows")
  dup <- rbind(long, long[1, ])
  x <- prep(dup, dv = y, between = g, within = t, id = s, format = "long")
  expect_error(anovaflow:::.anovaflow_complete_cases(x, "y"), "more than one row")
  shared <- long
  shared$g[2] <- "b"
  x <- prep(shared, dv = y, between = g, within = t, id = s, format = "long")
  expect_error(anovaflow:::.anovaflow_complete_cases(x, "y"), "not constant")
})

test_that("empty and small cells", {
  w <- data.frame(id = 1:7, A = c("a", "a", "a", "b", "b", "b", "c"), B = c("x", "y", "x", "y", "x", "y", "x"), y = 1:7)
  x <- prep(w, dv = y, between = c(A, B), id = id)
  expect_error(anovaflow:::.anovaflow_complete_cases(x, "y"), "no participants")
  w <- data.frame(id = 1:5, A = c("a", "a", "b", "b", "c"), y = 1:5)
  x <- prep(w, dv = y, between = A, id = id)
  expect_error(anovaflow:::.anovaflow_complete_cases(x, "y"), "fewer than 2")
  expect_warning(cc <- anovaflow:::.anovaflow_complete_cases(x, "y", small_cell = "warn"), "fewer than 2")
  expect_equal(cc$cell_n$n, c(2L, 2L, 1L))
})

test_that("dependent-variable names in wide data are read as written, or from all_of()", {
  w <- data.frame(id = 1:4, g = c("a", "a", "b", "b"), s1_pre = 1:4, s1_post = 2:5, s2_pre = 11:14, s2_post = 12:15)
  s1 <- "something else"   # 外に同じ名前の変数があっても取り違えない
  x <- prep(w, dv = c(s1, s2), between = g, within = s1_pre:s2_post, id = id, within_names = "time")
  expect_equal(x$design$dv, c("s1", "s2"))
  v <- c("s1", "s2")
  x <- prep(w, dv = tidyselect::all_of(v), between = g, within = s1_pre:s2_post, id = id, within_names = "time")
  expect_equal(x$design$dv, c("s1", "s2"))
  x <- prep(w, dv = c("s1", "s2"), between = g, within = s1_pre:s2_post, id = id, within_names = "time")
  expect_equal(x$design$dv, c("s1", "s2"))
})

test_that("names that clash with the internal id or with factors are stopped", {
  d <- data.frame(id = 1:6, pre = 1:6, post = c(2, 3, 1, 5, 6, 4))
  expect_error(anovaflow(d, dv = ".id", within = pre:post, id = id, within_names = "time"), "'.id' is used inside", fixed = TRUE)
  expect_error(anovaflow(d, dv = "y", within = pre:post, id = id, within_names = ".id"), "'.id' is used inside", fixed = TRUE)
  expect_error(anovaflow(d, dv = "time", within = pre:post, id = id, within_names = "time"), "same name as a factor")
  b <- data.frame(id = 1:6, g = rep(c("a", "b"), 3), y = 1:6)
  expect_error(anovaflow(b, between = g, dv = g, id = id), "two roles|same name as a factor")
  l <- data.frame(id = rep(1:3, 2), t = rep(c("a", "b"), each = 3), y = 1:6)
  expect_error(anovaflow(l, within = t, dv = t, id = id, format = "long"), "same name as a factor")
})

test_that("unused factor levels are dropped with a message and numeric levels are sorted", {
  d <- data.frame(id = 1:6, g = factor(c("a", "a", "a", "b", "b", "b"), levels = c("a", "b", "c")), y = c(1, 2, 4, 3, 5, 6))
  expect_message(res <- anovaflow(d, between = g, dv = y, id = id), "no rows were dropped")
  expect_equal(levels(res$results$y$data$g), c("a", "b"))
  expect_output(print(anovaflow_check(d, between = g, dv = y, id = id)), "c")
  n <- data.frame(id = 1:6, g = c(3, 1, 2, 3, 1, 2), y = c(1, 2, 4, 3, 5, 6))
  r2 <- suppressMessages(anovaflow(n, between = g, dv = y, id = id, small_cell = "warn"))
  expect_equal(levels(r2$results$y$data$g), c("1", "2", "3"))
})

test_that("with several dependent variables, one that cannot be analysed is left out with a warning", {
  d <- data.frame(id = 1:6, g = rep(c("a", "b"), each = 3), y = c(1, 2, 4, 3, 5, 6), z = c(1, 2, 3, NA, NA, NA))
  expect_warning(res <- suppressMessages(anovaflow(d, between = g, dv = c(y, z), id = id)), "left out")
  expect_equal(names(res$results), "y")
  expect_equal(res$failed$dv, "z")
  expect_output(print(res), "z")
  expect_error(suppressMessages(anovaflow(d, between = g, dv = z, id = id)))   # 1 つだけなら止める
})

test_that("the call shown by anovaflow_check() after guessing gives the same conditions", {
  d <- data.frame(id = 1:4, score_pre = c(1, 2, 3, 4), score_post = c(2, 4, 3, 6))
  ck <- anovaflow_check(d, within = score_pre:score_post, id = id)
  expect_match(ck$next_call, "within_names = \"within1\"", fixed = TRUE)
  g <- suppressMessages(anovaflow(d, within = score_pre:score_post, id = id))
  e <- anovaflow(d, within = score_pre:score_post, id = id, within_names = "time")
  expect_equal(e$design$within_levels$time, c("pre", "post"))
  expect_equal(unname(g$design$within_levels), unname(e$design$within_levels))
  expect_message(anovaflow(d, within = score_pre:score_post, id = id, names_pattern = "^score_(pr.)$"), "did not match")
})

test_that("asking for a dependent variable that could not be analysed gives its reason", {
  d <- data.frame(id = 1:6, g = rep(c("a", "b"), each = 3), y = c(1, 2, 4, 3, 5, 6), z = c(1, 2, 3, NA, NA, NA))
  r <- suppressWarnings(suppressMessages(anovaflow(d, between = g, dv = c(y, z), id = id)))
  expect_error(anovaflow_stat(r, "anova/g", dv = "z"), "could not be analysed")
  expect_error(anovaflow_table(r, "anova", dv = "z"), "could not be analysed")
  expect_error(anovaflow_stat(r, "anova/g", dv = "w"), "Unknown dependent")
  expect_match(anovaflow_stat(r, "anova/g", dv = "y"), "F")
})

test_that("the call shown by anovaflow_check() also works with names_pattern", {
  d <- data.frame(id = 1:4, score_pre = c(1, 2, 3, 4), score_post = c(2, 4, 3, 6))
  e <- anovaflow(d, within = score_pre:score_post, id = id, names_pattern = "^(score)_(.*)$", within_names = "within1")
  expect_equal(e$design$within_levels$within1, c("pre", "post"))
  expect_false(any(grepl("^'|'$", .anovaflow_sheet_names(paste0(strrep("a", 25), "'suffix")))))
})

test_that("a failed dependent variable among several in dv = c(...) gives its reason", {
  d <- data.frame(id = 1:6, g = rep(c("a", "b"), each = 3), y = c(1, 2, 4, 3, 5, 6), x = c(2, 1, 3, 5, 4, 6),
                  z = c(1, 2, 3, NA, NA, NA))
  r <- suppressWarnings(suppressMessages(anovaflow(d, between = g, dv = c(y, x, z), id = id)))
  expect_error(anovaflow_table(r, "desc", dv = c("y", "z")), "could not be analysed")
  expect_s3_class(anovaflow_table(r, "desc", dv = c("y", "x")), "gt_tbl")
})
