# 単純主効果と高次の交互作用の分解を，原版 anovakun 4.9.0 の数値（data-raw/make_ref_anovakun_simple.R）と
# afex と照らす

ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
wl_of <- function(case) lapply(stats::setNames(case$within, case$within), function(f) levels(case$data[[f]]))

for (case in ref_s) {
  for (eff in names(case$simple)) {
    test_that(paste0("simple effects match anovakun: ", case$name, " ", eff), {
      st <- case$simple[[eff]]$simtab
      got <- anovasan:::.asn_simple_effects(case$data, "s", "y", case$between, wl_of(case), strsplit(eff, ":")[[1]])
      eff_rows <- which(!is.na(st$f))
      ex <- st[eff_rows, ]
      i <- match(ex$source, paste(got$target, "at", got$at_level))
      expect_false(anyNA(i))
      expect_equal(nrow(got), nrow(ex))
      expect_equal(got$ss[i], ex$ss, tolerance = 1e-8)
      expect_equal(got$df[i], ex$df)
      expect_equal(got$f[i], ex$f, tolerance = 1e-8)
      expect_equal(got$p[i], ex$p, tolerance = 1e-8)
      expect_equal(got$peta2[i], ex[["p.eta^2"]], tolerance = 1e-8)
      # 誤差: 効果の行の後で最初に出てくる F の無い行
      err <- do.call(rbind, lapply(eff_rows, function(r) st[which(seq_len(nrow(st)) > r & is.na(st$f))[1], ]))
      expect_equal(got$ss_error[i], err$ss, tolerance = 1e-8)
      expect_equal(got$df_error[i], err$df)
      expect_true(all(got$error_source == if (length(case$within) == 0) "overall" else "subset"))
    })

    for (wel in c(FALSE, TRUE)) {
      mcs <- if (wel) case$simple_welch[[eff]]$mc else case$simple[[eff]]$mc
      for (k in names(mcs)) {
        test_that(paste0("pairwise comparisons in simple effects match anovakun: ", case$name, " ", k,
                         if (wel) " (welch)" else ""), {
          parts <- strsplit(k, " at ", fixed = TRUE)[[1]]
          at_f <- setdiff(strsplit(eff, ":")[[1]], parts[1])
          got <- anovasan:::.asn_simple_pairwise(case$data, "s", "y", case$between, wl_of(case),
                                                 parts[1], at_f, parts[2], welch = wel)
          tab <- mcs[[k]]$tab
          j <- match(tab$pair, paste(got$level1, got$level2, sep = "-"))
          expect_false(anyNA(j))
          expect_equal(got$difference[j], tab$difference, tolerance = 1e-8)
          expect_equal(abs(got$t[j]), tab$t, tolerance = 1e-8)
          expect_equal(got$df[j], tab$df, tolerance = 1e-8)
          expect_equal(got$p[j], tab$p.value, tolerance = 1e-8)
          expect_equal(got$p_adj[j], tab$adj.p, tolerance = 1e-8)
          mean_of <- stats::setNames(mcs[[k]]$stat$Mean, mcs[[k]]$stat[[1]])
          expect_equal(got$mean1, unname(mean_of[got$level1]), tolerance = 1e-8)
          expect_equal(got$mean2, unname(mean_of[got$level2]), tolerance = 1e-8)
        })
      }
    }
  }
}

# 3 要因の交互作用の分解（原版に自動の処理が無いので，分けたデータを afex で分析した結果と照らす）
afex_subset <- function(d, between, within, keep) {
  sub <- d[keep, , drop = FALSE]
  sub[] <- lapply(sub, function(x) if (is.factor(x)) droplevels(x) else x)
  a <- suppressMessages(afex::aov_ez(id = "s", dv = "y", data = sub,
    between = if (length(between)) between else NULL, within = if (length(within)) within else NULL,
    type = 3, anova_table = list(correction = "none", es = "pes")))
  as.data.frame(a$anova_table)
}

test_that("three-way decomposition with a within factor equals the subset analysis (afex)", {
  skip_if_not_installed("afex")
  case <- ref_s$AsBC232
  d <- case$data
  got <- anovasan:::.asn_simple_effects(d, "s", "y", "A", wl_of(case), c("A", "B", "C"))
  # 固定する要因は C・B・A の順で，残りは 2 要因の交互作用
  expect_equal(unique(got$at_factor), c("C", "B", "A"))
  expect_setequal(unique(got$target), c("A:B", "A:C", "B:C"))
  expect_true(all(got$error_source == "subset"))
  for (k in seq_len(nrow(got))) {
    fx <- got$at_factor[k]
    at <- afex_subset(d, setdiff("A", fx), setdiff(c("B", "C"), fx), as.character(d[[fx]]) == got$at_level[k])
    expect_equal(got$f[k], at[got$target[k], "F"], tolerance = 1e-8)
    expect_equal(got$df_error[k], at[got$target[k], "den Df"])
    expect_equal(got$p[k], at[got$target[k], "Pr(>F)"], tolerance = 1e-8)
  }
})

test_that("three-way decomposition in a between-only design uses the overall error", {
  skip_if_not_installed("afex")
  case <- ref_s$ABCs232
  d <- case$data
  full <- anovasan:::.asn_anova_core(d, "s", "y", c("A", "B", "C"), list())
  e <- full[full$type == "error", ]
  got <- anovasan:::.asn_simple_effects(d, "s", "y", c("A", "B", "C"), list(), c("A", "B", "C"))
  expect_true(all(got$error_source == "overall"))
  expect_true(all(got$df_error == e$df))
  expect_equal(got$ss_error, rep(e$ss, nrow(got)))
  for (k in seq_len(nrow(got))) {
    fx <- got$at_factor[k]
    at <- afex_subset(d, setdiff(c("A", "B", "C"), fx), character(0), as.character(d[[fx]]) == got$at_level[k])
    # 平方和は分けたデータの分析のもの（afex の F × MSE × 自由度）
    ss_sub <- at[got$target[k], "F"] * at[got$target[k], "MSE"] * at[got$target[k], "num Df"]
    expect_equal(got$ss[k], ss_sub, tolerance = 1e-8)
  }
  # 何段も分けるとき，最初の全体の分析の誤差を渡せる
  sub <- d[d$C == "c1", ]
  got2 <- anovasan:::.asn_simple_effects(sub, "s", "y", c("A", "B"), list(), c("A", "B"),
                                         overall_error = c(ss = e$ss, df = e$df))
  expect_true(all(got2$df_error == e$df))
})

test_that("error = 'subset' uses the subset error even in a between-only design", {
  case <- ref_s$ABs23
  got <- anovasan:::.asn_simple_effects(case$data, "s", "y", c("A", "B"), list(), c("A", "B"), error = "subset")
  expect_true(all(got$error_source == "subset"))
  k <- which(got$target == "B" & got$at_level == "a2")
  sub <- case$data[case$data$A == "a2", ]
  one <- anovasan:::.asn_anova_core(sub, "s", "y", "B", list())
  expect_equal(got$df_error[k], one$df[one$type == "error"])
})

test_that("invalid effects are rejected", {
  case <- ref_s$ABs23
  expect_error(anovasan:::.asn_simple_effects(case$data, "s", "y", c("A", "B"), list(), "A"), "two or more")
  expect_error(anovasan:::.asn_simple_effects(case$data, "s", "y", c("A", "B"), list(), c("A", "Z")), "two or more")
})
