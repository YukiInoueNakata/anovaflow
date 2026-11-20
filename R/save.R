# 書き出し
#
# - 図: png・svg・pdf（ggplot2::ggsave．svg は svglite）．Word・Excel には PNG に SVG を添えて貼る（R/svgblip.R．「図形に変換」で編集できる）．
# - 表: html・png（gt::gtsave．png は webshot2 と Chrome 系のブラウザが要る）・docx（gt::gtsave の後で .anovaflow_docx_fix が罫線とタイトルを直す．R/docx.R）．
# - まとめて書き出すとき，docx は 1 つのファイル（officer）にまとめ，png・svg は結果ごとのファイルにする．
#   ファイル名は ID をそのまま使わず，通し番号 + ID の記号を "_" に替えたもの + ID の短いハッシュにする．
#   ID とファイルの対応表を返し，同じ内容を CSV でも書き出す．
# - Excel（xlsx）は openxlsx2 で gt の表から組み立てる（R/xlsx.R）．図は画像として貼る．まとめるときは 1 シート 1 表・1 図．
#   ファイルの拡張子が xlsx でも，図があれば what の既定は表（xlsx は表が主）．

.anovaflow_need <- function(pkg, why) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop(gettextf("Package '%s' is needed to %s. Install it with install.packages(\"%s\").", pkg, why, pkg),
         call. = FALSE)
  }
}

# ID の短いハッシュ（16 進 6 桁．ファイル名が重ならないように）
.anovaflow_short_hash <- function(x) {
  v <- utf8ToInt(enc2utf8(x))
  h <- 5381
  for (k in v) h <- (h * 33 + k) %% 16777213
  sprintf("%06x", as.integer(h))
}

.anovaflow_file_stub <- function(i, id) {
  sprintf("%02d_%s_%s", i, gsub("[^A-Za-z0-9]+", "_", id), .anovaflow_short_hash(id))
}

#' Save a table or figure
#'
#' @param res An `anovaflow` object, or a table from [anovaflow_table()] or a figure from [anovaflow_fig()]
#'   that you have modified (then `id` is not needed). Word files keep the package's rules,
#'   spacing and fonts, which may override some changes made with gt (see the vignette).
#' @param id A result ID from [anovaflow_list()].
#' @param file Output file. The extension chooses the format: `png`, `svg`, `pdf`
#'   (figures; `png` also for tables), `html`, `docx` or `xlsx` (tables; `docx` and `xlsx` also for figures,
#'   which are pasted into Excel as images).
#' @param what `"table"` or `"fig"`. By default a figure for `png`/`svg`/`pdf` when the
#'   result has one, otherwise a table.
#' @param width,height,dpi Size of figures (inches) and resolution.
#' @param overwrite Overwrite an existing file.
#' @param ... Passed to [anovaflow_table()] or [anovaflow_fig()].
#' @return The path, invisibly.
#' @examples
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' \donttest{
#' anovaflow_save(res, "anova", file.path(tempdir(), "anova.html"), overwrite = TRUE)
#' anovaflow_save(res, "desc", file.path(tempdir(), "desc.png"), overwrite = TRUE)
#' }
#' @export
anovaflow_save <- function(res, id, file, what = NULL, width = 5, height = 3.5, dpi = 300, overwrite = FALSE, ...) {
  if (file.exists(file) && !overwrite) {
    stop(gettextf("'%s' exists. Use overwrite = TRUE.", file), call. = FALSE)
  }
  ext <- tolower(tools::file_ext(file))
  # 手を加えた表（gt）や図（ggplot）をそのまま渡したとき（微調整の後も Word の体裁を保つため）
  if (inherits(res, "gt_tbl") || inherits(res, "ggplot")) {
    return(.anovaflow_save_object(res, file, ext, width, height, dpi))
  }
  stopifnot(inherits(res, "anovaflow"))
  # ... のうち dv だけを評価する（list(...) にすると table_rows = A のような裸の名前まで評価して止まる）
  dots <- rlang::enquos(...)
  dv <- if ("dv" %in% names(dots)) rlang::eval_tidy(dots[["dv"]]) else NULL
  # 従属変数が複数で dv を指定しない記述統計・分散分析表は，まとめた表（anovaflow_table() と同じ）
  bare <- if (!is.null(.anovaflow_multi_dvs(res, id, dv))) id else .anovaflow_split_dv(res, id, dv)$bare
  forms <- if (bare %in% c("desc", "anova")) c("desc" = "table,fig", "anova" = "table")[[bare]] else
    .anovaflow_locate(res, id, dv)$forms
  if (is.null(what)) {
    what <- if (ext %in% c("png", "svg", "pdf") && grepl("fig", forms)) "fig" else "table"
  }
  what <- match.arg(what, c("table", "fig"))
  if (!grepl(what, forms)) {
    msg <- if (what == "fig") gettextf("'%s' has no figure.", id) else gettextf("'%s' has no table.", id)
    stop(msg, call. = FALSE)
  }
  if (what == "fig") {
    p <- anovaflow_fig(res, id, ...)
    if (!inherits(p, "ggplot")) {
      stop("This ID gives several figures; save them with anovaflow_save_all() or ggplot2::ggsave().", call. = FALSE)
    }
    .anovaflow_save_object(p, file, ext, width, height, dpi)
  } else {
    .anovaflow_save_object(anovaflow_table(res, id, ...), file, ext, width, height, dpi)
  }
}

