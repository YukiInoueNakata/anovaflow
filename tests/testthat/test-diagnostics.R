# 前提の確認: 等分散性（Brown-Forsythe）と正規性（残差の Shapiro-Wilk）

ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
wl_of <- function(case) lapply(stats::setNames(case$within, case$within), function(f) levels(case$data[[f]]))

test_that("Brown-Forsythe test equals car::leveneTest (center = median) in each within cell", {
  skip_if_not_installed("car")
  for (nm in c("ABs23", "AsB32", "ABsC232", "AsBC232")) {
    case <- ref_s[[nm]]
    d <- case$data
    wl <- wl_of(case)
    got <- anovaflow:::.anovaflow_levene(d, "s", "y", case$between, wl)
    cells <- anovaflow:::.anovaflow_within_cells(wl)
    for (j in seq_len(nrow(got))) {
      keep <- rep(TRUE, nrow(d))
      for (k in seq_along(wl)) keep <- keep & as.character(d[[names(wl)[k]]]) == cells[j, k]
      dj <- d[keep, ]
      grp <- interaction(dj[case$between], drop = TRUE)
      lt <- car::leveneTest(dj$y, grp, center = stats::median)
      expect_equal(got$statistic[j], lt[["F value"]][1], tolerance = 1e-10)
      expect_equal(got$df2[j], lt$Df[2])
      expect_equal(got$p[j], lt[["Pr(>F)"]][1], tolerance = 1e-10)
    }
  }
})

test_that("Levene is not applicable without between-subjects factors; zero variance is untestable", {
  case <- ref_s$sAB23
  got <- anovaflow:::.anovaflow_levene(case$data, "s", "y", character(0), wl_of(case))
  expect_true(all(got$status == "not_applicable"))
  d <- data.frame(s = 1:6, A = rep(c("a", "b"), 3), y = c(1, 1, 1, 1, 1, 1))
  got <- anovaflow:::.anovaflow_levene(d, "s", "y", "A", list())
  expect_equal(got$status, "untestable_zero_variance")
})

test_that("normality uses residuals from cell means", {
  case <- ref_s$ABs23
  d <- case$data
  got <- anovaflow:::.anovaflow_normality(d, "s", "y", c("A", "B"), list())
  res <- stats::residuals(stats::lm(y ~ A * B, data = d))
  sw <- stats::shapiro.test(res)
  expect_equal(got$test$statistic, unname(sw$statistic), tolerance = 1e-10)
  expect_equal(got$test$p, sw$p.value, tolerance = 1e-10)
  expect_equal(sort(got$residuals), sort(unname(res)), tolerance = 1e-10)
  # 被験者内を含む計画: 全要因のセルの平均からの残差
  case <- ref_s$AsB23
  d <- case$data
  got <- anovaflow:::.anovaflow_normality(d, "s", "y", "A", wl_of(case))
  res <- d$y - stats::ave(d$y, d$A, d$B)
  expect_equal(sort(got$residuals), sort(res), tolerance = 1e-10)
  expect_equal(got$test$n, nrow(d))
})
