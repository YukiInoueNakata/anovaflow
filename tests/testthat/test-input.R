# 入力の準備（.asn_prepare・.asn_complete_cases・.asn_to_numeric）

q <- rlang::quo
prep <- function(data, dv = NULL, between = NULL, within = NULL, id = NULL, ...) {
  anovasan:::.asn_prepare(data, rlang::enquo(dv), rlang::enquo(between), rlang::enquo(within), rlang::enquo(id), ...)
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
  expect_error(prep(wide2x2, between = group, within = b1_c1:b2_c2, id = pid), "within_names")
})

test_that("bare-name factors in long data, and numeric factors become factors", {
  long <- data.frame(s = rep(1:4, each = 2), grp = rep(c(1, 2), each = 4), t = rep(c("pre", "post"), 4), y = 1:8)
  x <- prep(long, dv = y, between = grp, within = t, id = s, format = "long")
  expect_equal(x$design$within_levels, list(t = c("pre", "post")))
  expect_true(is.factor(x$long$grp))
  expect_equal(x$factor_conversions, "grp")
})

test_that("character values are converted and logged", {
  r <- anovasan:::.asn_to_numeric(c(" 3 ", "４", "NA", "-", "欠損", "3,5", "1,000", "abc", "2.5"))
  expect_equal(r$value, c(3, 4, NA, NA, NA, NA, NA, NA, 2.5))
  expect_equal(r$log$kind, c("normalized", "normalized", "missing_token", "missing_token", "comma_ambiguous",
                             "comma_ambiguous", "non_numeric"))
  r <- anovasan:::.asn_to_numeric(c("3,5", "1,25"), decimal_mark = ",")
  expect_equal(r$value, c(3.5, 1.25))
  r <- anovasan:::.asn_to_numeric(c("1,000", "12,500"), big_mark = ",")
  expect_equal(r$value, c(1000, 12500))
})

test_that("complete cases: missing values remove whole participants", {
  w <- wide2x2
  w$b2_c1[2] <- NA
  x <- prep(w, between = group, within = b1_c1:b2_c2, id = pid, within_names = c("B", "C"))
  cc <- anovasan:::.asn_complete_cases(x, "y")
  expect_equal(cc$excluded$.id, "p2")
  expect_equal(cc$excluded$reason, "missing_dv")
  expect_false("p2" %in% cc$data$.id)
  expect_equal(cc$cell_n$n, c(2L, 3L))
})

test_that("missing rows in long data remove the participant; duplicates and shared IDs stop", {
  long <- data.frame(s = c(1, 1, 2, 3, 3, 4, 4), g = c("a", "a", "a", "b", "b", "b", "b"),
                     t = c("pre", "post", "pre", "pre", "post", "pre", "post"), y = 1:7)
  x <- prep(long, dv = y, between = g, within = t, id = s, format = "long")
  cc <- anovasan:::.asn_complete_cases(x, "y", min_n = 1)
  expect_equal(cc$excluded$.id, "2")
  expect_equal(cc$excluded$reason, "missing_rows")
  dup <- rbind(long, long[1, ])
  x <- prep(dup, dv = y, between = g, within = t, id = s, format = "long")
  expect_error(anovasan:::.asn_complete_cases(x, "y"), "more than one row")
  shared <- long
  shared$g[2] <- "b"
  x <- prep(shared, dv = y, between = g, within = t, id = s, format = "long")
  expect_error(anovasan:::.asn_complete_cases(x, "y"), "not constant")
})

test_that("empty and small cells", {
  w <- data.frame(id = 1:7, A = c("a", "a", "a", "b", "b", "b", "c"), B = c("x", "y", "x", "y", "x", "y", "x"), y = 1:7)
  x <- prep(w, dv = y, between = c(A, B), id = id)
  expect_error(anovasan:::.asn_complete_cases(x, "y"), "no participants")
  w <- data.frame(id = 1:5, A = c("a", "a", "b", "b", "c"), y = 1:5)
  x <- prep(w, dv = y, between = A, id = id)
  expect_error(anovasan:::.asn_complete_cases(x, "y"), "fewer than 2")
  expect_warning(cc <- anovasan:::.asn_complete_cases(x, "y", small_cell = "warn"), "fewer than 2")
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
