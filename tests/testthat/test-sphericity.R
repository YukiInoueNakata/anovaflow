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
