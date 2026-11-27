# 球面性の検定とイプシロン
#
# 根拠:
# - GG のイプシロン: Greenhouse & Geisser (1959)．Huynh & Feldt (1976) の式 (3)．被験者内の効果の
#   正規直交の対比で変換した積和行列 E（被験者間の群でプールしたもの．p × p）について
#   eps_GG = tr(E)^2 / (p tr(E^2))．
# - HF のイプシロン: Huynh & Feldt (1976) の分割区画の計画の式を，Lecoutre (1991) が直したもの．
#   eps_HF = ((nu_e + 1) p eps_GG - 2) / (p (nu_e - p eps_GG))（nu_e は誤差の自由度 = N - G）．
#   Lecoutre の原典はまだ読めていないので，Chi, Gribbin, Lamers, Gregory, & Muller (2012) の
#   2.1 節に引かれた式（孫引き）による．原典を読めたら照らし直す．
# - CM のイプシロン: Chi et al. (2012) の eps_D2．nu_a = (nu_e - 1) + nu_e (nu_e - 1) / 2 として
#   eps_HF (nu_a - 2)(nu_a - 4) / nu_a^2．
# - LB: 1 / p．
# - Mendoza (1980) の多標本の球面性検定: 式 (3) の lambda* と式 (10) の m で
#   -2 m ln lambda* を自由度 q p (p + 1) / 2 - 1 のカイ二乗で近似する（q は群の数）．
#   群が 1 つなら Mauchly (1940) の検定になる．A_g は論文どおり群の平均からの偏差の積和行列
#   （(N_g - 1) × 共分散行列）．照合の参照は群の行列に N_g × 共分散行列を使っているので，
#   群の人数がそろわない多群の計画では値が違う（人数がそろえば倍率が打ち消し合って一致する）．
#   論文の式 (3) に従う．
# - Mauchly (1940) の検定: 群でプールした E について W = |E| / (tr(E) / p)^p，
#   Mendoza の式で q = 1，n = nu_e としたもの．
#
# 表に出すイプシロンは，照合の参照に合わせて HF と CM を 1 で頭打ちにしない値（hf・cm）とする．
# 自由度の補正に使うときは 1 で頭打ちにする（Huynh & Feldt, 1976; Chi et al., 2012）．

# Mendoza (1980) の検定統計量．A_list は群ごとの積和行列（p × p）
.anovaflow_mendoza <- function(A_list) {
  p <- ncol(A_list[[1]])
  q <- length(A_list)
  n_g <- vapply(A_list, function(a) attr(a, "n_g"), 1)
  n <- sum(n_g)
  A <- Reduce(`+`, A_list)
  tr_A <- sum(diag(A))
  logdet_g <- vapply(A_list, function(a) {
    d <- determinant(a, logarithm = TRUE)
    if (d$sign <= 0) -Inf else as.numeric(d$modulus)
  }, 1)
  df <- q * p * (p + 1) / 2 - 1
  # 人数が足りないときは検定できない（NA）．
  # - 群の積和行列 A_g は n_g = N_g - 1 < p なら必ず退化し，|A_g| = 0 で lambda* が 0 になる．
  #   そこで群の人数が自由度 p 以下（N_g <= p）の群が 1 つでもあれば NA にする．
  #   照合の参照は min(N_g) < p で NA にするので，N_g = p のとき照合の参照は p = 0 を出すが，ここでは NA になる
  # - プールした積和行列が退化しているときも NA．
  pooled_ok <- determinant(A, logarithm = TRUE)$sign > 0
  if (!is.finite(tr_A) || tr_A <= 0 || any(n_g < p) || !pooled_ok) {
    return(c(lambda = NA_real_, chi = NA_real_, df = df, p = NA_real_, log_lambda = NA_real_))
  }
  log_lambda <- (n * p / 2) * log(n) + sum((n_g / 2) * logdet_g) - sum((n_g * p / 2) * log(n_g)) -
    (n * p / 2) * log(tr_A / p)
  if (df == 0) {
    # 群が 1 つで p = 1: 検定するものがない（lambda* = 1．照合の参照もカイ二乗 0・p は NA）
    return(c(lambda = exp(log_lambda), chi = 0, df = 0, p = NA_real_, log_lambda = log_lambda))
  }
  one_minus_m <- ((n * p^2 * (p + 1) * (2 * p + 1) - 2 * n * p^2) * sum(1 / n_g) - 4) /
    (6 * n * p * (q * p * (p + 1) - 2))
  m <- 1 - one_minus_m
  chi <- -2 * m * log_lambda
  pval <- if (is.na(chi)) NA_real_ else if (is.finite(chi)) stats::pchisq(chi, df, lower.tail = FALSE) else if (chi > 0) 0 else NA_real_
  c(lambda = exp(log_lambda), chi = chi, df = df, p = pval, log_lambda = log_lambda)
}

