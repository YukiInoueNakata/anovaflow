# 球面性の検定とイプシロンを，原版 anovakun 4.9.0 の数値と照らす

ref <- readRDS(test_path("fixtures", "ref_anovakun.rds"))
to_effect <- function(x) gsub(" x ", ":", x, fixed = TRUE)
wl_of <- function(case) lapply(stats::setNames(case$within, case$within), function(f) levels(case$data[[f]]))

for (case in ref) {
  if (length(case$within) == 0) next

  test_that(paste0("epsilons and Mauchly's test match anovakun: ", case$name), {
    got <- anovaflow:::.anovaflow_sphericity(case$data, "s", "y", case$between, wl_of(case), test = "mauchly")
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
    core <- anovaflow:::.anovaflow_anova_core(case$data, "s", "y", case$between, wl_of(case))
    sph <- anovaflow:::.anovaflow_sphericity(case$data, "s", "y", case$between, wl_of(case))
    for (meth in c("gg", "hf")) {
      got <- anovaflow:::.anovaflow_apply_epsilon(core, sph, meth)
      got <- got[got$type == "effect", ]
      ex <- if (meth == "gg") case$table_gg else case$table_hf
      ex <- ex[!is.na(ex$f), ]
      i <- match(to_effect(ex$source), got$effect)
      expect_equal(got$df_corr[i], ex$df, tolerance = 1e-8)
      expect_equal(got$p_corr[i], ex$p, tolerance = 1e-8)
    }
  })
}

test_that("Mendoza's test matches anovakun with one group", {
  for (nm in c("sA", "sAB", "sABC")) {
    case <- ref[[nm]]
    ex <- case$sph_mendoza
    ex <- ex[ex$Effect != "Global", ]
    got <- anovaflow:::.anovaflow_sphericity(case$data, "s", "y", case$between, wl_of(case), test = "mendoza")
    i <- match(to_effect(ex$Effect), got$effect)
    expect_equal(got$statistic[i], ex$Lambda, tolerance = 1e-8)
    expect_equal(got$chi[i], ex$approx.Chi, tolerance = 1e-8)
    expect_equal(got$p[i], ex$p, tolerance = 1e-8)
  }
})

# 多群の Mendoza の検定．
# 原版は群の行列に N_g × 共分散行列（論文の A_g の N_g / (N_g - 1) 倍）を使う．
# 人数がそろえば倍率は打ち消し合い，そろわなければ値が違う．
mendoza_by_scale <- function(case, scale_to_original) {
  wl <- wl_of(case)
  m <- anovaflow:::.anovaflow_long_to_matrix(case$data, "s", "y", case$between, wl)
  des <- anovaflow:::.anovaflow_between_design(m$between, nrow(m$Y))
  qx <- qr(des$X)
  g <- anovaflow:::.anovaflow_cell_index(m$between, nrow(m$Y))
  nlev <- vapply(wl, length, 1L)
  out <- list()
  for (w in anovaflow:::.anovaflow_subsets(length(wl))[-1]) {
    R <- qr.resid(qx, m$Y %*% anovaflow:::.anovaflow_within_contrast(nlev, w))
    A_list <- lapply(split(seq_len(nrow(R)), g), function(i) {
      Ng <- length(i)
      a <- crossprod(R[i, , drop = FALSE])
      if (scale_to_original) a <- a * Ng / (Ng - 1)
      attr(a, "n_g") <- Ng - 1
      a
    })
    out[[paste(names(wl)[w], collapse = ":")]] <- anovaflow:::.anovaflow_mendoza(A_list)
  }
  out
}

