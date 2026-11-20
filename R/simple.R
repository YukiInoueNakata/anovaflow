# 単純主効果と高次の交互作用の分解
#
# m 要因の交互作用を，含まれる要因のそれぞれについて，その水準ごとにデータを分け，残りの (m - 1) 要因の
# 交互作用を検定する．m = 2 なら単純主効果，m >= 3 なら単純交互作用．
# m >= 3 の分解は原版に自動の処理が無いので，このパッケージで決めた規則による（原版との照合は無い）．
#
# 方法（原版の出力と照らして確かめた）:
# - 交互作用 X:Y の「Y = y での X の単純主効果」は，Y = y のデータだけを取り出し，Y を除いた残りの要因を
#   すべてモデルに残して分散分析をし直したときの X の主効果の平方和と自由度とする．
# - 誤差:
#   - 全体の計画が被験者間の要因だけ: 全体の分析の誤差（平方和と自由度）を使う．
#   - 全体の計画が被験者内の要因を含む: 取り出したデータで分析し直したときの X の誤差を使う．
#   error = "subset" なら，いつも取り出したデータの誤差を使う（原版の anovatan() の形）．
# - 偏 η² は，平方和 / (平方和 + 使った誤差の平方和)．
# - 中の多重比較は，取り出したデータで主効果の多重比較（.anovaflow_pairwise）と同じ計算をする．
#   全体の計画が被験者間だけで合算の統計量のときは，誤差を全体の分析の誤差に差し替える．
#   Welch 型は取り出したデータのセルごとの分散を使う．
# - 分解を何段も続けるときも，計画の型は最初の全体の計画で 1 回だけ判定し，被験者間だけなら最初の全体の
#   分析の誤差を使う．そのため，最初の計画から作った文脈（context）を次の段に渡す

# 分解の文脈: 最初の全体の計画が被験者間だけか，その全体の分析の誤差（被験者間だけのとき）
.anovaflow_decomp_context <- function(data, id, dv, between = character(0), within_levels = list(), type = 3,
                                need_error = TRUE) {
  between_only <- length(within_levels) == 0
  overall_error <- NULL
  # 全体の分析の誤差が要るのは，被験者間だけの計画で error = "auto" のときだけ
  if (between_only && need_error) {
    full <- .anovaflow_anova_core(data, id, dv, between, within_levels, type = type)
    overall_error <- c(ss = full$ss[full$type == "error"], df = full$df[full$type == "error"])
  }
  list(between_only = between_only, overall_error = overall_error)
}

# 取り出したデータで残りの計画が分析できないときの理由（できれば NULL）．
# 被験者間の要因の水準が 1 つしか残らない，またはセルが空になる
.anovaflow_subset_problem <- function(sub) {
  if (length(sub$between) == 0) {
    return(NULL)
  }
  d <- sub$data
  n_lev <- vapply(sub$between, function(f) length(unique(as.character(d[[f]][!is.na(d[[f]])]))), 1L)
  if (any(n_lev < 2)) {
    return(sprintf("factor with one level after subsetting: %s", paste(sub$between[n_lev < 2], collapse = ", ")))
  }
  combos <- unique(d[sub$between])
  if (nrow(combos) < prod(n_lev)) {
    return("empty between-subjects cell after subsetting")
  }
  NULL
}

# 要因 factor を水準 level に固定したデータと，残りの計画（factor が NA の行は除く．レビュー #9）
.anovaflow_subset_design <- function(data, between, within_levels, factor, level) {
  data <- as.data.frame(data)
  x <- data[[factor]]
  keep <- !is.na(x) & as.character(x) == level
  if (!any(keep)) {
    stop(gettextf("Level '%s' of factor '%s' has no data.", level, factor), call. = FALSE)
  }
  list(data = data[keep, , drop = FALSE],
       between = setdiff(between, factor),
       within_levels = within_levels[setdiff(names(within_levels), factor)])
}

# 要因の水準（被験者間は .anovaflow_between_levels の順，被験者内は設計の順）
.anovaflow_factor_levels <- function(data, between, within_levels, factor) {
  if (factor %in% names(within_levels)) {
    return(within_levels[[factor]])
  }
  .anovaflow_between_levels(as.data.frame(data)[[factor]])
}

