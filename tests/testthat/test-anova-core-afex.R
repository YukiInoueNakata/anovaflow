# 分散分析の本体を，別のパッケージ（afex のタイプ III）とも照らす（原版との一致は互換を示すだけなので）

ref <- readRDS(test_path("fixtures", "ref_anovakun.rds"))

for (nm in c("ABs", "AsB", "AsBC_unbal", "ABsC", "sAB")) for (ss_type in c(3, 2)) {
  test_that(paste0("ANOVA table matches afex type ", ss_type, ": ", nm), {
    skip_if_not_installed("afex")
    case <- ref[[nm]]
    d <- case$data
    within_levels <- lapply(stats::setNames(case$within, case$within), function(f) levels(d[[f]]))
    got <- anovaflow:::.anovaflow_anova_core(d, id = "s", dv = "y", between = case$between, within_levels = within_levels,
                                      type = ss_type)
    got <- got[got$type == "effect", ]

    a <- suppressMessages(afex::aov_ez(
      id = "s", dv = "y", data = d,
      between = if (length(case$between)) case$between else NULL,
      within = if (length(case$within)) case$within else NULL,
      type = ss_type, anova_table = list(correction = "none", es = "pes")
    ))
    at <- as.data.frame(a$anova_table)
    i <- match(rownames(at), got$effect)
    expect_false(anyNA(i))
    expect_equal(got$f[i], at$F, tolerance = 1e-8)
    expect_equal(got$df[i], at$`num Df`)
    expect_equal(got$df_error[i], at$`den Df`)
    expect_equal(got$p[i], at$`Pr(>F)`, tolerance = 1e-8)
    expect_equal(got$peta2[i], at$pes, tolerance = 1e-8)
  })
}

# 測定した要因を指定した一般化 η² を afex の observed と照らす
for (nm in c("ABs", "AsB", "ABsC", "ABsCD", "sAB")) {
  test_that(paste0("generalized eta squared with measured factors matches afex: ", nm), {
    skip_if_not_installed("afex")
    case <- ref[[nm]]
    d <- case$data
    wl <- lapply(stats::setNames(case$within, case$within), function(f) levels(d[[f]]))
    got <- anovaflow:::.anovaflow_anova_core(d, "s", "y", case$between, wl, measured = case$geta_measured)
    got <- got[got$type == "effect", ]
    a <- suppressMessages(afex::aov_ez(
      id = "s", dv = "y", data = d,
      between = if (length(case$between)) case$between else NULL,
      within = if (length(case$within)) case$within else NULL,
      observed = case$geta_measured,
      type = 3, anova_table = list(correction = "none", es = "ges")
    ))
    at <- as.data.frame(a$anova_table)
    i <- match(rownames(at), got$effect)
    expect_false(anyNA(i))
    expect_equal(got$geta2[i], at$ges, tolerance = 1e-8)
  })
}