# 表（gt）か図（ggplot）を 1 つ書き出す．表の Word は R/docx.R が体裁を直す（表に付けた属性 anovaflow_docx を読む）
.anovaflow_save_object <- function(x, file, ext, width, height, dpi) {
  if (ext == "xlsx") {
    nm <- if (inherits(x, "ggplot")) "Figure" else "Table"
    return(.anovaflow_write_xlsx(stats::setNames(list(x), nm), file, width, height, dpi))
  }
  if (inherits(x, "ggplot")) {
    if (ext == "docx") {
      .anovaflow_need("officer", gettext("write Word files"))
      ff <- .anovaflow_fig_files(x, width, height, dpi)   # PNG と SVG（R/svgblip.R．Word で「図形に変換」できる）
      on.exit(unlink(unlist(ff)), add = TRUE)
      doc <- officer::body_add_img(officer::read_docx(), ff$png, width = width, height = height)
      print(doc, target = file)
      .anovaflow_ooxml_add_svg(file, ff$png, ff$svg)
    } else if (ext %in% c("png", "svg", "pdf")) {
      if (ext == "svg") .anovaflow_need("svglite", gettext("write SVG files"))
      ggplot2::ggsave(file, x, width = width, height = height, dpi = dpi, bg = "white")
    } else {
      stop("Figures can be saved as png, svg, pdf, docx or xlsx.", call. = FALSE)
    }
  } else {
    if (!ext %in% c("html", "png", "docx")) stop("Tables can be saved as html, png, docx or xlsx.", call. = FALSE)
    if (ext == "png") .anovaflow_need("webshot2", gettext("write tables as PNG"))
    if (ext == "docx") .anovaflow_gtsave_docx(x, file) else if (ext == "png") .anovaflow_gtsave_png(x, file) else gt::gtsave(x, file)
  }
  invisible(file)
}

