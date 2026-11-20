# 図（ggplot）

# 要因の役割: 指定が無ければ「被験者内（設計の順）→ 被験者間（設計の順）」で横軸 → 線 → パネルに入れる．
# 入りきらない要因は，その水準ごとに別の図にする
.anovaflow_fig_roles <- function(factors, within_names, fig_x = NULL, fig_trace = NULL, fig_panel = NULL) {
  given <- c(x = fig_x, trace = fig_trace, panel = fig_panel)
  if (anyDuplicated(given)) stop("The same factor is given to two roles.", call. = FALSE)
  if (!all(given %in% factors)) {
    stop(gettextf("Roles name factors not in this result: %s", paste(setdiff(given, factors), collapse = ", ")),
         call. = FALSE)
  }
  order <- c(factors[factors %in% within_names], factors[!factors %in% within_names])
  rest <- setdiff(order, given)
  roles <- list(x = fig_x, trace = fig_trace, panel = fig_panel)
  for (r in c("x", "trace", "panel")) {
    if (is.null(roles[[r]]) && length(rest)) {
      roles[[r]] <- rest[1]
      rest <- rest[-1]
    }
  }
  roles$split <- rest
  roles
}

.anovaflow_theme_apa <- function() {
  ggplot2::theme_classic(base_size = 12) +
    ggplot2::theme(legend.position = "right", strip.background = ggplot2::element_blank(),
                   plot.caption = ggplot2::element_text(hjust = 0), axis.text = ggplot2::element_text(colour = "black"))
}

# 被験者ごとの値（残す被験者内の要因の条件ごと．省く被験者内の要因は被験者ごとに平均する）．箱ひげ図・
# バイオリンプロット・個人のデータ点に使う
.anovaflow_subject_scores <- function(d, dv, between, within_levels, keep) {
  m <- .anovaflow_long_to_matrix(d, ".id", dv, between, within_levels)
  wn <- names(within_levels)
  w_keep <- wn[wn %in% keep]
  cells <- .anovaflow_within_cells(within_levels)
  key <- if (length(w_keep)) do.call(paste, c(lapply(match(w_keep, wn), function(j) cells[[j]]), sep = "\r")) else
    rep("", max(1, nrow(cells)))
  groups <- unique(key)
  out <- lapply(groups, function(g) {
    val <- rowMeans(m$Y[, key == g, drop = FALSE])
    df <- data.frame(.id = m$ids, value = val, stringsAsFactors = FALSE)
    for (f in between[between %in% keep]) df[[f]] <- as.character(m$between[[match(f, between)]])
    for (j in seq_along(w_keep)) df[[w_keep[j]]] <- cells[[match(w_keep[j], wn)]][match(g, key)]
    df
  })
  do.call(rbind, out)
}

# 有意なペアの線と *（調整済みの p）
.anovaflow_add_sig_lines <- function(p, desc, m, xf, lab, lang, y_range = NULL) {
  m <- m[m$status == "tested" & !is.na(m$p_adj) & m$p_adj < 0.05, ]
  if (nrow(m) == 0) return(p)
  xs <- as.character(desc[[xf]])
  pos <- function(lv) match(.anovaflow_lab_level(lab, xf, lv), xs)
  g <- .anovaflow_sig_geom(desc, y_range)
  top <- g$top
  step <- g$step
  m <- m[order(abs(pos(m$level1) - pos(m$level2))), ]
  seg <- data.frame(x1 = pos(m$level1), x2 = pos(m$level2), y = top + step * seq_len(nrow(m)))
  seg$star <- ifelse(m$p_adj < 0.001, "***", ifelse(m$p_adj < 0.01, "**", "*"))
  tick <- step * 0.3
  p + ggplot2::geom_segment(data = seg, ggplot2::aes(x = .data$x1, xend = .data$x2, y = .data$y, yend = .data$y),
                            inherit.aes = FALSE) +
    ggplot2::geom_segment(data = seg, ggplot2::aes(x = .data$x1, xend = .data$x1, y = .data$y, yend = .data$y - tick),
                          inherit.aes = FALSE) +
    ggplot2::geom_segment(data = seg, ggplot2::aes(x = .data$x2, xend = .data$x2, y = .data$y, yend = .data$y - tick),
                          inherit.aes = FALSE) +
    ggplot2::geom_text(data = seg, ggplot2::aes(x = (.data$x1 + .data$x2) / 2, y = .data$y + tick * 0.4,
                                                label = .data$star), inherit.aes = FALSE, vjust = 0) +
    ggplot2::labs(caption = paste0(p$labels$caption, intToUtf8(10), .anovaflow_wrap(.anovaflow_tr("note_sig", lang))))
}

