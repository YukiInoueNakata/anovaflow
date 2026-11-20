# 記述統計（セルと周辺の値）

ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
wl_of <- function(case) lapply(stats::setNames(case$within, case$within), function(f) levels(case$data[[f]]))

test_that("cell statistics equal tapply", {
  case <- ref_s$ABsC232
  d <- case$data
  got <- anovaflow:::.anovaflow_descriptives(d, "s", "y", c("A", "B"), wl_of(case))
  key <- paste(got$A, got$B, got$C)
  dk <- paste(d$A, d$B, d$C)
  expect_equal(got$mean, as.vector(tapply(d$y, dk, mean)[key]), tolerance = 1e-12)
  expect_equal(got$sd, as.vector(tapply(d$y, dk, stats::sd)[key]), tolerance = 1e-12)
  expect_equal(got$n, unname(as.integer(tapply(d$y, dk, length)[key])))
  expect_equal(got$se, got$sd / sqrt(got$n), tolerance = 1e-12)
  expect_equal(got$ci_upper - got$mean, stats::qt(.975, got$n - 1) * got$se, tolerance = 1e-12)
  expect_false(any(got$pooled_between))
})

test_that("omitting a within factor averages within participants first", {
  case <- ref_s$sAB23
  d <- case$data
  got <- anovaflow:::.anovaflow_descriptives(d, "s", "y", character(0), wl_of(case), keep = "A")
  subj <- tapply(d$y, list(d$s, d$A), mean)   # 被験者 × A（B をまたいで平均）
  expect_equal(got$mean, unname(colMeans(subj)[got$A]), tolerance = 1e-12)
  expect_equal(got$sd, unname(apply(subj, 2, stats::sd)[got$A]), tolerance = 1e-12)
  expect_equal(got$n, rep(nrow(subj), 2))
})

test_that("omitting a between factor pools cells with equal weights", {
  case <- ref_s$ABsC232
  d <- case$data
  got <- anovaflow:::.anovaflow_descriptives(d, "s", "y", c("A", "B"), wl_of(case), keep = "B")
  # 被験者の平均（C をまたいで）を作り，A × B のセルごとに
  sm <- stats::aggregate(y ~ s + A + B, data = d, FUN = mean)
  for (b in got$B) {
    x <- sm[sm$B == b, ]
    cm <- tapply(x$y, x$A, mean)
    cse <- tapply(x$y, x$A, function(v) stats::sd(v) / sqrt(length(v)))
    cn <- tapply(x$y, x$A, length)
    k <- which(got$B == b)
    expect_equal(got$mean[k], mean(cm), tolerance = 1e-12)
    expect_equal(got$se[k], sqrt(sum(cse^2)) / length(cm), tolerance = 1e-12)
    expect_equal(got$ci_df[k], sum(cse^2)^2 / sum(cse^4 / (cn - 1)), tolerance = 1e-10)
    expect_true(is.na(got$sd[k]))
  }
  expect_true(all(got$pooled_between))
  # 周辺の平均は多重比較の周辺の平均（重みなし）と同じ
  pw <- anovaflow:::.anovaflow_pairwise(d, "s", "y", c("A", "B"), wl_of(case), "B")
  expect_equal(got$mean[match(pw$level1, got$B)], pw$mean1, tolerance = 1e-12)
})

test_that("unknown factors in keep are rejected", {
  case <- ref_s$ABs23
  expect_error(anovaflow:::.anovaflow_descriptives(case$data, "s", "y", c("A", "B"), list(), keep = "Z"), "not in the design")
})

# cin・cind を原版（data-raw/make_ref_anovakun_cin.R）と照らす
ref_cin <- readRDS(test_path("fixtures", "ref_anovakun_cin.rds"))
for (case in ref_cin) {
  test_that(paste0("cin and cind match anovakun: ", case$name), {
    d <- case$data
    wl <- lapply(stats::setNames(case$within, case$within), function(f) levels(d[[f]]))
    got <- anovaflow:::.anovaflow_descriptives(d, "s", "y", case$between, wl)
    key <- do.call(paste, got[c(case$between, case$within)])
    for (k in c("cin", "cind")) {
      ex <- case[[k]]
      ek <- do.call(paste, lapply(ex[c(case$between, case$within)], as.character))
      i <- match(ek, key)
      expect_equal(got[[paste0(k, "_lower")]][i], ex[[paste0(toupper(k), "-L")]], tolerance = 1e-8)
      expect_equal(got[[paste0(k, "_upper")]][i], ex[[paste0(toupper(k), "-U")]], tolerance = 1e-8)
    }
  })
}

test_that("cin is NA when only one within condition is left", {
  case <- ref_cin$AsB
  d <- case$data
  got <- anovaflow:::.anovaflow_descriptives(d, "s", "y", "A", list(B = levels(d$B)), keep = "A")
  expect_true(all(is.na(got$cin_lower)))
})
