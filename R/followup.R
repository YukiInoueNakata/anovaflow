# 下位検定を自動で進める
#
# - 全体の分析で p < post_alpha の効果は，すべて下位検定の対象にする．
#   - 主効果: 水準が 3 以上なら多重比較．2 水準なら何もしない．
#   - 2 要因以上の交互作用: 含まれる要因のそれぞれについて，その水準ごとにデータを分け，残りの交互作用
#     （2 要因なら単純主効果）を検定する（.anovaflow_simple_effects）．p < post_alpha なら同じことを繰り返し，
#     1 要因まで下りたら，水準が 3 以上なら多重比較をする．
# - 分解のどの段でも，計画の型と誤差は最初の全体の計画で決める（context）．
# - 3 要因以上では，同じ検定に別の道で着くことがある（C = c1 → B = b1 と B = b1 → C = c1）．データも誤差も
#   同じなので，同じ ID の結果は 1 行にまとめ，着いた道の数を n_paths に残す．
# - 結果は，単純主効果・高次の分解の表（simple）と多重比較の表（mc）に分け，到達元の全体の効果（source）と
#   ID（3.2）の列でつなぐ．固定した条件は at（名前つきの文字列．設計の順）に持つ．

# ID の中で区切りに使う文字と % を，% と 16 進の 2 桁（大文字）に書き換える
.anovaflow_id_escape <- function(x) {
  x <- as.character(x)
  chars <- c("%", "/", "@", "=", ",", ":", "-", "*")
  for (ch in chars) {
    x <- gsub(ch, sprintf("%%%02X", utf8ToInt(ch)), x, fixed = TRUE)
  }
  x
}

# ID を組み立てる．effect は要因名の文字列ベクトル（設計の順），at は名前つきの文字列（設計の順）
.anovaflow_make_id <- function(kind, effect, at = character(0), pair = NULL) {
  id <- paste0(kind, "/", paste(.anovaflow_id_escape(effect), collapse = ":"))
  if (length(at) > 0) {
    id <- paste0(id, "@", paste(.anovaflow_id_escape(names(at)), .anovaflow_id_escape(at), sep = "=", collapse = ","))
  }
  if (!is.null(pair)) {
    id <- paste0(id, "/", paste(.anovaflow_id_escape(pair), collapse = "-"))
  }
  id
}

# effect_id（"b1.2|w1"）から要因名（設計の順: 被験者間，被験者内）
.anovaflow_factors_of <- function(effect_id, between, within_names) {
  parts <- strsplit(sub("^b", "", effect_id), "|w", fixed = TRUE)[[1]]
  num <- function(x) if (length(x) == 0 || is.na(x) || x == "") integer(0) else as.integer(strsplit(x, ".", fixed = TRUE)[[1]])
  c(between[num(parts[1])], within_names[num(if (length(parts) > 1) parts[2] else "")])
}