#' Save all main tables and figures
#'
#' Saves the descriptive statistics, the ANOVA table, the figures of the effects,
#' the simple effects and the multiple comparisons. A `docx` gathers everything
#' into one file; `png` and `svg` write one file per result.
#'
#' @param res An `anovaflow` object.
#' @param dir Output directory.
#' @param format One or more of `"docx"`, `"png"`, `"svg"`, `"xlsx"`. `"xlsx"` (not in the default;
#'   needs openxlsx2) writes one workbook with a sheet for each table and figure.
#' @param overwrite Overwrite existing files.
#' @param width,height,dpi Size of figures and resolution.
#' @return A data frame mapping IDs to files (also written as `files.csv`), invisibly.
#' @examples
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' \donttest{
#' anovaflow_save_all(res, file.path(tempdir(), "anovaflow_out"), format = "svg", overwrite = TRUE)
#' }
#' @export
anovaflow_save_all <- function(res, dir, format = c("docx", "png", "svg"), overwrite = FALSE, width = 5, height = 3.5,
                         dpi = 300) {
  stopifnot(inherits(res, "anovaflow"))
  format <- match.arg(format, c("docx", "png", "svg", "xlsx"), several.ok = TRUE)
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  l <- anovaflow_list(res)
  multi <- length(res$results) > 1
  pick <- l$kind %in% c("desc", "anova") & l$effect == "" |
    (l$kind == "anova" & l$effect != "") |
    (l$kind == "simple" & l$at == "*") |
    (l$kind == "mc")
  items <- l[pick, ]
  jobs <- list()
  for (k in seq_len(nrow(items))) {
    it <- items[k, ]
    bare <- if (multi) sub("^[^/]*/", "", it$id) else it$id
    if (grepl("table", it$forms) && !(it$kind == "anova" && it$effect != "")) {
      jobs[[length(jobs) + 1L]] <- list(id = it$id, bare = bare, dv = it$dv, what = "table")
    }
    if (grepl("fig", it$forms) && it$kind != "mc") {
      jobs[[length(jobs) + 1L]] <- list(id = it$id, bare = bare, dv = it$dv, what = "fig")
    }
  }
  out <- list()
  done <- 0L
  tryCatch({
    if ("docx" %in% format) {
      .anovaflow_need("officer", gettext("write Word files"))
      f <- file.path(dir, "anovaflow_results.docx")
      if (file.exists(f) && !overwrite) stop(gettextf("'%s' exists. Use overwrite = TRUE.", f), call. = FALSE)
      doc <- officer::read_docx()
      figs <- list()
      on.exit(unlink(unlist(figs)), add = TRUE)   # 途中で止まっても一時ファイルを消す
      for (j in jobs) {
        doc <- officer::body_add_par(doc, j$id, style = "heading 2")
        if (j$what == "table") {
          tmp <- tempfile(fileext = ".docx")
          figs[[length(figs) + 1L]] <- tmp   # 最後（か途中で止まったとき）に消す．officer は文書を書くときに読む
          .anovaflow_gtsave_docx(anovaflow_table(res, j$id), tmp, page = "portrait")   # 1 つの文書なので向きは変えない
          doc <- officer::body_add_docx(doc, tmp)
        } else {
          p <- anovaflow_fig(res, j$id)
          for (pp in if (inherits(p, "ggplot")) list(p) else p) {
            ff <- .anovaflow_fig_files(pp, width, height, dpi)
            figs[[length(figs) + 1L]] <- ff
            doc <- officer::body_add_img(doc, ff$png, width = width, height = height)
          }
        }
        out[[length(out) + 1L]] <- data.frame(id = j$id, what = j$what, format = "docx", file = f)
        done <- done + 1L
      }
      print(doc, target = f)
      ff <- Filter(is.list, figs)   # 図の組（表の一時ファイルは文字で入っている）
      .anovaflow_ooxml_add_svg(f, vapply(ff, `[[`, "", "png"), vapply(ff, `[[`, "", "svg"))
    }
    if ("xlsx" %in% format) {
      f <- file.path(dir, "anovaflow_results.xlsx")
      if (file.exists(f) && !overwrite) stop(gettextf("'%s' exists. Use overwrite = TRUE.", f), call. = FALSE)
      items <- lapply(jobs, function(j) if (j$what == "table") anovaflow_table(res, j$id) else anovaflow_fig(res, j$id))
      names(items) <- vapply(seq_along(jobs), function(k) sprintf("%02d_%s", k, jobs[[k]]$id), "")
      .anovaflow_write_xlsx(items, f, width, height, dpi)
      for (j in jobs) out[[length(out) + 1L]] <- data.frame(id = j$id, what = j$what, format = "xlsx", file = f)
      done <- done + length(jobs)
    }
    i <- 0L
    for (fmt in intersect(format, c("png", "svg"))) {
      for (j in jobs) {
        if (fmt == "svg" && j$what == "table") next
        i <- i + 1L
        f <- file.path(dir, paste0(.anovaflow_file_stub(i, j$id), "_", j$what, ".", fmt))
        if (j$what == "fig") {
          p <- anovaflow_fig(res, j$id)
          plots <- if (inherits(p, "ggplot")) list(p) else p
          for (m in seq_along(plots)) {
            fm <- if (length(plots) > 1) sub(paste0("\\.", fmt, "$"), sprintf("_%02d.%s", m, fmt), f) else f
            if (file.exists(fm) && !overwrite) stop(gettextf("'%s' exists. Use overwrite = TRUE.", fm), call. = FALSE)
            if (fmt == "svg") .anovaflow_need("svglite", gettext("write SVG files"))
            ggplot2::ggsave(fm, plots[[m]], width = width, height = height, dpi = dpi, bg = "white")
            out[[length(out) + 1L]] <- data.frame(id = j$id, what = j$what, format = fmt, file = fm)
          }
        } else {
          .anovaflow_need("webshot2", gettext("write tables as PNG"))
          if (file.exists(f) && !overwrite) stop(gettextf("'%s' exists. Use overwrite = TRUE.", f), call. = FALSE)
          .anovaflow_gtsave_png(anovaflow_table(res, j$id), f)
          out[[length(out) + 1L]] <- data.frame(id = j$id, what = j$what, format = fmt, file = f)
        }
        done <- done + 1L
      }
    }
  }, error = function(e) {
    stop(gettextf("Stopped after writing %d item(s): %s", done, conditionMessage(e)), call. = FALSE)
  })
  map <- if (length(out)) do.call(rbind, out) else
    data.frame(id = character(0), what = character(0), format = character(0), file = character(0))
  # 対応表 files.csv: 前に書いた分は消さずに残し，今回書いたファイルの行だけを置き換える
  # （同じフォルダに形式を足して書き出したとき，前の対応が消えないように）
  csv <- file.path(dir, "files.csv")
  all <- map
  if (file.exists(csv)) {
    old <- tryCatch(utils::read.csv(csv, colClasses = "character", fileEncoding = "UTF-8"), error = function(e) NULL)
    if (!is.null(old) && identical(names(old), names(map))) all <- rbind(old[!old$file %in% map$file, , drop = FALSE], map)
  }
  utils::write.csv(all, csv, row.names = FALSE, fileEncoding = "UTF-8")
  invisible(map)
}

# 表を PNG にする．ブラウザの画面の幅（webshot2 の既定 992 px）より広い表は右が切れるので，画面を広くして撮る
# （撮るのは表の範囲だけなので，余白は増えない）
.anovaflow_gtsave_png <- function(g, file) {
  gt::gtsave(g, file, vwidth = 3000)
  invisible(file)
}
