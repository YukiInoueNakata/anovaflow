# エラー・警告・メッセージの日本語訳（po/R-ja.po → inst/po/ja/LC_MESSAGES/R-anovaflow.mo．data-raw/po_update.py）

in_lang <- function(lang, expr) {
  old <- Sys.getenv("LANGUAGE", unset = NA)
  Sys.setenv(LANGUAGE = lang)
  on.exit(if (is.na(old)) Sys.unsetenv("LANGUAGE") else Sys.setenv(LANGUAGE = old))
  force(expr)
}

test_that("errors follow R's language setting (LANGUAGE)", {
  skip_on_cran()
  res <- suppressMessages(anovaflow(data.frame(id = 1:4, g = c("a", "a", "b", "b"), y = c(1, 2, 3, 5)),
                                   between = g, dv = y, id = id))
  ja <- in_lang("ja", tryCatch(anovaflow_stat(res, "nothere"), error = conditionMessage))
  en <- in_lang("en", tryCatch(anovaflow_stat(res, "nothere"), error = conditionMessage))
  expect_match(en, "No result with ID 'nothere'", fixed = TRUE)
  expect_match(ja, "ID が 'nothere' の結果はありません", fixed = TRUE)
})

test_that("translations with reordered arguments keep every value", {
  skip_on_cran()
  f <- function() tryCatch(stop(gettextf("Level '%s' of factor '%s' has no data.", "a1", "A")), error = conditionMessage)
  environment(f) <- asNamespace("anovaflow")
  expect_match(in_lang("ja", f()), "要因 'A' の水準 'a1' にデータがありません", fixed = TRUE)
})