# 有意の線の高さ: 一番高いエラーバーの上から，範囲の 1 割ずつ上げる．縦軸の範囲があれば，範囲で切った高さを使う
.anovaflow_sig_geom <- function(desc, y_range = NULL) {
  lo <- desc$mean - desc$.err
  hi <- desc$mean + desc$.err
  if (!is.null(y_range)) {
    lo <- pmax(lo, y_range[1])
    hi <- pmin(hi, y_range[2])
  }
  span <- if (is.null(y_range)) diff(range(c(lo, hi), na.rm = TRUE)) else diff(y_range)
  list(top = max(hi, na.rm = TRUE), step = 0.1 * span)
}

# 縦軸の範囲（尺度の範囲）を確かめる．NULL か，小さい順の有限の数 2 つ
.anovaflow_check_y_range <- function(y_range) {
  if (is.null(y_range)) return(NULL)
  if (!is.numeric(y_range) || length(y_range) != 2 || any(!is.finite(y_range)) || y_range[1] >= y_range[2]) {
    stop("'y_range' must be two numbers, smallest first, e.g. c(1, 7).", call. = FALSE)
  }
  as.numeric(y_range)
}

# 縦軸の範囲の注: 尺度の範囲と観測値の最小値・最大値．エラーバーを範囲で切ったらそのことも書く
.anovaflow_y_range_note <- function(y_range, values, clipped, lang) {
  if (is.null(y_range)) return(NULL)
  num <- function(x) format(round(x, 2), trim = TRUE, scientific = FALSE)
  v <- values[is.finite(values)]
  out <- sprintf(.anovaflow_tr("note_y_range", lang), num(y_range[1]), num(y_range[2]), num(min(v)), num(max(v)))
  if (clipped) out <- paste0(out, if (lang == "ja") "" else " ", .anovaflow_tr("note_y_clip", lang))
  .anovaflow_wrap(out)
}

# 縦軸を尺度の範囲にする．目盛りは範囲の中だけに打つ．有意の線を描くときは上に余白を足す（upper）
.anovaflow_apply_y_range <- function(p, y_range, upper = NULL) {
  if (is.null(y_range)) return(p)
  br <- pretty(y_range)
  br <- br[br >= y_range[1] - 1e-9 & br <= y_range[2] + 1e-9]
  top <- max(y_range[2], if (is.null(upper)) -Inf else upper)
  p + ggplot2::scale_y_continuous(breaks = br) + ggplot2::coord_cartesian(ylim = c(y_range[1], top))
}

# 注記を折り返す．英語は語で折る．日本語は空白が無いので幅で折る（全角 1 字を 1，半角を 0.6 と数え，
# 1 行は全角 width * 0.8 字分まで）．英字の語の途中・「p < .05」の中では切らず，「，．）」などを行頭に・「（」を行末に置かない
.anovaflow_wrap <- function(text, width = 40) {
  nl <- intToUtf8(10)
  if (length(text) != 1 || is.na(text) || !nzchar(text)) return(text)
  paras <- strsplit(text, nl, fixed = TRUE)[[1]]
  if (length(paras) > 1) return(paste(vapply(paras, .anovaflow_wrap, "", width = width), collapse = nl))
  if (all(utf8ToInt(text) < 128)) {
    return(paste(strwrap(text, width = round(width * 1.6)), collapse = nl))
  }
  limit <- width * 0.8
  wid <- function(x) sum(ifelse(utf8ToInt(x) < 128, 0.6, 1))
  tok <- regmatches(text, gregexpr("[!-~]+| +|[^ -~]", text, perl = TRUE))[[1]]
  no_head <- "^[\u3001\u3002\uff0c\uff0e\uff09\u300d\u300f\uff1a\uff1b,.)]$"
  open_end <- "[\uff08\u300c\u300e(]$"
  op <- "^[<>=]$"
  # 切れない並びを 1 つのまとまりにする（前の空白はまとまりの頭に持たせる）
  units <- character(0); pend <- ""; prev <- ""
  for (t in tok) {
    if (grepl("^ +$", t)) { pend <- paste0(pend, t); next }
    n <- length(units)
    join <- n > 0 && (grepl(no_head, t, perl = TRUE) || grepl(op, t) || grepl(op, prev) || grepl("^[*]+$", prev) ||
                        grepl(open_end, units[n], perl = TRUE))
    if (join) units[n] <- paste0(units[n], pend, t) else units <- c(units, paste0(pend, t))
    pend <- ""; prev <- t
  }
  # まとまりを行に詰める
  lines <- character(0); cur <- ""
  for (u in units) {
    if (nzchar(cur) && wid(cur) + wid(u) > limit) {
      lines <- c(lines, cur); cur <- sub("^ +", "", u)
    } else {
      cur <- if (nzchar(cur)) paste0(cur, u) else sub("^ +", "", u)
    }
  }
  paste(c(lines, cur), collapse = nl)
}

