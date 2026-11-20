# 表と書き出しのレビューの指摘ごとのテスト

doc_xml <- function(f) {
  ex <- tempfile("x_")
  utils::unzip(f, exdir = ex)
  p <- file.path(ex, "word", "document.xml")
  x <- readChar(p, file.size(p), useBytes = TRUE)
  Encoding(x) <- "UTF-8"
  x
}
abc <- function(lang = "en") {
  case <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))$ABsC232
  anovaflow(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = lang)
}

test_that("#1 anovaflow_save() takes dv without evaluating the other arguments (several dependent variables)", {
  set.seed(3)
  w <- data.frame(id = 1:10, grp = rep(c("a", "b"), each = 5))
  for (v in c("y1", "y2")) for (t in c("pre", "post")) w[[paste0(v, "_", t)]] <- stats::rnorm(10)
  res <- anovaflow(w, dv = c(y1, y2), between = grp, within = y1_pre:y2_post, id = id, within_names = "time")
  f <- tempfile(fileext = ".html")
  expect_no_error(anovaflow_save(res, "desc", f, dv = "y2", table_rows = grp))
  expect_true(file.exists(f))
})

test_that("#2 anovaflow_save_all() keeps portrait pages and warns about wide tables", {
  skip_if_not_installed("officer")
  skip_if_not_installed("zip")
  set.seed(2)
  long <- expand.grid(s = paste0("p", 1:4), time = c("t1", "t2"), task = c("k1", "k2"), cue = c("c1", "c2", "c3"),
                      stringsAsFactors = FALSE)
  long$y <- stats::rnorm(nrow(long), 10)
  res <- anovaflow(long, dv = y, within = c(time, task, cue), id = s, format = "long", lang = "en")
  d <- tempfile("anovaflow_all_")
  dir.create(d)
  msgs <- character(0)
  expect_warning(withCallingHandlers(anovaflow_save_all(res, d, format = "docx"),
                                     message = function(m) { msgs <<- c(msgs, conditionMessage(m))
                                       invokeRestart("muffleMessage") }),
                 "portrait page")
  expect_false(any(grepl("landscape", msgs)))
})

test_that("#3 (n = ) goes only under the innermost between-subjects heading over the columns", {
  g <- anovaflow_table(abc(), "desc", table_cols = c(A, B, C))
  sp <- g[["_spanners"]]
  lab <- vapply(sp$spanner_label, as.character, "")
  lev_a <- lab[startsWith(sp$spanner_id, "sp1_")]
  lev_b <- lab[startsWith(sp$spanner_id, "sp2_")]
  expect_false(any(grepl("n</i> =", lev_a, fixed = TRUE)))
  expect_true(all(grepl("n</i> =", lev_b, fixed = TRUE)))
})

test_that("#4 #5 font names are escaped in Word and the pair is kept as given", {
  skip_if_not_installed("zip")
  res <- abc()
  f <- tempfile(fileext = ".docx")
  anovaflow_save(res, "anova", f, font = c("A\"B", "J<Font&"))
  x <- doc_xml(f)
  expect_true(grepl("w:ascii=\"A&quot;B\"", x, fixed = TRUE))
  expect_true(grepl("w:eastAsia=\"J&lt;Font&amp;\"", x, fixed = TRUE))
  if (requireNamespace("xml2", quietly = TRUE)) expect_no_error(xml2::read_xml(x))
  f2 <- tempfile(fileext = ".docx")
  anovaflow_save(res, "anova", f2, font = c("Arial", "Arial"))
  expect_true(grepl("w:eastAsia=\"Arial\"", doc_xml(f2), fixed = TRUE))
  expect_error(anovaflow_table(res, "anova", font = "Arial"), "two font names")
})

test_that("#6 width estimates read entities as one character and count headings over several columns", {
  cell <- function(txt, span = 1) {
    paste0("<w:tc>", if (span > 1) sprintf("<w:tcPr><w:gridSpan w:val=\"%d\"/></w:tcPr>", span) else "",
           "<w:p><w:r><w:t xml:space=\"default\">", txt, "</w:t></w:r></w:p></w:tc>")
  }
  tbl <- function(...) paste0("<w:tbl>", paste0(...), "</w:tbl>")
  amp <- tbl("<w:tr>", cell("&amp;&amp;"), "</w:tr>")
  plain <- tbl("<w:tr>", cell("aa"), "</w:tr>")
  # & は字の幅 100（1 字）として数える
  expect_equal(anovaflow:::.anovaflow_docx_table_width(amp), anovaflow:::.anovaflow_docx_table_width(plain))
  # 2 列にまたがる長い見出し（全角 20 字 = 4000 + 120）は，下の 2 列（各 570）より広い
  long <- tbl("<w:tr>", cell(strrep("日", 20), span = 2), "</w:tr>", "<w:tr>", cell("10.43"), cell("10.43"), "</w:tr>")
  expect_equal(anovaflow:::.anovaflow_docx_table_width(long), 4120)
  expect_equal(anovaflow:::.anovaflow_xml_unescape("a&amp;b&lt;c&#x65E5;&#26085;"), "a&b<c日日")
})

test_that("#7 labels are not read as Markdown", {
  res <- abc()
  tmpl <- anovaflow_label_template(res)
  tmpl$label[tmpl$kind == "level" & tmpl$factor == "A" & tmpl$level == "a1"] <- "1. low"
  tmpl$label[tmpl$kind == "level" & tmpl$factor == "A" & tmpl$level == "a2"] <- "x*y*z <q>"
  tmpl$label[tmpl$kind == "factor" & tmpl$factor == "B"] <- "B_1"
  res2 <- anovaflow_relabel(res, tmpl)
  h <- as.character(gt::as_raw_html(anovaflow_table(res2, "desc", table_rows = A, table_cols = c(C, B)),
                                    inline_css = FALSE))
  expect_false(grepl("<ol", h, fixed = TRUE))
  expect_true(grepl("1. low", h, fixed = TRUE))
  expect_true(grepl("x*y*z &lt;q&gt;", h, fixed = TRUE))
  expect_true(grepl("B_1", h, fixed = TRUE))
})

