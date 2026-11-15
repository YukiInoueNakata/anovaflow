# 印刷（原版風の表と結果の一覧．design.md 3.1・3.2・8）

# 見出しの言葉（inst/i18n/messages.csv．R のコードに ASCII 以外の文字を書かないため，実行時に読む）
.asn_dict_env <- new.env(parent = emptyenv())
.asn_tr <- function(key, lang = "en") {
  if (is.null(.asn_dict_env$tab)) {
    f <- system.file("i18n", "messages.csv", package = "anovasan")
    .asn_dict_env$tab <- if (nzchar(f)) {
      utils::read.csv(f, stringsAsFactors = FALSE, encoding = "UTF-8", fileEncoding = "UTF-8")
    } else {
      data.frame(key = character(0), en = character(0), ja = character(0))
    }
  }
  tab <- .asn_dict_env$tab
  k <- match(key, tab$key)
  if (is.na(k)) return(key)
  out <- tab[[lang]][k]
  if (is.null(out) || is.na(out) || !nzchar(out)) tab$en[k] else out
}

.asn_rule <- function(title) cat("\n== ", title, " ==\n", sep = "")

# 数値の列を丸めて表として印刷する
.asn_print_df <- function(df, digits = 3) {
  df <- as.data.frame(df)
  for (j in seq_along(df)) {
    x <- df[[j]]
    if (is.numeric(x)) {
      df[[j]] <- ifelse(is.na(x), "", formatC(x, digits = digits, format = "f", drop0trailing = FALSE))
      if (all(x == round(x), na.rm = TRUE)) df[[j]] <- ifelse(is.na(x), "", as.character(x))
    }
  }
  print(df, row.names = FALSE, right = TRUE)
}

.asn_p_txt <- function(p) ifelse(is.na(p), "", ifelse(p < 0.001, "< .001", .asn_strip0(sprintf("%.3f", p))))

#' @export
print.anovasan <- function(x, lang = NULL, ...) {
  lang <- if (is.null(lang)) x$settings$lang else lang
  tr <- function(k) .asn_tr(k, lang)
  between <- x$design$between
  wl <- x$design$within_levels
  lab <- x$labels
  at_lab <- function(a) vapply(a, function(z) .asn_lab_at(lab, z, sep = ","), "")
  if (!is.null(x$failed) && nrow(x$failed)) {
    .asn_rule(tr("dv_failed"))
    for (k in seq_len(nrow(x$failed))) cat(.asn_lab_dv(lab, x$failed$dv[k]), ": ", x$failed$reason[k], "\n", sep = "")
  }
  for (v in names(x$results)) {
    r <- x$results[[v]]
    .asn_rule(paste0(tr("dv"), ": ", .asn_lab_dv(lab, v)))
    lv_txt <- function(f, lv) paste0(.asn_lab_factor(lab, f), " (", paste(.asn_lab_level(lab, f, lv), collapse = ", "), ")")
    cat(tr("between"), ": ", if (length(between)) paste(vapply(between, function(f) lv_txt(f, levels(r$data[[f]])), ""),
                                                          collapse = "; ") else tr("none"), "\n", sep = "")
    cat(tr("within"), ": ", if (length(wl)) paste(mapply(lv_txt, names(wl), wl), collapse = "; ") else tr("none"),
        "\n", sep = "")
    cat(tr("n_used"), ": ", r$n, if (nrow(r$excluded)) paste0("  (", tr("excluded"), ": ", nrow(r$excluded), ")"),
        "\n", sep = "")

    .asn_rule(tr("desc"))
    d <- as.data.frame(r$desc[, c(between, names(wl), "n", "mean", "sd")])
    for (f in c(between, names(wl))) d[[f]] <- .asn_lab_level(lab, f, d[[f]])
    names(d)[seq_along(c(between, names(wl)))] <- .asn_lab_factor(lab, c(between, names(wl)))
    .asn_print_df(d)

    .asn_rule(tr("anova"))
    a <- r$anova
    show <- data.frame(source = ifelse(a$type == "effect", .asn_lab_effect(lab, a$effect), a$effect), SS = a$ss, df = ifelse(a$type == "effect", a$df_corr, a$df),
                       MS = ifelse(a$type == "effect", a$ss / a$df_corr, a$ss / a$df), F = a$f, p = .asn_p_txt(a$p_corr),
                       peta2 = a$peta2, geta2 = a$geta2, stringsAsFactors = FALSE)
    names(show)[1] <- tr("source")
    .asn_print_df(show)
    used <- unique(a$epsilon_method[a$type == "effect" & a$epsilon_method != "none"])
    if (length(used)) cat(tr("corrected"), ": ", paste(toupper(used), collapse = ", "), "\n", sep = "")

    if (!is.null(r$sphericity) && (x$settings$check || r$sphericity_method != "none")) {
      .asn_rule(tr("sphericity"))
      s <- r$sphericity
      .asn_print_df(data.frame(effect = s$effect, statistic = s$statistic, chi = s$chi, df = s$df,
                               p = .asn_p_txt(s$p), GG = s$gg, HF = s$hf, CM = s$cm, LB = s$lb))
    }
    if (x$settings$check) {
      lv <- r$levene[r$levene$status != "not_applicable", ]
      if (nrow(lv)) {
        .asn_rule(tr("levene"))
        .asn_print_df(data.frame(cell = lv$within_cell, F = lv$statistic, df1 = lv$df1, df2 = lv$df2,
                                 p = .asn_p_txt(lv$p), status = lv$status))
      }
      .asn_rule(tr("normality"))
      nt <- r$normality$test
      .asn_print_df(data.frame(W = nt$statistic, p = .asn_p_txt(nt$p), n = nt$n, status = nt$status))
    }

    if (nrow(r$simple)) {
      .asn_rule(tr("simple"))
      s <- r$simple
      .asn_print_df(data.frame(effect = .asn_lab_effect(lab, s$effect), at = at_lab(s$at), SS = s$ss, df = s$df_corr, df_error = s$df_error_corr,
                               F = s$f, p = .asn_p_txt(s$p_corr), peta2 = s$peta2,
                               status = ifelse(s$status == "tested", "", s$status)))
    }
    if (nrow(r$mc)) {
      .asn_rule(paste0(tr("mc"), " (", tr("adjust"), ": ", r$mc$adjust[1],
                       if (r$welch) paste0("; ", tr("welch_used")), ")"))
      m <- r$mc
      pair <- vapply(seq_len(nrow(m)), function(k) {
        paste(.asn_lab_level(lab, m$effect[k], c(m$level1[k], m$level2[k])), collapse = "-")
      }, "")
      .asn_print_df(data.frame(effect = .asn_lab_effect(lab, m$effect), at = at_lab(m$at), pair = pair,
                               diff = m$difference, t = abs(m$t), df = m$df, p = .asn_p_txt(m$p),
                               p_adj = .asn_p_txt(m$p_adj)))
    }
    if (nrow(r$simple) || nrow(r$mc)) cat(tr("explore_note"), "\n")
    if (length(r$notes)) {
      .asn_rule(tr("notes"))
      for (nt in r$notes) {
        kind <- sub(":.*$", "", nt)
        cat(sprintf(tr(paste0("note_", kind)), sub("^[^:]*:", "", nt)), "\n")
      }
    }
  }
  .asn_rule(tr("list"))
  l <- asn_list(x)
  print(as.data.frame(l[, c("id", "forms")]), row.names = FALSE, right = FALSE)
  invisible(x)
}
