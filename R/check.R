# 入力の事前チェック anovaflow_check()

#' Check the input before the analysis
#'
#' Takes the same arguments as [anovaflow()] and reports the design, the mapping of
#' columns to conditions, the values of the factors with counts, the values of the
#' dependent variable, converted values, excluded participants and the number of
#' participants per between-subjects cell. Problems that would stop [anovaflow()] are
#' reported instead of raised.
#'
#' @inheritParams anovaflow
#' @param show_all If `TRUE`, also show the frequency table of the dependent variable.
#' @param non_numeric,labels As in [anovaflow()]: with `non_numeric = "stop"`, values that could not be read
#'   as numbers are reported as a problem; `labels` is checked against the data.
#' @return An object of class `anovaflow_check` (printed).
#' @examples
#' anovaflow_check(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'           within_names = "time")
#' @export
anovaflow_check <- function(data, dv = NULL, between = NULL, within = NULL, id = NULL, format = c("wide", "long"),
                      within_names = NULL, names_sep = "_", names_pattern = NULL, columns = NULL,
                      within_levels = NULL, min_n = 2, small_cell = c("stop", "warn"),
                      na_strings = character(0), decimal_mark = ".", big_mark = "", non_numeric = c("missing", "stop"),
                      labels = NULL, show_all = FALSE, lang = NULL) {
  format <- match.arg(format)
  non_numeric <- match.arg(non_numeric)
  small_cell <- match.arg(small_cell)
  lang <- .anovaflow_lang(lang)
  input <- tryCatch(
    .anovaflow_prepare(data, rlang::enquo(dv), rlang::enquo(between), rlang::enquo(within), rlang::enquo(id),
                 format = format, within_names = within_names, names_sep = names_sep,
                 names_pattern = names_pattern, columns = columns, within_levels = within_levels,
                 na_strings = na_strings, decimal_mark = decimal_mark, big_mark = big_mark),
    error = function(e) e)
  if (inherits(input, "error")) {
    return(structure(list(input = NULL, problems = conditionMessage(input), per_dv = list(), lang = lang,
                          show_all = show_all), class = "anovaflow_check"))
  }
  problems <- character(0)
  # 数値にできなかった値: non_numeric = "stop" なら anovaflow() はここで止まる
  cv <- input$conversions
  if (non_numeric == "stop" && !is.null(cv)) {
    bad <- cv[cv$kind %in% c("non_numeric", "comma_ambiguous"), ]
    if (nrow(bad)) {
      tab <- table(paste0(bad$dv, ": \"", bad$original, "\""))
      problems <- c(problems, gettextf("Values that could not be read as numbers (stopped): %s. See anovaflow_check() for details.",
                                       paste0(names(tab), " (", as.integer(tab), ")", collapse = ", ")))
    }
  }
  # ラベル辞書とデータの食い違い（anovaflow() では警告になる）
  if (!is.null(labels)) {
    b <- input$design$between
    lv <- c(stats::setNames(lapply(b, function(f) levels(input$long[[f]])), b), input$design$within_levels)
    problems <- c(problems, tryCatch(suppressWarnings(.anovaflow_check_labels(.anovaflow_read_labels(labels), input$design, lv)),
                                     error = function(e) conditionMessage(e)))
  }
  per_dv <- lapply(stats::setNames(input$design$dv, input$design$dv), function(v) {
    # 人数の少ないセルは止めずに集める（anovaflow() は small_cell = "stop" ならここで止まる）
    stop_note <- if (small_cell == "stop") " (anovaflow() stops here with small_cell = \"stop\")" else ""
    cc <- tryCatch(withCallingHandlers(.anovaflow_complete_cases(input, v, min_n = min_n, small_cell = "warn"),
                                       warning = function(w) {
                                         problems <<- c(problems, paste0(v, ": ", conditionMessage(w), stop_note))
                                         invokeRestart("muffleWarning")
                                       }),
                   error = function(e) {
                     problems <<- c(problems, paste0(v, ": ", conditionMessage(e)))
                     NULL
                   })
    cc
  })
  # within_names を省いたら，仮の名前を入れた anovaflow() の呼び出しを作る（そのまま貼って名前を書き換える）
  next_call <- NULL
  if (!is.null(input$within_guessed)) {
    cl <- match.call()
    cl[[1]] <- as.name("anovaflow")
    cl$show_all <- NULL
    cl$within_names <- input$within_guessed
    next_call <- paste(trimws(deparse(cl, width.cutoff = 80)), collapse = " ")
  }
  structure(list(input = input, problems = problems, per_dv = per_dv, lang = lang, show_all = show_all,
                 next_call = next_call),
            class = "anovaflow_check")
}