# 図の種類の既定（"auto"）: 横軸が被験者間の要因なら棒グラフ（別々の群を線でつなぐと続いた量に見えるため），
# 被験者内の要因なら折れ線
.anovaflow_auto_type <- function(type, roles, between) {
  if (type != "auto") return(type)
  if (roles$x %in% between) "bar" else "line"
}

# 1 枚の図
.anovaflow_plot_one <- function(d, roles, dv_label, error, type, caption, n_lab, lab = NULL, raw = NULL,
                          y_range = NULL, y_upper = NULL) {
  d$.x <- factor(d[[roles$x]], levels = unique(d[[roles$x]]))
  d$.lo <- d$mean - d$.err
  d$.hi <- d$mean + d$.err
  if (!is.null(y_range)) {
    # 尺度の範囲を超えるエラーバーは範囲の端で切る（天井・床の近くで，ありえない値まで伸びないように）
    d$.lo <- pmax(d$.lo, y_range[1])
    d$.hi <- pmin(d$.hi, y_range[2])
  }
  # 水準の表示名．(n = ●) の付く水準は，n を斜体にした plotmath の式にする（scale の labels に渡す関数）
  relabel <- function(f, two_lines = FALSE) {
    lv <- unique(as.character(d[[f]]))
    map <- if (!is.null(n_lab[[f]])) stats::setNames(n_lab[[f]][lv], lv) else stats::setNames(lv, lv)
    function(b) .anovaflow_n_exprs(unname(ifelse(b %in% names(map), map[b], b)), two_lines)
  }
  # facet の見出し: 指定した要因の水準だけ (n = ●) を式にする
  facet_lab <- function(f) {
    to <- relabel(f)
    function(labels) {
      out <- lapply(names(labels), function(nm) {
        v <- as.character(labels[[nm]])
        e <- if (nm == f) to(v) else as.expression(v)
        lapply(seq_along(v), function(i) e[i])
      })
      stats::setNames(out, names(labels))
    }
  }
  pd <- ggplot2::position_dodge(width = if (is.null(roles$trace)) 0 else 0.25)
  if (!is.null(roles$trace)) {
    d$.g <- factor(d[[roles$trace]], levels = unique(d[[roles$trace]]))
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$.x, y = .data$mean, group = .data$.g))
  } else {
    p <- ggplot2::ggplot(d, ggplot2::aes(x = .data$.x, y = .data$mean, group = 1))
  }
  if (type %in% c("box", "violin")) {
    raw$.x <- factor(raw[[roles$x]], levels = levels(d$.x))
    if (!is.null(roles$trace)) raw$.g <- factor(raw[[roles$trace]], levels = levels(d$.g))
    aes_fill <- if (!is.null(roles$trace)) {
      ggplot2::aes(x = .data$.x, y = .data$value, fill = .data$.g, group = interaction(.data$.x, .data$.g))
    } else {
      ggplot2::aes(x = .data$.x, y = .data$value)
    }
    p <- ggplot2::ggplot(raw, aes_fill)
    p <- p + if (type == "box") ggplot2::geom_boxplot(position = ggplot2::position_dodge(width = 0.8), width = 0.6,
                                                      outlier.shape = NA) else
      ggplot2::geom_violin(position = ggplot2::position_dodge(width = 0.8), width = 0.7)
    p <- p + ggplot2::stat_summary(fun = mean, geom = "point", shape = 23, size = 2.5, fill = "white",
                                   position = ggplot2::position_dodge(width = 0.8), show.legend = FALSE)
    if (!is.null(roles$trace)) {
      p <- p + ggplot2::scale_fill_grey(start = 0.6, end = 0.95, labels = relabel(roles$trace))
    }
    caption <- attr(raw, "caption")
  } else if (type == "bar") {
    p <- p + ggplot2::geom_col(ggplot2::aes(fill = if (!is.null(roles$trace)) .data$.g else NULL),
                               position = ggplot2::position_dodge(width = 0.9), colour = "black", width = 0.8) +
      ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$.lo, ymax = .data$.hi),
                             position = ggplot2::position_dodge(width = 0.9), width = 0.15) +
      ggplot2::scale_fill_grey(start = 0.4, end = 0.9, labels = if (!is.null(roles$trace)) relabel(roles$trace) else NULL)
  } else {
    if (!is.null(roles$trace)) {
      p <- p + ggplot2::geom_line(ggplot2::aes(linetype = .data$.g), position = pd) +
        ggplot2::geom_point(ggplot2::aes(shape = .data$.g), size = 2.5, position = pd) +
        ggplot2::scale_linetype_discrete(labels = relabel(roles$trace)) +
        ggplot2::scale_shape_discrete(labels = relabel(roles$trace))
    } else {
      p <- p + ggplot2::geom_line(position = pd) + ggplot2::geom_point(size = 2.5, position = pd)
    }
    p <- p + ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$.lo, ymax = .data$.hi), width = 0.1, position = pd)
  }
  if (!is.null(raw) && type %in% c("line", "bar", "box", "violin") && isTRUE(attr(raw, "points"))) {
    raw$.x <- factor(raw[[roles$x]], levels = levels(d$.x))
    if (!is.null(roles$trace)) raw$.g <- factor(raw[[roles$trace]], levels = levels(d$.g))
    pj <- ggplot2::position_jitterdodge(jitter.width = 0.1, dodge.width = if (type == "line") 0.25 else 0.8, seed = 1)
    pt_aes <- if (!is.null(roles$trace)) ggplot2::aes(x = .data$.x, y = .data$value, group = .data$.g) else
      ggplot2::aes(x = .data$.x, y = .data$value)
    p <- p + ggplot2::geom_point(data = raw, pt_aes, inherit.aes = FALSE, position = pj, alpha = 0.5, size = 1,
                                 shape = 21, colour = "grey30", fill = "grey70", show.legend = FALSE)
  }
  p <- p + ggplot2::scale_x_discrete(labels = relabel(roles$x, two_lines = TRUE))
  multi <- ".dv" %in% names(d)
  if (multi) {
    # 従属変数をまとめた図: 従属変数ごとのパネル．縦軸の目盛りは従属変数ごとに変える（単位や大きさが違うため）
    if (!is.null(roles$panel)) {
      p <- p + ggplot2::facet_grid(rows = ggplot2::vars(.data$.dv), cols = ggplot2::vars(.data[[roles$panel]]),
                                   scales = "free_y", labeller = facet_lab(roles$panel))
    } else {
      p <- p + ggplot2::facet_wrap(ggplot2::vars(.data$.dv), scales = "free_y")
    }
  } else if (!is.null(roles$panel)) {
    p <- p + ggplot2::facet_wrap(ggplot2::vars(.data[[roles$panel]]), labeller = facet_lab(roles$panel))
  }
  if (!is.null(roles$panel)) {
    # パネルの並びを水準の順にする（文字のままだと ABC 順になる）
    p$data[[roles$panel]] <- factor(p$data[[roles$panel]], levels = unique(as.character(d[[roles$panel]])))
    for (k in seq_along(p$layers)) {
      ld <- p$layers[[k]]$data
      if (is.data.frame(ld) && roles$panel %in% names(ld)) {
        p$layers[[k]]$data[[roles$panel]] <- factor(ld[[roles$panel]], levels = unique(as.character(d[[roles$panel]])))
      }
    }
  }
  fx <- .anovaflow_lab_factor(lab, roles$x)
  ft <- if (is.null(roles$trace)) NULL else .anovaflow_lab_factor(lab, roles$trace)
  labs <- if (type %in% c("bar", "box", "violin")) ggplot2::labs(x = fx, y = dv_label, fill = ft, caption = caption) else
    ggplot2::labs(x = fx, y = dv_label, linetype = ft, shape = ft, caption = caption)
  .anovaflow_apply_y_range(p + labs + .anovaflow_theme_apa(), y_range, y_upper)
}