test_that("#8 Word information is kept on the table, not read back from CSS", {
  res <- abc()
  g <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), factor_heads = "combined")
  g <- gt::opt_css(g, css = "#other::before { content: \"asn-side-col:99\"; } #other .gt_column_spanner { border-bottom-style: none; }")
  expect_true(is.na(anovaflow:::.anovaflow_table_side_col(g)))
  expect_true(anovaflow:::.anovaflow_table_spanner_lines(g))
  g2 <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), spanner_lines = FALSE)
  expect_false(anovaflow:::.anovaflow_table_spanner_lines(g2))
  expect_equal(anovaflow:::.anovaflow_table_side_col(g2), 2L)
  expect_equal(anovaflow:::.anovaflow_table_fonts(g2), c("Times New Roman", "游明朝"))
  expect_null(anovaflow:::.anovaflow_table_fonts(anovaflow_table(res, "desc", font = NULL)))
})

test_that("#10 making a table does not move the random number stream and gives the same HTML", {
  res <- abc()
  set.seed(1)
  a <- stats::runif(1)
  set.seed(1)
  g1 <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B))
  b <- stats::runif(1)
  expect_identical(a, b)
  g2 <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B))
  expect_identical(as.character(gt::as_raw_html(g1, inline_css = FALSE)),
                   as.character(gt::as_raw_html(g2, inline_css = FALSE)))
})

test_that("#11 gap accepts one named value and rejects bad values", {
  res <- abc()
  d <- anovaflow_table(res, "desc", table_rows = A, table_cols = c(C, B), gap = c(outer = 3))[["_data"]]
  expect_length(grep("^\\.gap_", names(d)), 5)
  expect_equal(anovaflow:::.anovaflow_gap_widths(c(inner = 1, outer = 4)), c(outer = 4, inner = 1))
  expect_error(anovaflow_table(res, "desc", gap = -1), "non-negative")
  expect_error(anovaflow_table(res, "desc", gap = c(1, 2, 3)), "non-negative")
  expect_error(anovaflow_table(res, "desc", gap = c(a = 1, b = 2)), "outer")
})

test_that("Word: the row gap and the side column are applied to the right rows and cells", {
  skip_if_not_installed("zip")
  f <- tempfile(fileext = ".docx")
  anovaflow_save(abc(), "desc", f, table_rows = c(A, B), table_cols = C)
  x <- doc_xml(f)
  rows <- regmatches(x, gregexpr("(?s)<w:tr\\b.*?</w:tr>", x, perl = TRUE))[[1]]
  body <- rows[!grepl("<w:tblHeader", rows, fixed = TRUE)]
  has_gap <- grepl("w:before=\"200\"", body, fixed = TRUE)
  expect_equal(which(has_gap), 4L)            # a2 の最初の行（本文の 4 行目）だけ
  # その行でも，空きは各セルの最初の段落だけ（b1 と (n = ●) の間は空けない）
  cells <- regmatches(body[4], gregexpr("(?s)<w:tc>.*?</w:tc>", body[4], perl = TRUE))[[1]]
  expect_true(all(lengths(regmatches(cells, gregexpr("w:before=\"200\"", cells, fixed = TRUE))) == 1))
})

test_that("Word over more options: combined, each, gap = 0, apa, number, no title, labels and several DVs", {
  skip_on_cran()
  skip_if_not_installed("zip")
  res <- abc("ja")
  tmpl <- anovaflow_label_template(res)
  tmpl$label[tmpl$kind == "level" & tmpl$factor == "B" & tmpl$level == "b1"] <- "<低> & 1."
  res_l <- anovaflow_relabel(res, tmpl)
  ok <- function(x) {
    rows <- regmatches(x, gregexpr("(?s)<w:tr\\b.*?</w:tr>", x, perl = TRUE))[[1]]
    width <- vapply(rows, function(r) {
      cells <- regmatches(r, gregexpr("(?s)<w:tc>.*?</w:tc>", r, perl = TRUE))[[1]]
      if (!all(grepl("<w:p[ >]", cells))) return(NA_real_)
      sp <- suppressWarnings(as.numeric(sub(".*<w:gridSpan w:val=\"([0-9]+)\".*", "\\1", cells)))
      sum(ifelse(grepl("<w:gridSpan", cells, fixed = TRUE), sp, 1))
    }, 1)
    !anyNA(width) && length(unique(width)) == 1 &&
      (!requireNamespace("xml2", quietly = TRUE) || inherits(try(xml2::read_xml(x), silent = TRUE), "xml_document"))
  }
  opts <- list(list(factor_heads = "combined"), list(factor_heads = "each"), list(gap = 0),
               list(style = "apa", number = 1), list(title = FALSE), list(spanner_lines = FALSE),
               list(stats = "stack", show_n = FALSE))
  for (o in opts) {
    for (r in list(res, res_l)) {
      f <- tempfile(fileext = ".docx")
      suppressMessages(do.call(anovaflow_save, c(list(r, "desc", f, table_rows = "A", table_cols = c("C", "B")), o)))
      expect_true(ok(doc_xml(f)), info = paste(names(o), unlist(o), collapse = " "))
    }
  }
})
