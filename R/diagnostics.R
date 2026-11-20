# 前提の確認: 等分散性と正規性
#
# - 等分散性: Levene の中央値版（Brown & Forsythe, 1974）．群は被験者間の要因の全セル（組み合わせ）．
#   被験者内の要因があるときは，被験者内の条件ごとに，その条件の各被験者の値で 1 回ずつ検定する．
#   中央値からの差の絶対値 z で 1 要因の分散分析をする（ほかのパッケージに頼らない）．
# - 正規性: 残差は「各観測から，その観測のセル（全要因の組み合わせ）の平均を引いたもの」．Shapiro-Wilk の検定
#   （stats::shapiro.test．3 以上 5000 以下の観測）．被験者内の要因があると残差は互いに独立でないので，情報として
#   出すだけで補正や切り替えには使わない．
# - 診断ごとに状態を持つ: "tested"・"not_applicable"（対象外）・"untestable_*"（計算できない．理由つき）．

# 被験者内のセルの見出し（"B=b1,C=c1"．被験者内の要因が無ければ "(all)"）
.anovaflow_within_cell_labels <- function(within_levels) {
  if (length(within_levels) == 0) {
    return("(all)")
  }
  cells <- .anovaflow_within_cells(within_levels)
  apply(cells, 1, function(r) paste(names(within_levels), r, sep = "=", collapse = ","))
}

#' 等分散性の検定（Brown-Forsythe．内部関数）
#'
#' @inheritParams .anovaflow_anova_core
#' @return 被験者内の条件ごとの表（tibble）: within_cell・statistic（F）・df1・df2・p・status
#' @noRd
.anovaflow_levene <- function(data, id, dv, between = character(0), within_levels = list()) {
  labels <- .anovaflow_within_cell_labels(within_levels)
  if (length(between) == 0) {
    return(tibble::tibble(within_cell = labels, statistic = NA_real_, df1 = NA_real_, df2 = NA_real_,
                          p = NA_real_, status = "not_applicable"))
  }
  m <- .anovaflow_long_to_matrix(as.data.frame(data), id, dv, between, within_levels)
  g <- .anovaflow_cell_index(m$between, nrow(m$Y))
  G <- nlevels(g)
  N <- nrow(m$Y)
  rows <- lapply(seq_len(ncol(m$Y)), function(j) {
    y <- m$Y[, j]
    med <- stats::ave(y, g, FUN = stats::median)
    z <- abs(y - med)
    zbar_g <- stats::ave(z, g)
    ss_b <- sum((zbar_g - mean(z))^2)
    ss_w <- sum((z - zbar_g)^2)
    df1 <- G - 1
    df2 <- N - G
    if (df2 <= 0) {
      return(c(NA_real_, df1, df2, NA_real_, 1))
    }
    if (ss_w <= 0) {
      return(c(NA_real_, df1, df2, NA_real_, 2))
    }
    f <- (ss_b / df1) / (ss_w / df2)
    c(f, df1, df2, stats::pf(f, df1, df2, lower.tail = FALSE), 0)
  })
  r <- do.call(rbind, rows)
  status <- c("tested", "untestable_no_error_df", "untestable_zero_variance")[r[, 5] + 1]
  tibble::tibble(within_cell = labels, statistic = r[, 1], df1 = r[, 2], df2 = r[, 3], p = r[, 4], status = status)
}

#' 正規性の確認（残差の Shapiro-Wilk 検定．内部関数）
#'
#' @inheritParams .anovaflow_anova_core
#' @return list(test = 1 行の tibble（statistic・p・n・status），residuals = 残差のベクトル（Q-Q プロット用））
#' @noRd
.anovaflow_normality <- function(data, id, dv, between = character(0), within_levels = list()) {
  m <- .anovaflow_long_to_matrix(as.data.frame(data), id, dv, between, within_levels)
  g <- .anovaflow_cell_index(m$between, nrow(m$Y))
  # 列ごと（被験者内のセル）に，被験者間のセルの平均を引く
  res <- apply(m$Y, 2, function(y) y - stats::ave(y, g))
  res <- as.vector(res)
  n <- length(res)
  if (n < 3 || n > 5000) {
    st <- if (n < 3) "untestable_too_few" else "untestable_too_many"
    return(list(test = tibble::tibble(statistic = NA_real_, p = NA_real_, n = n, status = st), residuals = res))
  }
  if (diff(range(res)) < sqrt(.Machine$double.eps) * max(1, abs(res))) {
    return(list(test = tibble::tibble(statistic = NA_real_, p = NA_real_, n = n, status = "untestable_zero_variance"),
                residuals = res))
  }
  sw <- stats::shapiro.test(res)
  list(test = tibble::tibble(statistic = unname(sw$statistic), p = sw$p.value, n = n, status = "tested"),
       residuals = res)
}
