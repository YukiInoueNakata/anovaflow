# 原版 anovakun 4.9.0 を手元で実行し，一致テストの参照の数値を作る（design.md 2.7）
#
# - 原版のコードはリポジトリに入れない（legacy/ は .gitignore）．このスクリプトは手元にある原版を読むだけ．
# - 出力は数値だけ: tests/testthat/fixtures/ref_anovakun.rds
# - 原版のファイルが記録と違えば止める（SHA-256 は 01cbd4da7e001b4fcde42678918d906200ee4c9d880258eda1f5bcb4d09881e9．
#   ここでは base R だけで確かめられる MD5 を使う）．
# - 実行: パッケージの根で `Rscript data-raw/make_ref_anovakun.R`

legacy_path <- "legacy/anovakun_490.txt"
legacy_md5 <- "b68a3e9219ef7c71a80b14cb7b03173a"
if (!file.exists(legacy_path)) stop("原版 ", legacy_path, " がありません")
if (unname(tools::md5sum(legacy_path)) != legacy_md5) stop("原版のファイルが記録と違います: ", legacy_path)

env <- new.env()
sys.source(legacy_path, envir = env, keep.source = FALSE)

# 原版を実行して，計算に使った long のデータと分散分析の表を取り出す
run_case <- function(name, wide, design, levels, between, within, measured = NULL) {
  res <- do.call(env$anovakun, c(list(wide, design), levels,
    list(tech = TRUE, data.frame = TRUE, eta = TRUE, peta = TRUE, geta = TRUE, nopost = TRUE)))
  dat <- res[["DATA.FRAME"]]
  tab <- res[["ANOVA TABLE"]][[2]]
  names(tab)[1:7] <- c("source", "ss", "df", "ms", "f", "p", "sig")
  tab$source <- as.character(tab$source)
  # 球面性の表（既定の Mendoza と，mau = TRUE の Mauchly）と，GG・HF で補正した表
  sph <- function(r) {
    s <- r[["SPHERICITY INDICES"]][[2]]
    if (is.null(s) || !is.data.frame(s)) return(NULL)
    s$Effect <- as.character(s$Effect)
    s[, setdiff(names(s), "sig.mark")]
  }
  extra <- function(...) do.call(env$anovakun, c(list(wide, design), levels,
    list(tech = TRUE, nopost = TRUE, ...)))
  has_within <- length(within) > 0
  tab_of <- function(r) { t <- r[["ANOVA TABLE"]][[2]]; names(t)[1:7] <- c("source", "ss", "df", "ms", "f", "p", "sig")
    t$source <- as.character(t$source); t[, c("source", "ss", "df", "f", "p")] }
  list(name = name, design = design, between = between, within = within,
       data = dat, table = tab[, setdiff(names(tab), "sig")],
       sph_mendoza = sph(res),
       sph_mauchly = if (has_within) sph(extra(mau = TRUE)) else NULL,
       table_gg = if (has_within) tab_of(extra(gg = TRUE)) else NULL,
       table_hf = if (has_within) tab_of(extra(hf = TRUE)) else NULL,
       # 原版の auto = TRUE（球面性の検定が p < .10 の効果を GG で補正）
       table_auto = if (has_within) tab_of(extra(auto = TRUE)) else NULL,
       # タイプ II の平方和の表（効果量つき）
       table_type2 = {
         r2 <- extra(type2 = TRUE, eta = TRUE, peta = TRUE, geta = TRUE)
         t2 <- r2[["ANOVA TABLE"]][[2]]
         names(t2)[1:7] <- c("source", "ss", "df", "ms", "f", "p", "sig")
         t2$source <- as.character(t2$source)
         t2[, setdiff(names(t2), "sig")]
       },
       # 測定した要因を指定した一般化 η² の表（geta = 要因のラベル）
       geta_measured = measured,
       table_geta = if (is.null(measured)) NULL else {
         r3 <- extra(geta = measured)
         t3 <- r3[["ANOVA TABLE"]][[2]]
         names(t3)[1:7] <- c("source", "ss", "df", "ms", "f", "p", "sig")
         t3$source <- as.character(t3$source)
         t3[, setdiff(names(t3), "sig")]
       })
}