#' Figure of a result
#'
#' Plots means with error bars for a result ID from [anovaflow_list()]: the whole design
#' (`"desc"`), an effect (`"anova/group:time"`), simple effects (`"simple/time@*"`,
#' `"simple/time@group=ctrl"`) or the means compared in multiple comparisons.
#'
#' With several dependent variables, `"desc"` without `dv` (or with two or more names in `dv`)
#' gives one figure with a panel for each dependent variable (each with its own y scale). The
#' (n = ...) labels are dropped when the group sizes differ between dependent variables.
#'
#' @inheritParams anovaflow_stat
#' @param dv,effect,at The result by structure (see [anovaflow_stat()]).
#' @param error Error bars: `"sd"` (default), `"se"`, `"ci"` (95% CI), `"cin"` (Cousineau-Morey
#'   normalized CI) or `"cind"` (difference-adjusted normalized CI; Baguley, 2012).
#' @param type `"auto"` (default), `"line"`, `"bar"`, `"box"` (box plot) or `"violin"`. `"auto"` draws
#'   a bar chart when the x axis is a between-subjects factor (separate groups, which a line would
#'   suggest are continuous) and a line graph when it is a within-subjects factor. Box and violin plots
#'   show participants' scores (averaged over omitted within-subject factors) with the mean as a diamond.
#' @param points Overlay participants' scores.
#' @param sig_lines For multiple comparisons of one factor, draw lines with asterisks between
#'   pairs whose adjusted p is below .05 (* p < .05, ** p < .01, *** p < .001).
#' @param fig_x,fig_trace,fig_panel Factors for the x axis, the lines and the panels (bare names or strings).
#' @param show_n Show (n = ...) under between-subjects conditions.
#' @param y_range The range of the scale, e.g. `c(1, 7)`, used as the y axis. Error bars beyond the
#'   range are cut at its ends, and the note gives the range and the observed minimum and maximum.
#'   Lines for significant pairs are drawn above the range. The default is the `y_range` given to
#'   [anovaflow()]; `NULL` lets the axis follow the data.
#' @return A ggplot object, or a list of them when some factors are split into separate figures.
#' @examples
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' anovaflow_fig(res, "desc")
#' anovaflow_fig(res, "desc", error = "cind", points = TRUE)
#' anovaflow_fig(res, "mc/time@group=training")
#' @export
anovaflow_fig <- function(res, id = "desc", dv = NULL, effect = NULL, at = NULL, error = c("sd", "se", "ci", "cin", "cind"),
                    type = c("auto", "line", "bar", "box", "violin"), fig_x = NULL, fig_trace = NULL, fig_panel = NULL,
                    show_n = TRUE, points = FALSE, sig_lines = TRUE, y_range = res$settings$y_range) {
  stopifnot(inherits(res, "anovaflow"))
  y_range <- .anovaflow_check_y_range(y_range)
  # 要因の名前は引用符なしでも文字列でもよい（表の table_rows と同じ）
  nm <- function(q) if (rlang::quo_is_null(q)) NULL else .anovaflow_names_of(q, NULL)
  fig_x <- nm(rlang::enquo(fig_x))
  fig_trace <- nm(rlang::enquo(fig_trace))
  fig_panel <- nm(rlang::enquo(fig_panel))
  error <- match.arg(error)
  type <- match.arg(type)
  lang <- res$settings$lang
  between <- res$design$between
  wn <- names(res$design$within_levels)
  multi <- .anovaflow_multi_dvs(res, id, dv)
  if (!is.null(multi)) {
    if (id != "desc") stop(gettextf("'%s' has no figure.", id), call. = FALSE)
    return(.anovaflow_fig_multi(res, multi, error = error, type = type, fig_x = fig_x, fig_trace = fig_trace,
                          fig_panel = fig_panel, show_n = show_n, points = points, y_range = y_range))
  }
  sp <- .anovaflow_split_dv(res, id, dv)
  if (identical(sp$bare, "desc")) {
    v <- sp$dv
    row <- list(dv = v, kind = "desc", effect = paste(c(between, wn), collapse = ":"), at = "")
  } else {
    row <- .anovaflow_locate(res, id, dv, effect = effect, at = at)
    if (!grepl("fig", row$forms)) stop(gettextf("'%s' has no figure.", row$id), call. = FALSE)
  }
  r <- res$results[[row$dv]]
  d <- r$data
  factors <- strsplit(row$effect, ":", fixed = TRUE)[[1]]
  # 固定した条件があれば，その条件のデータだけで描く．固定した要因は計画からも外す（被験者内の要因を固定したとき，
  # 計画に残すと欠けたセルがあると判断されるため）
  at_txt <- if (row$kind %in% c("simple", "mc") && nzchar(row$at)) row$at else ""
  at_vals <- character(0)
  b_cur <- between
  w_cur <- res$design$within_levels
  if (nzchar(at_txt) && at_txt != "*") {
    at_vals <- if (row$kind == "simple") r$simple$at[[row$ref]] else
      r$mc$at[[match(.anovaflow_strip_dv(row$id, row$dv), r$mc$group_id)]]
    for (f in names(at_vals)) {
      sub <- .anovaflow_subset_design(d, b_cur, w_cur, f, at_vals[[f]])
      d <- sub$data
      b_cur <- sub$between
      w_cur <- sub$within_levels
    }
  } else if (at_txt == "*") {
    src <- if (row$kind == "simple") r$simple$source[r$simple$effect == row$effect][1] else
      r$mc$source[r$mc$effect == row$effect & lengths(r$mc$at) > 0][1]
    factors <- strsplit(src, ":", fixed = TRUE)[[1]]
  }
  keep <- setdiff(unique(factors), names(at_vals))
  desc <- .anovaflow_descriptives(d, ".id", row$dv, b_cur, w_cur, keep = keep)
  pooled <- any(desc$pooled_between)
  err_kind <- if (error == "sd" && pooled) "se" else error
  note_key <- if (error == "sd" && pooled) "error_sd_to_se" else paste0("error_", err_kind)
  # 被験者内の条件が 1 つしか残らないと正規化できないので，ふつうの CI にして注記する
  if (err_kind %in% c("cin", "cind") && all(is.na(desc$cin_lower))) {
    err_kind <- "ci"
    note_key <- "error_cin_to_ci"
  }
  desc$.err <- switch(err_kind, sd = desc$sd, se = desc$se, ci = desc$ci_upper - desc$mean,
                      cin = desc$cin_upper - desc$mean, cind = desc$cind_upper - desc$mean)
  # 被験者内の要因があるのに SD か SE なら，cind が向いていると 1 度だけ案内する
  if (error %in% c("sd", "se") && length(wn) && !isTRUE(getOption("anovaflow.hint_cind_shown"))) {
    options(anovaflow.hint_cind_shown = TRUE)
    hint <- .anovaflow_tr("hint_cind", lang)   # 日英の文は messages.csv から引く（po/ の訳の対象ではない）
    message(hint)
  }
  lab <- res$labels
  caption <- .anovaflow_wrap(.anovaflow_tr(note_key, lang))
  clipped <- !is.null(y_range) && type %in% c("auto", "line", "bar") &&
    any(desc$mean + desc$.err > y_range[2] | desc$mean - desc$.err < y_range[1], na.rm = TRUE)
  yr_note <- .anovaflow_y_range_note(y_range, d[[row$dv]], clipped, lang)
  if (!is.null(yr_note)) caption <- paste0(caption, intToUtf8(10), yr_note)
  # 被験者間の水準の下の (n = ●)
  n_lab <- list()
  if (show_n) {
    for (f in intersect(keep, b_cur)) {
      lv <- unique(as.character(desc[[f]]))
      ids <- d[!duplicated(d$.id), ]
      n_lab[[f]] <- stats::setNames(paste0(.anovaflow_lab_level(lab, f, lv), intToUtf8(10), "(n = ",
                                           vapply(lv, function(l) sum(as.character(ids[[f]]) == l), 1L), ")"),
                                    .anovaflow_lab_level(lab, f, lv))
    }
  }
  raw <- NULL
  if (type %in% c("box", "violin") || points) {
    raw <- .anovaflow_subject_scores(d, row$dv, b_cur, w_cur, keep)
    for (f in keep) raw[[f]] <- .anovaflow_lab_level(lab, f, raw[[f]])
    attr(raw, "points") <- points
    attr(raw, "caption") <- .anovaflow_wrap(.anovaflow_tr(paste0("note_", type), lang))
    if (!is.null(yr_note)) attr(raw, "caption") <- paste0(attr(raw, "caption"), intToUtf8(10), yr_note)
  }
  plot_factors <- setdiff(keep, names(at_vals))
  for (f in keep) desc[[f]] <- .anovaflow_lab_level(lab, f, desc[[f]])
  roles <- .anovaflow_fig_roles(plot_factors, wn, fig_x, fig_trace, fig_panel)
  type <- .anovaflow_auto_type(type, roles, b_cur)
  # 被験者間の要因が図に 2 つ以上あると，水準ごとの人数（周辺の人数）は 1 点の人数と合わない．
  # そのときは水準の (n = ●) を外し，条件（セル）ごとの人数を注に書く
  b_shown <- intersect(plot_factors, b_cur)
  if (show_n && length(b_shown) >= 2) {
    n_lab <- list()
    ids <- d[!duplicated(d$.id), ]
    cn <- as.integer(table(interaction(ids[b_shown], drop = TRUE)))
    rng <- if (min(cn) == max(cn)) as.character(cn[1]) else paste0(min(cn), "\u2013", max(cn))
    caption <- paste0(caption, intToUtf8(10), .anovaflow_wrap(sprintf(.anovaflow_tr("note_cell_n", lang), rng)))
    if (!is.null(raw)) attr(raw, "caption") <- paste0(attr(raw, "caption"), intToUtf8(10),
                                                       .anovaflow_wrap(sprintf(.anovaflow_tr("note_cell_n", lang), rng)))
  }
  title_at <- if (length(at_vals)) .anovaflow_lab_at(lab, at_vals) else NULL
  if (length(roles$split) == 0) {
    sig <- row$kind == "mc" && sig_lines && at_txt != "*" && is.null(roles$trace) && is.null(roles$panel)
    y_upper <- NULL
    if (sig && !is.null(y_range)) {
      # 有意の線は尺度の範囲の上に描くので，その分だけ縦軸を上に延ばす（目盛りは範囲の中だけ）
      mm <- r$mc[r$mc$group_id == .anovaflow_strip_dv(row$id, row$dv), ]
      k <- sum(mm$status == "tested" & !is.na(mm$p_adj) & mm$p_adj < 0.05)
      g <- .anovaflow_sig_geom(desc, y_range)
      if (k > 0) y_upper <- g$top + g$step * (k + 0.6)
    }
    p <- .anovaflow_plot_one(desc, roles, .anovaflow_lab_dv(lab, row$dv), error, type, caption, n_lab, lab, raw,
                       y_range = y_range, y_upper = y_upper)
    # 多重比較の図: 1 つの要因の平均に，有意なペアの線と * を描く
    if (sig) {
      gid <- .anovaflow_strip_dv(row$id, row$dv)
      p <- .anovaflow_add_sig_lines(p, desc, r$mc[r$mc$group_id == gid, ], roles$x, lab, lang, y_range)
    }
    return(if (is.null(title_at)) p else p + ggplot2::ggtitle(title_at))
  }
  split_key <- .anovaflow_split_key(desc, roles$split, lab)   # タイトルの要因名・水準名もラベル辞書で表示する
  out <- lapply(unique(split_key), function(k) {
    rk <- if (is.null(raw)) NULL else {
      sk <- .anovaflow_split_key(raw, roles$split, lab)
      structure(raw[sk == k, , drop = FALSE], points = points)
    }
    .anovaflow_plot_one(desc[split_key == k, ], roles, .anovaflow_lab_dv(lab, row$dv), error, type, caption, n_lab, lab, rk,
                  y_range = y_range) +
      ggplot2::ggtitle(paste(c(title_at, k), collapse = ", "))
  })
  if (length(out) > 20) message(gettextf("%d figures were made.", length(out)))
  stats::setNames(out, unique(split_key))
}

