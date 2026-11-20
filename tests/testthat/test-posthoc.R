# 主効果の多重比較を，原版 anovakun 4.9.0 の数値（data-raw/make_ref_anovakun_mc.R）と，R の関数と照らす

ref_mc <- readRDS(test_path("fixtures", "ref_anovakun_mc.rds"))
wl_of <- function(case) lapply(stats::setNames(case$within, case$within), function(f) levels(case$data[[f]]))

for (case in ref_mc) {
  for (m in c("mc_shaffer", "mc_holm", "mc_welch")) {
    for (eff in names(case[[m]])) {
      test_that(paste0("pairwise comparisons match anovakun: ", case$name, " ", m, " ", eff), {
        ex <- case[[m]][[eff]]
        got <- anovaflow:::.anovaflow_pairwise(case$data, "s", "y", case$between, wl_of(case), eff,
                                        method = if (m == "mc_holm") "holm" else "shaffer",
                                        welch = m == "mc_welch")
        tab <- ex$tab
        i <- match(tab$pair, paste(got$level1, got$level2, sep = "-"))
        expect_false(anyNA(i))
        expect_equal(nrow(got), nrow(tab))
        expect_equal(got$difference[i], tab$difference, tolerance = 1e-8)
        expect_equal(abs(got$t[i]), tab$t, tolerance = 1e-8)   # 原版の t は絶対値
        expect_equal(got$df[i], tab$df, tolerance = 1e-8)
        expect_equal(got$p[i], tab$p.value, tolerance = 1e-8)
        expect_equal(got$p_adj[i], tab$adj.p, tolerance = 1e-8)
        # 周辺の平均（重みなし）
        mean_of <- stats::setNames(ex$stat$Mean, ex$stat[[1]])
        expect_equal(got$mean1, unname(mean_of[got$level1]), tolerance = 1e-8)
        expect_equal(got$mean2, unname(mean_of[got$level2]), tolerance = 1e-8)
      })
    }
  }
}

test_that("Shaffer's sets of possibly true hypotheses", {
  expect_equal(anovaflow:::.anovaflow_shaffer_counts(3), c(0, 1, 3))
  expect_equal(anovaflow:::.anovaflow_shaffer_counts(4), c(0, 1, 2, 3, 6))
  expect_equal(anovaflow:::.anovaflow_shaffer_counts(5), c(0, 1, 2, 3, 4, 6, 10))
})

test_that("Holm and Bonferroni equal stats::p.adjust", {
  p <- c(0.001, 0.04, 0.03, 0.2, 0.5, 0.012)
  expect_equal(anovaflow:::.anovaflow_p_adjust(p, "holm"), stats::p.adjust(p, "holm"))
  expect_equal(anovaflow:::.anovaflow_p_adjust(p, "bonferroni"), stats::p.adjust(p, "bonferroni"))
  expect_equal(anovaflow:::.anovaflow_p_adjust(p, "none"), p)
  # Shaffer は Holm より小さいか等しい（掛ける数が小さいか等しい）
  expect_true(all(anovaflow:::.anovaflow_p_adjust(p, "shaffer", k = 4) <= stats::p.adjust(p, "holm") + 1e-15))
})

test_that("within-only comparisons are paired t-tests; one-way Welch equals t.test", {
  case <- ref_mc$sA4
  got <- anovaflow:::.anovaflow_pairwise(case$data, "s", "y", character(0), wl_of(case), "A", method = "none")
  d <- case$data
  y1 <- d$y[d$A == "a1"][order(d$s[d$A == "a1"])]
  y3 <- d$y[d$A == "a3"][order(d$s[d$A == "a3"])]
  tt <- stats::t.test(y1, y3, paired = TRUE)
  k <- which(got$level1 == "a1" & got$level2 == "a3")
  expect_equal(got$t[k], unname(tt$statistic), tolerance = 1e-10)
  expect_equal(got$p[k], tt$p.value, tolerance = 1e-10)

  case <- ref_mc$As4
  got <- anovaflow:::.anovaflow_pairwise(case$data, "s", "y", "A", list(), "A", method = "none", welch = TRUE)
  d <- case$data
  tt <- stats::t.test(d$y[d$A == "a2"], d$y[d$A == "a4"], var.equal = FALSE)
  k <- which(got$level1 == "a2" & got$level2 == "a4")
  expect_equal(got$t[k], unname(tt$statistic), tolerance = 1e-10)
  expect_equal(got$df[k], unname(tt$parameter), tolerance = 1e-10)
  expect_equal(got$p[k], tt$p.value, tolerance = 1e-10)
})

