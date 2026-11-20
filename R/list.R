# 結果の一覧と取り出し

# 1 つの従属変数の結果の一覧（ID の頭の従属変数名は付けない）
.asn_index_dv <- function(r, between, within_names) {
  rows <- list()
  add <- function(id, kind, effect, at = "", forms, ref = NA_integer_, part = NA_character_) {
    rows[[length(rows) + 1L]] <<- data.frame(id = id, kind = kind, effect = effect, at = at, forms = forms,
                                             part = part, ref = ref, stringsAsFactors = FALSE)
  }
  at_str <- function(a) if (length(a) == 0) "" else paste(names(a), a, sep = "=", collapse = ",")
  add("desc", "desc", "", forms = "table,fig")
  add("anova", "anova", "", forms = "table")
  a <- r$anova
  for (k in which(a$type == "effect")) {
    facs <- .asn_factors_of(a$effect_id[k], between, within_names)
    add(.asn_make_id("anova", facs), "anova", paste(facs, collapse = ":"), forms = "stat,table,fig",
        ref = k, part = "anova")
  }
  s <- r$simple
  if (nrow(s) > 0) {
    for (e in unique(s$effect)) {
      add(paste0(.asn_make_id("simple", strsplit(e, ":", fixed = TRUE)[[1]]), "@*"), "simple", e, at = "*",
          forms = "table,fig")
    }
    for (k in seq_len(nrow(s))) {
      add(s$id[k], "simple", s$effect[k], at = at_str(s$at[[k]]), forms = "stat,table,fig", ref = k, part = "simple")
    }
  }
  m <- r$mc
  if (nrow(m) > 0) {
    groups <- unique(m$group_id)
    for (g in groups) {
      k <- match(g, m$group_id)
      add(g, "mc", m$effect[k], at = at_str(m$at[[k]]), forms = "table,fig")
    }
    for (e in unique(m$effect[lengths(m$at) > 0])) {
      add(paste0(.asn_make_id("mc", e), "@*"), "mc", e, at = "*", forms = "table,fig")
    }
    for (k in seq_len(nrow(m))) {
      add(m$id[k], "pair", m$effect[k], at = at_str(m$at[[k]]), forms = "stat,table", ref = k, part = "mc")
    }
  }
  # 2 水準の主効果・単純主効果の平均の差と 95% 信頼区間（多重比較をしないので，本文の差の大きさに使う）
  lv_n <- function(f) length(unique(as.character(r$desc[[f]])))
  for (k in which(a$type == "effect" & a$status == "tested")) {
    facs <- .asn_factors_of(a$effect_id[k], between, within_names)
    if (length(facs) == 1 && lv_n(facs) == 2) {
      add(.asn_make_id("diff", facs), "diff", facs, forms = "stat", ref = k, part = "diff_anova")
    }
  }
  if (nrow(s) > 0) {
    for (k in which(s$status == "tested" & !grepl(":", s$effect, fixed = TRUE))) {
      if (lv_n(s$effect[k]) == 2) {
        add(sub("^simple/", "diff/", s$id[k]), "diff", s$effect[k], at = at_str(s$at[[k]]), forms = "stat",
            ref = k, part = "diff_simple")
      }
    }
  }
  do.call(rbind, rows)
}

# 本文用の平均と SD．spec は "group=training,time=post"．書いていない要因はならす
# （被験者ごとに残りの被験者内の条件の平均をとり，その平均と SD）
.asn_stat_desc <- function(res, dv, spec, style) {
  r <- res$results[[dv]]
  d <- r$data
  facs <- c(res$design$between, names(res$design$within_levels))
  parts <- if (nzchar(spec)) strsplit(spec, ",", fixed = TRUE)[[1]] else character(0)
  if (!length(parts)) stop("Give conditions after 'desc/', e.g. 'desc/group=training'.", call. = FALSE)
  for (p in parts) {
    kv <- strsplit(p, "=", fixed = TRUE)[[1]]
    if (length(kv) != 2) stop(gettextf("Cannot read '%s'. Write factor=level.", p), call. = FALSE)
    f <- .asn_id_unescape(kv[1])
    l <- .asn_id_unescape(kv[2])
    if (!f %in% facs) stop(gettextf("Unknown factor '%s'.", f), call. = FALSE)
    if (!l %in% as.character(d[[f]])) stop(gettextf("Unknown level '%s' of '%s'.", l, f), call. = FALSE)
    d <- d[as.character(d[[f]]) == l, , drop = FALSE]
  }
  v <- tapply(d[[dv]], as.character(d$.id), mean, na.rm = TRUE)
  .asn_fmt_msd(mean(v), stats::sd(v), style)
}