set.seed(20261114)
r1 <- function(n, m, s = 2) round(stats::rnorm(n, m, s), 1)

cases <- list()

# 1. As: 被験者間 1 要因 3 水準，人数がそろわない
w <- data.frame(A = rep(c("a1", "a2", "a3"), c(5, 6, 7)))
w$y <- c(r1(5, 10), r1(6, 12), r1(7, 11))
cases$As <- run_case("As", w, "As", list(3), "A", character(0))

# 2. ABs: 被験者間 2 × 3，人数がそろわない
cells <- expand.grid(B = c("b1", "b2", "b3"), A = c("a1", "a2"), stringsAsFactors = FALSE)[, c("A", "B")]
ns <- c(4, 5, 6, 5, 7, 4)
w <- cells[rep(seq_len(nrow(cells)), ns), ]
w$y <- r1(sum(ns), 10) + ifelse(w$A == "a2", 1.5, 0) + ifelse(w$B == "b3", 1, 0)
cases$ABs <- run_case("ABs", w, "ABs", list(2, 3), c("A", "B"), character(0), measured = "B")

# 3. ABCs: 被験者間 2 × 2 × 2，人数がそろわない
cells <- expand.grid(C = c("c1", "c2"), B = c("b1", "b2"), A = c("a1", "a2"), stringsAsFactors = FALSE)[, c("A", "B", "C")]
ns <- c(4, 5, 3, 6, 5, 4, 6, 5)
w <- cells[rep(seq_len(nrow(cells)), ns), ]
w$y <- r1(sum(ns), 20) + ifelse(w$A == "a2" & w$C == "c2", 2, 0)
cases$ABCs <- run_case("ABCs", w, "ABCs", list(2, 2, 2), c("A", "B", "C"), character(0), measured = c("A", "C"))

# 4. sA: 被験者内 1 要因 3 水準
n <- 8; base <- r1(n, 0, 2)
w <- data.frame(a1 = base + r1(n, 10, 1), a2 = base + r1(n, 11, 1.5), a3 = base + r1(n, 13, 2))
cases$sA <- run_case("sA", w, "sA", list(3), character(0), "A")

# 5. sAB: 被験者内 2 × 3（列は前の要因から入れ子: a1b1, a1b2, a1b3, a2b1, ...）
n <- 10; base <- r1(n, 0, 2)
mu <- c(10, 11, 12, 10, 13, 15)
w <- as.data.frame(sapply(seq_along(mu), function(j) base + r1(n, mu[j], 1.5)))
names(w) <- paste0(rep(c("a1", "a2"), each = 3), rep(c("b1", "b2", "b3"), 2))
cases$sAB <- run_case("sAB", w, "sAB", list(2, 3), character(0), c("A", "B"), measured = "B")

# 6. AsB: 被験者間 2（6 人・8 人）× 被験者内 3
grp <- rep(c("a1", "a2"), c(6, 8)); n <- length(grp); base <- r1(n, 0, 2)
w <- data.frame(A = grp, b1 = base + r1(n, 10, 1.5), b2 = base + r1(n, 12, 1.5), b3 = base + r1(n, 15, 2))
w$b3 <- w$b3 + ifelse(w$A == "a2", 2, 0)
cases$AsB <- run_case("AsB", w, "AsB", list(2, 3), "A", "B", measured = "A")

# 7. AsBC: 原版の説明にある例（2 × 2 × 2，各群 3 人）
w <- data.frame(A = rep(c("a1", "a2"), each = 3),
  b1c1 = c(12, 13, 11, 18, 17, 15), b1c2 = c(9, 10, 10, 12, 14, 13),
  b2c1 = c(14, 14, 13, 16, 15, 18), b2c2 = c(13, 12, 15, 15, 14, 15))
