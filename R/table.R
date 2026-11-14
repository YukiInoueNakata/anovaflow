# 表（gt．APA 形式．design.md 3.2・5・6）

# APA 形式の罫線: 表の上下と見出しの下だけ．本体の横線は引かない
.asn_gt_apa <- function(g) {
  gt::tab_options(g,
                  table.border.top.style = "solid", table.border.top.width = gt::px(2), table.border.top.color = "black",
                  table.border.bottom.style = "solid", table.border.bottom.width = gt::px(2),
                  table.border.bottom.color = "black",
                  heading.border.bottom.style = "none",
                  column_labels.border.top.style = "solid", column_labels.border.top.color = "black",
                  column_labels.border.bottom.style = "solid", column_labels.border.bottom.color = "black",
                  table_body.hlines.style = "none", table_body.border.bottom.color = "black",
                  table_body.border.top.style = "none", stub.border.style = "none",
                  heading.align = "left", table.font.size = gt::px(14))
}

.asn_num <- function(x, digits = 2) ifelse(is.na(x), "", formatC(x, digits = digits, format = "f"))

# 記述統計の表: 被験者間の要因を行，被験者内の要因を列（それぞれ設計の順で外側から）．M と SD を横に並べる
.asn_table_desc <- function(r, design, show_n = TRUE, digits = 2, lang = "en", lab = NULL) {
  between <- design$between
  wn <- names(design$within_levels)
  d <- r$desc
  row_key <- if (length(between)) do.call(paste, c(d[between], sep = " / ")) else rep("", nrow(d))
  col_key <- if (length(wn)) do.call(paste, c(d[wn], sep = " / ")) else rep("all", nrow(d))
  rows <- unique(row_key)
  cols <- unique(col_key)
  lab_join <- function(fs) {
    if (!length(fs)) return(rep("all", nrow(d)))
    do.call(paste, c(lapply(fs, function(f) .asn_lab_level(lab, f, d[[f]])), sep = " / "))
  }
  row_lab <- lab_join(between)[match(rows, row_key)]
  col_lab <- lab_join(wn)[match(cols, col_key)]
  out <- data.frame(row = rows, stringsAsFactors = FALSE)
  if (length(between)) {
    n_row <- vapply(rows, function(k) d$n[match(k, row_key)], 1L)
    out$row <- if (show_n) paste0(row_lab, "<br>(<i>n</i> = ", n_row, ")") else row_lab
  }
  for (k in seq_along(cols)) {
    sel <- col_key == cols[k]
    out[[paste0("M_", k)]] <- .asn_num(d$mean[sel][match(rows, row_key[sel])], digits)
    out[[paste0("SD_", k)]] <- .asn_num(d$sd[sel][match(rows, row_key[sel])], digits)
  }
  g <- gt::gt(out)
  g <- gt::fmt_markdown(g, columns = "row")
  g <- gt::cols_label(g, row = if (length(between)) paste(.asn_lab_factor(lab, between), collapse = " / ") else "")
  for (k in seq_along(cols)) {
    g <- gt::cols_label(g, .list = stats::setNames(list(gt::md("*M*"), gt::md("*SD*")),
                                                  c(paste0("M_", k), paste0("SD_", k))))
    if (length(wn)) {
      g <- gt::tab_spanner(g, label = col_lab[k], columns = c(paste0("M_", k), paste0("SD_", k)), id = paste0("sp", k))
    }
  }
  if (length(wn)) {
    g <- gt::tab_spanner(g, label = paste(.asn_lab_factor(lab, wn), collapse = " / "),
                         spanners = paste0("sp", seq_along(cols)))
  }
  if (!length(between)) {
    g <- gt::tab_source_note(g, gt::md(paste0("*N* = ", r$n)))
  }
  g <- gt::tab_header(g, title = .asn_tr("desc", lang))
  g <- gt::cols_align(g, align = "center", columns = -"row")
  .asn_gt_apa(g)
}

# 分散分析・単純主効果の F の表
.asn_table_f <- function(src, effect, at, df1, df2, f, p, peta2, title, digits = 2) {
  out <- data.frame(effect = effect, stringsAsFactors = FALSE)
  if (!is.null(at)) out$at <- at
  out$df <- paste0(.asn_fmt_df(df1), ", ", .asn_fmt_df(df2))
  out$F <- .asn_num(f, digits)
  out$p <- .asn_p_txt(p)
  out$peta2 <- .asn_strip0(.asn_num(peta2, digits))
  g <- gt::gt(out)
  labs <- list(effect = "", df = gt::md("*df*"), F = gt::md("*F*"), p = gt::md("*p*"),
               peta2 = gt::md("*\u03b7*<sub>p</sub><sup>2</sup>"))
  if (!is.null(at)) labs$at <- ""
  g <- gt::cols_label(g, .list = labs)
  g <- gt::tab_header(g, title = title)
  g <- gt::cols_align(g, align = "center", columns = -"effect")
  .asn_gt_apa(g)
}