# 2 水準の効果の平均の差と 95% 信頼区間．差はセルの平均をならした（重みを付けない）平均の差．
# 信頼区間はその効果の F 検定と同じ誤差と自由度から求める（SE = |差| / sqrt(F)．2 水準なら t^2 = F）．
# このため「区間が 0 を含まない」と「p < .05」が一致する
.asn_stat_diff <- function(res, row, pair, style) {
  r <- res$results[[row$dv]]
  if (row$part == "diff_anova") {
    tt <- r$anova[row$ref, ]
    at <- character(0)
  } else {
    tt <- r$simple[row$ref, ]
    at <- unlist(r$simple$at[[row$ref]])
  }
  f <- row$effect
  dsc <- as.data.frame(r$desc)
  for (g in names(at)) dsc <- dsc[as.character(dsc[[g]]) == at[[g]], , drop = FALSE]
  lv <- unique(as.character(r$desc[[f]]))
  if (!is.null(pair)) {
    pr <- .asn_id_unescape(strsplit(pair, "-", fixed = TRUE)[[1]])
    if (length(pr) != 2 || !setequal(pr, lv)) {
      stop(gettextf("'%s' is not a pair of the levels of '%s'.", pair, f), call. = FALSE)
    }
    lv <- pr
  }
  m <- vapply(lv, function(l) mean(dsc$mean[as.character(dsc[[f]]) == l]), 1)
  dif <- m[[1]] - m[[2]]
  fval <- tt$f
  dfe <- if (is.na(tt$df_error_corr)) tt$df_error else tt$df_error_corr
  if (!is.finite(fval) || fval <= 0) {
    stop(gettextf("'%s': the confidence interval cannot be computed (F = 0).", row$id), call. = FALSE)
  }
  q <- stats::qt(0.975, dfe) * abs(dif) / sqrt(fval)
  .asn_fmt_diff(dif, dif - q, dif + q, style)
}

# 結果全体の一覧（中で使う形．ref・part を持つ）
.asn_index <- function(res) {
  dvs <- names(res$results)
  multi <- length(dvs) > 1
  out <- lapply(dvs, function(v) {
    ix <- .asn_index_dv(res$results[[v]], res$design$between, names(res$design$within_levels))
    ix$dv <- v
    if (multi) ix$id <- paste0(.asn_id_escape(v), "/", ix$id)
    ix
  })
  do.call(rbind, out)
}

#' List the results that can be extracted
#'
#' @param res An `anovasan` object.
#' @return A tibble with one row per result: `id`, `dv`, `kind`, `effect`, `at`, `forms`
#'   (which of stat, table and fig are available) and `usage`.
#' @examples
#' res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' asn_list(res)
#' @export
asn_list <- function(res) {
  stopifnot(inherits(res, "anovasan"))
  ix <- .asn_index(res)
  usage <- ifelse(grepl("stat", ix$forms), sprintf('asn_stat(res, "%s")', ix$id),
                  sprintf('asn_table(res, "%s")', ix$id))
  tibble::tibble(id = ix$id, dv = ix$dv, kind = ix$kind, effect = ix$effect, at = ix$at, forms = ix$forms,
                 usage = usage)
}