cases$AsBC <- run_case("AsBC", w, "AsBC", list(2, 2, 2), "A", c("B", "C"))

# 8. ABsC: 被験者間 2 × 3（人数がそろわない．各セル 2 人以上）× 被験者内 2
# 原版の説明にある ABsC の例（1 人だけのセルがある）は，原版 4.9.0 で警告が出て F が計算されない
# （legacy-structure.md 8.）ので参照に使わない．
cells <- expand.grid(B = c("b1", "b2", "b3"), A = c("a1", "a2"), stringsAsFactors = FALSE)[, c("A", "B")]
ns <- c(3, 2, 4, 3, 5, 2)
w <- cells[rep(seq_len(nrow(cells)), ns), ]
n <- nrow(w); base <- r1(n, 0, 1.5)
w$c1 <- base + r1(n, 5, 1) + ifelse(w$B == "b2", 1, 0)
w$c2 <- base + r1(n, 6, 1) + ifelse(w$A == "a2", 1, 0)
cases$ABsC <- run_case("ABsC", w, "ABsC", list(2, 3, 2), c("A", "B"), "C", measured = c("B", "C"))

# 9. AsBC 型の人数がそろわない例（被験者間 3（4・5・6 人）× 被験者内 2 × 3）
grp <- rep(c("a1", "a2", "a3"), c(4, 5, 6)); n <- length(grp); base <- r1(n, 0, 2)
mu <- c(10, 11, 13, 10, 12, 12)
w <- data.frame(A = grp)
for (j in seq_along(mu)) w[[paste0(rep(c("b1", "b2"), each = 3), rep(c("c1", "c2", "c3"), 2))[j]]] <- base + r1(n, mu[j], 1.5)
cases$AsBC_unbal <- run_case("AsBC_unbal", w, "AsBC", list(3, 2, 3), "A", c("B", "C"), measured = "A")

# 10. sABC: 被験者内 2 × 2 × 3（2026-11-14 Codex のレビューで追加）
n <- 9; base <- r1(n, 0, 2)
mu <- c(10, 11, 12, 10, 12, 14, 11, 11, 13, 12, 14, 17)
w <- data.frame(row.names = seq_len(n))
nm <- paste0(rep(c("a1", "a2"), each = 6), rep(rep(c("b1", "b2"), each = 3), 2), rep(c("c1", "c2", "c3"), 4))
for (j in seq_along(mu)) w[[nm[j]]] <- base + r1(n, mu[j], 1.5)
cases$sABC <- run_case("sABC", w, "sABC", list(2, 2, 3), character(0), c("A", "B", "C"), measured = "C")

# 11. ABsCD: 被験者間 2 × 2（人数がそろわない）× 被験者内 2 × 2（2026-11-14 Codex のレビューで追加）
cells <- expand.grid(B = c("b1", "b2"), A = c("a1", "a2"), stringsAsFactors = FALSE)[, c("A", "B")]
ns <- c(4, 6, 5, 3)
w <- cells[rep(seq_len(nrow(cells)), ns), ]
n <- nrow(w); base <- r1(n, 0, 2)
mu <- c(10, 12, 11, 14)
nm <- c("c1d1", "c1d2", "c2d1", "c2d2")
for (j in seq_along(mu)) w[[nm[j]]] <- base + r1(n, mu[j], 1.5) + ifelse(w$A == "a2" & j == 4, 2, 0)
cases$ABsCD <- run_case("ABsCD", w, "ABsCD", list(2, 2, 2, 2), c("A", "B"), c("C", "D"), measured = c("A", "D"))

dir.create("tests/testthat/fixtures", showWarnings = FALSE, recursive = TRUE)
attr(cases, "anovakun_md5") <- legacy_md5
attr(cases, "made") <- format(Sys.time(), "%Y-%m-%d %H:%M")
attr(cases, "R") <- R.version.string
saveRDS(cases, "tests/testthat/fixtures/ref_anovakun.rds")
cat("書き出し: tests/testthat/fixtures/ref_anovakun.rds（", length(cases), "件）\n")