test_that("multigroup Mendoza matches anovakun when group sizes are equal", {
  case <- ref$AsBC
  got <- anovaflow:::.anovaflow_sphericity(case$data, "s", "y", case$between, wl_of(case), test = "mendoza")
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
      # anovaflow は論文の A_g のまま．.anovaflow_sphericity の値は scale しない版と同じ
      got <- anovaflow:::.anovaflow_sphericity(case$data, "s", "y", case$between, wl_of(case), test = "mendoza")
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
  na_case <- anovaflow:::.anovaflow_sphericity(make(c(3, 8)), "s", "y", "A", wl, test = "mendoza")
  expect_true(is.na(na_case$statistic) && is.na(na_case$chi) && is.na(na_case$p))
  ok_case <- anovaflow:::.anovaflow_sphericity(make(c(4, 8)), "s", "y", "A", wl, test = "mendoza")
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
  got <- anovaflow:::.anovaflow_sphericity(long, "s", "y", c("A", "B"), wl, test = "mendoza")
  ref <- anovaflow:::.anovaflow_sphericity(long2, "s", "y", c("A", "B"), wl, test = "mendoza")
  expect_equal(got$statistic, ref$statistic)
  expect_equal(got$df, ref$df)
  expect_equal(ref$df, 4 * 2 * 3 / 2 - 1)   # 群は 4 つ
})

# レビュー #8: 原版以外の基準で確かめる
test_that("Mendoza's statistic equals equations (3) and (10) computed directly", {
  # 不均等な 2 群（n_1 = 4, n_2 = 7），p = 2 の固定した積和行列
  A1 <- matrix(c(5, 1.2, 1.2, 3), 2)
  A2 <- matrix(c(9, -2, -2, 11), 2)
  n_g <- c(4, 7); p <- 2; q <- 2; n <- sum(n_g)
  A <- A1 + A2
  lam <- n^(n * p / 2) * det(A1)^(n_g[1] / 2) * det(A2)^(n_g[2] / 2) /
    (prod(n_g^(n_g * p / 2)) * (sum(diag(A)) / p)^(n * p / 2))       # 式 (3)
  one_m <- ((n * p^2 * (p + 1) * (2 * p + 1) - 2 * n * p^2) * sum(1 / n_g) - 4) /
    (6 * n * p * (q * p * (p + 1) - 2))                                # 式 (10)
  chi <- -2 * (1 - one_m) * log(lam)
  f <- q * p * (p + 1) / 2 - 1
  attr(A1, "n_g") <- n_g[1]
  attr(A2, "n_g") <- n_g[2]
  got <- anovaflow:::.anovaflow_mendoza(list(A1, A2))
  expect_equal(got[["lambda"]], lam, tolerance = 1e-12)
  expect_equal(got[["chi"]], chi, tolerance = 1e-12)
  expect_equal(got[["df"]], f)
  expect_equal(got[["p"]], stats::pchisq(chi, f, lower.tail = FALSE), tolerance = 1e-12)
  # 群が 1 つなら補正は Mauchly の (2p^2 + p + 2) / (6 p n) になる
  one_m1 <- ((n * p^2 * (p + 1) * (2 * p + 1) - 2 * n * p^2) * (1 / n) - 4) / (6 * n * p * (1 * p * (p + 1) - 2))
  expect_equal(one_m1, (2 * p^2 + p + 2) / (6 * p * n))
})

mauchly_case <- function(seed, n_g, k, scale) {
  set.seed(seed)
  N <- sum(n_g)
  grp <- rep(paste0("g", seq_along(n_g)), n_g)
  Y <- matrix(stats::rnorm(N * k), N, k) %*% diag(scale) + stats::rnorm(N)
  long <- data.frame(s = rep(paste0("p", seq_len(N)), k), G = rep(grp, k),
                     W = rep(paste0("w", seq_len(k)), each = N), y = as.vector(Y))
  list(Y = Y, grp = grp, long = long, wl = list(W = paste0("w", seq_len(k))))
}

