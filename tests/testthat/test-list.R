
test_that("asn_stat() は mse = TRUE で誤差の平均平方を F の後に足す", {
  res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id,
                  within_names = "time")
  a <- res$results$score$anova
  k <- which(a$effect == "group:time")
  mse <- a$ss_error[k] / a$df_error[k]
  s <- asn_stat(res, "anova/group:time", mse = TRUE, style = "unicode")
  expect_true(startsWith(s, paste0("F(1.73, 38.15) = 9.99, MSe = ", sprintf("%.2f", mse), ", p ")))
  expect_false(grepl("MS", asn_stat(res, "anova/group:time")))
  op <- options(anovasan.mse = TRUE); on.exit(options(op), add = TRUE)
  expect_match(asn_stat(res, "simple/group@time=post"), "*MS*~e~ = ", fixed = TRUE)
  expect_false(grepl("MS", asn_stat(res, "mc/time@group=training/pre-post")))
})
