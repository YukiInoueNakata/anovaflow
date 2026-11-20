# 多重比較（主効果のペアごとの比較）
#
# 根拠（原版のコードは使わない）:
# - 調整: Shaffer (1986) の逐次棄却型の Bonferroni の修正（基本形．仮説の数の上限を，k 個の平均の
#   ペアの比較で同時に正しくありうる帰無仮説の数の集合から取る）．Holm (1979)．Bonferroni．
# - Welch 型: Keselman, Keselman, & Shaffer (1991) の統計量（セルごとの分散）と
#   Welch-Satterthwaite の近似自由度．
#
# 統計量の組み立て（原版の出力と照らして確かめた）:
# 比べるペア（水準 i と l）ごとに被験者ごとの得点を作る．
# - 被験者内の要因: 得点は「水準 i のセルの平均 - 水準 l のセルの平均」（ほかの被験者内の要因は
#   等しい重みで平均する）．推定値は被験者間のセルごとの平均の重みなしの平均．
# - 被験者間の要因: 得点は被験者内のすべてのセルの平均．推定値は，水準 i のセルの平均の重みなしの平均から
#   水準 l のセルの平均の重みなしの平均を引いたもの．
# どちらも，推定値は被験者間のセルの平均の重みつきの和 sum_c w_c mean_c になる．
# - 通常（合算）: 誤差の分散はセルの平均からの残差の平方和 / (N - セルの数)，SE^2 = MSe sum_c w_c^2 / n_c．
#   自由度は N - セルの数．被験者間の要因が無ければ対応のある t 検定になる．
# - Welch 型: SE^2 = sum_c w_c^2 s_c^2 / n_c，自由度 = (sum_c a_c)^2 / sum_c (a_c^2 / (n_c - 1))，
#   a_c = w_c^2 s_c^2 / n_c．

# k 個の平均のペアの比較で，同時に正しくありうる帰無仮説の数の集合（Shaffer, 1986）．
# k 個を，等しい平均の集まりに分けるときの sum C(k_i, 2) のすべて
.anovaflow_shaffer_counts <- function(k) {
  memo <- vector("list", k + 1L)
  memo[[1L]] <- 0   # k = 0
  for (kk in seq_len(k)) {
    out <- numeric(0)
    for (j in seq_len(kk)) {
      out <- c(out, choose(j, 2) + memo[[kk - j + 1L]])
    }
    memo[[kk + 1L]] <- sort(unique(out))
  }
  memo[[k + 1L]]
}

#' 多重比較の p の調整（内部関数）
#'
#' @param p 調整前の p（k 個の平均のすべてのペアの比較）
#' @param method "shaffer"・"holm"・"bonferroni"・"none"
#' @param k 平均の数（Shaffer で使う）
#' @return 調整済みの p（元の順）．NA の p は NA のまま返し，調整の数には入れない（stats::p.adjust と同じ）．
#'   Shaffer では，仮説の数の上限は k 個の平均のすべてのペアについての集合から取る（NA のペアがあると
#'   保守的になる）
#' @noRd
.anovaflow_p_adjust <- function(p, method = c("shaffer", "holm", "bonferroni", "none"), k = NULL) {
  method <- match.arg(method)
  m_all <- length(p)
  if (method == "none" || m_all == 0) return(p)
  ok <- !is.na(p)
  m <- sum(ok)
  out <- rep(NA_real_, m_all)
  if (m == 0) return(out)
  if (method == "bonferroni") {
    out[ok] <- pmin(1, p[ok] * m)
    return(out)
  }
  po <- p[ok]
  o <- order(po)
  if (method == "holm") {
    mult <- m - seq_len(m) + 1
  } else {
    if (is.null(k) || choose(k, 2) != m_all) {
      stop("Internal error: Shaffer's method needs all pairwise comparisons among k means.", call. = FALSE)
    }
    s <- .anovaflow_shaffer_counts(k)
    # i 番目の段階: それまでに i - 1 個を棄却したとき，正しくありうる帰無仮説の数の最大
    mult <- vapply(seq_len(m), function(i) max(s[s <= m_all - i + 1]), 1)
  }
  adj <- numeric(m)
  adj[o] <- cummax(pmin(1, mult * po[o]))
  out[ok] <- adj
  out
}