# GG・HF・CM・LB のイプシロン（E はプールした積和行列，nu_e は誤差の自由度）
.anovaflow_epsilons <- function(E, nu_e) {
  p <- ncol(E)
  if (p == 1) {
    return(c(lb = 1, gg = 1, hf = 1, cm = 1))
  }
  gg <- sum(diag(E))^2 / (p * sum(E * E))
  hf <- ((nu_e + 1) * p * gg - 2) / (p * (nu_e - p * gg))
  nu_a <- (nu_e - 1) + nu_e * (nu_e - 1) / 2
  cm <- max(1 / p, hf * (nu_a - 2) * (nu_a - 4) / nu_a^2)
  c(lb = 1 / p, gg = gg, hf = hf, cm = cm)
}

#' 球面性の検定とイプシロン（内部関数）
#'
#' @inheritParams .anovaflow_anova_core
#' @param test "mendoza"（多標本．既定）か "mauchly"
#' @return 被験者内の効果ごとの表（tibble）．effect_id は .anovaflow_anova_core の誤差の識別子と同じ形
#'   （"err|w1.2"）で，被験者内の効果を指す．"global" の行は被験者内のすべてのセルをまとめたもの
#' @noRd
.anovaflow_sphericity <- function(data, id, dv, between = character(0), within_levels = list(),
                            test = c("mauchly", "mendoza")) {
  test <- match.arg(test)
  data <- as.data.frame(data)
  if (length(within_levels) == 0) {
    return(NULL)
  }
  n_levels <- vapply(within_levels, length, 1L)
  m <- .anovaflow_long_to_matrix(data, id, dv, between, within_levels)
  Y <- m$Y
  n <- nrow(Y)
  des <- .anovaflow_between_design(m$between, n)
  qx <- qr(des$X)
  nu_e <- n - ncol(des$X)
  group <- .anovaflow_cell_index(m$between, n)

  one <- function(C, label, eff_id) {
    R <- qr.resid(qx, Y %*% C)
    E <- crossprod(R)
    eps <- .anovaflow_epsilons(E, nu_e)
    if (test == "mendoza") {
      A_list <- lapply(split(seq_len(n), group), function(i) {
        a <- crossprod(R[i, , drop = FALSE])
        attr(a, "n_g") <- length(i) - 1
        a
      })
      st <- .anovaflow_mendoza(A_list)
    } else {
      attr(E, "n_g") <- nu_e
      st <- .anovaflow_mendoza(list(E))
      # Mauchly の W = lambda^(2 / nu_e)．lambda は人数が多いと 0 に丸められるので，対数のまま戻す（レビュー #5）
      st["lambda"] <- if (is.na(st["log_lambda"])) NA_real_ else exp(2 * st[["log_lambda"]] / nu_e)
      p_dim <- ncol(C)
      if (p_dim == 1) {
        st[c("chi", "df", "p")] <- c(0, 0, NA_real_)
      } else if (is.finite(st[["chi"]])) {
        # 2 次の項 omega_2 による補正（Anderson の漸近展開．R の stats::mauchly.test は 1 か所（3 * p）で変換前の
        # 列の数を使うので，次元が 3 以上だと p がわずかに違う．こちらは式どおりで，照合の参照とも一致する）．
        # p = 2 では 0 になる
        rho <- 1 - (2 * p_dim^2 + p_dim + 2) / (6 * p_dim * nu_e)
        w2 <- (p_dim + 2) * (p_dim - 1) * (p_dim - 2) * (2 * p_dim^3 + 6 * p_dim^2 + 3 * p_dim + 2) /
          (288 * (nu_e * p_dim * rho)^2)
        pr1 <- stats::pchisq(st[["chi"]], st[["df"]], lower.tail = FALSE)
        pr2 <- stats::pchisq(st[["chi"]], st[["df"]] + 4, lower.tail = FALSE)
        st["p"] <- pr1 + w2 * (pr2 - pr1)
      }
    }
    data.frame(effect = label, effect_id = eff_id, test = test,
               statistic = unname(st["lambda"]), chi = unname(st["chi"]), df = unname(st["df"]),
               p = unname(st["p"]), lb = eps[["lb"]], gg = eps[["gg"]], hf = eps[["hf"]], cm = eps[["cm"]],
               stringsAsFactors = FALSE)
  }

  rows <- list()
  w_sets <- .anovaflow_subsets(length(within_levels))[-1]
  if (length(within_levels) >= 2) {
    C_all <- do.call(cbind, lapply(w_sets, function(w) .anovaflow_within_contrast(n_levels, w)))
    rows[[1]] <- one(C_all, "Global", "global")
  }
  for (w in w_sets) {
    rows[[length(rows) + 1L]] <- one(.anovaflow_within_contrast(n_levels, w),
                                     paste(names(within_levels)[w], collapse = ":"),
                                     paste0("err|w", paste(w, collapse = ".")))
  }
  tibble::as_tibble(do.call(rbind, rows))
}

