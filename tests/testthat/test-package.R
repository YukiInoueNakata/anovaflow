test_that("package metadata credits anovakun and states the license", {
  desc <- utils::packageDescription("anovasan")
  expect_match(desc$Description, "'anovakun' (ANOVA-kun) by", fixed = TRUE)
  expect_match(desc$Description, "implemented independently", fixed = TRUE)
  expect_match(desc$License, "GPL", fixed = TRUE)
})
