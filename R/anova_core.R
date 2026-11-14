# 分散分析の本体（タイプ III の平方和）
#
# 方法: 被験者ごとの被験者内のセルの値を行列 Y（被験者 × セル）にし，被験者内の効果ごとに
# 正規直交の対比行列 C_W で Z = Y C_W に変換する．Z を被験者間の計画行列 X（和がゼロの対比）に
# 回帰する多変量の線形モデルで，被験者間の項 t の仮説の積和行列
#   H = (L B)' (L (X'X)^-1 L')^-1 (L B)
# と誤差の積和行列 E = Z' (I - P_X) Z を求め，そのトレースを平方和とする．
# 正規直交の対比を使うので，トレースは単変量の反復測定の分散分析（分割区画）の平方和に一致する．
# 被験者間の項が切片のときは被験者内の効果 W の主効果，W が空（被験者の平均）のときは被験者間の効果になる．
#
# design.md 2.1: 原版のコードは使わず，この方法で書いた．数値は原版と照らす（tests/testthat/test-anova-core.R）．

# 被験者内のセルの並び（前の要因ほど遅く変わる）
.asn_within_cells <- function(within_levels) {
  if (length(within_levels) == 0) {
    return(data.frame(row.names = 1L))
  }
  g <- expand.grid(rev(within_levels), KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  g[, rev(seq_along(within_levels)), drop = FALSE]
}

# k 水準の要因の正規直交の対比（k × (k - 1)．各列の和はゼロ）
.asn_orthonormal_contrasts <- function(k) {
  h <- stats::contr.helmert(k)
  sweep(h, 2, sqrt(colSums(h^2)), "/")
}

# 被験者内の効果 W（被験者内の要因の名前の部分集合）の対比行列（セル数 × df_W）
.asn_within_contrast <- function(within_levels, effect) {
  if (length(within_levels) == 0) {
    return(matrix(1, 1, 1))
  }
  mats <- lapply(names(within_levels), function(f) {
    k <- length(within_levels[[f]])
    if (f %in% effect) .asn_orthonormal_contrasts(k) else matrix(1 / sqrt(k), k, 1)
  })
  Reduce(kronecker, mats)
}

# 要因の名前の集合のすべての部分集合（空集合を含む．次数の低い順・設計の順）
.asn_subsets <- function(x) {
  out <- list(character(0))
  for (m in seq_along(x)) {
    out <- c(out, utils::combn(x, m, simplify = FALSE))
  }
  out
}

# long のデータを被験者 × 被験者内のセルの行列にする
.asn_long_to_matrix <- function(data, id, dv, between, within_levels) {
  cells <- .asn_within_cells(within_levels)
  ids <- unique(as.character(data[[id]]))
  if (length(within_levels) == 0) {
    key_data <- rep("", nrow(data))
    key_cells <- ""
  } else {
    key_data <- do.call(paste, c(lapply(names(within_levels), function(f) as.character(data[[f]])), sep = "\r"))
    key_cells <- do.call(paste, c(lapply(names(within_levels), function(f) cells[[f]]), sep = "\r"))
  }
  Y <- matrix(NA_real_, length(ids), length(key_cells))
  r <- match(as.character(data[[id]]), ids)
  c <- match(key_data, key_cells)
  Y[cbind(r, c)] <- data[[dv]]
  if (anyNA(Y)) {
    # 被験者内の条件の値が欠けている被験者がある（入力の検証で除いておくべきもの）
    stop("Some participants have missing values in within-subject conditions.", call. = FALSE)
  }
  first <- match(ids, as.character(data[[id]]))
  bdat <- data[first, between, drop = FALSE]
  for (f in between) bdat[[f]] <- factor(bdat[[f]], levels = unique(as.character(data[[f]])))
  list(Y = Y, between = bdat, ids = ids)
}

#' 分散分析の本体（内部関数）
#'
#' @param data long のデータ（被験者と被験者内の条件の組が 1 行ずつ．欠損なし）
#' @param id,dv 被験者の ID と従属変数の列名
#' @param between 被験者間の要因の列名（設計の順）
#' @param within_levels 被験者内の要因の水準（名前つきのリスト．設計の順）
#' @return 分散分析の表（tibble）．効果の行と誤差の行を持つ
#' @noRd
.asn_anova_core <- function(data, id, dv, between = character(0), within_levels = list()) {
  m <- .asn_long_to_matrix(data, id, dv, between, within_levels)
  Y <- m$Y
  n <- nrow(Y)

  # 被験者間の計画行列（和がゼロの対比．交互作用まですべて）
  if (length(between) == 0) {
    X <- matrix(1, n, 1)
    assign <- 0L
    term_labels <- character(0)
  } else {
    fml <- stats::as.formula(paste("~", paste(between, collapse = " * ")))
    contr <- stats::setNames(rep(list("contr.sum"), length(between)), between)
    X <- stats::model.matrix(fml, data = m$between, contrasts.arg = contr)
    assign <- attr(X, "assign")
    term_labels <- attr(stats::terms(fml), "term.labels")
  }
  qx <- qr(X)
  if (qx$rank < ncol(X)) {
    # 被験者間の計画行列の階数が足りない（人数 0 のセルがある可能性）
    stop("The between-subjects design matrix is rank deficient (some cells may be empty).", call. = FALSE)
  }
  XtX_inv <- chol2inv(qr.R(qx))[order(qx$pivot), order(qx$pivot), drop = FALSE]
  df_err <- n - ncol(X)

  rows <- list()
  # 被験者内の効果 W ごとに（空 = 被験者の平均）
  for (W in .asn_subsets(names(within_levels))) {
    C <- .asn_within_contrast(within_levels, W)
    Z <- Y %*% C
    df_w <- ncol(C)
    B <- qr.coef(qx, Z)
    E <- crossprod(qr.resid(qx, Z))
    ss_err <- sum(diag(E))
    w_label <- paste(W, collapse = ":")
    terms_here <- c("(Intercept)", term_labels)
    for (k in seq_along(terms_here)) {
      t_lab <- terms_here[k]
      if (t_lab == "(Intercept)" && length(W) == 0) next
      cols <- which(assign == (k - 1L))
      Bt <- B[cols, , drop = FALSE]
      V <- XtX_inv[cols, cols, drop = FALSE]
      H <- crossprod(Bt, solve(V, Bt))
      ss <- sum(diag(H))
      eff <- paste(c(if (t_lab != "(Intercept)") strsplit(t_lab, ":")[[1]], W), collapse = ":")
      rows[[length(rows) + 1L]] <- data.frame(
        effect = eff, type = "effect", error_term = paste0("s", if (nzchar(w_label)) paste0(":", w_label)),
        ss = ss, df = length(cols) * df_w, stringsAsFactors = FALSE
      )
    }
    rows[[length(rows) + 1L]] <- data.frame(
      effect = paste0("s", if (nzchar(w_label)) paste0(":", w_label)), type = "error",
      error_term = NA_character_, ss = ss_err, df = df_err * df_w, stringsAsFactors = FALSE
    )
  }
  tab <- do.call(rbind, rows)

  # F・p
  err <- tab[tab$type == "error", c("effect", "ss", "df")]
  i <- match(tab$error_term, err$effect)
  tab$ss_error <- err$ss[i]
  tab$df_error <- err$df[i]
  tab$f <- (tab$ss / tab$df) / (tab$ss_error / tab$df_error)
  tab$p <- stats::pf(tab$f, tab$df, tab$df_error, lower.tail = FALSE)

  # 効果量（被験者間の要因はすべて操作した要因とみなす．測定した要因の一般化 η² は後で足す）
  # η² の分母は，表のすべての行（効果と誤差）の平方和の合計とする．人数がそろう計画では全体の平方和に
  # 等しい．そろわないとタイプ III の平方和の合計は全体の平方和と一致しないが，原版はこの合計を分母に
  # している（2026-11-14 原版の出力で確認）ので，それに合わせる．
  ss_total <- sum(tab$ss)
  # 一般化 η² の分母に入る誤差: 被験者に関わる変動（被験者間の誤差と被験者内の各誤差）のすべて
  ss_err_all <- sum(tab$ss[tab$type == "error"])
  eff <- tab$type == "effect"
  tab$eta2 <- ifelse(eff, tab$ss / ss_total, NA_real_)
  tab$peta2 <- ifelse(eff, tab$ss / (tab$ss + tab$ss_error), NA_real_)
  tab$geta2 <- ifelse(eff, tab$ss / (tab$ss + ss_err_all), NA_real_)

  tibble::as_tibble(tab)
}