# ID の % の書き換えを戻す
.asn_id_unescape <- function(x) {
  m <- gregexpr("%[0-9A-F]{2}", x)
  regmatches(x, m) <- lapply(regmatches(x, m), function(h) vapply(h, function(z) intToUtf8(strtoi(substring(z, 2), 16L)), ""))
  x
}

# 従属変数が複数のとき，ID の頭の従属変数名を分ける．頭に無ければ dv（指定があれば）を使う．
# 戻り値 list(dv, bare（頭の無い ID）, full（頭つきの ID）)
.asn_split_dv <- function(res, id, dv = NULL) {
  .asn_check_dv(res, dv)
  dvs <- names(res$results)
  if (length(dvs) == 1) return(list(dv = dvs, bare = id, full = id))
  for (v in dvs) {
    pre <- paste0(.asn_id_escape(v), "/")
    if (startsWith(id, pre)) return(list(dv = v, bare = substring(id, nchar(pre) + 1), full = id))
  }
  if (is.null(dv)) stop("Give 'dv' (or a prefixed ID) when there are several dependent variables.", call. = FALSE)
  list(dv = dv, bare = id, full = paste0(.asn_id_escape(dv), "/", id))
}

# ID（文字列）か構造（dv・kind・effect・at・pair）から，一覧の行を 1 つ決める
.asn_locate <- function(res, id = NULL, dv = NULL, kind = NULL, effect = NULL, at = NULL, pair = NULL) {
  .asn_check_dv(res, dv)
  ix <- .asn_index(res)
  if (is.null(id)) {
    if (is.null(effect)) stop("Give an 'id' or an 'effect'.", call. = FALSE)
    eff <- if (length(effect) == 1) strsplit(effect, ":", fixed = TRUE)[[1]] else effect
    at <- if (is.null(at)) character(0) else unlist(at)
    if (is.null(kind)) kind <- if (!is.null(pair)) "mc" else if (length(at)) "simple" else "anova"
    if (length(at)) {
      design_order <- c(res$design$between, names(res$design$within_levels))
      at <- at[order(match(names(at), design_order))]
    }
    id <- .asn_make_id(kind, eff, at, pair)
    if (length(res$results) > 1) {
      if (is.null(dv)) stop("Give 'dv' when there are several dependent variables.", call. = FALSE)
      id <- paste0(.asn_id_escape(dv), "/", id)
    }
  }
  if (length(res$results) > 1) id <- .asn_split_dv(res, id, dv)$full
  k <- match(id, ix$id)
  if (is.na(k)) {
    stop(gettextf("No result with ID '%s'. See asn_list().", id), call. = FALSE)
  }
  ix[k, ]
}