test_that("unknown factor is rejected", {
  case <- ref_mc$As4
  expect_error(anovaflow:::.anovaflow_pairwise(case$data, "s", "y", "A", list(), "Z"), "'Z' is not a factor")
})

test_that("level names containing separators do not merge cells (review #1)", {
  d <- expand.grid(i = 1:3, A = c("a.b", "a"), B = c("c", "b.c"), stringsAsFactors = FALSE)
  d$s <- seq_len(nrow(d))
  d$y <- c(1, 2, 4, 6, 8, 9, 10, 13, 15, 20, 22, 25)
  d2 <- d
  d2$A <- c(a.b = "a1", a = "a2")[d$A]
  d2$B <- c(c = "b1", b.c = "b2")[d$B]
  got <- anovaflow:::.anovaflow_pairwise(d, "s", "y", c("A", "B"), list(), "A", method = "none")
  ref <- anovaflow:::.anovaflow_pairwise(d2, "s", "y", c("A", "B"), list(), "A", method = "none")
  expect_equal(got$difference, ref$difference)
  expect_equal(got$df, ref$df)
  expect_equal(got$p, ref$p)
  expect_equal(ref$df, 8)
  # 手計算: A の周辺の平均（セルの平均の重みなしの平均）の差
  cm <- tapply(d2$y, list(d2$A, d2$B), mean)
  expect_equal(ref$difference, mean(cm["a1", ]) - mean(cm["a2", ]))
})

test_that("factor level order is respected for between-subjects factors (review #7)", {
  set.seed(2)
  d <- data.frame(s = paste0("p", 1:9), A = factor(rep(c("high", "low", "mid"), 3), levels = c("low", "mid", "high")),
                  y = rnorm(9))
  got <- anovaflow:::.anovaflow_pairwise(d, "s", "y", "A", list(), "A")
  expect_equal(paste(got$level1, got$level2), c("low mid", "low high", "mid high"))
  d$A <- as.character(d$A)   # 文字列ならデータに現れる順
  got <- anovaflow:::.anovaflow_pairwise(d, "s", "y", "A", list(), "A")
  expect_equal(paste(got$level1, got$level2), c("high low", "high mid", "low mid"))
})

test_that("a one-person cell outside the pair does not void Welch comparisons (review #3)", {
  d <- data.frame(s = 1:7, A = rep(c("a", "b", "c"), c(3, 3, 1)), y = c(1, 2, 3, 4, 6, 8, 20))
  got <- anovaflow:::.anovaflow_pairwise(d, "s", "y", "A", list(), "A", welch = TRUE, method = "holm")
  k <- which(got$level1 == "a" & got$level2 == "b")
  tt <- stats::t.test(1:3, c(4, 6, 8))
  expect_equal(got$status[k], "tested")
  expect_equal(got$t[k], unname(tt$statistic), tolerance = 1e-10)
  expect_equal(got$df[k], unname(tt$parameter), tolerance = 1e-10)
  expect_equal(got$p[k], tt$p.value, tolerance = 1e-10)
  # c を含むペアは検定できないと記録し，調整は検定できたペアだけで行う
  expect_true(all(got$status[got$level2 == "c"] == "untestable_small_cell"))
  expect_true(all(is.na(got$p_adj[got$level2 == "c"])))
  expect_equal(got$p_adj[k], got$p[k])   # 検定できたのは 1 つだけ
})

test_that("NA p-values are handled like stats::p.adjust (review #10)", {
  p <- c(0.01, NA, 0.04, 0.02, NA, 0.3)
  expect_equal(anovaflow:::.anovaflow_p_adjust(p, "holm"), stats::p.adjust(p, "holm"))
  expect_equal(anovaflow:::.anovaflow_p_adjust(p, "bonferroni"), stats::p.adjust(p, "bonferroni"))
  sh <- anovaflow:::.anovaflow_p_adjust(p, "shaffer", k = 4)
  expect_true(all(is.na(sh[is.na(p)])))
  expect_true(all(sh[!is.na(p)] >= p[!is.na(p)]))
})
