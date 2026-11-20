# Rmd の見出しつきの出力 anovaflow_report()
#
# 見出しは 3 階層: 従属変数 → 節（記述統計・分散分析・下位検定・前提の確認）→ 全体の分析で有意だった効果．
# その先の段（単純交互作用・単純主効果・多重比較）は見出しにせず，表の題で区別する．
# 表は gt の HTML（as_raw_html），図は fig_dir に PNG で保存して Markdown の画像として埋め込む（
# まず HTML の出力向け）．

#' Markdown report with headings for R Markdown
#'
#' Call inside a chunk with `results = "asis"`. Writes headings, tables, figures and
#' inline statistics for every dependent variable.
#'
#' @param res An `anovaflow` object.
#' @param level Heading level of the dependent variable (2 gives `##`).
#' @param sections Sections to include.
#' @param table,fig Include tables and figures.
#' @param fig_dir Directory for the figure files.
#' @param fig_width,fig_height Figure size in inches.
#' @param split Unit of the tables of follow-up tests: `"effect"` (default; one table per effect,
#'   conditions in a column), `"none"` (one table per overall effect) or `"condition"` (one table
#'   per fixed condition).
#' @return The Markdown text, invisibly (it is also printed).
#' @examples
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' \donttest{
#' anovaflow_report(res, fig_dir = tempdir())
#' }
#' @export
anovaflow_report <- function(res, level = 2, sections = c("desc", "anova", "followup", "check"), table = TRUE, fig = TRUE,
                       fig_dir = "anovaflow_figs", fig_width = 5, fig_height = 3.5,
                       split = c("effect", "none", "condition")) {
  stopifnot(inherits(res, "anovaflow"))
  split <- match.arg(split)
  lang <- res$settings$lang
  tr <- function(k) .anovaflow_tr(k, lang)
  lab <- res$labels
  h <- function(k) paste(rep("#", level + k), collapse = "")
  multi <- length(res$results) > 1
  out <- character(0)
  emit <- function(...) out <<- c(out, paste0(...), "")
  gt_html <- function(g) as.character(gt::as_raw_html(g, inline_css = TRUE))
  n_fig <- 0L
  fig_md <- function(p, name) {
    if (!fig) return(invisible(NULL))
    dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)
    plots <- if (inherits(p, "ggplot")) list(p) else p
    for (k in seq_along(plots)) {
      # 通し番号と名前のハッシュで，英数字以外の名前（日本語の従属変数名など）でもぶつからない名前にする
      n_fig <<- n_fig + 1L
      f <- file.path(fig_dir, paste0(.anovaflow_file_stub(n_fig, paste0(name, "_", k)), ".png"))
      ggplot2::ggsave(f, plots[[k]], width = fig_width, height = fig_height, dpi = 150)
      emit("![](<", gsub("\\", "/", f, fixed = TRUE), ">)")   # 空白を含むパスも Markdown の画像として読めるように < > で囲む
    }
  }
  id_of <- function(v, id) if (multi) paste0(.anovaflow_id_escape(v), "/", id) else id
  for (v in names(res$results)) {
    r <- res$results[[v]]
    emit(h(0), " ", .anovaflow_lab_dv(lab, v))
    if ("desc" %in% sections) {
      emit(h(1), " ", tr("desc"))
      if (table) emit(gt_html(anovaflow_table(res, id_of(v, "desc"), dv = v)))
      fig_md(anovaflow_fig(res, "desc", dv = v), paste0(v, "_desc"))
    }
    if ("anova" %in% sections) {
      emit(h(1), " ", tr("anova"))
      if (table) emit(gt_html(anovaflow_table(res, "anova", dv = v)))
      a <- r$anova
      for (k in which(a$type == "effect" & a$status == "tested")) {
        facs <- .anovaflow_factors_of(a$effect_id[k], res$design$between, names(res$design$within_levels))
        emit("- ", .anovaflow_lab_effect(lab, a$effect[k]), ": ", anovaflow_stat(res, id_of(v, .anovaflow_make_id("anova", facs))))
      }
    }
    if ("followup" %in% sections && (nrow(r$simple) || nrow(r$mc))) {
      emit(h(1), " ", tr("simple"))
      col_of <- function(t, cn) if (cn %in% names(t)) t[[cn]] else character(0)
      sources <- unique(c(col_of(r$simple, "source"), col_of(r$mc, "source")))
      for (src in sources) {
        emit(h(2), " ", .anovaflow_lab_effect(lab, src))
        s <- if (nrow(r$simple)) r$simple[r$simple$source == src, ] else r$simple
        # 表の単位
        if (table && nrow(s)) {
          at_key <- vapply(s$at, function(a) .anovaflow_lab_at(lab, a), "")
          groups <- switch(split, effect = split(seq_len(nrow(s)), factor(s$effect, levels = unique(s$effect))),
                           none = list(seq_len(nrow(s))),
                           condition = split(seq_len(nrow(s)), factor(at_key, levels = unique(at_key))))
          for (gi in groups) {
            g <- .anovaflow_table_f(NULL, .anovaflow_lab_effect(lab, s$effect[gi]), at_key[gi], s$df_corr[gi],
                              s$df_error_corr[gi], s$f[gi], s$p_corr[gi], s$peta2[gi], tr("simple"), lang = lang)
            emit(gt_html(.anovaflow_finish_table(g, number = getOption("anovaflow.number", TRUE))))   # anovaflow_table() と同じ仕上げ
          }
        }
        for (e in unique(col_of(s, "effect"))) {
          for (k in which(s$effect == e & s$status == "tested")) {
            emit("- ", .anovaflow_lab_effect(lab, e), " (", .anovaflow_lab_at(lab, s$at[[k]]), "): ", anovaflow_stat(res, id_of(v, s$id[k])))
          }
        }
        m <- if (nrow(r$mc)) r$mc[r$mc$source == src, ] else r$mc
        for (g in unique(col_of(m, "group_id"))) {
          if (table) emit(gt_html(anovaflow_table(res, id_of(v, g))))
        }
      }
      emit("*", tr("explore_note"), "*")
    }
    if ("check" %in% sections && res$settings$check) {
      emit(h(1), " ", tr("sphericity"))
      if (!is.null(r$sphericity)) {
        s <- r$sphericity
        emit(paste0("- ", s$effect, ": ", .anovaflow_strip0(sprintf("%.3f", s$statistic)), ", p ", .anovaflow_fmt_p(s$p),
                    ", GG = ", .anovaflow_strip0(sprintf("%.3f", s$gg)), collapse = "\n"))
      }
    }
    if (length(r$notes)) {
      for (nt in r$notes) emit("> ", sprintf(tr(paste0("note_", sub(":.*$", "", nt))), sub("^[^:]*:", "", nt)))
    }
  }
  txt <- paste(out, collapse = "\n")
  cat(txt)
  invisible(txt)
}
