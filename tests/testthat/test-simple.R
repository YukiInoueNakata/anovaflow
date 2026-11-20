# 単純主効果と高次の交互作用の分解を，原版 anovakun 4.9.0 の数値（data-raw/make_ref_anovakun_simple.R）と
# afex と照らす

ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
wl_of <- function(case) lapply(stats::setNames(case$within, case$within), function(f) levels(case$data[[f]]))

for (case in ref_s) {
  for (eff in names(case$simple)) {
    test_that(paste0("simple effects match anovakun: ", case$name, " ", eff), {
      st <- case$simple[[eff]]$simtab
      got <- anovaflow:::.anovaflow_simple_effects(case$data, "s", "y", case$between, wl_of(case), strsplit(eff, ":")[[1]])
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
          got <- anovaflow:::.anovaflow_simple_pairwise(case$data, "s", "y", case$between, wl_of(case),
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
  got <- anovaflow:::.anovaflow_simple_effects(d, "s", "y", "A", wl_of(case), c("A", "B", "C"))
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
  full <- anovaflow:::.anovaflow_anova_core(d, "s", "y", c("A", "B", "C"), list())
  e <- full[full$type == "error", ]
  got <- anovaflow:::.anovaflow_simple_effects(d, "s", "y", c("A", "B", "C"), list(), c("A", "B", "C"))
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
  ctx <- anovaflow:::.anovaflow_decomp_context(d, "s", "y", c("A", "B", "C"), list())
  got2 <- anovaflow:::.anovaflow_simple_effects(sub, "s", "y", c("A", "B"), list(), c("A", "B"), context = ctx)
  expect_true(all(got2$df_error == e$df))
})

# レビュー #2: 分解を続けるとき，計画の型と誤差は最初の全体の計画で決める
test_that("a mixed design keeps subset errors after a within factor is fixed (review #2)", {
  case <- ref_s$ABsC232
  d <- case$data
  ctx <- anovaflow:::.anovaflow_decomp_context(d, "s", "y", c("A", "B"), wl_of(case))
  expect_false(ctx$between_only)
  sub <- d[d$C == "c1", ]
  got <- anovaflow:::.anovaflow_simple_effects(sub, "s", "y", c("A", "B"), list(), c("A", "B"), context = ctx)
  ref <- anovaflow:::.anovaflow_simple_effects(sub, "s", "y", c("A", "B"), list(), c("A", "B"), error = "subset")
  expect_true(all(got$error_source == "subset"))
  expect_equal(got$f, ref$f)
  expect_equal(got$df_error, ref$df_error)
  k <- which(got$target == "A" & got$at_level == "b2")
  expect_equal(got$df_error[k], 9)
})

test_that("pairwise comparisons after two splits use the first overall error (review #2)", {
  case <- ref_s$ABCs232
  d <- case$data
  full <- anovaflow:::.anovaflow_anova_core(d, "s", "y", c("A", "B", "C"), list())
  e <- full[full$type == "error", ]
  ctx <- anovaflow:::.anovaflow_decomp_context(d, "s", "y", c("A", "B", "C"), list())
  sub <- d[d$C == "c1", ]
  got <- anovaflow:::.anovaflow_simple_pairwise(sub, "s", "y", c("A", "B"), list(), "B", "A", "a2", context = ctx)
  expect_true(all(got$df == e$df))
  # 手計算: 最初の全体の誤差の平均平方で，分けたデータのセルの平均を比べる
  s2 <- sub[sub$A == "a2", ]
  m <- tapply(s2$y, s2$B, mean)
  nn <- tapply(s2$y, s2$B, length)
  k <- which(got$level1 == "b1" & got$level2 == "b2")
  t_hand <- (m[["b1"]] - m[["b2"]]) / sqrt(e$ss / e$df * (1 / nn[["b1"]] + 1 / nn[["b2"]]))
  expect_equal(got$t[k], t_hand, tolerance = 1e-10)
})

test_that("a factor named like an interaction is found by its identifier (review #4)", {
  d <- expand.grid(i = 1:3, a = 1:2, b = 1:2, c = 1:2, z = 1:2)
  names(d)[2:5] <- c("A", "B", "C", "A:B")
  d$s <- seq_len(nrow(d))
  d$y <- sin(d$s) + d$s / 10
  got <- anovaflow:::.anovaflow_simple_effects(d, "s", "y", c("A", "B", "C", "A:B"), list(), effect = c("A:B", "C"))
  k <- which(got$target == "A:B" & got$at_factor == "C" & got$at_level == "1")
  sub <- d[d$C == 1, ]
  one <- anovaflow:::.anovaflow_anova_core(sub, "s", "y", c("A", "B", "A:B"), list())
  expect_equal(got$ss[k], one$ss[one$effect_id == "b3|w"])   # 要因 "A:B" の主効果（交互作用 A:B ではない）
})

test_that("a branch with a one-level factor is marked untestable, not stopped (review #6)", {
  d <- data.frame(s = 1:9, A = rep(c("a", "a", "b"), each = 3), B = rep(c("x", "y", "x"), each = 3), y = 1:9)
  got <- anovaflow:::.anovaflow_simple_effects(d, "s", "y", c("A", "B"), list(), c("A", "B"), error = "subset")
  k <- which(got$target == "A" & got$at_level == "y")
  expect_equal(got$status[k], "untestable_design")
  expect_true(is.na(got$f[k]) && is.na(got$p[k]))
  expect_match(got$note[k], "one level")
  expect_true(any(got$status == "tested"))
})

test_that("rows with NA in the fixed factor are dropped when subsetting (review #9)", {
  d <- data.frame(s = 1:4, A = c("a", NA, "a", "b"), y = 1:4)
  sub <- anovaflow:::.anovaflow_subset_design(d, "A", list(), "A", "a")
  expect_equal(sub$data$s, c(1, 3))
})

test_that("error = 'subset' uses the subset error even in a between-only design", {
  case <- ref_s$ABs23
  got <- anovaflow:::.anovaflow_simple_effects(case$data, "s", "y", c("A", "B"), list(), c("A", "B"), error = "subset")
  expect_true(all(got$error_source == "subset"))
  k <- which(got$target == "B" & got$at_level == "a2")
  sub <- case$data[case$data$A == "a2", ]
  one <- anovaflow:::.anovaflow_anova_core(sub, "s", "y", "B", list())
  expect_equal(got$df_error[k], one$df[one$type == "error"])
})

test_that("invalid effects are rejected", {
  case <- ref_s$ABs23
  expect_error(anovaflow:::.anovaflow_simple_effects(case$data, "s", "y", c("A", "B"), list(), "A"), "two or more")
  expect_error(anovaflow:::.anovaflow_simple_effects(case$data, "s", "y", c("A", "B"), list(), c("A", "Z")), "two or more")
})

test_that("Welch comparisons do not run the overall analysis (re-review regression)", {
  # 全体の計画には空のセルがあるが，B = x では両群とも 3 人いて Welch 型の比較はできる
  d <- data.frame(s = 1:9, A = rep(c("a", "a", "b"), each = 3), B = rep(c("x", "y", "x"), each = 3),
                  y = c(1, 2, 4, 2, 4, 8, 5, 8, 9))
  got <- anovaflow:::.anovaflow_simple_pairwise(d, "s", "y", c("A", "B"), list(), "A", "B", "x",
                                         welch = TRUE, method = "none")
  tt <- stats::t.test(c(1, 2, 4), c(5, 8, 9))
  expect_equal(got$t, unname(tt$statistic), tolerance = 1e-10)
  expect_equal(got$df, unname(tt$parameter), tolerance = 1e-10)
  expect_equal(got$p, tt$p.value, tolerance = 1e-10)
})

# 単純主効果の球面性の補正（原版の gg = TRUE・hf = TRUE）．原版も分けたデータで計算し直す
for (case in ref_s) {
  for (m in c("gg", "hf")) {
    for (eff in names(case[[paste0("simple_", m)]])) {
      test_that(paste0("sphericity-corrected simple effects match anovakun: ", case$name, " ", eff, " ", m), {
        s <- case[[paste0("simple_", m)]][[eff]]
        got <- anovaflow:::.anovaflow_simple_effects(case$data, "s", "y", case$between, wl_of(case),
                                              strsplit(eff, ":")[[1]], sphericity = m)
        lab <- paste(got$target, "at", got$at_level)
        ex <- s$simtab[!is.na(s$simtab$f), ]
        i <- match(ex$source, lab)
        expect_equal(got$df_corr[i], ex$df, tolerance = 1e-8)
        expect_equal(got$p_corr[i], ex$p, tolerance = 1e-8)
        if (is.data.frame(s$epsi)) {
          j <- match(s$epsi$Effect, lab)
          expect_equal(got$eps_gg[j], s$epsi$GG, tolerance = 1e-8)
          expect_equal(got$eps_hf[j], s$epsi$HF, tolerance = 1e-8)
          # 球面性検定の p は，群が 1 つか人数のそろう計画だけ原版と同じ（多群の Mendoza．構造メモ 8．）
          if (length(case$between) == 0) {
            expect_equal(got$sph_p[j], s$epsi$p, tolerance = 1e-8)
          }
        }
      })
    }
  }
}

test_that("choosing epsilons: auto_gg, unavailable test or epsilon", {
  ch <- anovaflow:::.anovaflow_choose_epsilon("auto_gg", sph_p = c(0.01, 0.2, NA, NA), lb = c(.5, .5, .5, NA),
                                       gg = c(.7, .8, .9, NA), hf = c(.8, .9, 1.2, NA), cm = c(.7, .8, .9, NA))
  expect_equal(ch$eps, c(.7, 1, .9, 1))
  expect_equal(ch$used, c("gg", "none", "gg", "none"))
  expect_equal(ch$note, c(NA, NA, "sphericity_test_unavailable", NA))
  ch <- anovaflow:::.anovaflow_choose_epsilon("hf", sph_p = c(.5, .5), lb = c(.5, .5), gg = c(.7, .8), hf = c(1.3, NA), cm = c(.6, .7))
  expect_equal(ch$eps, c(1, 1))
  expect_equal(ch$used, c("hf", "none"))
  expect_equal(ch$note, c(NA, "epsilon_unavailable"))
  # 基準ちょうどの p は補正しない（p < 基準で判定）
  ch <- anovaflow:::.anovaflow_choose_epsilon("auto_gg", sph_p = 0.05, lb = .5, gg = .7, hf = .8, cm = .7)
  expect_equal(ch$used, "none")
})
