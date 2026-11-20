# within_names を省いたとき，wide の列名から被験者内要因を推し量る
# - 列名を names_sep で分ける（names_pattern があればその組で分ける）．すべての列で分けた数がそろえば，
#   部分ごとに 1 要因とみなす．すべての列で同じ値の部分は要因に数えない（"score_pre"・"score_post" の score）．
#   従属変数が複数なら，値がすべて dv の名前になる部分を従属変数の段とみなす．
# - 要因の組み合わせがすべての条件をちょうど 1 列ずつで埋めなければ（分け方がそろわない・抜けがある），
#   従属変数が 1 つなら列 1 つを 1 水準とする 1 要因にする．従属変数が複数なら推し量れないので止める．
# - 仮の名前は within1, within2, ...．anovaflow() はメッセージで知らせて進め，anovaflow_check() は貼れる呼び出しを示す
# @return list(within_names, columns)．columns は .anovaflow_wide_map() に渡す対応表（column・要因・dv の列）
.anovaflow_guess_within <- function(cols, dv_n, names_sep = "_", names_pattern = NULL) {
  n_dv <- length(dv_n)
  parts <- if (!is.null(names_pattern)) {
    mt <- regmatches(cols, regexec(names_pattern, cols))
    miss <- cols[lengths(mt) == 0]
    if (length(miss)) {
      message(gettextf("'names_pattern' did not match these columns: %s", paste(utils::head(miss, 10), collapse = ", ")))
    }
    if (all(lengths(mt) == lengths(mt)[1]) && lengths(mt)[1] > 1) do.call(rbind, lapply(mt, function(v) v[-1])) else NULL
  } else {
    sp <- strsplit(cols, names_sep, fixed = TRUE)
    if (nzchar(names_sep) && all(lengths(sp) == lengths(sp)[1])) do.call(rbind, sp) else NULL
  }
  one_factor <- function() {
    if (n_dv > 1) {
      stop("Could not tell the within-subject factors from the column names; give 'within_names' (or 'columns'). See anovaflow_check().",
           call. = FALSE)
    }
    list(within_names = "within1", fallback = TRUE,   # 列名を分けられなかった（1 列を 1 水準にした）
         columns = data.frame(column = cols, within1 = cols, stringsAsFactors = FALSE, check.names = FALSE))
  }
  if (is.null(parts)) return(one_factor())
  parts <- matrix(as.character(parts), nrow = length(cols))
  dv_col <- NULL
  if (n_dv > 1) {
    hit <- which(apply(parts, 2, function(v) all(v %in% dv_n) && length(unique(v)) == n_dv))
    if (length(hit) != 1) return(one_factor())
    dv_col <- hit
  }
  fac <- setdiff(which(apply(parts, 2, function(v) length(unique(v)) > 1)), dv_col)
  if (length(fac) == 0) return(one_factor())
  key <- apply(parts[, c(dv_col, fac), drop = FALSE], 1, paste, collapse = "\r")
  full <- prod(vapply(fac, function(j) length(unique(parts[, j])), 1)) * n_dv
  if (anyDuplicated(key) || length(cols) != full) return(one_factor())
  wn <- paste0("within", seq_along(fac))
  tab <- data.frame(column = cols, parts[, fac, drop = FALSE], stringsAsFactors = FALSE, check.names = FALSE)
  names(tab) <- c("column", wn)
  if (n_dv > 1) tab$dv <- parts[, dv_col]
  list(within_names = wn, fallback = FALSE, columns = tab)
}

# 仮の名前を付けたことを知らせる文（anovaflow() のメッセージと anovaflow_check() の注）
.anovaflow_guess_note <- function(input, lang = "en") {
  wn <- input$within_guessed
  if (is.null(wn)) return(NULL)
  wl <- input$design$within_levels
  desc <- paste0(wn, " (", vapply(wn, function(f) paste(wl[[f]], collapse = ", "), ""), ")", collapse = "; ")
  sprintf(.anovaflow_tr("within_guessed", lang), desc, paste0("c(", paste0("\"", wn, "\"", collapse = ", "), ")"))
}
