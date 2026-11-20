# 入口の関数 anovaflow()

#' Factorial ANOVA with automatic follow-up tests
#'
#' Runs a between-, within- or mixed-design analysis of variance in the style of
#' ANOVA-kun (anovakun), with automatic simple-effect tests, decomposition of
#' higher-order interactions and multiple comparisons, and returns tidy results
#' that can be listed and extracted by ID.
#'
#' @param data A data frame (wide by default; see `format`).
#' @param dv Dependent variable(s). In wide data with within-subject factors this is
#'   a name (or the name prefixes of the columns when there are several dependent
#'   variables); otherwise a column. Bare names or strings.
#' @param between Between-subjects factor columns (tidyselect).
#' @param within In wide data, the measurement columns (tidyselect, e.g. `b1_c1:b2_c2`);
#'   in long data, the within-subject factor columns.
#' @param id Participant ID column. Required for long data; optional for wide data.
#' @param format `"wide"` (default) or `"long"`.
#' @param within_names Names of the within-subject factors (wide data). If omitted, they are
#'   guessed from the column names (split by `names_sep`) and named `within1`, `within2`, ... with a
#'   message; [anovaflow_check()] shows the call to paste with your own names.
#' @param names_sep,names_pattern,columns,within_levels How wide column names map to
#'   within-subject levels: a separator (default `"_"`), a regular expression with one
#'   group per factor, a table of columns and levels, or the order of levels.
#' @param type Sums of squares: 3 (default) or 2.
#' @param measured Names of measured (not manipulated) factors for generalized eta squared
#'   (bare names or strings).
#' @param post_alpha Follow-up tests are run for effects with p below this value.
#' @param posthoc Adjustment of multiple comparisons: `"shaffer"`, `"holm"`, `"bonferroni"` or `"none"`.
#' @param posthoc_welch Use Welch-type statistics in multiple comparisons. `NULL` follows `check`.
#' @param sphericity Sphericity correction: `"gg"` (default; Greenhouse-Geisser for every within-subject
#'   effect), `"none"`, `"hf"`, `"cm"`, `"lb"` or `"auto_gg"` (GG only when the sphericity test has
#'   p < `sph_alpha`). anovakun's default corresponds to `"none"`.
#' @param sph_test Sphericity test: `"mauchly"` (default) or `"mendoza"` (Mendoza's multisample
#'   test, anovakun's default).
#' @param sph_alpha Threshold of the sphericity test for `sphericity = "auto_gg"` (default .05;
#'   anovakun's `auto = TRUE` uses .10).
#' @param check If `TRUE`, assumptions are shown and acted upon (Welch-type comparisons when the
#'   Brown-Forsythe test has p < .05). The sphericity correction is set by `sphericity`.
#' @param error_term `"auto"` (overall error in between-only designs) or `"subset"`.
#' @param min_n,small_cell Smallest acceptable between-subjects cell and what to do below it.
#' @param na_strings,decimal_mark,big_mark Conversion of character values of the dependent variable.
#' @param non_numeric Values of the dependent variable that cannot be read as numbers:
#'   `"missing"` (default; treated as missing with a warning listing them) or `"stop"`.
#' @param labels A label dictionary for display (CSV path, data frame with columns kind, factor,
#'   level and label, or a list). See [anovaflow_label_template()].
#' @param lang Language of printed output: `"ja"` or `"en"`.
#' @param y_range The range of the scale, e.g. `c(1, 7)` for a 7-point rating. Figures use it as
#'   the y axis (see [anovaflow_fig()]). The default `NULL` lets the axis follow the data.
#' @return An object of class `anovaflow`.
#' @examples
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' res
#'
#' # long data
#' long <- data.frame(id = rep(anovaflow_example$id, 3), group = rep(anovaflow_example$group, 3),
#'                    time = rep(c("pre", "post", "follow"), each = 24),
#'                    score = c(anovaflow_example$pre, anovaflow_example$post,
#'                              anovaflow_example$follow))
#' res2 <- anovaflow(long, dv = score, between = group, within = time, id = id, format = "long")
#' @export
anovaflow <- function(data, dv = NULL, between = NULL, within = NULL, id = NULL, format = c("wide", "long"),
                     within_names = NULL, names_sep = "_", names_pattern = NULL, columns = NULL,
                     within_levels = NULL, type = 3, measured = NULL, post_alpha = 0.05,
                     posthoc = c("shaffer", "holm", "bonferroni", "none"), posthoc_welch = NULL,
                     sphericity = "gg", sph_test = c("mauchly", "mendoza"), sph_alpha = 0.05, check = FALSE,
                     error_term = c("auto", "subset"), min_n = 2, small_cell = c("stop", "warn"),
                     na_strings = character(0), decimal_mark = ".", big_mark = "", non_numeric = c("missing", "stop"),
                     labels = NULL, lang = NULL, y_range = NULL) {
  non_numeric <- match.arg(non_numeric)
  format <- match.arg(format)
  posthoc <- match.arg(posthoc)
  sph_test <- match.arg(sph_test)
  error_term <- match.arg(error_term)
  small_cell <- match.arg(small_cell)
  sphericity <- match.arg(sphericity, c("gg", "none", "hf", "cm", "lb", "auto_gg"))
  input <- .anovaflow_prepare(data, rlang::enquo(dv), rlang::enquo(between), rlang::enquo(within), rlang::enquo(id),
                        format = format, within_names = within_names, names_sep = names_sep,
                        names_pattern = names_pattern, columns = columns, within_levels = within_levels,
                        na_strings = na_strings, decimal_mark = decimal_mark, big_mark = big_mark)
  guess <- .anovaflow_guess_note(input, .anovaflow_lang(lang))   # within_names を省いて仮の名前を付けたら知らせて進める
  if (!is.null(guess)) message(guess)
  # 数値にできなかった値（原版と同じく欠損とみなす）
  cv <- input$conversions
  if (!is.null(cv)) {
    bad <- cv[cv$kind %in% c("non_numeric", "comma_ambiguous"), ]
    if (nrow(bad)) {
      tab <- table(paste0(bad$dv, ": \"", bad$original, "\""))
      vals <- paste0(names(tab), " (", as.integer(tab), ")", collapse = ", ")
      msg <- if (non_numeric == "stop") {
        gettextf("Values that could not be read as numbers (stopped): %s. See anovaflow_check() for details.", vals)
      } else {
        gettextf("Values that could not be read as numbers (treated as missing): %s. See anovaflow_check() for details.", vals)
      }
      if (non_numeric == "stop") stop(msg, call. = FALSE) else warning(msg, call. = FALSE)
    }
  }
  mq <- rlang::enquo(measured)
  measured <- if (rlang::quo_is_null(mq)) character(0) else .anovaflow_names_of(mq, NULL)
  settings <- list(type = type, measured = measured, post_alpha = post_alpha, posthoc = posthoc,
                   posthoc_welch = posthoc_welch, sphericity = sphericity, sph_test = sph_test, sph_alpha = sph_alpha,
                   check = check,
                   error_term = error_term, min_n = min_n, small_cell = small_cell,
                   lang = .anovaflow_lang(lang), y_range = .anovaflow_check_y_range(y_range))
  ul <- input$unused_levels
  if (length(ul)) {
    message(gettextf("Levels defined in the data but with no rows were dropped: %s",
                     paste0(names(ul), ": ", vapply(ul, paste, "", collapse = ", "), collapse = "; ")))
  }
  dvs <- input$design$dv
  if (length(dvs) == 1) {
    results <- stats::setNames(list(.anovaflow_analyze_dv(input, dvs, settings)), dvs)
    failed <- NULL
  } else {
    # 従属変数が複数なら，止める条件（人数 0 のセルなど）に当たった従属変数だけを理由つきで外し，ほかは続ける
    tried <- lapply(stats::setNames(dvs, dvs), function(v) {
      tryCatch(.anovaflow_analyze_dv(input, v, settings), error = function(e) e)
    })
    bad <- vapply(tried, function(x) inherits(x, "error"), TRUE)
    if (all(bad)) stop(conditionMessage(tried[[1]]), call. = FALSE)
    failed <- if (any(bad)) {
      data.frame(dv = names(tried)[bad], reason = vapply(tried[bad], conditionMessage, ""), stringsAsFactors = FALSE)
    }
    results <- tried[!bad]
    if (any(bad)) {
      warning(gettextf("These dependent variables could not be analysed and were left out (see res$failed): %s",
                       paste0(failed$dv, " (", failed$reason, ")", collapse = "; ")), call. = FALSE)
    }
  }
  n_ex <- vapply(results, function(r) nrow(r$excluded), 1L)
  if (any(n_ex > 0)) {
    message(gettextf("Excluded participants with missing values: %s. See res$results$<dv>$excluded.",
                    paste0(names(n_ex)[n_ex > 0], " (", n_ex[n_ex > 0], ")", collapse = ", ")))
  }
  res <- structure(list(input = input, design = input$design, settings = settings, results = results, labels = NULL,
                        failed = failed),
                   class = "anovaflow")
  if (!is.null(labels)) res <- anovaflow_relabel(res, labels)
  res
}

