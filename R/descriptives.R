# 記述統計（design.md 3.1・4.1・6）
#
# - セルの記述統計: 全要因の組み合わせごとの n（一意な被験者の数）・M・SD（n - 1 で割る）・SE・95% CI．
# - 周辺の値（要因を省いたもの．主効果の図や表に使う）:
#   - 省く要因が被験者内: 被験者ごとに，省く要因の水準をまたいで平均してから，その被験者の平均で M・SD・SE・CI．
#   - 省く要因が被験者間: M はセルの平均の平均（重みなし），SE = sqrt(sum SE^2) / k，CI の t の自由度は
#     Welch-Satterthwaite の近似 (sum SE^2)^2 / sum(SE^4 / (n - 1))．SD は一つに決まらないので NA．
#   - 両方を省くときは，先に被験者内を被験者ごとに平均してから，被験者間を上のとおり扱う．
# - cin・cind（design.md 4.2．原版の cin・cind と同じ）: 被験者間のセルごとに，被験者の値から本人の平均を引き，
#   セルの総平均を足して正規化する（Cousineau, 2005）．正規化した値の SE に t と Morey (2008) の補正
#   sqrt(m / (m - 1)) を掛けたものが cin の半幅（m は残した被験者内の条件の数）．cind は cin の半幅を sqrt(2) で
#   割る（Baguley, 2012）．被験者内の要因を省いたら，被験者ごとに平均した後に残った条件の数を m とする．
#   省いた被験者間の要因は，セルごとに正規化してから SE と同じ方法で合わせる．m = 1 なら正規化できないので NA．

#' 記述統計（内部関数）
#'
#' @inheritParams .asn_anova_core
#' @param keep 残す要因の名前（設計の順でなくてよい）．NULL ならすべて（セルの記述統計）
#' @param conf 信頼区間の水準
#' @return 残した要因の水準の組ごとの表（tibble）: 要因の列（文字列），n・mean・sd・se・ci_df・ci_lower・ci_upper・
#'   pooled_between（被験者間の要因を省いて合わせたか）
#' @noRd
.asn_descriptives <- function(data, id, dv, between = character(0), within_levels = list(), keep = NULL,
                              conf = 0.95) {
  data <- as.data.frame(data)
  all_f <- c(between, names(within_levels))
  if (is.null(keep)) keep <- all_f
  if (!all(keep %in% all_f)) {
    stop(gettextf("'keep' names factors not in the design: %s", paste(setdiff(keep, all_f), collapse = ", ")),
         call. = FALSE)
  }
  m <- .asn_long_to_matrix(data, id, dv, between, within_levels)
  Y <- m$Y
  n_subj <- nrow(Y)
  # 残す被験者内の要因で，被験者ごとに平均する
  w_keep <- names(within_levels)[names(within_levels) %in% keep]
  wcells <- .asn_within_cells(within_levels)
  if (length(within_levels) == 0) {
    key_w <- rep("", ncol(Y))
  } else {
    key_w <- do.call(paste, c(lapply(names(within_levels), function(f) {
      if (f %in% w_keep) wcells[[match(f, names(within_levels))]] else rep("", nrow(wcells))
    }), sep = "\r"))
  }
  w_groups <- unique(key_w)
  S <- vapply(w_groups, function(k) rowMeans(Y[, key_w == k, drop = FALSE]), numeric(n_subj))
  if (!is.matrix(S)) S <- matrix(S, nrow = n_subj)
  # 残す被験者内の要因の水準（w_groups の順）
  w_levels <- lapply(w_keep, function(f) {
    j <- match(f, names(within_levels))
    vapply(w_groups, function(k) wcells[[j]][match(k, key_w)], "")
  })
  names(w_levels) <- w_keep

  # 被験者間のセル（全部）と，残す被験者間の要因
  b_keep <- between[between %in% keep]
  cell <- .asn_cell_index(m$between, n_subj)
  idx <- split(seq_len(n_subj), cell)
  cell_lv <- lapply(m$between, function(f) vapply(idx, function(i) as.character(f[i[1]]), ""))
  names(cell_lv) <- between
  keep_key <- if (length(b_keep)) do.call(paste, c(cell_lv[b_keep], sep = "\r")) else rep("", length(idx))
  b_groups <- unique(keep_key[order(match(keep_key, unique(keep_key)))])
  pooled_between <- length(setdiff(between, b_keep)) > 0
  tq <- function(df) stats::qt(1 - (1 - conf) / 2, df)
  # 正規化した値（被験者間のセルごと）
  m_w <- ncol(S)
  S_norm <- S
  if (m_w > 1) {
    for (ci in seq_along(idx)) {
      i <- idx[[ci]]
      S_norm[i, ] <- S[i, , drop = FALSE] - rowMeans(S[i, , drop = FALSE]) + mean(S[i, ])
    }
  }

  rows <- list()
  for (bg in b_groups) {
    cells_in <- which(keep_key == bg)
    for (wg in seq_along(w_groups)) {
      st <- t(vapply(cells_in, function(ci) {
        y <- S[idx[[ci]], wg]
        n <- length(y)
        s <- if (n > 1) stats::sd(y) else NA_real_
        sn <- if (n > 1) stats::sd(S_norm[idx[[ci]], wg]) else NA_real_
        c(n, mean(y), s, s / sqrt(n), sn / sqrt(n))
      }, numeric(5)))
      if (!pooled_between) {
        n <- st[1, 1]
        mu <- st[1, 2]
        sd <- st[1, 3]
        se <- st[1, 4]
        se_n <- st[1, 5]
        df <- n - 1
      } else {
        k <- nrow(st)
        n <- sum(st[, 1])
        mu <- mean(st[, 2])
        sd <- NA_real_
        se <- sqrt(sum(st[, 4]^2)) / k
        se_n <- sqrt(sum(st[, 5]^2)) / k
        df <- sum(st[, 4]^2)^2 / sum(st[, 4]^4 / (st[, 1] - 1))
      }
      half <- if (is.finite(df) && df > 0) tq(df) * se else NA_real_
      half_n <- if (m_w > 1 && is.finite(df) && df > 0) tq(df) * se_n * sqrt(m_w / (m_w - 1)) else NA_real_
      lv <- c(vapply(b_keep, function(f) cell_lv[[f]][cells_in[1]], ""),
              vapply(w_keep, function(f) w_levels[[f]][wg], ""))
      rows[[length(rows) + 1L]] <- c(as.list(lv), list(n = n, mean = mu, sd = sd, se = se, ci_df = df,
                                                       ci_lower = mu - half, ci_upper = mu + half,
                                                       cin_lower = mu - half_n, cin_upper = mu + half_n,
                                                       cind_lower = mu - half_n / sqrt(2),
                                                       cind_upper = mu + half_n / sqrt(2)))
    }
  }
  out <- tibble::as_tibble(do.call(rbind.data.frame, c(rows, stringsAsFactors = FALSE)))
  # 要因の列を設計の順に並べる
  f_cols <- all_f[all_f %in% keep]
  out <- out[, c(f_cols, "n", "mean", "sd", "se", "ci_df", "ci_lower", "ci_upper", "cin_lower", "cin_upper",
                 "cind_lower", "cind_upper")]
  out$n <- as.integer(out$n)
  out$pooled_between <- pooled_between
  out
}
