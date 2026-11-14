# 原版 anovakun 4.9.0 を手元で実行し，主効果の多重比較の参照の数値を作る（design.md 2.7）
#
# - make_ref_anovakun.R と同じく，原版のコードはリポジトリに入れず，手元にある原版を読むだけ．
# - 出力は数値だけ: tests/testthat/fixtures/ref_anovakun_mc.rds
# - 各計画を，既定（Shaffer），holm = TRUE，welch = TRUE（Keselman-Keselman-Shaffer の統計量と
#   Welch-Satterthwaite の自由度．調整は Shaffer）で実行し，主効果の多重比較の表を保存する．
# - 実行: パッケージの根で `Rscript data-raw/make_ref_anovakun_mc.R`

legacy_path <- "legacy/anovakun_490.txt"
legacy_md5 <- "b68a3e9219ef7c71a80b14cb7b03173a"
if (!file.exists(legacy_path)) stop("原版 ", legacy_path, " がありません")
if (unname(tools::md5sum(legacy_path)) != legacy_md5) stop("原版のファイルが記録と違います: ", legacy_path)
env <- new.env()
sys.source(legacy_path, envir = env, keep.source = FALSE)

# 主効果の多重比較だけを取り出す（2 水準の主効果と交互作用の要素は除く）
main_mc <- function(res) {
  post <- res[["POST ANALYSES"]]
  if (!is.list(post)) return(list())
  out <- list()
  for (nm in names(post)) {
    el <- post[[nm]]
    if (!is.list(el) || is.null(el$bontab)) next
    out[[nm]] <- list(kind = el$bon.info2, stat = el$bonstat, tab = el$bontab)
  }
  out
}

run_case <- function(name, wide, design, levels, between, within) {
  go <- function(...) do.call(env$anovakun, c(list(wide, design), levels, list(tech = TRUE, data.frame = TRUE, ...)))
  base <- go()
  list(name = name, design = design, between = between, within = within,
       data = base[["DATA.FRAME"]],
       mc_shaffer = main_mc(base),
       mc_holm = main_mc(go(holm = TRUE)),
       mc_welch = main_mc(go(welch = TRUE)))
}

set.seed(20261115)
cases <- list()

# 1. As: 被験者間 1 要因 4 水準，人数と分散がそろわない
grp <- rep(c("a1", "a2", "a3", "a4"), c(5, 6, 7, 9))
w <- data.frame(A = grp)
w$y <- round(stats::rnorm(length(grp), c(a1 = 10, a2 = 11.5, a3 = 13, a4 = 13.5)[grp],
                          c(a1 = 1, a2 = 1.5, a3 = 2.5, a4 = 3)[grp]), 1)
cases$As4 <- run_case("As4", w, "As", list(4), "A", character(0))

# 2. ABs: 被験者間 2 × 4，人数がそろわない（A・B の主効果がともに有意になるように）
cells <- expand.grid(B = paste0("b", 1:4), A = c("a1", "a2"), stringsAsFactors = FALSE)[, c("A", "B")]
ns <- c(4, 5, 6, 5, 6, 4, 5, 7)
w <- cells[rep(seq_len(nrow(cells)), ns), ]
w$y <- round(stats::rnorm(nrow(w), 10, 1.5) + ifelse(w$A == "a2", 2, 0) +
             c(b1 = 0, b2 = 1.5, b3 = 3, b4 = 3.5)[w$B], 1)
cases$ABs4 <- run_case("ABs4", w, "ABs", list(2, 4), c("A", "B"), character(0))

# 3. sA: 被験者内 1 要因 4 水準
n <- 10; base <- stats::rnorm(n, 0, 2)
w <- data.frame(a1 = base + stats::rnorm(n, 10, 1), a2 = base + stats::rnorm(n, 11, 1.5),
                a3 = base + stats::rnorm(n, 12.5, 2), a4 = base + stats::rnorm(n, 13, 2.5))
w[] <- lapply(w, round, 1)
cases$sA4 <- run_case("sA4", w, "sA", list(4), character(0), "A")

# 4. AsB: 被験者間 3（人数がそろわない）× 被験者内 4（両方の主効果が有意）
grp <- rep(c("a1", "a2", "a3"), c(6, 7, 9)); n <- length(grp); base <- stats::rnorm(n, 0, 1.5)
mu_a <- c(a1 = 0, a2 = 2.5, a3 = 4)[grp]
w <- data.frame(A = grp)
for (j in 1:4) w[[paste0("b", j)]] <- round(base + mu_a + c(10, 11, 12.5, 13)[j] + stats::rnorm(n, 0, 1 + j / 3), 1)
cases$AsB4 <- run_case("AsB4", w, "AsB", list(3, 4), "A", "B")

# 5. sAB: 被験者内 3 × 4（両方の主効果が有意）
n <- 12; base <- stats::rnorm(n, 0, 2)
w <- data.frame(row.names = seq_len(n))
for (i in 1:3) for (j in 1:4) {
  w[[paste0("a", i, "b", j)]] <- round(base + c(0, 1.5, 3)[i] + c(10, 11, 12, 13.5)[j] + stats::rnorm(n, 0, 1.5), 1)
}
cases$sAB34 <- run_case("sAB34", w, "sAB", list(3, 4), character(0), c("A", "B"))

dir.create("tests/testthat/fixtures", showWarnings = FALSE, recursive = TRUE)
attr(cases, "anovakun_md5") <- legacy_md5
attr(cases, "made") <- format(Sys.time(), "%Y-%m-%d %H:%M")
attr(cases, "R") <- R.version.string
saveRDS(cases, "tests/testthat/fixtures/ref_anovakun_mc.rds")
for (cs in cases) {
  cat(cs$name, ": Shaffer", paste(names(cs$mc_shaffer), collapse = ","), "/ Holm", paste(names(cs$mc_holm), collapse = ","),
      "/ Welch", paste(names(cs$mc_welch), collapse = ","), "\n")
}
cat("書き出し: tests/testthat/fixtures/ref_anovakun_mc.rds（", length(cases), "件）\n")
