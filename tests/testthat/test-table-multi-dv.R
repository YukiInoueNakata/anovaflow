# 従属変数が複数のとき，記述統計と分散分析表を 1 つの表にまとめる

multi_res <- function(drop = TRUE, lang = "en") {
  set.seed(3)
  w <- data.frame(id = 1:12, g = rep(c("ctrl", "exp"), each = 6))
  for (v in c("anx", "dep")) for (t in c("pre", "post")) w[[paste0(v, "_", t)]] <- round(stats::rnorm(12, 10, 2), 1)
  if (drop) w$dep_post[3] <- NA   # dep だけ ctrl の 1 人が欠ける
  suppressMessages(anovaflow(w, dv = c(anx, dep), between = g, within = anx_pre:dep_post, id = id,
                            within_names = "time", lang = lang))
}

test_that("without dv, the descriptive table puts the dependent variables as the outermost column factor", {
  res <- multi_res(drop = FALSE)
  g <- anovaflow_table(res, "desc")
  d <- g[["_data"]]
  expect_equal(nrow(d), 2)                              # 行は群
  expect_length(grep("^M_", names(d)), 4)               # anx・dep × pre・post
  sp <- g[["_spanners"]]
  lab <- vapply(sp$spanner_label, as.character, "")
  expect_true(all(c("anx", "dep") %in% lab))
  expect_true("Dependent variable" %in% lab)            # 要因名の列の見出し
  # 値は従属変数ごとの結果と同じ
  r <- res$results$dep$desc
  k <- which(r$g == "exp" & r$time == "post")
  expect_equal(d$M_4[2], sprintf("%.2f", r$mean[k]))
  ttl <- tbl_title(g)
  expect_match(ttl, "Anx and Dep by G and Time (N = 12)", fixed = TRUE)
  expect_match(d$.r_g[1], "(<i>n</i> = 6)", fixed = TRUE)   # 人数がそろえば行に n
  # dv を 1 つ指定すれば今までどおり．2 つ以上の指定はまとめる．知らない名前はエラー
  expect_false(any(grepl("dep", vapply(anovaflow_table(res, "desc", dv = "anx")[["_spanners"]]$spanner_label,
                                       as.character, ""))))
  expect_equal(names(anovaflow_table(res, "desc", dv = c("dep", "anx"))[["_data"]]), names(d))
  expect_error(anovaflow_table(res, "desc", dv = c("anx", "zzz")), "Unknown dependent")
})

test_that("when N differs between dependent variables, n moves to the notes", {
  res <- multi_res(drop = TRUE)
  g <- anovaflow_table(res, "desc")
  d <- g[["_data"]]
  expect_false(any(grepl("<i>n</i>", d$.r_g, fixed = TRUE)))
  notes <- vapply(g[["_source_notes"]], as.character, "")
  expect_true(any(grepl("*N* = anx: 12, dep: 11", notes, fixed = TRUE)))
  expect_true(any(grepl("*n* = anx: ctrl 6, exp 6; dep: ctrl 5, exp 6", notes, fixed = TRUE)))
  expect_false(grepl("N =", tbl_title(g), fixed = TRUE))
})

test_that("without dv, the ANOVA table groups the effects by dependent variable", {
  res <- multi_res(drop = TRUE, lang = "ja")
  g <- anovaflow_table(res, "anova")
  d <- g[["_data"]]
  expect_equal(nrow(d), 6)
  expect_true(all(startsWith(d$effect, "　")))           # 効果の行は 1 字下げ
  rg <- g[["_row_groups"]]
  expect_equal(rg, c("grp1", "grp2"))
  labs <- vapply(g[["_stub_df"]]$group_label, function(x) as.character(x[[1]]), "")
  expect_true(any(grepl("anx (*N* = 12)", labs, fixed = TRUE)))
  expect_true(any(grepl("dep (*N* = 11)", labs, fixed = TRUE)))
  a <- res$results$dep$anova
  k <- which(a$effect == "time" & a$type == "effect")
  expect_equal(d$F[5], sprintf("%.2f", a$f[k]))
  # 人数がそろえば N はタイトルに
  g2 <- anovaflow_table(multi_res(drop = FALSE, lang = "ja"), "anova")
  expect_match(tbl_title(g2), "（*N* = 12）", fixed = TRUE)
})

test_that("Word: grouped ANOVA tables open, and effect rows get a paragraph indent", {
  skip_if_not_installed("zip")
  res <- multi_res(drop = TRUE)
  f <- tempfile(fileext = ".docx")
  anovaflow_save(res, "anova", f)
  ex <- tempfile("x_")
  utils::unzip(f, exdir = ex)
  p <- file.path(ex, "word", "document.xml")
  x <- readChar(p, file.size(p), useBytes = TRUE)
  expect_equal(lengths(regmatches(x, gregexpr("<w:ind w:left=\"200\"/>", x, fixed = TRUE))), 6)
  cells <- regmatches(x, gregexpr("(?s)<w:tc>.*?</w:tc>", x, perl = TRUE))[[1]]
  expect_true(all(grepl("<w:p[ >]", cells)))
  if (requireNamespace("xml2", quietly = TRUE)) expect_no_error(xml2::read_xml(x))
  f2 <- tempfile(fileext = ".docx")
  anovaflow_save(res, "desc", f2)
  x2 <- readChar(f2, 0)   # 書けること
  expect_true(file.exists(f2))
})

test_that("without dv, the descriptive figure has one panel per dependent variable with its own y scale", {
  res <- multi_res(drop = FALSE)
  p <- suppressMessages(anovaflow_fig(res, "desc"))
  expect_s3_class(p, "ggplot")
  expect_equal(levels(p$data$.dv), c("anx", "dep"))
  expect_s3_class(p$facet, "FacetWrap")
  expect_identical(p$facet$params$free$y, TRUE)
  expect_equal(p$labels$y, "Mean")
  b <- ggplot2::ggplot_build(p)
  expect_equal(length(unique(b$layout$layout$PANEL)), 2)
  # 群の人数がそろえば (n = ) を出し，そろわなければ出さない
  lab_n <- function(q) {
    sc <- q$scales$get_scales("linetype")
    paste(vapply(as.list(sc$labels(unique(as.character(q$data$g)))), function(e) paste(deparse(e), collapse = ""), ""), collapse = " ")
  }
  expect_match(lab_n(p), "italic(n) ~ \"=\" ~ \"6\"", fixed = TRUE)
  p2 <- suppressMessages(anovaflow_fig(multi_res(drop = TRUE), "desc"))
  expect_false(grepl("italic(n)", lab_n(p2), fixed = TRUE))
  # 箱ひげ図も描ける．"anova" に図は無い
  expect_s3_class(suppressMessages(anovaflow_fig(res, "desc", type = "box")), "ggplot")
  expect_error(anovaflow_fig(res, "anova"), "no figure")
  # anovaflow_save() の PNG は図
  skip_if_not_installed("ragg")
  f <- tempfile(fileext = ".png")
  expect_no_error(suppressMessages(anovaflow_save(res, "desc", f)))
})