#' 主効果のペアごとの比較（内部関数）
#'
#' @inheritParams .anovaflow_anova_core
#' @param factor 比べる要因の名前（被験者間でも被験者内でもよい）
#' @param method 調整の方法（.anovaflow_p_adjust）
#' @param welch TRUE なら Welch 型の統計量（Keselman-Keselman-Shaffer）と Welch-Satterthwaite の自由度
#' @param pooled_error 合算の誤差を外から与えるとき c(ms = 平均平方, df = 自由度)．被験者間だけの計画の
#'   単純主効果の中の多重比較で，全体の分析の誤差を使うため．welch = TRUE では使わない
#' @return ペアごとの表（tibble）．水準ごとの周辺の平均（mean1・mean2），level1 - level2 の差，t（符号つき），df，p，
#'   status（"tested"・"untestable_small_cell"・"untestable_no_error_df"・"untestable_zero_variance"），調整済みの p
#' @noRd
.anovaflow_pairwise <- function(data, id, dv, between = character(0), within_levels = list(), factor,
                          method = c("shaffer", "holm", "bonferroni", "none"), welch = FALSE,
                          pooled_error = NULL) {
  method <- match.arg(method)
  data <- as.data.frame(data)
  m <- .anovaflow_long_to_matrix(data, id, dv, between, within_levels)
  Y <- m$Y
  n <- nrow(Y)
  cell <- .anovaflow_cell_index(m$between, n)
  idx <- split(seq_len(n), cell)
  n_c <- vapply(idx, length, 1L)
  if (factor %in% names(within_levels)) {
    j <- match(factor, names(within_levels))
    levs <- within_levels[[j]]
    wcells <- .anovaflow_within_cells(within_levels)
    level_score <- lapply(levs, function(lv) rowMeans(Y[, wcells[[j]] == lv, drop = FALSE]))
    is_within <- TRUE
  } else if (factor %in% between) {
    j <- match(factor, between)
    levs <- levels(m$between[[j]])
    subj_mean <- rowMeans(Y)
    # 被験者間のセルの，この要因の水準
    cell_level <- vapply(idx, function(i) as.character(m$between[[j]][i[1]]), "")
    is_within <- FALSE
  } else {
    stop(gettextf("'%s' is not a factor in the design.", factor), call. = FALSE)
  }

  # セルの平均の重みつきの和で推定値と SE と自由度を出す．
  # Welch 型は重みが 0 でない（比べる）セルだけを使う（比べないセルが 1 人でも計算できる．レビュー #3）
  contrast_test <- function(score, w) {
    mean_c <- vapply(idx, function(i) mean(score[i]), 1)
    use <- w != 0
    est <- sum(w[use] * mean_c[use])
    status <- "tested"
    if (!welch && !is.null(pooled_error)) {
      df <- pooled_error[["df"]]
      se <- sqrt(pooled_error[["ms"]] * sum(w^2 / n_c))
    } else if (!welch) {
      res <- score - mean_c[as.integer(cell)]
      df <- n - length(idx)
      se <- if (df > 0) sqrt(sum(res^2) / df * sum(w^2 / n_c)) else NA_real_
    } else if (any(n_c[use] < 2)) {
      # 比べるセルに 1 人しかいないと，そのセルの分散が出ない
      se <- NA_real_
      df <- NA_real_
      status <- "untestable_small_cell"
    } else {
      var_c <- vapply(idx[use], function(i) stats::var(score[i]), 1)
      a <- w[use]^2 * var_c / n_c[use]
      se <- sqrt(sum(a))
      df <- sum(a)^2 / sum(a^2 / (n_c[use] - 1))
    }
    if (status == "tested" && (!is.finite(df) || df <= 0)) {
      status <- "untestable_no_error_df"
    } else if (status == "tested" && (!is.finite(se) || se <= 0)) {
      status <- "untestable_zero_variance"
    }
    list(est = est, se = se, df = df, status = status)
  }

  # 水準ごとの周辺の平均（被験者間のセルの平均の重みなしの平均）
  cell_means <- function(score) vapply(idx, function(i) mean(score[i]), 1)
  marg <- if (is_within) {
    vapply(level_score, function(sc) mean(cell_means(sc)), 1)
  } else {
    mc <- cell_means(subj_mean)
    vapply(levs, function(lv) mean(mc[cell_level == lv]), 1)
  }

  pairs <- utils::combn(length(levs), 2)
  rows <- lapply(seq_len(ncol(pairs)), function(k) {
    a <- pairs[1, k]
    b <- pairs[2, k]
    if (is_within) {
      r <- contrast_test(level_score[[a]] - level_score[[b]], rep(1 / length(idx), length(idx)))
    } else {
      w <- (cell_level == levs[a]) / sum(cell_level == levs[a]) - (cell_level == levs[b]) / sum(cell_level == levs[b])
      r <- contrast_test(subj_mean, w)
    }
    ok <- r$status == "tested"
    t <- if (ok) r$est / r$se else NA_real_
    data.frame(effect = factor, level1 = levs[a], level2 = levs[b], mean1 = unname(marg[a]), mean2 = unname(marg[b]),
               difference = r$est, se = if (ok) r$se else NA_real_,
               t = t, df = if (ok) r$df else NA_real_,
               p = if (ok) 2 * stats::pt(abs(t), r$df, lower.tail = FALSE) else NA_real_,
               status = r$status, stringsAsFactors = FALSE)
  })
  tab <- do.call(rbind, rows)
  tab$statistic <- if (welch) "welch" else "pooled"
  tab$adjust <- method
  tab$p_adj <- .anovaflow_p_adjust(tab$p, method, k = length(levs))
  tibble::as_tibble(tab)
}
