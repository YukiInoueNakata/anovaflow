# 分散分析の本体を，原版 anovakun 4.9.0 の数値（data-raw/make_ref_anovakun.R で作った参照）と照らす

ref <- readRDS(test_path("fixtures", "ref_anovakun.rds"))

# 原版の効果の名前（"A x B"）を anovaflow の名前（"A:B"）にする
to_effect <- function(x) gsub(" x ", ":", x, fixed = TRUE)

# 原版の表で，効果の行の誤差は，その行より後で最初に出てくる F の無い行（Total を除く）
error_row_of <- function(tab, i) {
  j <- which(seq_len(nrow(tab)) > i & is.na(tab$f) & tab$source != "Total")[1]
  tab[j, ]
}

run_core <- function(case, type = 3) {
  d <- case$data
  within_levels <- lapply(stats::setNames(case$within, case$within), function(f) levels(d[[f]]))
  anovaflow:::.anovaflow_anova_core(d, id = "s", dv = "y", between = case$between, within_levels = within_levels,
                             type = type)
}

# タイプ III は原版の既定の表，タイプ II は原版の type2 = TRUE の表と照らす
for (case in ref) for (ss_type in c(3, 2)) {
  test_that(paste0("ANOVA table matches anovakun (type ", ss_type, "): ", case$name), {
    got <- run_core(case, ss_type)
    expect_false(anyDuplicated(got$effect_id) > 0)
    got <- got[got$type == "effect", ]
    expect_false(anyDuplicated(got$effect) > 0)

    tab <- if (ss_type == 3) case$table else case$table_type2
    eff_rows <- which(!is.na(tab$f))
    exp_eff <- tab[eff_rows, ]
    exp_eff$effect <- to_effect(exp_eff$source)

    # 効果の集まりが同じ（数も同じ）
    expect_equal(nrow(got), nrow(exp_eff))
    expect_setequal(got$effect, exp_eff$effect)

    i <- match(exp_eff$effect, got$effect)
    expect_equal(got$ss[i], exp_eff$ss, tolerance = 1e-8)
    expect_equal(got$df[i], exp_eff$df)
    expect_equal(got$f[i], exp_eff$f, tolerance = 1e-8)
    expect_equal(got$p[i], exp_eff$p, tolerance = 1e-8)

    # 誤差の行の平方和と自由度
    errs <- do.call(rbind, lapply(eff_rows, function(r) error_row_of(tab, r)))
    expect_equal(got$ss_error[i], errs$ss, tolerance = 1e-8)
    expect_equal(got$df_error[i], errs$df)

    expect_equal(got$eta2[i], exp_eff[[7]], tolerance = 1e-8)   # eta^2
    expect_equal(got$peta2[i], exp_eff[[8]], tolerance = 1e-8)  # p.eta^2
    expect_equal(got$geta2[i], exp_eff[[9]], tolerance = 1e-8)  # G.eta^2
  })
}

test_that("factor names with spaces, colons, or 's' do not change the results", {
  # 要因名をそのまま式や誤差の名前に使うと止まる・誤差を取り違える
  case <- ref$ABsCD
  d <- case$data
  base <- run_core(case)
  new <- c(A = "group name", B = "s", C = "A:B", D = "y2")
  d2 <- d
  names(d2)[names(d2) == "s"] <- "pid"  # 被験者の ID の列は別の名前にしておく（要因名に "s" を使うため）
  names(d2)[match(names(new), names(d2))] <- unname(new)
  within_levels <- list(levels(d$C), levels(d$D))
  names(within_levels) <- new[c("C", "D")]
  got <- anovaflow:::.anovaflow_anova_core(d2, id = "pid", dv = "y", between = unname(new[c("A", "B")]),
                                    within_levels = within_levels)
  expect_equal(got$ss, base$ss, tolerance = 1e-10)
  expect_equal(got$f, base$f, tolerance = 1e-10)
  expect_equal(got$ss_error, base$ss_error, tolerance = 1e-10)
  expect_false(anyDuplicated(got$effect[got$type == "effect"]) > 0)
  expect_true("group name:s:A:B:y2" %in% got$effect)
})