#' 単純主効果・単純交互作用の検定（内部関数）
#'
#' @inheritParams .anovaflow_anova_core
#' @param effect 交互作用に含まれる要因の名前（2 つ以上）
#' @param error "auto"（既定の規則）か "subset"（いつも取り出したデータの誤差）
#' @param sphericity 補正の方法（.anovaflow_choose_epsilon）．被験者内の要因を含む効果で，分けたデータで計算し直した
#'   球面性検定とイプシロンを使う（原版も分けたデータで計算し直す）
#' @param sph_test 球面性検定の種類（"mauchly" か "mendoza"）
#' @param sph_alpha sphericity = "auto_gg" の判定の基準
#' @param context 分解の文脈（.anovaflow_decomp_context）．分解を何段も続けるとき，最初の全体の計画から作ったものを
#'   渡す．NULL なら data を最初の全体の計画とみなして作る
#' @return 行ごとの表（tibble）．target（検定する効果．"A" や "A:B"），at_factor・at_level（固定した要因と水準），
#'   ss・df・ss_error・df_error・error_source（"overall" か "subset"）・f・p・peta2・status・note
#'   （status が "untestable_design" のときの理由）．球面性の列 sph_statistic・sph_chi・sph_df・sph_p・eps_lb・
#'   eps_gg・eps_hf・eps_cm と，補正の列 epsilon_method・epsilon・epsilon_note・df_corr・df_error_corr・p_corr
#' @noRd
.anovaflow_simple_effects <- function(data, id, dv, between = character(0), within_levels = list(), effect,
                                type = 3, error = c("auto", "subset"), context = NULL,
                                sphericity = c("none", "gg", "hf", "cm", "lb", "auto_gg"),
                                sph_test = c("mauchly", "mendoza"), sph_alpha = 0.05) {
  error <- match.arg(error)
  sphericity <- match.arg(sphericity)
  sph_test <- match.arg(sph_test)
  if (length(effect) < 2 || anyDuplicated(effect) || !all(effect %in% c(between, names(within_levels)))) {
    stop("'effect' must name two or more distinct factors in the design.", call. = FALSE)
  }
  if (is.null(context)) {
    context <- .anovaflow_decomp_context(data, id, dv, between, within_levels, type = type,
                                   need_error = error == "auto")
  }
  use_overall <- context$between_only && error == "auto"
  src <- if (use_overall) "overall" else "subset"
  rows <- list()
  # 固定する要因は後ろから（2 要因なら「B の水準ごとの A」，「A の水準ごとの B」の順．原版と同じ）
  for (fixed in rev(effect)) {
    rest <- setdiff(effect, fixed)
    for (lv in .anovaflow_factor_levels(data, between, within_levels, fixed)) {
      sub <- .anovaflow_subset_design(data, between, within_levels, fixed, lv)
      # 取り出したデータの分析での効果の名前（被験者間の要因が先，被験者内の要因が後．それぞれ設計の順）
      b_rest <- intersect(sub$between, rest)
      w_rest <- intersect(names(sub$within_levels), rest)
      target <- paste(c(b_rest, w_rest), collapse = ":")
      problem <- .anovaflow_subset_problem(sub)
      if (!is.null(problem)) {
        # この枝は分析できない．状態と理由を残して続ける
        rows[[length(rows) + 1L]] <- data.frame(
          target = target, at_factor = fixed, at_level = lv, ss = NA_real_, df = NA_real_,
          ss_error = NA_real_, df_error = NA_real_, error_source = src, status = "untestable_design",
          note = problem, sph_statistic = NA_real_, sph_chi = NA_real_, sph_df = NA_real_, sph_p = NA_real_,
          eps_lb = NA_real_, eps_gg = NA_real_, eps_hf = NA_real_, eps_cm = NA_real_, stringsAsFactors = FALSE)
        next
      }
      core <- .anovaflow_anova_core(sub$data, id, dv, sub$between, sub$within_levels, type = type)
      # 行は要因の番号の識別子で探す（表示名は要因名にコロンがあると重なる．レビュー #4）
      key <- paste0("b", paste(match(b_rest, sub$between), collapse = "."),
                    "|w", paste(match(w_rest, names(sub$within_levels)), collapse = "."))
      r <- core[core$type == "effect" & core$effect_id == key, ]
      if (nrow(r) != 1) {
        stop("Internal error: simple effect row not found.", call. = FALSE)
      }
      if (use_overall) {
        ss_e <- context$overall_error[["ss"]]
        df_e <- context$overall_error[["df"]]
      } else {
        ss_e <- r$ss_error
        df_e <- r$df_error
      }
      # 被験者内の要因を含む効果: 分けたデータで球面性を計算し直す（誤差も分けたデータのもの）
      sph_row <- rep(NA_real_, 8)
      if (length(w_rest) > 0 && !use_overall) {
        sph <- .anovaflow_sphericity(sub$data, id, dv, sub$between, sub$within_levels, test = sph_test)
        j <- match(r$error_id, sph$effect_id)
        if (!is.na(j)) {
          sph_row <- unlist(sph[j, c("statistic", "chi", "df", "p", "lb", "gg", "hf", "cm")])
        }
      }
      rows[[length(rows) + 1L]] <- data.frame(
        target = target, at_factor = fixed, at_level = lv, ss = r$ss, df = r$df,
        ss_error = ss_e, df_error = df_e, error_source = src,
        status = if (df_e > 0) "tested" else "untestable_no_error_df", note = NA_character_,
        sph_statistic = sph_row[[1]], sph_chi = sph_row[[2]], sph_df = sph_row[[3]], sph_p = sph_row[[4]],
        eps_lb = sph_row[[5]], eps_gg = sph_row[[6]], eps_hf = sph_row[[7]], eps_cm = sph_row[[8]],
        stringsAsFactors = FALSE)
    }
  }
  tab <- do.call(rbind, rows)
  testable <- tab$status == "tested"
  tab$f <- ifelse(testable, (tab$ss / tab$df) / (tab$ss_error / tab$df_error), NA_real_)
  tab$p <- ifelse(testable, stats::pf(tab$f, tab$df, tab$df_error, lower.tail = FALSE), NA_real_)
  tab$peta2 <- ifelse(testable, tab$ss / (tab$ss + tab$ss_error), NA_real_)
  ch <- .anovaflow_choose_epsilon(sphericity, tab$sph_p, tab$eps_lb, tab$eps_gg, tab$eps_hf, tab$eps_cm, sph_alpha = sph_alpha)
  has_eps <- !is.na(tab$eps_gg)   # 被験者内の要因を含む効果だけ補正の対象
  tab$epsilon_method <- ifelse(has_eps, ch$used, "none")
  tab$epsilon <- ifelse(has_eps, ch$eps, 1)
  tab$epsilon_note <- ifelse(has_eps, ch$note, NA_character_)
  tab$df_corr <- tab$df * tab$epsilon
  tab$df_error_corr <- tab$df_error * tab$epsilon
  tab$p_corr <- ifelse(testable, stats::pf(tab$f, tab$df_corr, tab$df_error_corr, lower.tail = FALSE), NA_real_)
  tibble::as_tibble(tab)
}