#' @export
print.anovaflow_check <- function(x, ...) {
  tr <- function(k) .anovaflow_tr(k, x$lang)
  if (is.null(x$input)) {
    .anovaflow_rule(tr("notes"))
    cat(x$problems, sep = "\n")
    return(invisible(x))
  }
  inp <- x$input
  long <- inp$long
  between <- inp$design$between
  wl <- inp$design$within_levels
  .anovaflow_rule(tr("design"))
  cat(tr("between"), ": ", if (length(between)) paste(between, collapse = ", ") else tr("none"), "\n", sep = "")
  cat(tr("within"), ": ", if (length(wl)) paste(names(wl), collapse = ", ") else tr("none"), "\n", sep = "")
  cat(tr("dv"), ": ", paste(inp$design$dv, collapse = ", "), "\n", sep = "")
  cat("N: ", length(unique(long$.id)), "\n", sep = "")
  if (!is.null(inp$map)) {
    .anovaflow_rule(tr("map"))
    print(inp$map, row.names = FALSE)
  }
  .anovaflow_rule(tr("values"))
  for (f in c(between, names(wl))) {
    per_id <- long[!duplicated(paste(long$.id, if (f %in% names(wl)) long[[f]] else "")), ]
    tab <- table(per_id[[f]], useNA = "ifany")
    cat(f, ": ", paste0(names(tab), " (", as.integer(tab), ")", collapse = ", "), "\n", sep = "")
  }
  if (length(inp$factor_conversions)) {
    cat(tr("factor_conv"), ": ", paste(inp$factor_conversions, collapse = ", "), "\n", sep = "")
  }
  if (length(inp$unused_levels)) {
    ul <- inp$unused_levels
    cat(tr("unused_levels"), ": ", paste0(names(ul), ": ", vapply(ul, paste, "", collapse = ", "), collapse = "; "),
        "\n", sep = "")
  }
  .anovaflow_rule(tr("dv_values"))
  for (v in inp$design$dv) {
    y <- long[[v]]
    rng <- if (all(is.na(y))) "NA" else paste(format(range(y, na.rm = TRUE)), collapse = " - ")
    cat(v, ": range ", rng, ", distinct ", length(unique(y[!is.na(y)])), ", NA ", sum(is.na(y)), "\n", sep = "")
    if (isTRUE(x$show_all)) print(table(y, useNA = "ifany"))
  }
  if (!is.null(inp$conversions)) {
    .anovaflow_rule(tr("conversions"))
    cv <- inp$conversions
    agg <- stats::aggregate(list(count = cv$row), by = list(dv = cv$dv, original = cv$original, kind = cv$kind,
                                                             converted = ifelse(is.na(cv$converted), "NA",
                                                                                format(cv$converted))),
                            FUN = length)
    print(agg, row.names = FALSE)
    amb <- unique(cv$original[cv$kind == "comma_ambiguous"])
    if (length(amb)) {
      dec <- suppressWarnings(as.numeric(gsub(",", ".", amb, fixed = TRUE)))
      big <- suppressWarnings(as.numeric(gsub(",", "", amb, fixed = TRUE)))
      print(data.frame(original = amb, as_decimal_mark = dec, as_big_mark = big), row.names = FALSE)
      three <- all(grepl(",[0-9]{3}($|,)", amb))
      cat(if (three) "All commas are followed by 3 digits: they look like thousands separators (big_mark = \",\").\n"
          else "Some commas are followed by 1-2 digits: they look like decimal marks (decimal_mark = \",\").\n")
    }
  }
  for (v in names(x$per_dv)) {
    cc <- x$per_dv[[v]]
    if (is.null(cc)) next
    if (nrow(cc$excluded)) {
      .anovaflow_rule(paste0(tr("excluded"), " (", v, ")"))
      print(cc$excluded, row.names = FALSE)
    }
    if (!is.null(cc$cell_n)) {
      .anovaflow_rule(paste0(tr("cell_n"), " (", v, ")"))
      print(as.data.frame(cc$cell_n), row.names = FALSE)
    }
  }
  .anovaflow_rule(tr("notes"))
  if (length(x$problems)) cat(x$problems, sep = "\n") else cat(tr("check_ok"), "\n")
  guess <- .anovaflow_guess_note(inp, x$lang)
  if (!is.null(guess)) {
    cat(guess, "\n", sep = "")
    if (!is.null(x$next_call)) cat("  ", x$next_call, "\n", sep = "")
  }
  invisible(x)
}