test_that("Mauchly's test and GG/HF corrections equal stats::mauchly.test and anova.mlm", {
  for (cs in list(list(n_g = 12, k = 4, between = character(0)),
                  list(n_g = c(6, 9, 7), k = 3, between = "G"))) {
    x <- mauchly_case(9, cs$n_g, cs$k, seq_len(cs$k))
    fit <- if (length(cs$between)) stats::lm(x$Y ~ factor(x$grp)) else stats::lm(x$Y ~ 1)
    mt <- stats::mauchly.test(fit, X = ~1)
    got <- anovaflow:::.anovaflow_sphericity(x$long, "s", "y", cs$between, x$wl, test = "mauchly")
    expect_equal(got$statistic, unname(mt$statistic), tolerance = 1e-10)
    # p: 2 次の項 omega_2 は Anderson の式（すべての項に同じ次元 pp）．R の mauchly.test は 1 か所（3 * p）で
    # 変換前の列の数 p を使うので，pp >= 3 では p がわずかにずれる（確認）．両方を式から再現する
    pp <- cs$k - 1
    nu <- fit$df.residual
    z <- -nu * (1 - (2 * pp^2 + pp + 2) / (6 * pp * nu)) * log(got$statistic)
    f <- pp * (pp + 1) / 2 - 1
    rho <- 1 - (2 * pp^2 + pp + 2) / (6 * pp * nu)
    p_of <- function(three_p) {
      w2 <- (pp + 2) * (pp - 1) * (pp - 2) * (2 * pp^3 + 6 * pp^2 + three_p + 2) / (288 * (nu * pp * rho)^2)
      pr1 <- stats::pchisq(z, f, lower.tail = FALSE)
      pr1 + w2 * (stats::pchisq(z, f + 4, lower.tail = FALSE) - pr1)
    }
    expect_equal(got$p, p_of(3 * pp), tolerance = 1e-10)
    expect_equal(mt$p.value, p_of(3 * cs$k), tolerance = 1e-10)

    # R の anova.mlm は切片を逐次で検定する（重みつきの平均）ので，タイプ II の表と比べる
    av <- stats::anova(fit, X = ~1, test = "Spherical")
    core <- anovaflow:::.anovaflow_anova_core(x$long, "s", "y", cs$between, x$wl, type = 2)
    gg <- anovaflow:::.anovaflow_apply_epsilon(core, got, "gg")
    hf <- anovaflow:::.anovaflow_apply_epsilon(core, got, "hf")
    w_row <- gg$type == "effect" & gg$effect == "W"
    expect_equal(gg$p_corr[w_row], av[["G-G Pr"]][1], tolerance = 1e-10)
    expect_equal(hf$p_corr[w_row], av[["H-F Pr"]][1], tolerance = 1e-10)
  }
})

test_that("Mauchly's W does not underflow with many participants (review #5)", {
  x <- mauchly_case(17, 1000, 4, c(1, 2, 4, 8))
  got <- anovaflow:::.anovaflow_sphericity(x$long, "s", "y", character(0), x$wl, test = "mauchly")
  mt <- stats::mauchly.test(stats::lm(x$Y ~ 1), X = ~1)
  expect_gt(got$statistic, 0)
  expect_equal(got$statistic, unname(mt$statistic), tolerance = 1e-10)
})

# 互換の設定: sphericity = "auto_gg", sph_alpha = .10 は原版の auto = TRUE と同じ補正をする．
# 多群で人数のそろわない計画は Mendoza の検定の値が違う（構造メモ 8．）ので除く
for (nm in c("sA", "sAB", "sABC", "AsBC")) {
  test_that(paste0("auto_gg with sph_alpha = .10 matches anovakun auto = TRUE: ", nm), {
    case <- ref[[nm]]
    res <- anovaflow(case$data, dv = "y", between = tidyselect::all_of(case$between),
                    within = tidyselect::all_of(case$within), id = "s", format = "long",
                    sphericity = "auto_gg", sph_alpha = 0.10, post_alpha = 1e-12, lang = "en")
    a <- res$results$y$anova
    ex <- case$table_auto
    ex <- ex[!is.na(ex$f), ]
    i <- match(to_effect(ex$source), a$effect)
    expect_false(anyNA(i))
    expect_equal(a$df_corr[i], ex$df, tolerance = 1e-8)
    expect_equal(a$p_corr[i], ex$p, tolerance = 1e-8)
  })
}
