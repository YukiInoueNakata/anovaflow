# ラベルの付け替え
#
# 要因名・水準名・従属変数名を表示のときだけ付け替える．データの値・計算・ID は元の名前のまま．
# 辞書は CSV（UTF-8．BOM があってもよい）か data.frame（列 kind・factor・level・label）か，
# list(group = list(name = "...", levels = c(ctrl = "..."))) の形のリスト．kind は "factor"・"level"・"dv"．

# 辞書を data.frame（kind・factor・level・label）に直す
.anovaflow_read_labels <- function(labels) {
  if (is.null(labels)) return(NULL)
  if (is.character(labels) && length(labels) == 1) {
    if (!file.exists(labels)) stop(gettextf("The label file '%s' does not exist.", labels), call. = FALSE)
    labels <- .anovaflow_read_csv_text(labels)
  }
  if (is.data.frame(labels)) {
    need <- c("kind", "factor", "level", "label")
    if (!all(need %in% names(labels))) {
      stop("A label table needs the columns kind, factor, level and label.", call. = FALSE)
    }
    out <- data.frame(lapply(labels[need], function(x) ifelse(is.na(x), "", as.character(x))), stringsAsFactors = FALSE)
    if (!all(out$kind %in% c("factor", "level", "dv"))) {
      stop("'kind' must be one of factor, level or dv.", call. = FALSE)
    }
    return(out)
  }
  if (is.list(labels)) {
    rows <- list()
    for (f in names(labels)) {
      x <- labels[[f]]
      if (is.character(x) && length(x) == 1 && is.null(names(x))) {
        rows[[length(rows) + 1L]] <- data.frame(kind = "factor", factor = f, level = "", label = x)
        next
      }
      if (!is.list(x)) {
        stop(gettextf("Each entry of 'labels' must be one label or list(name = , levels = , dv = ); check '%s'.", f),
             call. = FALSE)
      }
      if (!is.null(x$levels) && (is.null(names(x$levels)) || any(!nzchar(names(x$levels))))) {
        stop(gettextf("'levels' for '%s' must be named, e.g. c(old = \"new\").", f), call. = FALSE)
      }
      if (!is.null(x$name)) rows[[length(rows) + 1L]] <- data.frame(kind = "factor", factor = f, level = "", label = x$name)
      if (!is.null(x$dv)) rows[[length(rows) + 1L]] <- data.frame(kind = "dv", factor = f, level = "", label = x$dv)
      if (!is.null(x$levels)) {
        rows[[length(rows) + 1L]] <- data.frame(kind = "level", factor = f, level = names(x$levels),
                                                label = unname(as.character(x$levels)))
      }
    }
    return(do.call(rbind, rows))
  }
  stop("'labels' must be a CSV file, a data frame or a list.", call. = FALSE)
}

# データと照らして警告する
.anovaflow_check_labels <- function(lab, design, level_values) {
  if (is.null(lab)) return(invisible(NULL))
  msgs <- character(0)
  key <- paste(lab$kind, lab$factor, lab$level, sep = "\r")
  if (anyDuplicated(key)) {
    msgs <- c(msgs, gettextf("Duplicated entries in labels: %s",
                            paste(unique(paste(lab$factor, lab$level)[duplicated(key)]), collapse = "; ")))
  }
  factors <- c(design$between, names(design$within_levels))
  unknown_f <- setdiff(unique(lab$factor[lab$kind %in% c("factor", "level")]), factors)
  if (length(unknown_f)) msgs <- c(msgs, gettextf("Labels for factors not in the design: %s", paste(unknown_f, collapse = ", ")))
  unknown_dv <- setdiff(lab$factor[lab$kind == "dv"], design$dv)
  if (length(unknown_dv)) msgs <- c(msgs, gettextf("Labels for dependent variables not in the data: %s",
                                                  paste(unknown_dv, collapse = ", ")))
  for (f in intersect(factors, unique(lab$factor[lab$kind == "level"]))) {
    l <- lab[lab$kind == "level" & lab$factor == f, ]
    data_lv <- level_values[[f]]
    miss <- setdiff(data_lv, l$level)
    extra <- setdiff(l$level, data_lv)
    if (length(miss)) msgs <- c(msgs, gettextf("Levels of '%s' without labels: %s", f, paste(miss, collapse = ", ")))
    if (length(extra)) msgs <- c(msgs, gettextf("Labels for levels of '%s' not in the data: %s", f, paste(extra, collapse = ", ")))
    if (anyDuplicated(l$label)) msgs <- c(msgs, gettextf("Two levels of '%s' share a label: %s", f,
                                                        paste(unique(l$label[duplicated(l$label)]), collapse = ", ")))
  }
  for (m in msgs) warning(m, call. = FALSE)
  invisible(msgs)
}

