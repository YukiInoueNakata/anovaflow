# Excel（xlsx）への書き出し（R/xlsx.R）

xl_res <- function(lang = "en") {
  set.seed(1)
  w <- data.frame(id = 1:12, g = rep(c("ctrl", "exp"), 6))
  for (a in c("a1", "a2")) for (b in c("b1", "b2")) w[[paste0(a, "_", b)]] <- round(stats::rnorm(12), 2)
  suppressMessages(anovaflow(w, between = g, within = a1_b1:a2_b2, id = id, within_names = c("A", "B"), lang = lang))
}

test_that("markup is split into runs with italics, bold, sub- and superscripts", {
  r <- .anovaflow_markup_runs("*η*<sub>p</sub><sup>2</sup>")
  expect_equal(r$text, c("η", "p", "2"))
  expect_equal(r$italic, c(TRUE, FALSE, FALSE))
  expect_equal(r$va, c("", "subscript", "superscript"))
  r <- .anovaflow_markup_runs("**Table 2**")
  expect_equal(r$text, "Table 2")
  expect_true(r$bold)
  r <- .anovaflow_markup_runs("h1<br>(<i>n</i> = 3)")
  expect_equal(paste(r$text, collapse = ""), "h1 (n = 3)")
  expect_equal(r$italic, c(FALSE, TRUE, FALSE))
  expect_equal(.anovaflow_markup_runs("a\\_b \\*x")$text, "a_b *x")   # Markdown のエスケープは字に戻す
  expect_equal(nrow(.anovaflow_markup_runs("")), 0)
})

test_that("sheet names are made valid for Excel", {
  s <- .anovaflow_sheet_names(c("01_mc/A@g=ctrl", "02_x:y*z?[1]", strrep("a", 40), strrep("a", 40)))
  expect_false(any(grepl("[\\[\\]:*?/\\\\]", s, perl = TRUE)))
  expect_true(all(nchar(s) <= 31))
  expect_false(anyDuplicated(s) > 0)
})

test_that("anovaflow_save() writes a table to xlsx with merged headings, numbers and rich text", {
  skip_if_not_installed("openxlsx2")
  res <- xl_res()
  f <- tempfile(fileext = ".xlsx")
  anovaflow_save(res, "desc", f, what = "table")
  wb <- openxlsx2::wb_load(f)
  expect_equal(openxlsx2::wb_get_sheet_names(wb)[[1]], "Table")
  df <- openxlsx2::wb_to_df(wb, col_names = FALSE)
  expect_equal(df[1, 1], "Table")
  expect_match(df[2, 1], "Means and Standard Deviations of Y by G, A, and B (N = 12)", fixed = TRUE)
  # 見出しの段: a1・a2 は結合したセル
  merges <- wb$worksheets[[1]]$mergeCells
  expect_true(length(merges) >= 2)
  # 数値は数値のセル（小数 2 桁の書式）
  r <- res$results$y$desc
  k <- which(r$g == "ctrl" & r$A == "a1" & r$B == "b1")
  vals <- suppressWarnings(as.numeric(unlist(df)))
  expect_true(any(abs(vals - round(r$mean[k], 2)) < 1e-9, na.rm = TRUE))
  # 斜体の M と，(n = ) の n は書式つきの文字
  x <- paste(readLines(unz(f, "xl/worksheets/sheet1.xml"), warn = FALSE), collapse = "")
  expect_match(x, "<i/>|<i val=\"1\"/>|<i val=\"true\"/>", perl = TRUE)
})

test_that("ANOVA tables keep p without a leading zero as text and Japanese runs use the Japanese font", {
  skip_if_not_installed("openxlsx2")
  res <- xl_res("ja")
  f <- tempfile(fileext = ".xlsx")
  anovaflow_save(res, "anova", f)
  df <- openxlsx2::wb_to_df(openxlsx2::wb_load(f), col_names = FALSE)
  expect_true(any(grepl("^\\.[0-9]{3}$", unlist(df))))   # p は ".045" のまま
  x <- paste(readLines(unz(f, "xl/worksheets/sheet1.xml"), warn = FALSE, encoding = "UTF-8"), collapse = "")
  expect_match(x, "游明朝", fixed = TRUE)
  expect_match(x, "Times New Roman", fixed = TRUE)
})

test_that("anovaflow_save_all(format = 'xlsx') writes one workbook with a sheet per table and figure", {
  skip_if_not_installed("openxlsx2")
  skip_if_not_installed("ragg")
  res <- xl_res()
  d <- tempfile("xl_")
  m <- suppressMessages(anovaflow_save_all(res, d, format = "xlsx"))
  f <- unique(m$file)
  expect_length(f, 1)
  expect_true(file.exists(f))
  sh <- openxlsx2::wb_get_sheet_names(openxlsx2::wb_load(f))
  expect_equal(length(sh), nrow(m))
  expect_true(all(nchar(sh) <= 31))
  # 図も xlsx に（画像として貼る）
  p <- suppressMessages(anovaflow_fig(res, "desc"))
  f2 <- tempfile(fileext = ".xlsx")
  anovaflow_save(p, file = f2)
  expect_true(any(grepl("^xl/media/", utils::unzip(f2, list = TRUE)$Name)))
})

test_that("level names such as 01 stay text and sheet names differ ignoring case", {
  skip_if_not_installed("openxlsx2")
  s <- .anovaflow_sheet_names(c("A", "a", "'x'", strrep("b", 40), strrep("B", 40)))
  expect_false(anyDuplicated(tolower(s)) > 0)
  expect_true(all(nchar(s) <= 31))
  expect_false(any(grepl("^'|'$", s)))
  set.seed(3)
  d <- data.frame(id = 1:8, g = rep(c("01", "02"), 4), y = round(stats::rnorm(8), 2), stringsAsFactors = FALSE)
  res <- suppressMessages(anovaflow(d, between = g, dv = y, id = id))
  f <- tempfile(fileext = ".xlsx")
  anovaflow_save(res, "desc", f, what = "table", show_n = FALSE)
  df <- openxlsx2::wb_to_df(openxlsx2::wb_load(f), col_names = FALSE)
  cells <- unlist(df)
  expect_true(all(c("01", "02") %in% cells))   # 水準名は文字のまま
  expect_false(any(c("1", "2") %in% cells))
})
