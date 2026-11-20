# ラベルの付け替え

make_res <- function(...) {
  set.seed(1)
  n <- 12
  w <- data.frame(pid = paste0("p", 1:n), group = rep(c("ctrl", "exp"), each = n / 2))
  base <- stats::rnorm(n)
  for (t in c("pre", "mid", "post")) {
    w[[t]] <- base + stats::rnorm(n) + ifelse(w$group == "exp", c(pre = 0, mid = 1.5, post = 3)[t], 0)
  }
  anovaflow(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time", lang = "en", ...)
}

lab_df <- data.frame(kind = c("dv", "factor", "level", "level", "factor", "level", "level", "level"),
                     factor = c("score", "group", "group", "group", "time", "time", "time", "time"),
                     level = c("", "", "ctrl", "exp", "", "pre", "mid", "post"),
                     label = c("Score", "Group", "Control", "Training", "Time", "Before", "Middle", "After"))

test_that("label dictionaries in three forms give the same table", {
  a <- anovaflow:::.anovaflow_read_labels(lab_df)
  f <- tempfile(fileext = ".csv")
  utils::write.csv(lab_df, f, row.names = FALSE, fileEncoding = "UTF-8")
  b <- anovaflow:::.anovaflow_read_labels(f)
  expect_equal(a, b)
  l <- anovaflow:::.anovaflow_read_labels(list(group = list(name = "Group", levels = c(ctrl = "Control", exp = "Training"))))
  expect_equal(l$label, c("Group", "Control", "Training"))
})

test_that("labels change display only: numbers and IDs stay", {
  res0 <- make_res()
  res <- make_res(labels = lab_df)
  expect_equal(anovaflow_list(res)$id, anovaflow_list(res0)$id)
  expect_equal(anovaflow_stat(res, "anova/group:time"), anovaflow_stat(res0, "anova/group:time"))
  d <- anovaflow_table(res, "desc")[["_data"]]
  expect_match(d$.r_group[1], "^Control<br>")
  g <- anovaflow_table(res, "mc/time@group=exp")[["_data"]]
  expect_equal(g$at[1], "Group = Training")
  expect_equal(g$pair[1], "Before - Middle")
  p <- anovaflow_fig(res, "desc")
  expect_equal(p$labels$x, "Time")
  expect_equal(p$labels$y, "Score")
  expect_true("Before" %in% as.character(ggplot2::ggplot_build(p)$layout$panel_params[[1]]$x$get_labels()))
  expect_equal(anovaflow_table(res, "anova")[["_data"]]$effect[3], "Group \u00d7 Time")
})

test_that("mismatches between labels and data are warned", {
  bad <- rbind(lab_df[lab_df$level != "post", ],
               data.frame(kind = "level", factor = "time", level = "late", label = "Late"))
  w <- testthat::capture_warnings(make_res(labels = bad))
  expect_true(any(grepl("without labels: post", w)))
  expect_true(any(grepl("not in the data: late", w)))
  dup <- lab_df
  dup$label[4] <- "Control"
  w <- testthat::capture_warnings(make_res(labels = dup))
  expect_true(any(grepl("share a label", w)))
})

test_that("the template lists every factor, level and dependent variable and has a BOM", {
  res <- make_res()
  f <- tempfile(fileext = ".csv")
  tmpl <- anovaflow_label_template(res, f)
  expect_equal(nrow(tmpl), 1 + 1 + 2 + 1 + 3)
  raw <- readBin(f, "raw", 3)
  expect_equal(raw, as.raw(c(0xef, 0xbb, 0xbf)))
  back <- anovaflow:::.anovaflow_read_labels(f)
  expect_equal(back$label, tmpl$label)
  res2 <- anovaflow_relabel(res, back)
  expect_equal(anovaflow_stat(res2, "anova/time"), anovaflow_stat(res, "anova/time"))
})

test_that("print() uses the labels", {
  res <- make_res(labels = lab_df, check = TRUE)
  out <- paste(utils::capture.output(print(res)), collapse = "\n")
  expect_match(out, "Group (Control, Training)", fixed = TRUE)
  expect_match(out, "Group \u00d7 Time", fixed = TRUE)
  expect_match(out, "Before-After", fixed = TRUE)
  expect_match(out, "Dependent variable: Score", fixed = TRUE)
})

test_that("label lists in the wrong shape give clear errors, and CSV column maps keep level names as text", {
  expect_error(.anovaflow_read_labels(list(g = list(levels = c("A", "B")))), "must be named")
  expect_error(.anovaflow_read_labels(list(g = c("A", "B"))), "Each entry of 'labels'")
  d <- data.frame(id = 1:4, c1 = c(1, 2, 3, 4), c2 = c(2, 4, 3, 6))
  f <- tempfile(fileext = ".csv")
  writeLines(c("column,time", "c1,01", "c2,NA"), f)
  res <- anovaflow(d, within = c1:c2, id = id, within_names = "time", columns = f)
  expect_equal(res$design$within_levels$time, c("01", "NA"))
})

test_that("ラベル辞書と列の対応表の CSV は，Excel が保存する Shift-JIS（CP932）でも読める", {
  res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time")
  t <- anovaflow_label_template(res)
  t$label[t$kind == "level" & t$level == "control"] <- "統制群"
  t$label[t$kind == "dv"] <- "得点"
  for (enc in c("CP932", "UTF-8")) {
    f <- tempfile(fileext = ".csv")
    utils::write.csv(t, f, row.names = FALSE, fileEncoding = enc)
    r <- anovaflow_relabel(res, f)
    expect_equal(r$labels$label[r$labels$kind == "dv"], "得点")
    expect_equal(r$labels$label[r$labels$level == "control"], "統制群")
  }
  d <- data.frame(id = 1:4, c1 = c(1, 2, 3, 4), c2 = c(2, 4, 3, 6))
  f <- tempfile(fileext = ".csv")
  utils::write.csv(data.frame(column = c("c1", "c2"), time = c("事前", "事後")), f, row.names = FALSE,
                   fileEncoding = "CP932")
  r <- anovaflow(d, within = c1:c2, id = id, within_names = "time", columns = f)
  expect_equal(r$design$within_levels$time, c("事前", "事後"))
})
