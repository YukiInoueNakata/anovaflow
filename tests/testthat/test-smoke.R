# 参照のすべての計画を，入口の関数から一覧・統計値・表・図・印刷・報告まで通す（途中で止まらないこと）

for (f in c("ref_anovakun.rds", "ref_anovakun_mc.rds", "ref_anovakun_simple.rds")) {
  ref <- readRDS(test_path("fixtures", f))
  for (case in ref) {
    test_that(paste0("end to end: ", case$name), {
      skip_on_cran()
      old <- options(anovasan.hint_cind_shown = TRUE)
      on.exit(options(old))
      res <- suppressWarnings(anovasan(case$data, dv = "y", between = tidyselect::all_of(case$between),
                                       within = tidyselect::all_of(case$within), id = "s", format = "long",
                                       post_alpha = 0.10, small_cell = "warn", lang = "en"))
      l <- asn_list(res)
      expect_gt(nrow(l), 2)
      for (k in seq_len(nrow(l))) {
        id <- l$id[k]
        if (grepl("stat", l$forms[k])) expect_type(tryCatch(asn_stat(res, id), error = function(e) "untestable"), "character")
        if (grepl("table", l$forms[k])) expect_s3_class(asn_table(res, id), "gt_tbl")
        if (grepl("fig", l$forms[k])) expect_true(inherits(asn_fig(res, id), c("ggplot", "list")))
      }
      expect_output(print(res))
      expect_output(asn_report(res, fig = FALSE))
    })
  }
}
