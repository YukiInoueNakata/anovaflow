# 球面性の検定とイプシロンを，原版 anovakun 4.9.0 の数値と照らす

ref <- readRDS(test_path("fixtures", "ref_anovakun.rds"))
to_effect <- function(x) gsub(" x ", ":", x, fixed = TRUE)
wl_of <- function(case) lapply(stats::setNames(case$within, case$within), function(f) levels(case$data[[f]]))

for (case in ref) {
  if (length(case$within) == 0) next

  test_that(paste0("epsilons and Mauchly's test match anovakun: ", case$name), {
    got <- anovasan:::.asn_sphericity(case$data, "s", "y", case$between, wl_of(case), test = "mauchly")
    ex <- case$sph_mauchly
    ex$effect <- to_effect(ex$Effect)
    ex <- ex[ex$effect != "Global", ]          # Global の行は NA の条件が原版と違う（構造メモ 8．）
    i <- match(ex$effect, got$effect)
    expect_false(anyNA(i))
    expect_equal(got$lb[i], ex$LB, tolerance = 1e-8)
    expect_equal(got$gg[i], ex$GG, tolerance = 1e-8)
    expect_equal(got$hf[i], ex$HF, tolerance = 1e-8)
    expect_equal(got$cm[i], ex$CM, tolerance = 1e-8)
    expect_equal(got$statistic[i], ex$W, tolerance = 1e-8)
    expect_equal(got$chi[i], ex$approx.Chi, tolerance = 1e-8)
    expect_equal(got$p[i], ex$p, tolerance = 1e-8)
  })

  test_that(paste0("GG and HF corrected p match anovakun: ", case$name), {
    core <- anovasan:::.asn_anova_core(case$data, "s", "y", case$between, wl_of(case))
    sph <- anovasan:::.asn_sphericity(case$data, "s", "y", case$between, wl_of(case))
    for (meth in c("gg", "hf")) {
      got <- anovasan:::.asn_apply_epsilon(core, sph, meth)
      got <- got[got$type == "effect", ]
      ex <- if (meth == "gg") case$table_gg else case$table_hf
      ex <- ex[!is.na(ex$f), ]
      i <- match(to_effect(ex$source), got$effect)
      expect_equal(got$df_corr[i], ex$df, tolerance = 1e-8)
      expect_equal(got$p_corr[i], ex$p, tolerance = 1e-8)
    }
  })
}

test_that("Mendoza's test equals Mauchly's test with one group", {
  for (nm in c("sA", "sAB", "sABC")) {
    case <- ref[[nm]]
    ex <- case$sph_mendoza
    ex <- ex[ex$Effect != "Global", ]
    got <- anovasan:::.asn_sphericity(case$data, "s", "y", case$between, wl_of(case), test = "mendoza")
    i <- match(to_effect(ex$Effect), got$effect)
    expect_equal(got$statistic[i], ex$Lambda, tolerance = 1e-8)
    expect_equal(got$chi[i], ex$approx.Chi, tolerance = 1e-8)
    expect_equal(got$p[i], ex$p, tolerance = 1e-8)
  }
})

# 多群の Mendoza の検定（2026-11-14 ユーザー決定: 論文の式 (3) に従う）．
# 原版は群の行列に N_g × 共分散行列（論文の A_g の N_g / (N_g - 1) 倍）を使う．
# 人数がそろえば倍率は打ち消し合い，そろわなければ値が違う．
mendoza_by_scale <- function(case, scale_to_original) {
  wl <- wl_of(case)
  m <- anovasan:::.asn_long_to_matrix(case$data, "s", "y", case$between, wl)
  des <- anovasan:::.asn_between_design(m$between, nrow(m$Y))
  qx <- qr(des$X)
  g <- anovasan:::.asn_cell_index(m$between, nrow(m$Y))
  nlev <- vapply(wl, length, 1L)
  out <- list()
  for (w in anovasan:::.asn_subsets(length(wl))[-1]) {
    R <- qr.resid(qx, m$Y %*% anovasan:::.asn_within_contrast(nlev, w))
    A_list <- lapply(split(seq_len(nrow(R)), g), function(i) {
      Ng <- length(i)
      a <- crossprod(R[i, , drop = FALSE])
      if (scale_to_original) a <- a * Ng / (Ng - 1)
      attr(a, "n_g") <- Ng - 1
      a
    })
    out[[paste(names(wl)[w], collapse = ":")]] <- anovasan:::.asn_mendoza(A_list)
  }
  out
}

