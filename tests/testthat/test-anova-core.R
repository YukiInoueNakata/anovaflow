# 分散分析の本体を，原版 anovakun 4.9.0 の数値（data-raw/make_ref_anovakun.R で作った参照）と照らす

ref <- readRDS(test_path("fixtures", "ref_anovakun.rds"))

# 原版の効果の名前（"A x B"）を anovasan の名前（"A:B"）にする
to_effect <- function(x) gsub(" x ", ":", x, fixed = TRUE)

for (case in ref) {
  test_that(paste0("ANOVA table matches anovakun: ", case$name), {
    d <- case$data
    within_levels <- lapply(stats::setNames(case$within, case$within), function(f) levels(d[[f]]))
    got <- anovasan:::.asn_anova_core(d, id = "s", dv = "y", between = case$between, within_levels = within_levels)
    got <- got[got$type == "effect", ]

    tab <- case$table
    eff <- !is.na(tab$f)
    exp_eff <- tab[eff, ]
    exp_eff$effect <- to_effect(exp_eff$source)

    # 効果の集まりが同じ
    expect_setequal(got$effect, exp_eff$effect)

    i <- match(exp_eff$effect, got$effect)
    expect_equal(got$ss[i], exp_eff$ss, tolerance = 1e-8)
    expect_equal(got$df[i], exp_eff$df)
    expect_equal(got$f[i], exp_eff$f, tolerance = 1e-8)
    expect_equal(got$p[i], exp_eff$p, tolerance = 1e-8)

    col_eta <- grep("^eta", names(tab), value = TRUE)
    col_peta <- grep("^p\\.eta", names(tab), value = TRUE)
    col_geta <- grep("^G\\.eta", names(tab), value = TRUE)
    expect_equal(got$eta2[i], exp_eff[[col_eta]], tolerance = 1e-8)
    expect_equal(got$peta2[i], exp_eff[[col_peta]], tolerance = 1e-8)
    expect_equal(got$geta2[i], exp_eff[[col_geta]], tolerance = 1e-8)
  })
}
