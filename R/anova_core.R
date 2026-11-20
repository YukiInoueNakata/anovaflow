# 分散分析の本体（タイプ III・タイプ II の平方和）
#
# 方法: 被験者ごとの被験者内のセルの値を行列 Y（被験者 × セル）にし，被験者内の効果ごとに
# 正規直交の対比行列 C_W で Z = Y C_W に変換する．Z を被験者間の計画行列 X（和がゼロの対比）に
# 回帰する多変量の線形モデルで，被験者間の項 t の仮説の積和行列
#   H = (L B)' (L (X'X)^-1 L')^-1 (L B)
# と誤差の積和行列 E = Z' (I - P_X) Z を求め，そのトレースを平方和とする．
# 正規直交の対比を使うので，トレースは単変量の反復測定の分散分析（分割区画）の平方和に一致する．
# 被験者間の項が切片のときは被験者内の効果 W の主効果，W が空（被験者の平均）のときは被験者間の効果になる．
#
# タイプ II の平方和: 被験者間の項 t について，t を含まない項（と切片）だけのモデルに t を足したときの
# 残差の積和行列のトレースの減り方とする（周辺性の原則．Z の列ごとに回帰した残差の平方和の差）．
# 被験者内の主効果（被験者間の項が切片だけ）は，何も入れないモデルに切片を足したときの減り方
# （重みつきの総平均にもとづく形）になる．誤差の平方和はタイプ III と同じ（全部の項を入れたモデルの残差）．
# 原版の type2 = TRUE と同じ定義であることを 11 の計画で確かめた．
#
# 原版のコードは使わず，この方法で書いた．数値は原版と afex に照らす（tests/testthat/）．
#
# 名前の扱い: 中では要因を番号で扱い，効果は「被験者間の要因の番号の
# 集まり」と「被験者内の要因の番号の集まり」の組で識別する（effect_id・error_id）．要因名は表示の列 effect に
# だけ使う．要因名に空白・`:`・`s` などが含まれても，計算と誤差の対応は崩れない．R の式（formula）も使わない．

