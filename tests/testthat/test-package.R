test_that("package metadata states the modification of anovakun", {
  desc <- utils::packageDescription("anovasan")
  expect_match(desc$Description, "modified version of 'anovakun'", fixed = TRUE)
  expect_match(desc$License, "GPL", fixed = TRUE)
})