#' 下位検定を自動で進める（内部関数）
#'
#' @inheritParams .anovaflow_anova_core
#' @param post_alpha 下位検定に進む基準（p < post_alpha）
#' @param method,welch 多重比較の調整の方法と Welch 型（.anovaflow_pairwise）
#' @param error 誤差の取り方（.anovaflow_simple_effects）
#' @param anova_tab 全体の分析の表（NULL なら計算する）．p_corr の列（球面性の補正後の p）があれば，次の段に
#'   進むかはそれで決める
#' @param sphericity,sph_test,sph_alpha 単純主効果・高次の分解での球面性の補正（.anovaflow_simple_effects）．
#'   補正したときは補正後の p（p_corr）で次の段に進むかを決める
#' @return list(simple = 単純主効果・高次の分解の表, mc = 多重比較の表)．どちらも tibble で，source（到達元の
#'   全体の効果），effect（検定・比較した効果．要因名の設計の順を ":" でつないだもの），at（固定した条件．
#'   名前つきの文字列のリスト列），id（3.2 の ID）の列を持つ
#' @noRd
.anovaflow_followup <- function(data, id, dv, between = character(0), within_levels = list(), type = 3,
                          post_alpha = 0.05, method = "shaffer", welch = FALSE,
                          error = c("auto", "subset"), anova_tab = NULL,
                          sphericity = "none", sph_test = "mauchly", sph_alpha = 0.05) {
  error <- match.arg(error)
  data <- as.data.frame(data)
  if (is.null(anova_tab)) {
    anova_tab <- .anovaflow_anova_core(data, id, dv, between, within_levels, type = type)
  }
  ctx <- .anovaflow_decomp_context(data, id, dv, between, within_levels, type = type, need_error = error == "auto")
  design_order <- c(between, names(within_levels))
  n_levels_of <- function(f) length(.anovaflow_factor_levels(data, between, within_levels, f))
  in_order <- function(f) design_order[design_order %in% f]
  sort_at <- function(at) at[order(match(names(at), design_order))]
  sig <- function(p) !is.na(p) & p < post_alpha

  simple_rows <- list()
  mc_rows <- list()
  add_mc <- function(tab, source, effect, at) {
    tab$source <- source
    tab$at <- rep(list(at), nrow(tab))
    tab$group_id <- .anovaflow_make_id("mc", effect, at)
    tab$id <- vapply(seq_len(nrow(tab)), function(k) .anovaflow_make_id("mc", effect, at, c(tab$level1[k], tab$level2[k])), "")
    tab$at_factor <- NULL
    tab$at_level <- NULL
    mc_rows[[length(mc_rows) + 1L]] <<- tab
  }

  # 交互作用 eff を，固定した条件 at のデータ dat で分ける
  descend <- function(dat, eff, at, source) {
    b_cur <- setdiff(between, names(at))
    w_cur <- within_levels[setdiff(names(within_levels), names(at))]
    se <- .anovaflow_simple_effects(dat, id, dv, b_cur, w_cur, eff, type = type, error = error, context = ctx,
                              sphericity = sphericity, sph_test = sph_test, sph_alpha = sph_alpha)
    for (k in seq_len(nrow(se))) {
      fixed <- se$at_factor[k]
      lv <- se$at_level[k]
      new_at <- sort_at(c(at, stats::setNames(lv, fixed)))
      rest <- in_order(setdiff(eff, fixed))
      row <- se[k, ]
      row$target <- NULL
      row$at_factor <- NULL
      row$at_level <- NULL
      row$source <- source
      row$effect <- paste(rest, collapse = ":")
      row$at <- list(new_at)
      row$id <- .anovaflow_make_id("simple", rest, new_at)
      simple_rows[[length(simple_rows) + 1L]] <<- row
      if (row$status != "tested" || !sig(row$p_corr)) next
      if (length(rest) >= 2) {
        sub <- .anovaflow_subset_design(dat, b_cur, w_cur, fixed, lv)
        descend(sub$data, rest, new_at, source)
      } else if (n_levels_of(rest) >= 3) {
        pw <- .anovaflow_simple_pairwise(dat, id, dv, b_cur, w_cur, rest, fixed, lv, method = method, welch = welch,
                                   type = type, error = error, context = ctx)
        add_mc(pw, source, rest, new_at)
      }
    }
  }

  p_main <- if ("p_corr" %in% names(anova_tab)) anova_tab$p_corr else anova_tab$p
  eff_rows <- which(anova_tab$type == "effect" & anova_tab$status == "tested" & sig(p_main))
  for (r in eff_rows) {
    facs <- .anovaflow_factors_of(anova_tab$effect_id[r], between, names(within_levels))
    source <- paste(facs, collapse = ":")
    if (length(facs) == 1) {
      if (n_levels_of(facs) >= 3) {
        pw <- .anovaflow_pairwise(data, id, dv, between, within_levels, facs, method = method, welch = welch)
        add_mc(pw, source, facs, character(0))
      }
    } else {
      descend(data, facs, character(0), source)
    }
  }

  dedupe <- function(rows) {
    if (length(rows) == 0) {
      # 空でも主な列は持つ（列を引いても警告にならないように）
      return(tibble::tibble(source = character(0), effect = character(0), at = list(), id = character(0),
                            group_id = character(0), status = character(0), p = numeric(0), p_corr = numeric(0),
                            p_adj = numeric(0), n_paths = integer(0)))
    }
    tab <- tibble::as_tibble(do.call(rbind, rows))
    n_paths <- as.integer(table(tab$id)[tab$id])
    keep <- !duplicated(tab$id)
    tab <- tab[keep, ]
    tab$n_paths <- n_paths[keep]
    tab
  }
  list(simple = dedupe(simple_rows), mc = dedupe(mc_rows))
}