#' Statistic for inline reporting
#'
#' Returns an APA-style string such as F(1, 58) = 4.21, p = .045 with partial eta squared,
#' written in Pandoc Markdown (italic symbols, subscripts and superscripts).
#'
#' Two more kinds of ID give the numbers that go with an effect of two levels, which has no
#' multiple comparisons:
#' * `"desc/group=training,time=post"`: the mean and SD of a condition (*M* = 12.68, *SD* = 1.93).
#'   Factors not written are averaged within each participant.
#' * `"diff/group@time=post"` (listed by [asn_list()]): the difference between the two means
#'   (first level minus second; add `"/control-training"` to reverse it) and its 95% confidence
#'   interval. The means are unweighted means of the cells, and the interval uses the error term and
#'   degrees of freedom of the F test of the effect, so it excludes 0 exactly when p < .05.
#'
#' @param res An `anovasan` object.
#' @param id A result ID from [asn_list()]. Alternatively give `effect`, `at` and `pair`.
#' @param dv,effect,at,pair The result by structure, e.g.
#'   `effect = "time", at = list(group = "ctrl"), pair = c("pre", "post")`.
#' @param es Effect size: `"peta2"` (default), `"geta2"`, `"eta2"` or `"none"`.
#' @param style `"markdown"` (default) or `"unicode"`.
#' @param mse Add the mean square of the error term (*MS*e = error SS / error df, as in the
#'   ANOVA table) after *F*, as is common in Japanese journals (default). The default can be changed with
#'   `options(anovasan.mse = FALSE)`. Ignored for multiple comparisons.
#' @return A character string.
#' @examples
#' res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' asn_stat(res, "anova/group:time")
#' asn_stat(res, "simple/time@group=training")
#' asn_stat(res, effect = "time", at = list(group = "training"), style = "unicode")
#' @export
asn_stat <- function(res, id = NULL, dv = NULL, effect = NULL, at = NULL, pair = NULL,
                     es = c("peta2", "geta2", "eta2", "none"), style = c("markdown", "unicode"),
                     mse = getOption("anovasan.mse", TRUE)) {
  stopifnot(inherits(res, "anovasan"))
  es <- match.arg(es)
  style <- match.arg(style)
  if (!is.null(id)) {
    sp <- .asn_split_dv(res, id, dv)
    if (startsWith(sp$bare, "desc/")) return(.asn_stat_desc(res, sp$dv, substring(sp$bare, 6), style))
    if (startsWith(sp$bare, "diff/")) {
      seg <- strsplit(sp$bare, "/", fixed = TRUE)[[1]]
      if (!length(seg) %in% c(2, 3)) stop(gettextf("No result with ID '%s'. See asn_list().", id), call. = FALSE)
      prefix <- substring(sp$full, 1, nchar(sp$full) - nchar(sp$bare))
      row <- .asn_locate(res, paste0(prefix, seg[1], "/", seg[2]), dv)
      return(.asn_stat_diff(res, row, if (length(seg) == 3) seg[3] else NULL, style))
    }
  }
  row <- .asn_locate(res, id, dv, effect = effect, at = at, pair = pair)
  if (!grepl("stat", row$forms)) {
    stop(gettextf("'%s' has no single statistic; use asn_table().", row$id), call. = FALSE)
  }
  r <- res$results[[row$dv]]
  if (row$part == "anova") {
    a <- r$anova[row$ref, ]
    if (a$status != "tested") stop(gettextf("'%s' could not be tested (%s).", row$id, a$status), call. = FALSE)
    esv <- if (es == "none") NULL else a[[es]]
    msev <- if (isTRUE(mse)) a$ss_error / a$df_error else NULL
    return(.asn_fmt_f(a$f, a$df_corr, a$df_error_corr, a$p_corr, esv, es, style, msev))
  }
  if (row$part == "simple") {
    s <- r$simple[row$ref, ]
    if (s$status != "tested") stop(gettextf("'%s' could not be tested (%s).", row$id, s$status), call. = FALSE)
    if (es %in% c("geta2", "eta2")) stop("Simple effects report partial eta squared only.", call. = FALSE)
    esv <- if (es == "none") NULL else s$peta2
    msev <- if (isTRUE(mse)) s$ss_error / s$df_error else NULL
    return(.asn_fmt_f(s$f, s$df_corr, s$df_error_corr, s$p_corr, esv, "peta2", style, msev))
  }
  m <- r$mc[row$ref, ]
  if (m$status != "tested") stop(gettextf("'%s' could not be tested (%s).", row$id, m$status), call. = FALSE)
  .asn_fmt_t(m$t, m$df, m$p_adj, style)
}

# 指定した従属変数が結果にあるか（結果が 1 つでも確かめる．分析できなかった従属変数は理由を添えて止める）
.asn_check_dv <- function(res, dv) {
  if (is.null(dv)) return(invisible(NULL))
  bad <- setdiff(as.character(dv), names(res$results))
  if (!length(bad)) return(invisible(NULL))
  f <- res$failed
  hit <- if (is.null(f)) character(0) else intersect(bad, f$dv)
  if (length(hit)) {
    stop(gettextf("'%s' could not be analysed: %s", hit[1], f$reason[match(hit[1], f$dv)]), call. = FALSE)
  }
  stop(gettextf("Unknown dependent variables: %s", paste(bad, collapse = ", ")), call. = FALSE)
}
