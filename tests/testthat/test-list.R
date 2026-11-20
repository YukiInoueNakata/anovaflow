
test_that("anovaflow_stat() は既定で誤差の平均平方を F の後に足す（mse = FALSE で外す）", {
  res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                  within_names = "time")
  a <- res$results$score$anova
  k <- which(a$effect == "group:time")
  mse <- a$ss_error[k] / a$df_error[k]
  s <- anovaflow_stat(res, "anova/group:time", mse = TRUE, style = "unicode")
  expect_true(startsWith(s, paste0("F(1.73, 38.15) = 9.99, MSe = ", sprintf("%.2f", mse), ", p ")))
  expect_match(anovaflow_stat(res, "simple/group@time=post"), "*MS*~e~ = ", fixed = TRUE)   # 既定で出す
  expect_false(grepl("MS", anovaflow_stat(res, "anova/group:time", mse = FALSE)))
  op <- options(anovaflow.mse = FALSE); on.exit(options(op), add = TRUE)
  expect_false(grepl("MS", anovaflow_stat(res, "anova/group:time")))
  expect_false(grepl("MS", anovaflow_stat(res, "mc/time@group=training/pre-post")))
})
