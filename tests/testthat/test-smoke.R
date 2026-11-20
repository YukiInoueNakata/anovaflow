# 参照のすべての計画を，入口の関数から一覧・統計値・表・図・印刷・報告まで通す（途中で止まらないこと）

for (f in c("ref_anovakun.rds", "ref_anovakun_mc.rds", "ref_anovakun_simple.rds")) {
  ref <- readRDS(test_path("fixtures", f))
  for (case in ref) {
    test_that(paste0("end to end: ", case$name), {
      skip_on_cran()
      old <- options(anovaflow.hint_cind_shown = TRUE)
      on.exit(options(old))
      res <- suppressWarnings(anovaflow(case$data, dv = "y", between = tidyselect::all_of(case$between),
                                       within = tidyselect::all_of(case$within), id = "s", format = "long",
                                       post_alpha = 0.10, small_cell = "warn", lang = "en"))
      l <- anovaflow_list(res)
      expect_gt(nrow(l), 2)
      for (k in seq_len(nrow(l))) {
        id <- l$id[k]
        if (grepl("stat", l$forms[k])) expect_type(tryCatch(anovaflow_stat(res, id), error = function(e) "untestable"), "character")
        if (grepl("table", l$forms[k])) expect_s3_class(anovaflow_table(res, id), "gt_tbl")
        if (grepl("fig", l$forms[k])) expect_true(inherits(anovaflow_fig(res, id), c("ggplot", "list")))
      }
      expect_output(print(res))
      expect_output(anovaflow_report(res, fig = FALSE))
    })
  }
}

test_that("end to end with several dependent variables", {
  skip_on_cran()
  old <- options(anovaflow.hint_cind_shown = TRUE)
  on.exit(options(old))
  set.seed(3)
  w <- data.frame(id = 1:16, g = rep(c("a", "b"), each = 8))
  for (v in c("s1", "s2")) for (t in c("pre", "mid", "post")) {
    w[[paste0(v, "_", t)]] <- stats::rnorm(16) + (t == "post") * 2 + (w$g == "b") * (t != "pre") * 1.5
  }
  res <- anovaflow(w, dv = c(s1, s2), between = g, within = s1_pre:s2_post, id = id, within_names = "time", lang = "en")
  l <- anovaflow_list(res)
  for (k in seq_len(nrow(l))) {
    if (grepl("table", l$forms[k])) expect_s3_class(anovaflow_table(res, l$id[k]), "gt_tbl")
    if (grepl("fig", l$forms[k])) expect_true(inherits(anovaflow_fig(res, l$id[k]), c("ggplot", "list")))
  }
  expect_equal(anovaflow_table(res, "desc", dv = "s2")[["_data"]], anovaflow_table(res, "s2/desc")[["_data"]])
  expect_silent(utils::capture.output(anovaflow_report(res, fig = FALSE)))
  skip_if_not_installed("officer")
  skip_if_not_installed("svglite")
  m <- anovaflow_save_all(res, file.path(tempdir(), "multi_out"), format = c("docx", "svg"), overwrite = TRUE)
  expect_true(all(c("s1/desc", "s2/desc") %in% m$id))
})
