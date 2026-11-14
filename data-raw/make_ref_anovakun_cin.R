# 原版 anovakun 4.9.0 の cin・cind（Cousineau-Morey の正規化した CI と差分調整した CI）の参照を作る
#
# - make_ref_anovakun.R と同じく，原版のコードはリポジトリに入れず，手元にある原版を読むだけ．
# - 出力は数値だけ: tests/testthat/fixtures/ref_anovakun_cin.rds
# - 実行: パッケージの根で `Rscript data-raw/make_ref_anovakun_cin.R`

legacy_path <- "legacy/anovakun_490.txt"
legacy_md5 <- "b68a3e9219ef7c71a80b14cb7b03173a"
if (!file.exists(legacy_path)) stop("原版 ", legacy_path, " がありません")
if (unname(tools::md5sum(legacy_path)) != legacy_md5) stop("原版のファイルが記録と違います: ", legacy_path)
env <- new.env()
sys.source(legacy_path, envir = env, keep.source = FALSE)

run <- function(name, wide, design, levels, between, within) {
  go <- function(opt) {
    r <- do.call(env$anovakun, c(list(wide, design), levels, list(tech = TRUE, data.frame = TRUE),
                                 stats::setNames(list(TRUE), opt)))
    list(data = r[["DATA.FRAME"]], desc = r[["DESCRIPTIVE STATISTICS"]]$bstatist)
  }
  a <- go("cin")
  b <- go("cind")
  list(name = name, between = between, within = within, data = a$data, cin = a$desc, cind = b$desc)
}

set.seed(20261115)
cases <- list()
# 混合: 被験者間 2（5・7 人）× 被験者内 3
grp <- rep(c("a1", "a2"), c(5, 7)); n <- length(grp); base <- stats::rnorm(n)
w <- data.frame(A = grp, b1 = round(base + stats::rnorm(n, 10), 2), b2 = round(base + stats::rnorm(n, 11), 2),
                b3 = round(base + stats::rnorm(n, 13), 2))
cases$AsB <- run("AsB", w, "AsB", list(2, 3), "A", "B")
# 被験者内 2 × 2
n <- 9; base <- stats::rnorm(n)
w <- data.frame(a1b1 = round(base + stats::rnorm(n, 10), 2), a1b2 = round(base + stats::rnorm(n, 11), 2),
                a2b1 = round(base + stats::rnorm(n, 12), 2), a2b2 = round(base + stats::rnorm(n, 12.5), 2))
cases$sAB <- run("sAB", w, "sAB", list(2, 2), character(0), c("A", "B"))

attr(cases, "anovakun_md5") <- legacy_md5
attr(cases, "made") <- format(Sys.time(), "%Y-%m-%d %H:%M")
saveRDS(cases, "tests/testthat/fixtures/ref_anovakun_cin.rds")
cat("書き出し: tests/testthat/fixtures/ref_anovakun_cin.rds（", length(cases), "件）\n")
