# asn_check()

test_that("asn_check() reports conversions, exclusions and cell counts without stopping", {
  w <- data.frame(id = 1:7, A = c("a", "a", "a", "b", "b", "b", "c"),
                  y = c("1", "２", "3,5", "abc", "5", " 6 ", "7"), stringsAsFactors = FALSE)
  ck <- asn_check(w, dv = y, between = A, id = id, lang = "en")
  expect_s3_class(ck, "asn_check")
  expect_true(any(grepl("fewer than 2", ck$problems)))
  out <- paste(utils::capture.output(print(ck)), collapse = "\n")
  expect_match(out, "comma_ambiguous")
  expect_match(out, "non_numeric")
  expect_match(out, "a (3), b (3), c (1)", fixed = TRUE)
  expect_match(out, "missing_dv")
})

test_that("asn_check() reports structural errors instead of raising them", {
  w <- data.frame(id = 1:2, b1_c1 = 1:2, b1_c2 = 1:2)
  ck <- asn_check(w, within = b1_c1:b1_c2, id = id, within_names = c("B", "C", "D"), lang = "en")
  expect_null(ck$input)
  expect_match(ck$problems, "must give 3 parts")
  expect_output(print(ck), "must give 3 parts")
})
