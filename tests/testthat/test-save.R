# asn_save()・asn_save_all()

make_res <- function() {
  set.seed(1)
  n <- 12
  w <- data.frame(pid = paste0("p", 1:n), group = rep(c("ctrl", "exp"), each = n / 2))
  base <- stats::rnorm(n)
  for (t in c("pre", "mid", "post")) {
    w[[t]] <- base + stats::rnorm(n) + ifelse(w$group == "exp", c(pre = 0, mid = 1.5, post = 3)[t], 0)
  }
  anovasan(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time", lang = "en")
}

test_that("asn_save() writes figures and tables by extension and does not overwrite by default", {
  res <- make_res()
  d <- file.path(tempdir(), "asn_save_one")
  dir.create(d, showWarnings = FALSE)
  f <- file.path(d, "desc.png")
  unlink(f)
  asn_save(res, "desc", f)
  expect_true(file.exists(f))
  expect_error(asn_save(res, "desc", f), "exists")
  f2 <- file.path(d, "anova.html")
  unlink(f2)
  asn_save(res, "anova", f2)
  expect_true(file.exists(f2))
  f3 <- file.path(d, "mc.docx")
  unlink(f3)
  asn_save(res, "mc/time", f3)
  expect_true(file.exists(f3))
  skip_if_not_installed("svglite")
  f4 <- file.path(d, "time.svg")
  unlink(f4)
  asn_save(res, "anova/time", f4)
  expect_true(file.exists(f4))
  expect_error(asn_save(res, "anova", file.path(d, "x.svg"), what = "fig"), "has no fig")
})

test_that("asn_save_all() writes one docx and per-result files with a map", {
  skip_if_not_installed("officer")
  skip_if_not_installed("svglite")
  res <- make_res()
  d <- file.path(tempdir(), "asn_save_all")
  unlink(d, recursive = TRUE)
  m <- asn_save_all(res, d, format = c("docx", "svg"))
  expect_true(file.exists(file.path(d, "anovasan_results.docx")))
  expect_true(file.exists(file.path(d, "files.csv")))
  svgs <- m$file[m$format == "svg"]
  expect_true(all(file.exists(svgs)))
  expect_false(anyDuplicated(basename(svgs)) > 0)
  expect_error(asn_save_all(res, d, format = "svg"), "exists")
})

test_that("file names avoid characters not allowed on Windows", {
  stub <- anovasan:::.asn_file_stub(3, "mc/time@group=ctrl/pre-post")
  expect_false(grepl("[/:*@=]", stub))
  expect_match(stub, "^03_mc_time_group_ctrl_pre_post_[0-9a-f]{6}$")
  expect_false(identical(anovasan:::.asn_short_hash("a/b"), anovasan:::.asn_short_hash("a_b")))
})
