# 原版 anovakun 4.9.0 を手元で実行し，2 要因の交互作用の単純主効果（とその中の多重比較）の参照を作る（design.md 2.7）
#
# - make_ref_anovakun.R と同じく，原版のコードはリポジトリに入れず，手元にある原版を読むだけ．
# - 出力は数値だけ: tests/testthat/fixtures/ref_anovakun_simple.rds
# - 交互作用が有意になるようにデータを作る．既定（Shaffer）と welch = TRUE で実行する．
# - 実行: パッケージの根で `Rscript data-raw/make_ref_anovakun_simple.R`

legacy_path <- "legacy/anovakun_490.txt"
legacy_md5 <- "b68a3e9219ef7c71a80b14cb7b03173a"
if (!file.exists(legacy_path)) stop("原版 ", legacy_path, " がありません")
if (unname(tools::md5sum(legacy_path)) != legacy_md5) stop("原版のファイルが記録と違います: ", legacy_path)
env <- new.env()
sys.source(legacy_path, envir = env, keep.source = FALSE)

# 2 要因の交互作用の下位検定を取り出す
simple_of <- function(res) {
  post <- res[["POST ANALYSES"]]
  if (!is.list(post)) return(list())
  out <- list()
  for (nm in names(post)) {
    el <- post[[nm]]
    if (!is.list(el) || is.null(el$simtab)) next
    mult <- el$sim.multresults
    mc <- list()
    if (is.list(mult)) {
      for (x in mult) {
        if (!is.list(x) || is.null(x$bontab)) next
        mc[[x[[1]]]] <- list(kind = x$bon.info2, stat = x$bonstat, tab = x$bontab)   # 名前は "B at a2" の形
      }
    }
    tab <- el$simtab
    names(tab)[1:7] <- c("source", "ss", "df", "ms", "f", "p", "sig")
    tab$source <- as.character(tab$source)
    out[[nm]] <- list(stat = el$sim.stat, simtab = tab[, setdiff(names(tab), "sig")], epsi = el$simepsi, mc = mc)
  }
  out
}

run_case <- function(name, wide, design, levels, between, within) {
  go <- function(...) do.call(env$anovakun, c(list(wide, design), levels, list(tech = TRUE, data.frame = TRUE, peta = TRUE, ...)))
  base <- go()
  tab <- base[["ANOVA TABLE"]][[2]]
  names(tab)[1:7] <- c("source", "ss", "df", "ms", "f", "p", "sig")
  tab$source <- as.character(tab$source)
  list(name = name, design = design, between = between, within = within,
       data = base[["DATA.FRAME"]], table = tab[, c("source", "ss", "df", "f", "p")],
       simple = simple_of(base), simple_welch = simple_of(go(welch = TRUE)),
       simple_gg = if (length(within)) simple_of(go(gg = TRUE)) else NULL,
       simple_hf = if (length(within)) simple_of(go(hf = TRUE)) else NULL)
}

set.seed(20261116)
rn <- function(n, m = 0, s = 1) round(stats::rnorm(n, m, s), 1)
cases <- list()

# 1. ABs: 被験者間 2 × 3（人数がそろわない）
cells <- expand.grid(B = paste0("b", 1:3), A = c("a1", "a2"), stringsAsFactors = FALSE)[, c("A", "B")]
ns <- c(5, 6, 4, 6, 5, 7)
w <- cells[rep(seq_len(nrow(cells)), ns), ]
w$y <- rn(nrow(w), 10, 1.5) + ifelse(w$A == "a2", c(b1 = 0, b2 = 2, b3 = 4)[w$B], 0)
cases$ABs23 <- run_case("ABs23", w, "ABs", list(2, 3), c("A", "B"), character(0))

# 2. ABCs: 被験者間 2 × 3 × 2（A × B が有意．C もモデルにある）
cells <- expand.grid(C = c("c1", "c2"), B = paste0("b", 1:3), A = c("a1", "a2"), stringsAsFactors = FALSE)[, c("A", "B", "C")]
ns <- c(4, 5, 3, 5, 4, 4, 5, 3, 4, 5, 6, 4)
w <- cells[rep(seq_len(nrow(cells)), ns), ]
w$y <- rn(nrow(w), 10, 1.2) + ifelse(w$A == "a2", c(b1 = 0, b2 = 2, b3 = 4)[w$B], 0) + ifelse(w$C == "c2", 1, 0)
cases$ABCs232 <- run_case("ABCs232", w, "ABCs", list(2, 3, 2), c("A", "B", "C"), character(0))