test_that("multigroup Mendoza matches anovakun when group sizes are equal", {
  case <- ref$AsBC
  got <- anovasan:::.asn_sphericity(case$data, "s", "y", case$between, wl_of(case), test = "mendoza")
  ex <- case$sph_mendoza
  ex <- ex[ex$Effect != "Global", ]
  i <- match(to_effect(ex$Effect), got$effect)
  ok <- !is.na(got$statistic[i])
  expect_true(any(ok))
  expect_equal(got$statistic[i][ok], ex$Lambda[ok], tolerance = 1e-8)
  expect_equal(got$chi[i][ok], ex$approx.Chi[ok], tolerance = 1e-8)
  expect_equal(got$p[i][ok], ex$p[ok], tolerance = 1e-8)
})

test_that("unequal group sizes: anovakun equals A_g scaled by N_g / (N_g - 1)", {
  for (nm in c("AsB", "ABsC", "AsBC_unbal", "ABsCD")) {
    case <- ref[[nm]]
    ex <- case$sph_mendoza
    ex <- ex[ex$Effect != "Global", ]
    ours <- mendoza_by_scale(case, FALSE)
    orig <- mendoza_by_scale(case, TRUE)
    for (k in seq_len(nrow(ex))) {
      eff <- to_effect(ex$Effect[k])
      if (is.na(ours[[eff]][["lambda"]])) next   # 人数が自由度以下の群がある（NA の判定は原版と違う）
      expect_equal(orig[[eff]][["lambda"]], ex$Lambda[k], tolerance = 1e-8)
      expect_equal(orig[[eff]][["chi"]], ex$approx.Chi[k], tolerance = 1e-8)
      expect_equal(orig[[eff]][["p"]], ex$p[k], tolerance = 1e-8)
      # anovasan は論文の A_g のまま．.asn_sphericity の値は scale しない版と同じ
      got <- anovasan:::.asn_sphericity(case$data, "s", "y", case$between, wl_of(case), test = "mendoza")
      expect_equal(got$statistic[got$effect == eff], ours[[eff]][["lambda"]], tolerance = 1e-12)
    }
  }
})

test_that("Mendoza is NA when a group has N_g <= p", {
  set.seed(1)
  make <- function(sizes, k = 4) {
    N <- sum(sizes)
    grp <- rep(paste0("a", seq_along(sizes)), sizes)
    Y <- matrix(stats::rnorm(N * k), N, k) + stats::rnorm(N)
    data.frame(s = rep(paste0("s", seq_len(N)), k), A = rep(grp, k),
               B = rep(paste0("b", seq_len(k)), each = N), y = as.vector(Y))
  }
  wl <- list(B = paste0("b", 1:4))   # p = 3
  na_case <- anovasan:::.asn_sphericity(make(c(3, 8)), "s", "y", "A", wl, test = "mendoza")
  expect_true(is.na(na_case$statistic) && is.na(na_case$chi) && is.na(na_case$p))
  ok_case <- anovasan:::.asn_sphericity(make(c(4, 8)), "s", "y", "A", wl, test = "mendoza")
  expect_false(is.na(ok_case$p))
  expect_true(ok_case$p >= 0 && ok_case$p <= 1)
})

test_that("Mendoza groups are not merged by level names with separators (review #1)", {
  set.seed(5)
  d <- expand.grid(i = 1:4, A = c("a.b", "a"), B = c("c", "b.c"), stringsAsFactors = FALSE)
  d$s <- paste0("p", seq_len(nrow(d)))
  long <- d[rep(seq_len(nrow(d)), 3), ]
  long$W <- rep(c("w1", "w2", "w3"), each = nrow(d))
  long$y <- stats::rnorm(nrow(long))
  long2 <- long
  long2$A <- c(a.b = "a1", a = "a2")[long$A]
  long2$B <- c(c = "b1", b.c = "b2")[long$B]
  wl <- list(W = c("w1", "w2", "w3"))
  got <- anovasan:::.asn_sphericity(long, "s", "y", c("A", "B"), wl)
  ref <- anovasan:::.asn_sphericity(long2, "s", "y", c("A", "B"), wl)
  expect_equal(got$statistic, ref$statistic)
  expect_equal(got$df, ref$df)
  expect_equal(ref$df, 4 * 2 * 3 / 2 - 1)   # 群は 4 つ
})