# 付け替え（辞書に無ければ元の名前）
.anovaflow_lab_factor <- function(lab, f) {
  if (is.null(lab) || length(f) == 0) return(f)
  vapply(f, function(x) {
    k <- which(lab$kind == "factor" & lab$factor == x)
    if (length(k) && nzchar(lab$label[k[1]])) lab$label[k[1]] else x
  }, "", USE.NAMES = FALSE)
}
.anovaflow_lab_level <- function(lab, f, lv) {
  if (is.null(lab) || length(lv) == 0) return(as.character(lv))
  l <- lab[lab$kind == "level" & lab$factor == f, ]
  out <- as.character(lv)
  k <- match(out, l$level)
  hit <- !is.na(k) & nzchar(l$label[k])
  out[hit] <- l$label[k[hit]]
  out
}
.anovaflow_lab_dv <- function(lab, v) {
  if (is.null(lab)) return(v)
  k <- which(lab$kind == "dv" & lab$factor == v)
  if (length(k) && nzchar(lab$label[k[1]])) lab$label[k[1]] else v
}
# 効果の名前（"group:time" → "群 × 時期"）
.anovaflow_lab_effect <- function(lab, effect, sep = " \u00d7 ") {
  vapply(effect, function(e) {
    if (!nzchar(e)) return(e)
    paste(.anovaflow_lab_factor(lab, strsplit(e, ":", fixed = TRUE)[[1]]), collapse = sep)
  }, "", USE.NAMES = FALSE)
}
# 固定した条件（名前つきの文字列）
.anovaflow_lab_at <- function(lab, at, sep = ", ") {
  if (length(at) == 0) return("")
  paste(vapply(names(at), function(f) paste0(.anovaflow_lab_factor(lab, f), " = ", .anovaflow_lab_level(lab, f, at[[f]])), ""),
        collapse = sep)
}

#' Write a template of the label dictionary
#'
#' Lists every factor, level and dependent variable of an analysis with its current
#' name as the label, so that the labels can be edited (e.g. in Excel) and read back
#' with `labels =` in [anovaflow()] or [anovaflow_relabel()]. The CSV is written in UTF-8
#' with a byte order mark so that Excel shows Japanese correctly.
#'
#' @param res An `anovaflow` object.
#' @param file Path of the CSV to write, or `NULL` to only return the table.
#' @return The template (a data frame), invisibly when written.
#' @examples
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' f <- tempfile(fileext = ".csv")
#' anovaflow_label_template(res, f)
#' @export
anovaflow_label_template <- function(res, file = NULL) {
  stopifnot(inherits(res, "anovaflow"))
  d <- res$design
  r1 <- res$results[[1]]
  rows <- list(data.frame(kind = "dv", factor = d$dv, level = "", label = d$dv))
  for (f in c(d$between, names(d$within_levels))) {
    lv <- if (f %in% d$between) levels(r1$data[[f]]) else d$within_levels[[f]]
    rows[[length(rows) + 1L]] <- data.frame(kind = "factor", factor = f, level = "", label = f)
    rows[[length(rows) + 1L]] <- data.frame(kind = "level", factor = f, level = lv, label = lv)
  }
  out <- do.call(rbind, rows)
  if (is.null(file)) return(out)
  con <- file(file, open = "wb")
  on.exit(close(con))
  writeBin(as.raw(c(0xef, 0xbb, 0xbf)), con)
  csv <- utils::capture.output(utils::write.csv(out, row.names = FALSE))
  writeBin(charToRaw(enc2utf8(paste0(paste(csv, collapse = "\r\n"), "\r\n"))), con)
  invisible(out)
}

#' Replace the labels of an analysis
#'
#' @param res An `anovaflow` object.
#' @param labels A label dictionary (CSV path, data frame or list; see [anovaflow()]).
#' @return The `anovaflow` object with new labels. Numbers and IDs do not change.
#' @examples
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' lab <- list(group = list(name = "Group", levels = c(control = "Control", training = "Training")),
#'             time = list(name = "Time"))
#' res <- anovaflow_relabel(res, lab)
#' anovaflow_table(res, "desc")
#' @export
anovaflow_relabel <- function(res, labels) {
  stopifnot(inherits(res, "anovaflow"))
  lab <- .anovaflow_read_labels(labels)
  .anovaflow_check_labels(lab, res$design, .anovaflow_level_values(res))
  res$labels <- lab
  res
}

.anovaflow_level_values <- function(res) {
  d <- res$design
  r1 <- res$results[[1]]
  c(stats::setNames(lapply(d$between, function(f) levels(r1$data[[f]])), d$between), d$within_levels)
}

# 文字の CSV を読む．UTF-8（BOM があってもよい）として読めなければ，日本語の Windows の Excel が保存する
# Shift-JIS（CP932）として読み直す．値はすべて文字のまま（"01" や "NA" を数や欠損に変えない）
.anovaflow_read_csv_text <- function(file) {
  rd <- function(enc) utils::read.csv(file, stringsAsFactors = FALSE, check.names = FALSE, fileEncoding = enc,
                                      colClasses = "character", na.strings = character(0))
  raw <- readBin(file, "raw", file.info(file)$size)
  if (length(raw) >= 3 && all(raw[1:3] == as.raw(c(0xef, 0xbb, 0xbf)))) raw <- raw[-(1:3)]
  txt <- rawToChar(raw)
  Encoding(txt) <- "bytes"
  if (validUTF8(txt)) rd("UTF-8-BOM") else rd("CP932")
}