# 補正に使うイプシロンを選ぶ（ベクトルで）．
# - "none": 補正しない
# - "gg"・"hf"・"cm"・"lb": そのイプシロン（1 で頭打ち）
# - "auto_gg": 球面性検定が p < sph_alpha の効果だけ GG．検定の p が得られないが GG が得られるときは，安全側に
#   倒して GG で補正する（note = "sphericity_test_unavailable"）
# イプシロンが得られないときは補正せず，note = "epsilon_unavailable" を付ける
# 戻り値: list(eps = 使うイプシロン, used = 使った方法, note = 注記)
.anovaflow_choose_epsilon <- function(method, sph_p, lb, gg, hf, cm, sph_alpha = 0.05) {
  n <- length(gg)
  eps <- rep(1, n)
  used <- rep("none", n)
  note <- rep(NA_character_, n)
  if (method == "none") {
    return(list(eps = eps, used = used, note = note))
  }
  if (method == "auto_gg") {
    target <- "gg"
    want <- !is.na(sph_p) & sph_p < sph_alpha
    no_test <- is.na(sph_p) & !is.na(gg) & gg < 1
    note[no_test] <- "sphericity_test_unavailable"
    want <- want | no_test
  } else {
    target <- method
    want <- rep(TRUE, n)
  }
  val <- switch(target, gg = gg, hf = hf, cm = cm, lb = lb)
  ok <- want & !is.na(val)
  eps[ok] <- pmin(1, val[ok])
  used[ok] <- target
  note[want & is.na(val)] <- "epsilon_unavailable"
  list(eps = eps, used = used, note = note)
}

#' イプシロンで自由度と p を補正する（内部関数）
#'
#' @param tab .anovaflow_anova_core の表
#' @param sph .anovaflow_sphericity の表
#' @param method "none"・"gg"・"hf"・"cm"・"lb"・"auto_gg"（.anovaflow_choose_epsilon）
#' @param sph_alpha "auto_gg" の判定の基準
#' @return tab に epsilon_method・epsilon・df_corr・df_error_corr・p_corr を足したもの．
#'   イプシロンは 1 で頭打ちにして使う（Huynh & Feldt, 1976; Chi et al., 2012）．
#'   被験者間の効果と誤差の行は補正しない（epsilon = 1）
#' @noRd
.anovaflow_apply_epsilon <- function(tab, sph, method = c("none", "gg", "hf", "cm", "lb", "auto_gg"), sph_alpha = 0.05) {
  method <- match.arg(method)
  eps <- rep(1, nrow(tab))
  used <- rep("none", nrow(tab))
  note <- rep(NA_character_, nrow(tab))
  if (method != "none" && !is.null(sph)) {
    i <- match(tab$error_id, sph$effect_id)
    hit <- which(tab$type == "effect" & !is.na(i))
    ch <- .anovaflow_choose_epsilon(method, sph$p[i[hit]], sph$lb[i[hit]], sph$gg[i[hit]], sph$hf[i[hit]],
                              sph$cm[i[hit]], sph_alpha = sph_alpha)
    eps[hit] <- ch$eps
    used[hit] <- ch$used
    note[hit] <- ch$note
  }
  tab$epsilon_method <- ifelse(tab$type == "effect", used, NA_character_)
  tab$epsilon_note <- ifelse(tab$type == "effect", note, NA_character_)
  tab$epsilon <- ifelse(tab$type == "effect", eps, NA_real_)
  tab$df_corr <- ifelse(tab$type == "effect", tab$df * eps, NA_real_)
  tab$df_error_corr <- ifelse(tab$type == "effect", tab$df_error * eps, NA_real_)
  tab$p_corr <- ifelse(tab$type == "effect" & !is.na(tab$f),
                       stats::pf(tab$f, tab$df_corr, tab$df_error_corr, lower.tail = FALSE), NA_real_)
  tab
}
