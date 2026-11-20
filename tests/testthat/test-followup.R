# 下位検定を自動で進めるまとめ役（.anovaflow_followup）と ID

ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
ref_mc <- readRDS(test_path("fixtures", "ref_anovakun_mc.rds"))
wl_of <- function(case) lapply(stats::setNames(case$within, case$within), function(f) levels(case$data[[f]]))

# 原版は p < .10（記号 +）で下位検定に進む．post_alpha = .10 で同じ組になるか
for (case in ref_s) {
  test_that(paste0("follow-up tests match the set run by anovakun (p < .10): ", case$name), {
    fu <- anovaflow:::.anovaflow_followup(case$data, "s", "y", case$between, wl_of(case), post_alpha = 0.10)
    two_way <- fu$simple[fu$simple$source %in% names(case$simple), ]
    lab <- paste(two_way$effect, "at", vapply(two_way$at, function(a) unname(a[[1]]), ""))
    ex <- unlist(lapply(case$simple, function(s) s$simtab$source[!is.na(s$simtab$f)]))
    expect_setequal(lab, ex)
    # 値も同じ
    exf <- unlist(lapply(case$simple, function(s) s$simtab$f[!is.na(s$simtab$f)]))
    expect_equal(two_way$f[match(ex, lab)], unname(exf), tolerance = 1e-8)
    # 単純主効果の中の多重比較の組
    mc2 <- fu$mc[fu$mc$source %in% names(case$simple), ]
    got_groups <- unique(vapply(seq_len(nrow(mc2)), function(k) {
      paste(mc2$effect[k], "at", unname(mc2$at[[k]][[1]]))
    }, ""))
    expect_setequal(got_groups, unlist(lapply(case$simple, function(s) names(s$mc))))
  })
}

for (case in ref_mc) {
  test_that(paste0("main-effect comparisons are run for significant effects with 3+ levels: ", case$name), {
    fu <- anovaflow:::.anovaflow_followup(case$data, "s", "y", case$between, wl_of(case), post_alpha = 0.10)
    main <- fu$mc[lengths(fu$mc$at) == 0, ]
    expect_setequal(unique(main$effect), names(case$mc_shaffer))
    for (e in names(case$mc_shaffer)) {
      tab <- case$mc_shaffer[[e]]$tab
      m <- main[main$effect == e, ]
      j <- match(tab$pair, paste(m$level1, m$level2, sep = "-"))
      expect_equal(m$p_adj[j], tab$adj.p, tolerance = 1e-8)
      expect_true(all(m$id[j] == paste0("mc/", e, "/", tab$pair)))
    }
  })
}

test_that("non-significant effects are not followed and two-level main effects get no comparisons", {
  case <- ref_s$AsB23
  fu <- anovaflow:::.anovaflow_followup(case$data, "s", "y", case$between, wl_of(case), post_alpha = 1e-12)
  expect_equal(nrow(fu$simple), 0)
  expect_equal(nrow(fu$mc), 0)
  fu <- anovaflow:::.anovaflow_followup(case$data, "s", "y", case$between, wl_of(case), post_alpha = 0.05)
  expect_false("A" %in% fu$mc$effect[lengths(fu$mc$at) == 0])   # A は 2 水準
})

test_that("a three-way interaction is decomposed down to pairwise comparisons", {
  set.seed(4)
  n <- 10
  d <- expand.grid(s = paste0("p", 1:n), B = c("b1", "b2"), C = c("c1", "c2", "c3"), stringsAsFactors = FALSE)
  d$A <- ifelse(as.integer(sub("p", "", d$s)) <= n / 2, "a1", "a2")
  base <- stats::rnorm(n)[as.integer(sub("p", "", d$s))]
  # A = a2・B = b2 でだけ C の効果が出る（3 要因の交互作用）
  d$y <- base + stats::rnorm(nrow(d), 0, 0.5) + ifelse(d$A == "a2" & d$B == "b2", c(c1 = 0, c2 = 3, c3 = 6)[d$C], 0)
  wl <- list(B = c("b1", "b2"), C = c("c1", "c2", "c3"))
  core <- anovaflow:::.anovaflow_anova_core(d, "s", "y", "A", wl)
  expect_lt(core$p[core$effect == "A:B:C"], 0.05)
  fu <- anovaflow:::.anovaflow_followup(d, "s", "y", "A", wl)
  three <- fu$simple[fu$simple$source == "A:B:C", ]
  # 1 段目: 単純交互作用（固定する要因は C・B・A の順）
  expect_true(all(c("simple/A:B@C=c1", "simple/A:C@B=b2", "simple/B:C@A=a2") %in% three$id))
  # 2 段目: 2 つの条件を固定した単純主効果．同じ検定に 2 つの道で着いたものは 1 行にまとめる
  k <- which(three$id == "simple/C@A=a2,B=b2")
  expect_length(k, 1)
  expect_equal(three$n_paths[k], 2L)
  # 値は，その条件のデータで直接分析したものと同じ（被験者内を含む計画なので分けたデータの誤差）
  sub <- d[d$A == "a2" & d$B == "b2", ]
  one <- anovaflow:::.anovaflow_anova_core(sub, "s", "y", character(0), list(C = c("c1", "c2", "c3")))
  expect_equal(three$f[k], one$f[one$effect == "C"], tolerance = 1e-10)
  # その中の多重比較
  expect_true("mc/C@A=a2,B=b2/c1-c3" %in% fu$mc$id)
})

test_that("IDs escape separator characters", {
  expect_equal(anovaflow:::.anovaflow_id_escape(c("a-b", "x/y", "50%", "p@q", "k=v", "u,v", "A:B", "s*")),
               c("a%2Db", "x%2Fy", "50%25", "p%40q", "k%3Dv", "u%2Cv", "A%3AB", "s%2A"))
  expect_equal(anovaflow:::.anovaflow_id_escape(c("pre_test", "群.1", "Group A")), c("pre_test", "群.1", "Group A"))
  expect_equal(anovaflow:::.anovaflow_make_id("mc", "time", c(group = "ctrl", sex = "f-m"), c("pre", "post")),
               "mc/time@group=ctrl,sex=f%2Dm/pre-post")
  expect_equal(anovaflow:::.anovaflow_make_id("simple", c("A", "B"), c(C = "c1")), "simple/A:B@C=c1")
})

test_that("a p-value exactly at post_alpha is not followed (p < post_alpha)", {
  case <- ref_s$AsB23
  core <- anovaflow:::.anovaflow_anova_core(case$data, "s", "y", case$between, wl_of(case))
  p_int <- core$p[core$effect == "A:B"]
  fu <- anovaflow:::.anovaflow_followup(case$data, "s", "y", case$between, wl_of(case), post_alpha = p_int)
  expect_false("A:B" %in% fu$simple$source)
  fu <- anovaflow:::.anovaflow_followup(case$data, "s", "y", case$between, wl_of(case), post_alpha = p_int * (1 + 1e-9))
  expect_true("A:B" %in% fu$simple$source)
})
