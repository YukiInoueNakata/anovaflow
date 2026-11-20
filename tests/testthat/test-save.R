# anovaflow_save()・anovaflow_save_all()

make_res <- function() {
  set.seed(1)
  n <- 12
  w <- data.frame(pid = paste0("p", 1:n), group = rep(c("ctrl", "exp"), each = n / 2))
  base <- stats::rnorm(n)
  for (t in c("pre", "mid", "post")) {
    w[[t]] <- base + stats::rnorm(n) + ifelse(w$group == "exp", c(pre = 0, mid = 1.5, post = 3)[t], 0)
  }
  anovaflow(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time", lang = "en")
}

test_that("anovaflow_save() writes figures and tables by extension and does not overwrite by default", {
  res <- make_res()
  d <- file.path(tempdir(), "anovaflow_save_one")
  dir.create(d, showWarnings = FALSE)
  f <- file.path(d, "desc.png")
  unlink(f)
  anovaflow_save(res, "desc", f)
  expect_true(file.exists(f))
  expect_error(anovaflow_save(res, "desc", f), "exists")
  f2 <- file.path(d, "anova.html")
  unlink(f2)
  anovaflow_save(res, "anova", f2)
  expect_true(file.exists(f2))
  f3 <- file.path(d, "mc.docx")
  unlink(f3)
  anovaflow_save(res, "mc/time", f3)
  expect_true(file.exists(f3))
  skip_if_not_installed("svglite")
  f4 <- file.path(d, "time.svg")
  unlink(f4)
  anovaflow_save(res, "anova/time", f4)
  expect_true(file.exists(f4))
  expect_error(anovaflow_save(res, "anova", file.path(d, "x.svg"), what = "fig"), "has no fig")
})

test_that("anovaflow_save_all() writes one docx and per-result files with a map", {
  skip_if_not_installed("officer")
  skip_if_not_installed("svglite")
  res <- make_res()
  d <- file.path(tempdir(), "anovaflow_save_all")
  unlink(d, recursive = TRUE)
  m <- anovaflow_save_all(res, d, format = c("docx", "svg"))
  expect_true(file.exists(file.path(d, "anovaflow_results.docx")))
  expect_true(file.exists(file.path(d, "files.csv")))
  svgs <- m$file[m$format == "svg"]
  expect_true(all(file.exists(svgs)))
  expect_false(anyDuplicated(basename(svgs)) > 0)
  expect_error(anovaflow_save_all(res, d, format = "svg"), "exists")
})

test_that("file names avoid characters not allowed on Windows", {
  stub <- anovaflow:::.anovaflow_file_stub(3, "mc/time@group=ctrl/pre-post")
  expect_false(grepl("[/:*@=]", stub))
  expect_match(stub, "^03_mc_time_group_ctrl_pre_post_[0-9a-f]{6}$")
  expect_false(identical(anovaflow:::.anovaflow_short_hash("a/b"), anovaflow:::.anovaflow_short_hash("a_b")))
})

test_that("tables written to Word follow the rules of the style and lose gt's caption number", {
  skip_if_not_installed("zip")
  res <- make_res()
  d <- tempfile("anovaflow_docx_test_")
  dir.create(d)
  read_xml_txt <- function(f) {
    ex <- tempfile("x_")
    utils::unzip(f, exdir = ex)
    p <- file.path(ex, "word", "document.xml")
    readChar(p, file.size(p), useBytes = TRUE)
  }
  f1 <- file.path(d, "a.docx")
  anovaflow_save(res, "anova", f1, number = 2)
  x <- read_xml_txt(f1)
  expect_false(grepl("SEQ Table", x, fixed = TRUE))
  expect_false(grepl("D3D3D3", x, fixed = TRUE))
  expect_true(grepl(">Table 2<", x, fixed = TRUE))
  expect_true(grepl("w:sz=\"8\"", x, fixed = TRUE))            # いちばん上の太線（jpa）
  expect_equal(lengths(regmatches(x, gregexpr("<w:bottom w:val=\"single\"", x))), 2 * 5)  # 見出しの下と表の最後（5 列）
  f2 <- file.path(d, "b.docx")
  anovaflow_save(res, "anova", f2, style = "apa")
  x2 <- read_xml_txt(f2)
  expect_false(grepl("w:sz=\"8\"", x2, fixed = TRUE))          # apa はすべて細線
  expect_false(grepl(">Table ", x2, fixed = TRUE))             # number が無ければ番号の行も無い
  # spanner_lines = FALSE なら，まとまりの見出しの下の線を消し，列の見出しの下と表の最後だけ
  f3 <- file.path(d, "c.docx"); f4 <- file.path(d, "e.docx")
  anovaflow_save(res, "desc", f3)
  anovaflow_save(res, "desc", f4, spanner_lines = FALSE)
  nb <- function(f) { x <- read_xml_txt(f); lengths(regmatches(x, gregexpr("<w:bottom w:val=\"single\"", x))) }
  expect_lt(nb(f4), nb(f3))
})

test_that("Word tables with two row factors open (no cell without a paragraph) and keep the side layout", {
  skip_if_not_installed("zip")
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$ABsC232
  res <- anovaflow(case$data, dv = "y", between = c("A", "B"), within = "C", id = "s", format = "long", lang = "en")
  d <- tempfile("anovaflow_side_")
  dir.create(d)
  f <- file.path(d, "s.docx")
  anovaflow_save(res, "desc", f, table_rows = c(A, B), table_cols = C)
  ex <- tempfile("x_")
  utils::unzip(f, exdir = ex)
  p <- file.path(ex, "word", "document.xml")
  x <- readChar(p, file.size(p), useBytes = TRUE)
  cells <- regmatches(x, gregexpr("(?s)<w:tc>.*?</w:tc>", x, perl = TRUE))[[1]]
  expect_true(all(grepl("<w:p[ >]", cells)))
  # 外側の要因の水準が変わる行の上の空き，見出しの段落は下の線に寄せる
  expect_true(grepl("w:before=\"200\"", x, fixed = TRUE))
  expect_true(grepl("w:before=\"40\" w:after=\"0\"", x, fixed = TRUE))
  # 要因名の列（3 列目）とその左には，いちばん下でない見出しの行で下の線を引かない
  rows <- regmatches(x, gregexpr("(?s)<w:tr\\b.*?</w:tr>", x, perl = TRUE))[[1]]
  head1 <- rows[grepl("<w:tblHeader", rows, fixed = TRUE)][1]
  hc <- regmatches(head1, gregexpr("(?s)<w:tc>.*?</w:tc>", head1, perl = TRUE))[[1]]
  expect_false(any(grepl("<w:bottom w:val=\"single\"", hc[1:3], fixed = TRUE)))
  expect_true(any(grepl("<w:bottom w:val=\"single\"", hc[-(1:3)], fixed = TRUE)))
  # M と SD を縦に並べた表（SD の行の見出しが空になる）も，段落の無いセルを残さない
  f2 <- file.path(d, "st.docx")
  anovaflow_save(res, "desc", f2, table_rows = A, table_cols = c(C, B), stats = "stack", show_n = FALSE)
  ex2 <- tempfile("x_")
  utils::unzip(f2, exdir = ex2)
  p2 <- file.path(ex2, "word", "document.xml")
  x2 <- readChar(p2, file.size(p2), useBytes = TRUE)
  cells2 <- regmatches(x2, gregexpr("(?s)<w:tc>.*?</w:tc>", x2, perl = TRUE))[[1]]
  expect_true(all(grepl("<w:p[ >]", cells2)))
})

test_that("gt's RTF-style groups in Word are turned into run properties", {
  x <- paste0("<w:p><w:r><w:rPr><w:i/></w:rPr><w:t>e</w:t></w:r>",
              "{\\sub <w:r><w:rPr><w:sz w:val=\"20\"/></w:rPr><w:t>p</w:t></w:r>}",
              "{\\super <w:r><w:rPr><w:sz w:val=\"20\"/></w:rPr><w:t>2</w:t></w:r>}",
              "{\\i <w:r><w:t>n</w:t></w:r>}</w:p>")
  y <- anovaflow:::.anovaflow_docx_rtf_groups(x)
  expect_false(grepl("{\\", y, fixed = TRUE))
  expect_true(grepl("<w:sz w:val=\"20\"/><w:vertAlign w:val=\"subscript\"/></w:rPr><w:t>p", y, fixed = TRUE))
  expect_true(grepl("<w:vertAlign w:val=\"superscript\"/></w:rPr><w:t>2", y, fixed = TRUE))
  expect_true(grepl("<w:r><w:rPr><w:i/></w:rPr><w:t>n", y, fixed = TRUE))
  # 表を左寄せに
  z <- anovaflow:::.anovaflow_docx_fix_xml("<w:tbl><w:tblPr><w:jc w:val=\"center\"></w:jc></w:tblPr></w:tbl>")
  expect_true(grepl("<w:jc w:val=\"start\">", z, fixed = TRUE))
})

test_that("fonts are written to Word (Latin and Japanese) and can be left to gt", {
  skip_if_not_installed("zip")
  res <- make_res()
  d <- tempfile("anovaflow_font_")
  dir.create(d)
  doc_xml <- function(f) {
    ex <- tempfile("x_")
    utils::unzip(f, exdir = ex)
    p <- file.path(ex, "word", "document.xml")
    x <- readChar(p, file.size(p), useBytes = TRUE)
    Encoding(x) <- "UTF-8"
    x
  }
  f1 <- file.path(d, "a.docx")
  anovaflow_save(res, "anova", f1)
  x <- doc_xml(f1)
  expect_true(grepl("w:ascii=\"Times New Roman\"", x, fixed = TRUE))
  expect_true(grepl("w:eastAsia=\"游明朝\"", x, fixed = TRUE))
  expect_false(grepl("Calibri", x, fixed = TRUE))
  f2 <- file.path(d, "b.docx")
  anovaflow_save(res, "anova", f2, font = c("Arial", "MS Gothic"))
  expect_true(grepl("w:eastAsia=\"MS Gothic\"", doc_xml(f2), fixed = TRUE))
  f3 <- file.path(d, "c.docx")
  anovaflow_save(res, "anova", f3, font = NULL)
  expect_true(grepl("Calibri", doc_xml(f3), fixed = TRUE))
  # HTML の字体の並び
  o <- anovaflow_table(res, "anova")[["_options"]]
  expect_equal(unlist(o$value[[which(o$parameter == "table_font_names")]])[1:2], c("Times New Roman", "游明朝"))
})

test_that("wide tables are not cut off at the right edge of PNG files", {
  skip_on_cran()
  skip_if_not_installed("webshot2")
  set.seed(2)
  long <- expand.grid(s = paste0("p", 1:4), time = c("t1", "t2"), task = c("k1", "k2"), cue = c("c1", "c2", "c3"),
                      stringsAsFactors = FALSE)
  long$y <- stats::rnorm(nrow(long), 10)
  res <- anovaflow(long, dv = y, within = c(time, task, cue), id = s, format = "long", lang = "en")
  f <- tempfile(fileext = ".png")
  anovaflow_save(res, "desc", f, what = "table")
  # PNG の幅は 17〜20 バイト目（ビッグエンディアン）．gtsave は 2 倍で撮るので，既定の画面（992 px）なら 1984 以下
  b <- readBin(f, "raw", 24)
  w <- sum(as.integer(b[17:20]) * 256^(3:0))
  expect_gt(w, 2 * 992)
})

test_that("wide tables get a landscape Word page, and tables too wide even for it get a warning", {
  cell <- function(txt) paste0("<w:tc><w:p><w:r><w:t xml:space=\"default\">", txt, "</w:t></w:r></w:p></w:tc>")
  doc <- function(n_cols) {
    row <- paste0("<w:tr>", paste(rep(cell("10.43"), n_cols), collapse = ""), "</w:tr>")
    paste0("<w:document><w:body><w:tbl>", row, row, "</w:tbl><w:sectPr><w:footnotePr/></w:sectPr></w:body></w:document>")
  }
  # 1 列は「10.43」（字の幅 450 twip）＋余白 120 = 570 twip ≒ 1 cm
  expect_equal(anovaflow:::.anovaflow_docx_table_width(doc(3)), 3 * 570)
  narrow <- doc(10)
  expect_silent(nar <- anovaflow:::.anovaflow_docx_page_for_width(narrow))                 # 縦に収まる（約 10 cm）
  expect_match(nar, "<w:footnotePr/><w:pgSz w:w=\"11906\" w:h=\"16838\"/>", fixed = TRUE)   # A4 縦を書く
  expect_warning(anovaflow:::.anovaflow_docx_page_for_width(doc(20), "portrait"), "portrait page")    # 一括は縦のまま警告
  expect_message(wide <- anovaflow:::.anovaflow_docx_page_for_width(doc(20)), "landscape")   # 約 20 cm
  expect_match(wide, "<w:footnotePr/><w:pgSz w:w=\"16838\" w:h=\"11906\" w:orient=\"landscape\"/>", fixed = TRUE)
  expect_warning(anovaflow:::.anovaflow_docx_page_for_width(doc(30)), "stats = \"stack\"")   # 約 30 cm
  # 日本語は全角の幅で数える
  expect_equal(anovaflow:::.anovaflow_text_twips("条件 (n)"), 2 * 200 + 50 + 67 + 100 + 67)
})

test_that("anovaflow_save() takes a modified gt table or ggplot directly, keeping the Word style info", {
  skip_if_not_installed("zip")
  res <- make_res()
  g <- anovaflow_table(res, "desc") |>
    gt::tab_style(gt::cell_text(weight = "bold"), gt::cells_body(columns = 1)) |>
    gt::tab_options(table.font.size = gt::px(14))
  expect_false(is.null(attr(g, "anovaflow_docx")))           # gt の関数を足しても Word 用の情報が残る
  f <- tempfile(fileext = ".docx")
  expect_equal(anovaflow_save(g, file = f), f)
  ex <- tempfile("x_")
  utils::unzip(f, exdir = ex)
  x <- readChar(file.path(ex, "word", "document.xml"), 1e7, useBytes = TRUE)
  expect_match(x, "<w:b[ /]", perl = TRUE)                 # 太字は保たれる
  expect_true(grepl("Times New Roman", x, fixed = TRUE)) # 字体は anovaflow の指定
  p <- suppressMessages(anovaflow_fig(res, "desc")) + ggplot2::labs(y = "Score (points)")
  f2 <- tempfile(fileext = ".svg")
  skip_if_not_installed("svglite")
  expect_equal(anovaflow_save(p, file = f2), f2)
  expect_true(file.exists(f2))
  expect_error(anovaflow_save(p, file = tempfile(fileext = ".html")), "Figures can be saved")
})

test_that("files.csv keeps the rows of earlier runs into the same folder", {
  skip_if_not_installed("svglite")
  skip_if_not_installed("openxlsx2")
  res <- make_res()
  d <- tempfile("anovaflow_map_")
  m1 <- suppressMessages(anovaflow_save_all(res, d, format = "svg"))
  m2 <- suppressMessages(anovaflow_save_all(res, d, format = "xlsx"))
  map <- utils::read.csv(file.path(d, "files.csv"), colClasses = "character")
  expect_setequal(map$format, c("svg", "xlsx"))
  expect_equal(nrow(map), nrow(m1) + nrow(m2))
  m3 <- suppressMessages(anovaflow_save_all(res, d, format = "svg", overwrite = TRUE))   # 書き直した分は置き換わる
  expect_equal(nrow(utils::read.csv(file.path(d, "files.csv"))), nrow(m1) + nrow(m2))
})
