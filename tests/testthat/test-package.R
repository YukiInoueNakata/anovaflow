test_that("package metadata states how the computations are made and the license", {
  desc <- utils::packageDescription("anovaflow")
  expect_match(desc$Description, "implemented from published formulas", fixed = TRUE)
  expect_match(desc$License, "GPL", fixed = TRUE)
})
