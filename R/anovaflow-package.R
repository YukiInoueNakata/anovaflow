#' anovaflow: factorial ANOVA in the style of anovakun
#'
#' anovaflow runs factorial analysis of variance and automatic follow-up tests.
#' Its output and defaults follow 'anovakun' (ANOVA-kun) by Ryuta Iseki, but
#' the computations are implemented independently from published formulas and
#' are checked against the results of 'anovakun'. anovaflow does not contain
#' the code of 'anovakun'.
#'
#' anovaflow は，井関龍太先生の ANOVA君（anovakun．<https://riseki.cloudfree.jp/?ANOVA%E5%90%9B>）の出力と使い勝手に倣って作った
#' 分散分析のパッケージです．計算は論文の式から独自に書いており，ANOVA君の
#' コードは含みません．数値は ANOVA君の結果と照らして確かめています．
#' ANOVA君を作り公開してこられた井関龍太先生に感謝します．
#'
#' anovakun: <https://riseki.cloudfree.jp/?ANOVA%E5%90%9B>
#'
#' @keywords internal
"_PACKAGE"

# ggplot2 の aes() の中で使う .data（rlang の代名詞）
utils::globalVariables(".data")
