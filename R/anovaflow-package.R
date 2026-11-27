#' anovaflow: factorial ANOVA with automatic follow-up tests
#'
#' anovaflow runs factorial analysis of variance and automatic follow-up tests,
#' and turns the results into APA-style tables, figures and inline statistics.
#' The computations are implemented from published formulas.
#'
#' anovaflow は，分散分析と自動の下位検定を行い，結果を APA 形式の表・図・本文の
#' 統計値にするパッケージです．計算は論文の式から書いています．
#'
#' @keywords internal
"_PACKAGE"

# ggplot2 の aes() の中で使う .data（rlang の代名詞）
utils::globalVariables(".data")
