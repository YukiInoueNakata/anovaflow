# 単純主効果と高次の交互作用の分解
#
# m 要因の交互作用を，含まれる要因のそれぞれについて，その水準ごとにデータを分け，残りの (m - 1) 要因の
# 交互作用を検定する（design.md 2.3）．m = 2 なら単純主効果，m >= 3 なら単純交互作用．
# m >= 3 の分解は原版に自動の処理が無いので，design.md 2.3・2.4 で定義した規則による（原版との照合は無い）．
#
# 方法（design.md 2.3・2.4．原版の出力と照らして確かめた．2026-11-16）:
# - 交互作用 X:Y の「Y = y での X の単純主効果」は，Y = y のデータだけを取り出し，Y を除いた残りの要因を
#   すべてモデルに残して分散分析をし直したときの X の主効果の平方和と自由度とする．
# - 誤差:
#   - 全体の計画が被験者間の要因だけ: 全体の分析の誤差（平方和と自由度）を使う．
#   - 全体の計画が被験者内の要因を含む: 取り出したデータで分析し直したときの X の誤差を使う．
#   error = "subset" なら，いつも取り出したデータの誤差を使う（原版の anovatan() の形）．
# - 偏 η² は，平方和 / (平方和 + 使った誤差の平方和)．
# - 中の多重比較は，取り出したデータで主効果の多重比較（.asn_pairwise）と同じ計算をする．
#   全体の計画が被験者間だけで合算の統計量のときは，誤差を全体の分析の誤差に差し替える．
#   Welch 型は取り出したデータのセルごとの分散を使う．

# 要因 factor を水準 level に固定したデータと，残りの計画
.asn_subset_design <- function(data, between, within_levels, factor, level) {
  data <- as.data.frame(data)
  keep <- as.character(data[[factor]]) == level
  if (!any(keep)) {
    stop(sprintf("Level '%s' of factor '%s' has no data.", level, factor), call. = FALSE)
  }
  list(data = data[keep, , drop = FALSE],
       between = setdiff(between, factor),
       within_levels = within_levels[setdiff(names(within_levels), factor)])
}

# 要因の水準（被験者間は .asn_between_levels の順，被験者内は設計の順）
.asn_factor_levels <- function(data, between, within_levels, factor) {
  if (factor %in% names(within_levels)) {
    return(within_levels[[factor]])
  }
  .asn_between_levels(as.data.frame(data)[[factor]])
}

#' 単純主効果・単純交互作用の検定（内部関数）
#'
#' @inheritParams .asn_anova_core
#' @param effect 交互作用に含まれる要因の名前（2 つ以上）
#' @param error "auto"（design.md 2.4 の規則）か "subset"（いつも取り出したデータの誤差）
#' @param overall_error 全体の分析の誤差 c(ss = , df = )．分解を何段も続けるとき，被験者間だけの計画で
#'   最初の全体の分析の誤差を使うために渡す（design.md 2.4）．NULL なら data で全体の分析をして求める
#' @return 行ごとの表（tibble）．target（検定する効果．"A" や "A:B"），at_factor・at_level（固定した要因と水準），
#'   ss・df・ss_error・df_error・error_source（"overall" か "subset"）・f・p・peta2・status
#' @noRd
.asn_simple_effects <- function(data, id, dv, between = character(0), within_levels = list(), effect,
                                type = 3, error = c("auto", "subset"), overall_error = NULL) {
  error <- match.arg(error)
  if (length(effect) < 2 || anyDuplicated(effect) || !all(effect %in% c(between, names(within_levels)))) {
    stop("'effect' must name two or more distinct factors in the design.", call. = FALSE)
  }
  between_only <- length(within_levels) == 0
  use_overall <- between_only && error == "auto"
  overall_err <- NULL
  if (use_overall) {
    if (is.null(overall_error)) {
      full <- .asn_anova_core(data, id, dv, between, within_levels, type = type)
      overall_error <- c(ss = full$ss[full$type == "error"], df = full$df[full$type == "error"])
    }
    overall_err <- list(ss = overall_error[["ss"]], df = overall_error[["df"]])
  }
  rows <- list()
  # 固定する要因は後ろから（2 要因なら「B の水準ごとの A」，「A の水準ごとの B」の順．原版と同じ）
  for (fixed in rev(effect)) {
    rest <- setdiff(effect, fixed)
    for (lv in .asn_factor_levels(data, between, within_levels, fixed)) {
      sub <- .asn_subset_design(data, between, within_levels, fixed, lv)
      # 取り出したデータの分析での効果の名前（被験者間の要因が先，被験者内の要因が後．それぞれ設計の順）
      target <- paste(c(intersect(sub$between, rest), intersect(names(sub$within_levels), rest)), collapse = ":")
      core <- .asn_anova_core(sub$data, id, dv, sub$between, sub$within_levels, type = type)
      r <- core[core$type == "effect" & core$effect == target, ]
      if (nrow(r) != 1) {
        stop("Internal error: simple effect row not found.", call. = FALSE)
      }
      if (use_overall) {
        ss_e <- overall_err$ss
        df_e <- overall_err$df
      } else {
        ss_e <- r$ss_error
        df_e <- r$df_error
      }
      rows[[length(rows) + 1L]] <- data.frame(
        target = target, at_factor = fixed, at_level = lv, ss = r$ss, df = r$df,
        ss_error = ss_e, df_error = df_e, error_source = if (use_overall) "overall" else "subset",
        stringsAsFactors = FALSE)
    }
  }
  tab <- do.call(rbind, rows)
  testable <- tab$df_error > 0
  tab$status <- ifelse(testable, "tested", "untestable_no_error_df")
  tab$f <- ifelse(testable, (tab$ss / tab$df) / (tab$ss_error / tab$df_error), NA_real_)
  tab$p <- ifelse(testable, stats::pf(tab$f, tab$df, tab$df_error, lower.tail = FALSE), NA_real_)
  tab$peta2 <- ifelse(testable, tab$ss / (tab$ss + tab$ss_error), NA_real_)
  tibble::as_tibble(tab)
}

#' 単純主効果の中の多重比較（内部関数）
#'
#' @inheritParams .asn_simple_effects
#' @param target 比べる要因
#' @param at_factor,at_level 固定する要因と水準
#' @param method,welch .asn_pairwise と同じ
#' @return .asn_pairwise の表に at_factor・at_level を足したもの
#' @noRd
.asn_simple_pairwise <- function(data, id, dv, between = character(0), within_levels = list(),
                                 target, at_factor, at_level, method = "shaffer", welch = FALSE,
                                 type = 3, error = c("auto", "subset")) {
  error <- match.arg(error)
  pooled <- NULL
  if (length(within_levels) == 0 && error == "auto" && !welch) {
    full <- .asn_anova_core(data, id, dv, between, within_levels, type = type)
    e <- full[full$type == "error", ]
    pooled <- c(ms = e$ss / e$df, df = e$df)
  }
  sub <- .asn_subset_design(data, between, within_levels, at_factor, at_level)
  tab <- .asn_pairwise(sub$data, id, dv, sub$between, sub$within_levels, target,
                       method = method, welch = welch, pooled_error = pooled)
  tab$at_factor <- at_factor
  tab$at_level <- at_level
  tab
}