# 3. sAB: 被験者内 2 × 3
n <- 10; base <- rn(n, 0, 2)
w <- data.frame(row.names = seq_len(n))
for (i in 1:2) for (j in 1:3) {
  w[[paste0("a", i, "b", j)]] <- base + rn(n, 10 + c(0, 0, 0, 0, 3, 6)[(i - 1) * 3 + j], 0.8 + j / 3)
}
cases$sAB23 <- run_case("sAB23", w, "sAB", list(2, 3), character(0), c("A", "B"))

# 4. AsB: 被験者間 2（人数がそろわない）× 被験者内 3
grp <- rep(c("a1", "a2"), c(7, 9)); n <- length(grp); base <- rn(n, 0, 1.5)
w <- data.frame(A = grp)
for (j in 1:3) w[[paste0("b", j)]] <- base + rn(n, 10, 1 + j / 3) + ifelse(grp == "a2", c(0, 2, 4)[j], 0)
cases$AsB23 <- run_case("AsB23", w, "AsB", list(2, 3), "A", "B")

# 5. AsB: 被験者間 3（人数と分散がそろわない）× 被験者内 2
grp <- rep(c("a1", "a2", "a3"), c(6, 8, 7)); n <- length(grp); base <- rn(n, 0, 1.5)
sd_g <- c(a1 = 0.8, a2 = 1.5, a3 = 2.5)[grp]
w <- data.frame(A = grp)
w$b1 <- base + round(stats::rnorm(n, 10, sd_g), 1)
w$b2 <- base + round(stats::rnorm(n, 10 + c(a1 = 0, a2 = 2.5, a3 = 5)[grp], sd_g), 1)
cases$AsB32 <- run_case("AsB32", w, "AsB", list(3, 2), "A", "B")

# 6. ABsC: 被験者間 2 × 3（人数がそろわない）× 被験者内 2（A × B と B × C が有意）
cells <- expand.grid(B = paste0("b", 1:3), A = c("a1", "a2"), stringsAsFactors = FALSE)[, c("A", "B")]
ns <- c(5, 4, 6, 5, 7, 4)
w <- cells[rep(seq_len(nrow(cells)), ns), ]
n <- nrow(w); base <- rn(n, 0, 1.2)
eff_ab <- ifelse(w$A == "a2", c(b1 = 0, b2 = 3.5, b3 = 7)[w$B], 0)
w$c1 <- base + rn(n, 10, 1) + eff_ab
w$c2 <- base + rn(n, 10, 1) + eff_ab + c(b1 = 0, b2 = 1.5, b3 = 3)[w$B]
cases$ABsC232 <- run_case("ABsC232", w, "ABsC", list(2, 3, 2), c("A", "B"), "C")

# 7. AsBC: 被験者間 2（人数がそろわない）× 被験者内 3 × 2（A × B と B × C が有意）
grp <- rep(c("a1", "a2"), c(8, 10)); n <- length(grp); base <- rn(n, 0, 1.5)
w <- data.frame(A = grp)
for (j in 1:3) for (k in 1:2) {
  w[[paste0("b", j, "c", k)]] <- base + rn(n, 10, 1.2) + ifelse(grp == "a2", c(0, 2, 4)[j], 0) + ifelse(k == 2, c(0, 1.5, 3)[j], 0)
}
cases$AsBC232 <- run_case("AsBC232", w, "AsBC", list(2, 3, 2), "A", c("B", "C"))

# 8. sABC: 被験者内 2 × 3 × 2（A × B が有意）
n <- 12; base <- rn(n, 0, 2)
w <- data.frame(row.names = seq_len(n))
for (i in 1:2) for (j in 1:3) for (k in 1:2) {
  w[[paste0("a", i, "b", j, "c", k)]] <- base + rn(n, 10, 1.3) + ifelse(i == 2, c(0, 2, 4)[j], 0) + ifelse(k == 2, 1, 0)
}
cases$sABC232 <- run_case("sABC232", w, "sABC", list(2, 3, 2), character(0), c("A", "B", "C"))

dir.create("tests/testthat/fixtures", showWarnings = FALSE, recursive = TRUE)
attr(cases, "anovakun_md5") <- legacy_md5
attr(cases, "made") <- format(Sys.time(), "%Y-%m-%d %H:%M")
attr(cases, "R") <- R.version.string
saveRDS(cases, "tests/testthat/fixtures/ref_anovakun_simple.rds")
for (cs in cases) {
  cat(cs$name, ": simple", paste(names(cs$simple), collapse = ","), "| mc",
      paste(unlist(lapply(cs$simple, function(s) names(s$mc))), collapse = ","), "\n")
}
cat("書き出し: tests/testthat/fixtures/ref_anovakun_simple.rds（", length(cases), "件）\n")