#' 単純主効果の中の多重比較（内部関数）
#'
#' @inheritParams .anovaflow_simple_effects
#' @param target 比べる要因
#' @param at_factor,at_level 固定する要因と水準
#' @param method,welch .anovaflow_pairwise と同じ
#' @return .anovaflow_pairwise の表に at_factor・at_level を足したもの
#' @noRd
.anovaflow_simple_pairwise <- function(data, id, dv, between = character(0), within_levels = list(),
                                 target, at_factor, at_level, method = "shaffer", welch = FALSE,
                                 type = 3, error = c("auto", "subset"), context = NULL) {
  error <- match.arg(error)
  if (is.null(context)) {
    context <- .anovaflow_decomp_context(data, id, dv, between, within_levels, type = type,
                                   need_error = error == "auto" && !welch)
  }
  pooled <- NULL
  if (context$between_only && error == "auto" && !welch) {
    oe <- context$overall_error
    pooled <- c(ms = oe[["ss"]] / oe[["df"]], df = oe[["df"]])
  }
  sub <- .anovaflow_subset_design(data, between, within_levels, at_factor, at_level)
  problem <- .anovaflow_subset_problem(sub)
  if (!is.null(problem)) {
    stop(gettextf("Cannot compare '%s' at %s = %s: %s.", target, at_factor, at_level, problem), call. = FALSE)
  }
  tab <- .anovaflow_pairwise(sub$data, id, dv, sub$between, sub$within_levels, target,
                       method = method, welch = welch, pooled_error = pooled)
  tab$at_factor <- at_factor
  tab$at_level <- at_level
  tab
}