# 出力の言語（引数 > options(anovaflow.lang) > R の言語の設定）
.anovaflow_lang <- function(lang = NULL) {
  if (is.null(lang)) lang <- getOption("anovaflow.lang", NULL)
  if (is.null(lang)) {
    loc <- paste(c(Sys.getenv(c("LANGUAGE", "LANG")), Sys.getlocale("LC_COLLATE")), collapse = " ")
    lang <- if (grepl("(^| )ja|Japanese", loc)) "ja" else "en"
  }
  match.arg(lang, c("ja", "en"))
}

# 1 つの従属変数の分析（従属変数ごとに完結させる）
.anovaflow_analyze_dv <- function(input, v, settings) {
  cc <- .anovaflow_complete_cases(input, v, min_n = settings$min_n, small_cell = settings$small_cell)
  d <- cc$data
  between <- input$design$between
  wl <- input$design$within_levels
  type <- settings$type
  core <- .anovaflow_anova_core(d, ".id", v, between, wl, type = type, measured = settings$measured)

  # 球面性（被験者内の要因があるとき）と補正の方法（既定は常に GG）
  sph <- if (length(wl)) .anovaflow_sphericity(d, ".id", v, between, wl, test = settings$sph_test) else NULL
  sph_method <- settings$sphericity
  tab <- .anovaflow_apply_epsilon(core, sph, if (is.null(sph)) "none" else sph_method, sph_alpha = settings$sph_alpha)

  # 等分散性と正規性
  levene <- .anovaflow_levene(d, ".id", v, between, wl)
  normality <- .anovaflow_normality(d, ".id", v, between, wl)
  welch <- if (!is.null(settings$posthoc_welch)) {
    isTRUE(settings$posthoc_welch)
  } else if (settings$check) {
    any(levene$status == "tested" & levene$p < 0.05, na.rm = TRUE)
  } else {
    FALSE
  }

  fu <- .anovaflow_followup(d, ".id", v, between, wl, type = type, post_alpha = settings$post_alpha,
                      method = settings$posthoc, welch = welch, error = settings$error_term, anova_tab = tab,
                      sphericity = sph_method, sph_test = settings$sph_test, sph_alpha = settings$sph_alpha)
  notes <- .anovaflow_assumption_notes(sph, levene, settings$check, sph_method)
  list(dv = v, data = d, excluded = cc$excluded, cell_n = cc$cell_n, n = length(unique(d$.id)),
       anova = tab, sphericity = sph, sphericity_method = sph_method, levene = levene, normality = normality,
       welch = welch, simple = fu$simple, mc = fu$mc,
       desc = .anovaflow_descriptives(d, ".id", v, between, wl), notes = notes)
}

# check = FALSE のときの「大きな崩れ」の 1 行の注意．球面性は補正しないとき（sphericity = "none"）
# だけ出す．Global の行と 2 水準の効果を除き，検定が p < .001 か GG < .75．等分散性は p < .001
.anovaflow_assumption_notes <- function(sph, levene, check, sph_method = "none") {
  if (check) return(character(0))
  out <- character(0)
  if (!is.null(sph) && identical(sph_method, "none")) {
    s <- sph[sph$effect_id != "global" & sph$lb < 1, ]
    bad <- s$effect[(!is.na(s$p) & s$p < 0.001) | (!is.na(s$gg) & s$gg < 0.75)]
    if (length(bad)) out <- c(out, paste0("sphericity:", paste(bad, collapse = ",")))
  }
  bad <- levene$within_cell[levene$status == "tested" & levene$p < 0.001]
  if (length(bad)) out <- c(out, paste0("homogeneity:", paste(bad, collapse = ",")))
  out
}