# 従属変数をまとめた図: 従属変数ごとにパネルを分け，縦軸の目盛りは従属変数ごと．
# パネルの中の要因の役割は 1 つの従属変数の図と同じ．群の人数が従属変数のあいだでそろわなければ (n = ●) を出さない
.anovaflow_fig_multi <- function(res, dvs, error, type, fig_x = NULL, fig_trace = NULL, fig_panel = NULL, show_n = TRUE,
                           points = FALSE, y_range = NULL) {
  lang <- res$settings$lang
  lab <- res$labels
  between <- res$design$between
  wl <- res$design$within_levels
  wn <- names(wl)
  keep <- c(between, wn)
  dv_lab <- make.unique(vapply(dvs, function(v) .anovaflow_lab_dv(lab, v), ""), sep = " ")
  descs <- list()
  raws <- list()
  notes <- character(0)
  n_by <- list()
  for (i in seq_along(dvs)) {
    r <- res$results[[dvs[i]]]
    d <- r$data
    desc <- .anovaflow_descriptives(d, ".id", dvs[i], between, wl, keep = keep)
    pooled <- any(desc$pooled_between)
    err_kind <- if (error == "sd" && pooled) "se" else error
    note_key <- if (error == "sd" && pooled) "error_sd_to_se" else paste0("error_", err_kind)
    if (err_kind %in% c("cin", "cind") && all(is.na(desc$cin_lower))) {
      err_kind <- "ci"
      note_key <- "error_cin_to_ci"
    }
    desc$.err <- switch(err_kind, sd = desc$sd, se = desc$se, ci = desc$ci_upper - desc$mean,
                        cin = desc$cin_upper - desc$mean, cind = desc$cind_upper - desc$mean)
    notes <- c(notes, note_key)
    ids <- d[!duplicated(d$.id), , drop = FALSE]
    n_by[[i]] <- lapply(stats::setNames(between, between), function(f) table(as.character(ids[[f]])))
    if (type %in% c("box", "violin") || points) {
      raw <- .anovaflow_subject_scores(d, dvs[i], between, wl, keep)
      for (f in keep) raw[[f]] <- .anovaflow_lab_level(lab, f, raw[[f]])
      raw$.dv <- dv_lab[i]
      raws[[i]] <- raw
    }
    for (f in keep) desc[[f]] <- .anovaflow_lab_level(lab, f, desc[[f]])
    desc$.dv <- dv_lab[i]
    descs[[i]] <- desc
  }
  if (error %in% c("sd", "se") && length(wn) && !isTRUE(getOption("anovaflow.hint_cind_shown"))) {
    options(anovaflow.hint_cind_shown = TRUE)
    hint <- .anovaflow_tr("hint_cind", lang)   # 日英の文は messages.csv から引く（po/ の訳の対象ではない）
    message(hint)
  }
  cols <- Reduce(intersect, lapply(descs, names))
  desc <- do.call(rbind, lapply(descs, function(x) x[, cols, drop = FALSE]))
  desc$.dv <- factor(desc$.dv, levels = dv_lab)
  caption <- .anovaflow_wrap(paste(vapply(unique(notes), function(k) .anovaflow_tr(k, lang), ""), collapse = " "))
  if (!is.null(y_range)) {
    clipped <- type %in% c("auto", "line", "bar") &&
      any(desc$mean + desc$.err > y_range[2] | desc$mean - desc$.err < y_range[1], na.rm = TRUE)
    vals <- unlist(lapply(dvs, function(v) res$results[[v]]$data[[v]]))
    caption <- paste0(caption, intToUtf8(10), .anovaflow_y_range_note(y_range, vals, clipped, lang))
  }
  raw <- NULL
  if (length(raws)) {
    rc <- Reduce(intersect, lapply(raws, names))
    raw <- do.call(rbind, lapply(raws, function(x) x[, rc, drop = FALSE]))
    raw$.dv <- factor(raw$.dv, levels = dv_lab)
    attr(raw, "points") <- points
    attr(raw, "caption") <- .anovaflow_wrap(.anovaflow_tr(paste0("note_", type), lang))
  }
  # 被験者間の水準の下の (n = ●): 従属変数のあいだで人数がそろうときだけ
  n_lab <- list()
  same_n <- all(vapply(n_by, function(x) identical(x, n_by[[1]]), TRUE))
  if (show_n && same_n) {
    for (f in between) {
      lv <- unique(as.character(desc[[f]]))
      tb <- n_by[[1]][[f]]
      names(tb) <- .anovaflow_lab_level(lab, f, names(tb))
      n_lab[[f]] <- stats::setNames(paste0(lv, intToUtf8(10), "(n = ", as.integer(tb[lv]), ")"), lv)
    }
  }
  roles <- .anovaflow_fig_roles(keep, wn, fig_x, fig_trace, fig_panel)
  type <- .anovaflow_auto_type(type, roles, between)
  ylab <- .anovaflow_tr("fig_mean", lang)
  if (length(roles$split) == 0) {
    return(.anovaflow_plot_one(desc, roles, ylab, error, type, caption, n_lab, lab, raw, y_range = y_range))
  }
  split_key <- .anovaflow_split_key(desc, roles$split, lab)   # タイトルの要因名・水準名もラベル辞書で表示する
  out <- lapply(unique(split_key), function(k) {
    rk <- if (is.null(raw)) NULL else {
      sk <- .anovaflow_split_key(raw, roles$split, lab)
      structure(raw[sk == k, , drop = FALSE], points = points, caption = attr(raw, "caption"))
    }
    .anovaflow_plot_one(desc[split_key == k, ], roles, ylab, error, type, caption, n_lab, lab, rk, y_range = y_range) +
      ggplot2::ggtitle(k)
  })
  stats::setNames(out, unique(split_key))
}

