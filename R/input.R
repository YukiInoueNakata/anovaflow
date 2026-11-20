# 入力の準備
#
# wide（既定）と long を受け取り，計算に使う long のデータ（被験者 .id・要因・従属変数の列）と，計画・対応表・
# 型の変換の記録・除いた被験者・セルの人数をまとめる．計算の関数（.anovaflow_anova_core など）はこの long を使う．
#
# 変数名は引用符なしでも文字列でも受け取る（tidyselect）．従属変数の名前は，wide で被験者内の要因があるときは
# 列ではなく名前なので，列として選べなければ書いた名前をそのまま使う．

# ---- 名前の取り出し ----

# tidyselect で列名を選ぶ．NULL なら character(0)
.anovaflow_select <- function(quo, data, arg) {
  if (rlang::quo_is_null(quo)) {
    return(character(0))
  }
  pos <- tryCatch(tidyselect::eval_select(quo, data, allow_rename = FALSE),
                  error = function(e) {
                    stop(gettextf("Cannot select columns for '%s': %s", arg, conditionMessage(e)), call. = FALSE)
                  })
  names(pos)
}

# 名前を取り出す（列として選べれば列名，選べなければ書いた記号や文字列）
.anovaflow_names_of <- function(quo, data) {
  if (rlang::quo_is_null(quo)) {
    return(character(0))
  }
  # 書いた記号・文字列をそのまま名前にする（列として選ばない．同じ名前の変数が外にあっても取り違えない）．
  # 変数に入れた名前は all_of(v) / any_of(v) で渡す
  env <- rlang::quo_get_env(quo)
  one <- function(e) {
    if (is.symbol(e)) return(as.character(e))
    if (is.character(e)) return(e)
    if (is.call(e) && identical(e[[1]], as.name("c"))) return(unlist(lapply(as.list(e)[-1], one)))
    if (is.call(e) && as.character(e[[1]])[length(as.character(e[[1]]))] %in% c("all_of", "any_of")) {
      val <- eval(e[[2]], env)
      if (is.character(val)) return(val)
    }
    stop("Names (of variables or factors) must be bare names, strings or all_of(<character vector>).", call. = FALSE)
  }
  one(rlang::quo_get_expr(quo))
}

# ---- 従属変数の型の変換（1.5b） ----

.anovaflow_missing_tokens <- c("", "NA", "N/A", "n/a", "NaN", "-", "\u6b20\u640d", "\u7121\u56de\u7b54", ".")