test_that("within factor named like an interaction keeps the right error term", {
  # 被験者内の要因 A・B・"A:B"
  set.seed(1)
  g <- expand.grid(X = c("x1", "x2"), Y = c("y1", "y2"), Z = c("z1", "z2"), s = paste0("p", 1:8),
                   stringsAsFactors = FALSE)
  g$v <- stats::rnorm(nrow(g)) + as.integer(factor(g$s)) / 4
  wl <- list(X = c("x1", "x2"), Y = c("y1", "y2"), Z = c("z1", "z2"))
  base <- anovaflow:::.anovaflow_anova_core(g, "s", "v", character(0), wl)
  g2 <- g
  names(g2)[match(c("X", "Y", "Z"), names(g2))] <- c("A", "B", "A:B")
  wl2 <- stats::setNames(wl, c("A", "B", "A:B"))
  got <- anovaflow:::.anovaflow_anova_core(g2, "s", "v", character(0), wl2)
  expect_equal(got$f, base$f, tolerance = 1e-10)
  expect_equal(got$ss_error, base$ss_error, tolerance = 1e-10)
})

test_that("zero residual df gives an untestable status instead of NaN", {
  d <- data.frame(s = paste0("p", 1:3), A = c("a1", "a2", "a3"), y = c(1, 2, 4))
  got <- anovaflow:::.anovaflow_anova_core(d, "s", "y", "A")
  e <- got[got$type == "effect", ]
  expect_equal(e$status, "untestable_no_error_df")
  expect_true(is.na(e$f) && is.na(e$p) && is.na(e$peta2))
})

test_that("structural errors stop with a message", {
  d <- data.frame(s = rep(paste0("p", 1:4), each = 2), B = rep(c("b1", "b2"), 4), y = 1:8)
  wl <- list(B = c("b1", "b2"))
  dup <- rbind(d, d[1, ])
  expect_error(anovaflow:::.anovaflow_anova_core(dup, "s", "y", character(0), wl), "more than one row")
  miss <- d[-1, ]
  expect_error(anovaflow:::.anovaflow_anova_core(miss, "s", "y", character(0), wl), "missing values")
  bad <- d
  bad$B[1] <- "b9"
  expect_error(anovaflow:::.anovaflow_anova_core(bad, "s", "y", character(0), wl), "not listed")
  incons <- cbind(d, A = c("a1", "a2", rep(c("a1", "a2"), each = 3)))
  expect_error(anovaflow:::.anovaflow_anova_core(incons, "s", "y", "A", wl), "not constant")
  one <- d
  expect_error(anovaflow:::.anovaflow_anova_core(one, "s", "y", character(0), list(B = c("b1", "b2"), C = "c1")),
               "at least two levels")
})

test_that("type other than 2 or 3 is rejected", {
  expect_error(run_core(ref$AsB, 1), "'type' must be 2 or 3")
  expect_error(run_core(ref$AsB, "II"), "'type' must be 2 or 3")
})

# 測定した要因を指定した一般化 η²（Olejnik & Algina, 2003, 式 5）を原版の geta = 要因 の表と照らす
for (case in ref) {
  if (is.null(case$table_geta)) next
  test_that(paste0("generalized eta squared with measured factors matches anovakun: ", case$name), {
    d <- case$data
    wl <- lapply(stats::setNames(case$within, case$within), function(f) levels(d[[f]]))
    got <- anovaflow:::.anovaflow_anova_core(d, "s", "y", case$between, wl, measured = case$geta_measured)
    got <- got[got$type == "effect", ]
    ex <- case$table_geta
    ex <- ex[!is.na(ex$f), ]
    i <- match(to_effect(ex$source), got$effect)
    expect_false(anyNA(i))
    expect_equal(got$geta2[i], ex[["G.eta^2"]], tolerance = 1e-8)
    # 測定した要因は一般化 η² だけを変える
    base <- run_core(case)
    base <- base[base$type == "effect", ]
    expect_equal(got$f, base$f)
    expect_equal(got$peta2, base$peta2)
  })
}

test_that("unknown measured factors are rejected", {
  expect_error(
    anovaflow:::.anovaflow_anova_core(ref$AsB$data, "s", "y", "A", list(B = levels(ref$AsB$data$B)), measured = "Z"),
    "'measured' names factors not in the design: Z"
  )
})