# "水準名\n(n = 6)" を，n を斜体にした plotmath の式にする．
# 横軸は 2 行（two_lines = TRUE），凡例とパネルの見出しは 1 行（2 行だと凡例の項目が重なるため）．
# 水準名は文字の定数として式に入れるので，記号を含んでも式として解釈されない．(n = ●) の無い名前はそのまま文字で返す
.anovaflow_n_exprs <- function(x, two_lines = FALSE) {
  x <- as.character(x)
  m <- regmatches(x, regexec("^(.*)\n[(]n = ([0-9]+)[)]$", x))
  if (!any(lengths(m) > 0)) return(x)
  as.expression(lapply(seq_along(x), function(i) {
    if (!length(m[[i]])) return(x[i])
    lev <- m[[i]][2]
    k <- m[[i]][3]
    if (two_lines) bquote(atop(.(lev), "(" * italic(n) ~ "=" ~ .(k) * ")")) else
      bquote(.(lev) ~ "(" * italic(n) ~ "=" ~ .(k) * ")")
  }))
}

# ID の頭の従属変数の名前（"score/"）を外す．名前を正規表現に埋め込まない（"s[1]" のような名前でも誤らない）
.anovaflow_strip_dv <- function(id, dv) {
  pre <- paste0(.anovaflow_id_escape(dv), "/")
  if (startsWith(id, pre)) substring(id, nchar(pre) + 1) else id
}

# 図を分けるときの見出し（"群 = 統制, 時期 = 事前"）．要因名・水準名はラベル辞書で表示する
.anovaflow_split_key <- function(x, split, lab) {
  do.call(paste, c(lapply(split, function(f) {
    paste0(.anovaflow_lab_factor(lab, f), " = ", .anovaflow_lab_level(lab, f, as.character(x[[f]])))
  }), sep = ", "))
}