#' 従属変数の値を数値に直す（内部関数）
#'
#' @param x 列の値
#' @param na_strings 欠損とみなす文字（既定の一覧に足す）
#' @param decimal_mark,big_mark カンマを小数点か桁区切りとして読むとき ","
#' @return list(value = 数値, log = 変換の記録の data.frame（row・original・converted・kind）)
#' @noRd
.anovaflow_to_numeric <- function(x, na_strings = character(0), decimal_mark = ".", big_mark = "") {
  empty_log <- data.frame(row = integer(0), original = character(0), converted = numeric(0), kind = character(0),
                          stringsAsFactors = FALSE)
  if (is.numeric(x)) {
    return(list(value = as.numeric(x), log = empty_log))
  }
  if (is.logical(x) && all(is.na(x))) {
    return(list(value = as.numeric(x), log = empty_log))
  }
  orig <- as.character(x)
  s <- trimws(orig)
  # 全角の数字・記号を半角に
  # （chartr は "-" を範囲と読むので，1 文字ずつ置き換える）
  from <- c("\uff10", "\uff11", "\uff12", "\uff13", "\uff14", "\uff15", "\uff16", "\uff17", "\uff18", "\uff19",
            "\uff0e", "\uff0d", "\uff0b", "\uff0c", "\u2212")
  to <- c("0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "-", "+", ",", "-")
  for (k in seq_along(from)) s <- gsub(from[k], to[k], s, fixed = TRUE)
  is_na_tok <- is.na(orig) | s %in% c(.anovaflow_missing_tokens, na_strings)
  val <- rep(NA_real_, length(s))
  kind <- rep(NA_character_, length(s))
  has_comma <- grepl(",", s, fixed = TRUE) & !is_na_tok
  s2 <- s
  if (identical(decimal_mark, ",")) {
    s2[has_comma] <- gsub(",", ".", s2[has_comma], fixed = TRUE)
  } else if (identical(big_mark, ",")) {
    s2[has_comma] <- gsub(",", "", s2[has_comma], fixed = TRUE)
  }
  num <- suppressWarnings(as.numeric(s2))
  ok <- !is_na_tok & !is.na(num)
  val[ok] <- num[ok]
  kind[ok & s != orig] <- "normalized"
  kind[ok & has_comma] <- "comma_converted"
  kind[is_na_tok & !is.na(orig) & orig != "NA"] <- "missing_token"
  comma_left <- has_comma & !ok
  kind[comma_left] <- "comma_ambiguous"
  kind[!is_na_tok & is.na(num) & !comma_left] <- "non_numeric"
  logged <- which(!is.na(kind))
  log <- data.frame(row = logged, original = orig[logged], converted = val[logged], kind = kind[logged],
                    stringsAsFactors = FALSE)
  list(value = val, log = log)
}

# 要因の列: 数値なら因子に直す（記録を返す）．水準の順は factor ならその順，ほかはデータに現れる順
.anovaflow_as_factor_col <- function(x) {
  converted <- is.numeric(x)
  lv <- .anovaflow_between_levels(x)
  list(value = factor(as.character(x), levels = lv), converted = converted)
}

# ---- wide の列と条件の対応表（1.2） ----

.anovaflow_wide_map <- function(cols, n_dv, dv_names, within_names, names_sep, names_pattern, columns, within_levels) {
  n_f <- length(within_names)
  n_parts <- n_f + if (n_dv > 1) 1L else 0L
  methods <- c(names_pattern = !is.null(names_pattern), columns = !is.null(columns),
               within_levels = !is.null(within_levels))
  if (sum(methods) > 1) {
    stop("Use only one of 'names_pattern', 'columns' or 'within_levels'.", call. = FALSE)
  }
  if (methods[["columns"]]) {
    tab <- if (is.character(columns) && length(columns) == 1) {
      .anovaflow_read_csv_text(columns)   # 水準名 01 や NA を文字のまま読む．UTF-8 でなければ CP932
    } else {
      as.data.frame(columns, stringsAsFactors = FALSE)
    }
    need <- c("column", within_names, if (n_dv > 1) "dv")
    if (!all(need %in% names(tab))) {
      stop(gettextf("'columns' must have the columns: %s", paste(need, collapse = ", ")), call. = FALSE)
    }
    tab <- tab[match(cols, tab$column), , drop = FALSE]
    if (anyNA(tab$column)) {
      stop(gettextf("Columns not listed in 'columns': %s", paste(cols[is.na(tab$column)], collapse = ", ")),
           call. = FALSE)
    }
    parts <- as.matrix(tab[, c(if (n_dv > 1) "dv", within_names), drop = FALSE])
  } else if (methods[["within_levels"]]) {
    if (!is.list(within_levels) || is.null(names(within_levels))) {
      stop("'within_levels' must be a named list.", call. = FALSE)
    }
    within_names <- names(within_levels)
    grid <- .anovaflow_within_cells(within_levels)
    per_dv <- nrow(grid)
    if (length(cols) != per_dv * n_dv) {
      stop(gettextf("%d columns were selected but 'within_levels' implies %d.", length(cols), per_dv * n_dv),
           call. = FALSE)
    }
    parts <- as.matrix(grid[rep(seq_len(per_dv), n_dv), , drop = FALSE])
    if (n_dv > 1) parts <- cbind(dv = rep(dv_names, each = per_dv), parts)
  } else if (methods[["names_pattern"]]) {
    mt <- regmatches(cols, regexec(names_pattern, cols))
    bad <- vapply(mt, length, 1L) != n_parts + 1L
    if (any(bad)) {
      stop(gettextf("'names_pattern' must match every column with %d groups; failed: %s", n_parts,
                   paste(cols[bad], collapse = ", ")), call. = FALSE)
    }
    parts <- do.call(rbind, lapply(mt, function(v) v[-1]))
  } else if (n_parts == 1) {
    parts <- matrix(cols, ncol = 1)
  } else {
    sp <- strsplit(cols, names_sep, fixed = TRUE)
    bad <- vapply(sp, length, 1L) != n_parts
    if (any(bad)) {
      stop(gettextf("Splitting by '%s' must give %d parts; failed: %s", names_sep, n_parts,
                   paste(cols[bad], collapse = ", ")), call. = FALSE)
    }
    parts <- do.call(rbind, sp)
  }
  parts <- matrix(as.character(parts), nrow = length(cols))
  colnames(parts) <- c(if (n_dv > 1) "dv", within_names)
  if (any(is.na(parts) | parts == "")) {
    stop("Some column names give empty factor levels.", call. = FALSE)
  }
  map <- data.frame(column = cols, parts, stringsAsFactors = FALSE, check.names = FALSE)
  if (n_dv == 1) map$dv <- dv_names
  # 水準の順: within_levels で与えたらその順，与えなければ列に現れた順
  lv <- if (!is.null(within_levels)) within_levels else
    stats::setNames(lapply(within_names, function(f) unique(map[[f]])), within_names)
  if (n_dv > 1 && !all(map$dv %in% dv_names)) {
    stop(gettextf("Column names give dependent variables not in 'dv': %s",
                 paste(setdiff(unique(map$dv), dv_names), collapse = ", ")), call. = FALSE)
  }
  key <- do.call(paste, c(map[c("dv", within_names)], sep = "\r"))
  if (anyDuplicated(key)) {
    stop(gettextf("Two or more columns give the same condition: %s",
                 paste(map$column[duplicated(key) | duplicated(key, fromLast = TRUE)], collapse = ", ")), call. = FALSE)
  }
  full <- nrow(.anovaflow_within_cells(lv)) * length(dv_names)
  if (nrow(map) != full) {
    stop("Some combinations of within-subject levels have no column.", call. = FALSE)
  }
  list(map = map, within_levels = lv)
}

#' 入力を準備する（内部関数）
#'
#' @return class "anovaflow_input" のリスト: long（.id・要因・従属変数の列．従属変数ごとの完全ケースの前のもの），
#'   design（between・within_levels・dv），map（wide の対応表），conversions（型の変換の記録），
#'   factor_conversions（数値から因子に直した要因），format
#' @noRd
.anovaflow_prepare <- function(data, dv, between, within, id, format = c("wide", "long"), within_names = NULL,
                         names_sep = "_", names_pattern = NULL, columns = NULL, within_levels = NULL,
                         na_strings = character(0), decimal_mark = ".", big_mark = "") {
  format <- match.arg(format)
  within_guessed <- NULL   # within_names を省いたときに付けた仮の名前
  data <- as.data.frame(data, stringsAsFactors = FALSE)
  between_n <- .anovaflow_select(between, data, "between")
  id_n <- .anovaflow_select(id, data, "id")
  if (length(id_n) > 1) stop("'id' must name one column.", call. = FALSE)
  # 同じ列を 2 つの役割に使っていないか
  used_twice <- function(within_cols) {
    roles <- c(stats::setNames(rep("between", length(between_n)), between_n),
               stats::setNames(rep("within", length(within_cols)), within_cols),
               stats::setNames(rep("id", length(id_n)), id_n))
    dup <- unique(names(roles)[duplicated(names(roles))])
    if (length(dup)) {
      stop(gettextf("A column is used for two roles (between, within or id): %s", paste(dup, collapse = ", ")),
           call. = FALSE)
    }
  }
  # 従属変数と要因の名前: 内部の列 .id と重ならず，従属変数が要因と同じ名前でない（重なると列を上書きし，
  # 対応の違う分析を黙って返す）
  check_names <- function(dv_names, factor_names) {
    bad <- intersect(c(dv_names, factor_names), ".id")
    if (length(bad)) stop("'.id' is used inside anovaflow; rename the variable or factor.", call. = FALSE)
    both <- intersect(dv_names, c(factor_names, id_n))
    if (length(both)) {
      stop(gettextf("A dependent variable has the same name as a factor or the id: %s", paste(both, collapse = ", ")),
           call. = FALSE)
    }
  }

  if (format == "long") {
    within_n <- .anovaflow_select(within, data, "within")
    dv_n <- .anovaflow_select(dv, data, "dv")
    if (length(id_n) == 0) stop("'id' is required for long data.", call. = FALSE)
    used_twice(within_n)
    if (length(dv_n) == 0) stop("'dv' is required.", call. = FALSE)
    check_names(dv_n, c(between_n, within_n))
    long <- data.frame(.id = as.character(data[[id_n]]), stringsAsFactors = FALSE)
    for (f in c(between_n, within_n)) long[[f]] <- data[[f]]
    for (v in dv_n) long[[v]] <- data[[v]]
    wl <- stats::setNames(lapply(within_n, function(f) .anovaflow_between_levels(data[[f]])), within_n)
    if (!is.null(within_levels)) {
      for (f in names(within_levels)) wl[[f]] <- within_levels[[f]]
    }
    map <- NULL
  } else {
    within_cols <- .anovaflow_select(within, data, "within")
    used_twice(within_cols)
    if (length(within_cols) == 0) {
      # 被験者間だけ: 従属変数は列
      dv_n <- .anovaflow_select(dv, data, "dv")
      if (length(dv_n) == 0) stop("'dv' is required.", call. = FALSE)
      check_names(dv_n, between_n)
      ids <- if (length(id_n)) as.character(data[[id_n]]) else as.character(seq_len(nrow(data)))
      if (anyDuplicated(ids)) {
        stop(gettextf("'id' has duplicated values in wide data (one row per participant): %s",
                     paste(utils::head(unique(ids[duplicated(ids)]), 10), collapse = ", ")), call. = FALSE)
      }
      long <- data.frame(.id = ids, stringsAsFactors = FALSE)
      for (f in between_n) long[[f]] <- data[[f]]
      for (v in dv_n) long[[v]] <- data[[v]]
      wl <- list()
      map <- NULL
    } else {
      dv_n <- .anovaflow_names_of(dv, data)
      if (length(dv_n) == 0) dv_n <- "y"
      if (is.null(within_names) && is.null(within_levels) && is.null(columns)) {
        gs <- .anovaflow_guess_within(within_cols, dv_n, names_sep, names_pattern)
        within_names <- gs$within_names
        columns <- gs$columns
        names_pattern <- NULL
        within_guessed <- within_names
      } else if (!is.null(within_names) && is.null(within_levels) && is.null(columns)) {
        # 名前を渡したときも，推し量りと同じ分け方（すべての列で同じ部分を除く）を先に試す．要因の数が名前の数と
        # 合えばそれを使う（anovaflow_check() が示した呼び出しを貼ったとき，確かめた列の対応と同じになるように）
        gs <- tryCatch(suppressMessages(.anovaflow_guess_within(within_cols, dv_n, names_sep, names_pattern)),
                       error = function(e) NULL)
        if (!is.null(gs) && !isTRUE(gs$fallback) && length(gs$within_names) == length(within_names)) {
          columns <- gs$columns
          names(columns)[match(gs$within_names, names(columns))] <- within_names
          names_pattern <- NULL
        }
      }
      if (is.null(within_names) && !is.null(within_levels)) within_names <- names(within_levels)
      wm <- .anovaflow_wide_map(within_cols, length(dv_n), dv_n, within_names, names_sep, names_pattern, columns,
                          within_levels)
      map <- wm$map
      wl <- wm$within_levels
      check_names(dv_n, c(between_n, names(wl)))
      ids <- if (length(id_n)) as.character(data[[id_n]]) else as.character(seq_len(nrow(data)))
      if (anyDuplicated(ids)) stop("'id' has duplicated values in wide data (one row per participant).", call. = FALSE)
      cells <- .anovaflow_within_cells(wl)
      long <- do.call(rbind, lapply(seq_len(nrow(cells)), function(k) {
        out <- data.frame(.id = ids, stringsAsFactors = FALSE)
        for (f in between_n) out[[f]] <- data[[f]]
        for (j in seq_along(wl)) out[[names(wl)[j]]] <- cells[k, j]
        for (v in dv_n) {
          hit <- map$dv == v
          for (j in seq_along(wl)) hit <- hit & map[[names(wl)[j]]] == cells[k, j]
          col <- map$column[hit]
          out[[v]] <- data[[col]]
        }
        out
      }))
    }
  }

  # 要因の型（数値の要因は因子に直して記録）
  factor_conv <- character(0)
  # 因子の水準として定義されているが行の無い水準（落として進め，知らせる）
  unused <- list()
  for (f in c(between_n, if (format == "long") names(wl))) {
    x <- long[[f]]
    if (is.factor(x)) {
      miss <- setdiff(levels(x), as.character(x[!is.na(x)]))
      if (length(miss)) unused[[f]] <- miss
    }
  }
  for (f in between_n) {
    fc <- .anovaflow_as_factor_col(long[[f]])
    if (fc$converted) factor_conv <- c(factor_conv, f)
    long[[f]] <- fc$value
  }
  for (f in names(wl)) {
    long[[f]] <- factor(as.character(long[[f]]), levels = wl[[f]])
  }
  # 従属変数の型
  conversions <- list()
  for (v in dv_n) {
    cv <- .anovaflow_to_numeric(long[[v]], na_strings = na_strings, decimal_mark = decimal_mark, big_mark = big_mark)
    long[[v]] <- cv$value
    if (nrow(cv$log) > 0) {
      cv$log$dv <- v
      cv$log$.id <- long$.id[cv$log$row]
      conversions[[v]] <- cv$log
    }
  }
  conv <- if (length(conversions)) do.call(rbind, conversions) else NULL
  structure(list(long = long, design = list(between = between_n, within_levels = wl, dv = dv_n),
                 map = map, conversions = conv, factor_conversions = factor_conv, format = format,
                 within_guessed = within_guessed, unused_levels = unused),
            class = "anovaflow_input")
}

#' 1 つの従属変数の分析に使うデータを決める（内部関数）
#'
#' 構造の誤りは止め，欠損のある被験者を丸ごと除き（完全ケース），被験者間のセルの人数を確かめる．
#' @param input .anovaflow_prepare の戻り値
#' @param dv 従属変数の名前
#' @param min_n,small_cell 人数が少ないセルの扱い（"stop" か "warn"）
#' @return list(data = 分析に使う long（.id・要因・dv），excluded = 除いた被験者と理由，cell_n = セルの人数)
#' @noRd
.anovaflow_complete_cases <- function(input, dv, min_n = 2, small_cell = c("stop", "warn")) {
  small_cell <- match.arg(small_cell)
  long <- input$long
  between <- input$design$between
  wl <- input$design$within_levels
  wn <- names(wl)
  # long の構造: 被験者 × 被験者内の条件が 1 行ずつ（重複は止める）
  key <- do.call(paste, c(list(long$.id), lapply(wn, function(f) as.character(long[[f]])), sep = "\r"))
  if (anyDuplicated(key)) {
    dup <- unique(long$.id[duplicated(key)])
    stop(gettextf("Some participants have more than one row for the same condition: %s",
                 paste(utils::head(dup, 10), collapse = ", ")), call. = FALSE)
  }
  # 被験者間の条件が被験者の中で一つに決まる（ID の重複を含む）
  for (f in between) {
    per <- tapply(as.character(long[[f]]), long$.id, function(x) length(unique(x[!is.na(x)])))
    if (any(per > 1)) {
      stop(gettextf("Between-subjects factor '%s' is not constant within participants (or IDs are shared): %s", f,
                   paste(utils::head(names(per)[per > 1], 10), collapse = ", ")), call. = FALSE)
    }
  }
  ids <- unique(long$.id)
  reason <- stats::setNames(rep(NA_character_, length(ids)), ids)
  mark <- function(who, why) {
    who <- intersect(who, names(reason)[is.na(reason)])
    reason[who] <<- why
  }
  for (f in between) mark(long$.id[is.na(long[[f]])], paste0("missing_between:", f))
  for (f in wn) mark(long$.id[is.na(long[[f]])], paste0("unknown_within_level:", f))
  mark(long$.id[is.na(long[[dv]])], "missing_dv")
  n_cells <- if (length(wl)) nrow(.anovaflow_within_cells(wl)) else 1L
  ok_rows <- stats::complete.cases(long[c(between, wn)])
  rows_per <- table(factor(long$.id[ok_rows], levels = ids))
  mark(names(rows_per)[rows_per < n_cells], "missing_rows")
  excluded <- data.frame(.id = names(reason)[!is.na(reason)], reason = unname(reason[!is.na(reason)]),
                         stringsAsFactors = FALSE)
  keep_ids <- names(reason)[is.na(reason)]
  d <- long[long$.id %in% keep_ids, c(".id", between, wn, dv), drop = FALSE]
  if (nrow(d) == 0) stop("No participants are left after removing missing values.", call. = FALSE)
  # セルの人数（1.5）
  cell_n <- NULL
  if (length(between)) {
    per_id <- d[!duplicated(d$.id), between, drop = FALSE]
    lv <- lapply(between, function(f) levels(droplevels(input$long[[f]])))
    names(lv) <- between
    grid <- expand.grid(lv, KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
    cnt <- vapply(seq_len(nrow(grid)), function(k) {
      sum(Reduce(`&`, lapply(between, function(f) as.character(per_id[[f]]) == grid[k, f])))
    }, 1L)
    cell_n <- tibble::as_tibble(cbind(grid, n = cnt))
    zero <- cell_n[cell_n$n == 0, ]
    if (nrow(zero) > 0) {
      stop(gettextf("Some between-subjects cells have no participants: %s",
                   paste(apply(zero[between], 1, paste, collapse = " x "), collapse = "; ")), call. = FALSE)
    }
    small <- cell_n[cell_n$n < min_n, ]
    if (nrow(small) > 0) {
      msg <- gettextf("Some between-subjects cells have fewer than %d participants: %s", min_n,
                     paste(apply(small, 1, function(r) paste0(paste(r[between], collapse = " x "), " (n = ",
                                                               trimws(r[["n"]]), ")")), collapse = "; "))
      if (small_cell == "stop") stop(msg, call. = FALSE) else warning(msg, call. = FALSE)
    }
    for (f in between) d[[f]] <- droplevels(d[[f]])
  }
  list(data = d, excluded = excluded, cell_n = cell_n)
}