.asn_table_mc <- function(m, title, digits = 2, lang = "en", lab = NULL) {
  at <- vapply(m$at, function(a) .asn_lab_at(lab, a), "")
  f <- m$effect[1]
  out <- data.frame(at = at, pair = paste(.asn_lab_level(lab, f, m$level1), "-", .asn_lab_level(lab, f, m$level2)),
                    diff = .asn_num(m$difference, digits),
                    t = .asn_num(abs(m$t), digits), df = .asn_fmt_df(m$df), p = .asn_p_txt(m$p),
                    p_adj = .asn_p_txt(m$p_adj), stringsAsFactors = FALSE)
  if (all(at == "")) out$at <- NULL
  g <- gt::gt(out)
  labs <- list(pair = "", diff = "Diff.", t = gt::md("*t*"), df = gt::md("*df*"), p = gt::md("*p*"),
               p_adj = gt::md("*p*<sub>adj</sub>"))
  if (!is.null(out$at)) labs$at <- ""
  g <- gt::cols_label(g, .list = labs)
  g <- gt::tab_header(g, title = title)
  g <- gt::tab_source_note(g, paste0(.asn_tr("adjust", lang), ": ", .asn_tr(paste0("adj_", m$adjust[1]), lang),
                                     if (m$statistic[1] == "welch") paste0("; ", .asn_tr("welch_used", lang))))
  g <- gt::cols_align(g, align = "center", columns = -"pair")
  .asn_gt_apa(g)
}

#' Table of a result
#'
#' Returns an APA-style gt table for a result ID from [asn_list()]: descriptive
#' statistics (`"desc"`), the ANOVA table (`"anova"` or one effect), simple effects
#' (`"simple/time@*"` or one test) or multiple comparisons (`"mc/time"`, one pair, ...).
#'
#' @inheritParams asn_stat
#' @param show_n Show (n = ...) under between-subjects conditions in the descriptive table.
#' @param digits Number of decimals.
#' @return A `gt_tbl` object.
#' @export
asn_table <- function(res, id = "desc", dv = NULL, effect = NULL, at = NULL, pair = NULL, show_n = TRUE,
                      digits = 2) {
  stopifnot(inherits(res, "anovasan"))
  lang <- res$settings$lang
  if (id %in% c("desc", "anova") && length(res$results) > 1 && is.null(dv)) {
    stop("Give 'dv' (or a prefixed ID) when there are several dependent variables.", call. = FALSE)
  }
  if (id %in% c("desc", "anova")) {
    v <- if (is.null(dv)) names(res$results)[1] else dv
    row <- data.frame(id = id, dv = v, kind = id, effect = "", at = "", forms = "table", part = NA, ref = NA)
  } else {
    row <- .asn_locate(res, id, dv, effect = effect, at = at, pair = pair)
  }
  r <- res$results[[row$dv]]
  lab <- res$labels
  if (row$kind == "desc") return(.asn_table_desc(r, res$design, show_n = show_n, digits = digits, lang = lang,
                                                 lab = lab))
  a <- r$anova
  if (row$kind == "anova") {
    k <- if (is.na(row$ref)) which(a$type == "effect" & a$status == "tested") else row$ref
    return(.asn_table_f(NULL, .asn_lab_effect(lab, a$effect[k]), NULL, a$df_corr[k], a$df_error_corr[k], a$f[k],
                        a$p_corr[k], a$peta2[k],
                        .asn_tr("anova", lang), digits))
  }
  if (row$kind == "simple") {
    s <- r$simple
    k <- if (!is.na(row$ref)) row$ref else which(s$effect == row$effect)
    at_txt <- vapply(s$at[k], function(a) .asn_lab_at(lab, a), "")
    return(.asn_table_f(NULL, .asn_lab_effect(lab, s$effect[k]), at_txt, s$df_corr[k], s$df_error_corr[k], s$f[k], s$p_corr[k],
                        s$peta2[k], .asn_tr("simple", lang), digits))
  }
  m <- r$mc
  k <- if (row$kind == "pair") row$ref else if (row$at == "*") which(m$effect == row$effect & lengths(m$at) > 0)
       else which(m$group_id == sub(paste0("^", .asn_id_escape(row$dv), "/"), "", row$id))
  .asn_table_mc(m[k, ], paste0(.asn_tr("mc", lang), ": ", .asn_lab_effect(lab, row$effect)), digits, lang, lab)
}