# 被験者内のセルの並び（前の要因ほど遅く変わる）
.anovaflow_within_cells <- function(within_levels) {
  if (length(within_levels) == 0) {
    return(data.frame(row.names = 1L))
  }
  g <- expand.grid(rev(unname(within_levels)), KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  g <- g[, rev(seq_along(within_levels)), drop = FALSE]
  names(g) <- paste0("w", seq_along(within_levels))
  g
}

# k 水準の要因の正規直交の対比（k × (k - 1)．各列の和はゼロ）
.anovaflow_orthonormal_contrasts <- function(k) {
  h <- stats::contr.helmert(k)
  sweep(h, 2, sqrt(colSums(h^2)), "/")
}

# 被験者内の効果（被験者内の要因の番号の集まり w_set）の対比行列（セル数 × df）
.anovaflow_within_contrast <- function(n_levels, w_set) {
  if (length(n_levels) == 0) {
    return(matrix(1, 1, 1))
  }
  mats <- lapply(seq_along(n_levels), function(j) {
    k <- n_levels[j]
    if (j %in% w_set) .anovaflow_orthonormal_contrasts(k) else matrix(1 / sqrt(k), k, 1)
  })
  Reduce(kronecker, mats)
}

# 1:m のすべての部分集合（空集合を含む．次数の低い順・番号の順）
.anovaflow_subsets <- function(m) {
  out <- list(integer(0))
  for (r in seq_len(m)) {
    out <- c(out, utils::combn(seq_len(m), r, simplify = FALSE))
  }
  out
}

# 行ごとのクロネッカー積（被験者間の交互作用の列を作る）
.anovaflow_row_kronecker <- function(a, b) {
  out <- matrix(0, nrow(a), ncol(a) * ncol(b))
  k <- 0L
  for (i in seq_len(ncol(a))) {
    for (j in seq_len(ncol(b))) {
      k <- k + 1L
      out[, k] <- a[, i] * b[, j]
    }
  }
  out
}

# long のデータを被験者 × 被験者内のセルの行列にする．構造の誤りはここで止める
.anovaflow_long_to_matrix <- function(data, id, dv, between, within_levels) {
  cells <- .anovaflow_within_cells(within_levels)
  id_chr <- as.character(data[[id]])
  ids <- unique(id_chr)
  wnames <- names(within_levels)
  if (length(wnames) == 0) {
    key_data <- rep("", nrow(data))
    key_cells <- ""
  } else {
    for (j in seq_along(wnames)) {
      bad <- setdiff(unique(as.character(data[[wnames[j]]])), within_levels[[j]])
      if (length(bad) > 0) {
        stop(gettextf("Within-subject factor '%s' has levels not listed in the design: %s",
          wnames[j], paste(bad, collapse = ", ")), call. = FALSE)
      }
    }
    key_data <- do.call(paste, c(lapply(wnames, function(f) as.character(data[[f]])), sep = "\r"))
    key_cells <- do.call(paste, c(as.list(cells), sep = "\r"))
  }
  r <- match(id_chr, ids)
  c <- match(key_data, key_cells)
  if (anyDuplicated(cbind(r, c))) {
    # 同じ被験者・同じ被験者内の条件の行が 2 つ以上ある
    stop("Some participants have more than one row for the same within-subject condition.", call. = FALSE)
  }
  Y <- matrix(NA_real_, length(ids), length(key_cells))
  Y[cbind(r, c)] <- as.numeric(data[[dv]])
  if (anyNA(Y)) {
    # 被験者内の条件の値が欠けている被験者がある（入力の検証で除いておくべきもの）
    stop("Some participants have missing values in within-subject conditions.", call. = FALSE)
  }
  first <- match(ids, id_chr)
  bdat <- lapply(between, function(f) {
    v <- as.character(data[[f]])
    per_id <- tapply(v, id_chr, function(x) length(unique(x)))
    if (any(per_id > 1)) {
      # 1 人の被験者に被験者間の条件が 2 つ以上ある
      stop(gettextf("Between-subjects factor '%s' is not constant within participants.", f), call. = FALSE)
    }
    lv <- .anovaflow_between_levels(data[[f]])
    factor(v[first], levels = lv[lv %in% v[first]])
  })
  list(Y = Y, between = bdat, ids = ids)
}

# 被験者間の要因の水準の順: factor ならその水準の順（データに現れるものだけ），文字列などならデータに現れる順
.anovaflow_between_levels <- function(x) {
  present <- unique(as.character(x[!is.na(x)]))
  if (is.factor(x)) {
    lv <- levels(x)
    return(lv[lv %in% present])
  }
  if (is.numeric(x)) return(as.character(sort(unique(x[!is.na(x)]))))   # 数値の水準は小さい順（3, 1, 2 と出ても 1, 2, 3）
  present
}

# 被験者間のセル（要因の水準の組）を見分ける factor．水準の番号の組で見分けるので，水準名に区切りの文字
# （"." など）が入っても別のセルが合体しない．セルの並びは前の要因ほど遅く変わる
.anovaflow_cell_index <- function(bfac, n) {
  if (length(bfac) == 0) {
    return(factor(rep("all", n)))
  }
  codes <- as.data.frame(lapply(bfac, as.integer))
  key <- do.call(paste, c(codes, sep = "_"))
  ord <- do.call(order, unname(codes))
  factor(key, levels = unique(key[ord]))
}

# 被験者間の計画行列（和がゼロの対比．交互作用まですべて）と，列ごとの項の番号
.anovaflow_between_design <- function(bfac, n) {
  terms <- .anovaflow_subsets(length(bfac))
  codes <- lapply(bfac, function(f) stats::contr.sum(nlevels(f))[as.integer(f), , drop = FALSE])
  blocks <- lapply(terms, function(s) {
    m <- matrix(1, n, 1)
    for (j in s) m <- .anovaflow_row_kronecker(m, codes[[j]])
    m
  })
  list(X = do.call(cbind, blocks), assign = rep(seq_along(terms), vapply(blocks, ncol, 1L)), terms = terms)
}

#' 分散分析の本体（内部関数）
#'
#' @param data long のデータ（被験者と被験者内の条件の組が 1 行ずつ．欠損なし）
#' @param id,dv 被験者の ID と従属変数の列名
#' @param between 被験者間の要因の列名（設計の順）
#' @param within_levels 被験者内の要因の水準（名前つきのリスト．設計の順）
#' @param type 平方和のタイプ（3 か 2．既定は 3）
#' @param measured 測定した要因（操作していない要因．性別や学年など）の名前．被験者間・被験者内の
#'   どちらの要因でもよい．一般化 η² の計算だけに使う（Olejnik & Algina, 2003）
#' @return 分散分析の表（tibble）．効果の行と誤差の行を持つ．effect_id・error_id は中の識別子
#'   （"b1.2|w1" のように被験者間と被験者内の要因の番号）で，effect は表示用の名前
#' @noRd
.anovaflow_anova_core <- function(data, id, dv, between = character(0), within_levels = list(), type = 3,
                            measured = character(0)) {
  if (!(identical(type, 3) || identical(type, 2) || identical(type, 3L) || identical(type, 2L))) {
    stop("'type' must be 2 or 3.", call. = FALSE)
  }
  data <- as.data.frame(data)
  n_levels <- vapply(within_levels, length, 1L)
  measured <- as.character(measured)
  unknown <- setdiff(measured, c(between, names(within_levels)))
  if (length(unknown) > 0) {
    # 計画に無い要因を測定した要因に指定した（原版は黙って無視するが，取り違えに気づけるよう止める）
    stop(gettextf("'measured' names factors not in the design: %s", paste(unknown, collapse = ", ")),
         call. = FALSE)
  }
  meas_b <- which(between %in% measured)
  meas_w <- which(names(within_levels) %in% measured)
  one_level <- c(between[vapply(between, function(f) length(unique(data[[f]])) < 2, TRUE)],
                 names(within_levels)[n_levels < 2])
  if (length(one_level) > 0) {
    # 1 水準の要因は検定できない
    stop(gettextf("Factors must have at least two levels: %s", paste(one_level, collapse = ", ")), call. = FALSE)
  }

  m <- .anovaflow_long_to_matrix(data, id, dv, between, within_levels)
  Y <- m$Y
  n <- nrow(Y)
  des <- .anovaflow_between_design(m$between, n)
  X <- des$X
  qx <- qr(X)
  if (qx$rank < ncol(X)) {
    # 被験者間の計画行列の階数が足りない（人数 0 のセルがある可能性）
    stop("The between-subjects design matrix is rank deficient (some cells may be empty).", call. = FALSE)
  }
  XtX_inv <- chol2inv(qr.R(qx))[order(qx$pivot), order(qx$pivot), drop = FALSE]
  df_err <- n - ncol(X)

  key <- function(b, w) paste0("b", paste(b, collapse = "."), "|w", paste(w, collapse = "."))
  label <- function(b, w) paste(c(between[b], names(within_levels)[w]), collapse = ":")

  # 列 cols だけの被験者間のモデルで Z を回帰したときの残差の平方和（タイプ II で使う）
  rss_of <- function(cols, Z) {
    if (length(cols) == 0) return(sum(Z^2))
    sum(qr.resid(qr(X[, cols, drop = FALSE]), Z)^2)
  }

  rows <- list()
  for (w_set in .anovaflow_subsets(length(within_levels))) {
    C <- .anovaflow_within_contrast(n_levels, w_set)
    Z <- Y %*% C
    df_w <- ncol(C)
    B <- qr.coef(qx, Z)
    ss_err <- sum(qr.resid(qx, Z)^2)
    err_id <- paste0("err|w", paste(w_set, collapse = "."))
    for (k in seq_along(des$terms)) {
      b_set <- des$terms[[k]]
      if (length(b_set) == 0 && length(w_set) == 0) next
      cols <- which(des$assign == k)
      if (type == 3) {
        Bt <- B[cols, , drop = FALSE]
        ss <- sum(Bt * solve(XtX_inv[cols, cols, drop = FALSE], Bt))
      } else {
        # t を含まない項（t 自身を除く）．t が切片でなければ切片も入れる
        keep <- which(vapply(des$terms, function(s) !all(b_set %in% s), TRUE))
        if (length(b_set) > 0) keep <- union(1L, keep)
        red <- which(des$assign %in% keep)
        ss <- rss_of(red, Z) - rss_of(c(red, cols), Z)
      }
      rows[[length(rows) + 1L]] <- data.frame(
        effect = label(b_set, w_set), effect_id = key(b_set, w_set), type = "effect",
        error_id = err_id, ss = ss, df = length(cols) * df_w,
        involves_measured = any(b_set %in% meas_b) || any(w_set %in% meas_w), stringsAsFactors = FALSE
      )
    }
    rows[[length(rows) + 1L]] <- data.frame(
      effect = paste(c("Error", names(within_levels)[w_set]), collapse = ":"), effect_id = err_id,
      type = "error", error_id = NA_character_, ss = ss_err, df = df_err * df_w,
      involves_measured = NA, stringsAsFactors = FALSE
    )
  }
  tab <- do.call(rbind, rows)

  # F・p．残差の自由度が 0 なら検定できない（状態を残し，F・p・効果量は NA）
  err <- tab[tab$type == "error", ]
  i <- match(tab$error_id, err$effect_id)
  tab$ss_error <- err$ss[i]
  tab$df_error <- err$df[i]
  eff <- tab$type == "effect"
  testable <- eff & tab$df_error > 0
  tab$status <- ifelse(!eff, NA_character_, ifelse(testable, "tested", "untestable_no_error_df"))
  tab$f <- ifelse(testable, (tab$ss / tab$df) / (tab$ss_error / tab$df_error), NA_real_)
  tab$p <- ifelse(testable, stats::pf(tab$f, tab$df, tab$df_error, lower.tail = FALSE), NA_real_)

  # 効果量
  # η² の分母は，表のすべての行（効果と誤差）の平方和の合計とする．人数がそろう計画では全体の平方和に
  # 等しい．そろわないとタイプ III の平方和の合計は全体の平方和と一致しないが，原版はこの合計を分母に
  # している（原版の出力で確認）ので，それに合わせる．
  ss_total <- sum(tab$ss)
  # 一般化 η²（Olejnik & Algina, 2003, 式 5）:
  #   SS_effect / (delta SS_effect + sum SS_meas + sum SS_subjects)
  # - SS_subjects: 被験者に関わる変動（被験者間の誤差と被験者内の各誤差）のすべて
  # - SS_meas: 被験者に関わらず，測定した要因を含む効果のすべて
  # - delta: 効果が操作した要因だけからなるなら 1，測定した要因を含むなら 0（その効果は SS_meas に
  #   入っているので 2 度数えない）
  # 測定した要因が無ければ，分母は SS_effect + SS_subjects になる．
  ss_err_all <- sum(tab$ss[!eff])
  ss_meas <- sum(tab$ss[eff & tab$involves_measured])
  delta <- ifelse(eff & !tab$involves_measured, 1, 0)
  tab$eta2 <- ifelse(testable, tab$ss / ss_total, NA_real_)
  tab$peta2 <- ifelse(testable, tab$ss / (tab$ss + tab$ss_error), NA_real_)
  tab$geta2 <- ifelse(testable, tab$ss / (delta * tab$ss + ss_meas + ss_err_all), NA_real_)

  if (anyDuplicated(tab$effect_id)) {
    stop("Internal error: duplicated effect identifiers.", call. = FALSE)
  }
  tibble::as_tibble(tab)
}
