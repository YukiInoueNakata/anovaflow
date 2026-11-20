# Excel（xlsx）への書き出し
#
# gt の表から組み立てる（gt は xlsx を書けないため）．anovaflow_table() の表ならどれでも同じ手順で書ける．
# - 上から: 番号の行（"Table"）・タイトル・まとまりの見出しの段・列の見出し・本体（まとまりの行を挟む）・注．
# - まとまりの見出しはセルを結合し，下に細い線を引く（side の要因名の列 fh_ と spanner_lines = FALSE は引かない）．
# - 線は APA の形: 見出しの上（jpa は太く）・列の見出しの下・本体の最後の行の下．ほかに線は引かない．格子線も隠す．
# - 字は Markdown と HTML の書式（*x*・**x**・<i>・<sub>・<sup>・<br>）を Excel のセル内の書式に直す．
#   日本語の字は font[2]，それ以外は font[1] で書く（Excel は 1 つのセルの中で字ごとに字体を変えられる）．
# - "3.25" のような数は数値として書き，小数の桁を表示の書式で保つ（".045" のように先頭の 0 を外したものは文字のまま）．

# 書式つきの文字を，書式のそろった断片に分ける
.anovaflow_markup_runs <- function(s) {
  s <- if (is.null(s) || is.na(s)) "" else as.character(s)
  tok <- regmatches(s, gregexpr("<br\\s*/?>|</?(i|em|b|strong|sub|sup)>|<[^>]+>|\\*\\*|\\*|\\\\.|[^<*\\\\]+|.", s,
                                perl = TRUE))[[1]]
  st <- list(i = FALSE, b = FALSE, va = "")
  out <- list()
  add <- function(txt) out[[length(out) + 1L]] <<- data.frame(text = txt, italic = st$i, bold = st$b, va = st$va,
                                                              stringsAsFactors = FALSE)
  for (t in tok) {
    tl <- tolower(t)
    if (grepl("^<br", tl)) add(" ")   # Excel は行の高さを合わせないので，改行せず空白でつなぐ（"h1 (n = 3)"）
    else if (tl %in% c("<i>", "<em>")) st$i <- TRUE
    else if (tl %in% c("</i>", "</em>")) st$i <- FALSE
    else if (tl %in% c("<b>", "<strong>")) st$b <- TRUE
    else if (tl %in% c("</b>", "</strong>")) st$b <- FALSE
    else if (tl == "<sub>") st$va <- "subscript"
    else if (tl == "<sup>") st$va <- "superscript"
    else if (tl %in% c("</sub>", "</sup>")) st$va <- ""
    else if (grepl("^<", t) && nchar(t) > 1) next          # ほかの HTML の札は捨てる
    else if (t == "**") st$b <- !st$b
    else if (t == "*") st$i <- !st$i
    else if (grepl("^\\\\.", t)) add(substring(t, 2))       # Markdown のエスケープ
    else add(t)
  }
  if (!length(out)) return(data.frame(text = character(0), italic = logical(0), bold = logical(0), va = character(0)))
  r <- do.call(rbind, out)
  r <- r[nzchar(r$text), , drop = FALSE]
  # 同じ書式の隣どうしをつなぐ
  if (nrow(r) > 1) {
    key <- paste(r$italic, r$bold, r$va)
    grp <- cumsum(c(TRUE, key[-1] != key[-nrow(r)]))
    r <- do.call(rbind, lapply(split(seq_len(nrow(r)), grp), function(k)
      data.frame(text = paste(r$text[k], collapse = ""), italic = r$italic[k[1]], bold = r$bold[k[1]],
                 va = r$va[k[1]], stringsAsFactors = FALSE)))
  }
  r
}

# 断片を，字の種類（日本語かどうか）で字体を分けた openxlsx2 の書式つきの文字にする
.anovaflow_xlsx_rich <- function(s, fonts, size) {
  r <- .anovaflow_markup_runs(s)
  if (!nrow(r)) return(NULL)
  ja <- "[\u3000-\u303f\u3040-\u30ff\u3400-\u9fff\uff00-\uffef]"
  pieces <- list()
  for (k in seq_len(nrow(r))) {
    txt <- r$text[k]
    sp <- regmatches(txt, gregexpr(paste0(ja, "+|(?:(?!", ja, ").)+"), txt, perl = TRUE))[[1]]
    for (p in sp) {
      is_ja <- grepl(paste0("^", ja), p, perl = TRUE)
      pieces[[length(pieces) + 1L]] <- openxlsx2::fmt_txt(p, bold = r$bold[k], italic = r$italic[k],
                                                           size = size, font = if (is_ja) fonts[2] else fonts[1],
                                                           vert_align = if (nzchar(r$va[k])) r$va[k] else NULL)
    }
  }
  Reduce(`+`, pieces)
}

# 1 つのセルに書く．numeric = TRUE（本体の統計値のセル）なら，書式の無い数は数値にし，小数の桁を表示の書式で保つ．
# 見出し・水準名は文字のまま（水準名 "01" が 1 にならないように）．先頭が 0 の整数（"01"）と 15 桁を超える数も文字のまま
.anovaflow_xlsx_cell <- function(wb, sheet, row, col, s, fonts, size, numeric = FALSE) {
  s <- if (is.null(s) || is.na(s)) "" else as.character(s)
  if (!nzchar(s)) return(wb)
  dims <- openxlsx2::wb_dims(row, col)
  if (numeric && grepl("^-?(0|[1-9][0-9]*)(\\.[0-9]+)?$", s) && nchar(gsub("[^0-9]", "", s)) <= 15) {
    dec <- if (grepl("\\.", s)) nchar(sub("^[^.]*\\.", "", s)) else 0L
    wb <- openxlsx2::wb_add_data(wb, sheet, x = as.numeric(s), dims = dims, col_names = FALSE)
    wb <- openxlsx2::wb_add_numfmt(wb, sheet, dims = dims,
                                   numfmt = if (dec) paste0("0.", strrep("0", dec)) else "0")
    return(openxlsx2::wb_add_font(wb, sheet, dims = dims, name = fonts[1], size = size))
  }
  rich <- .anovaflow_xlsx_rich(s, fonts, size)
  if (is.null(rich)) return(wb)
  openxlsx2::wb_add_data(wb, sheet, x = rich, dims = dims, col_names = FALSE)
}

.anovaflow_xlsx_label <- function(x) if (is.null(x) || (length(x) == 1 && is.na(x))) "" else as.character(x[[1]])

# gt の表を 1 枚のシートに書く
.anovaflow_xlsx_sheet <- function(wb, sheet, g) {
  fonts <- .anovaflow_docx_info(g, "fonts", NULL)
  spanner_lines <- .anovaflow_table_spanner_lines(g)
  if (length(fonts) != 2) fonts <- c("Times New Roman", "\u6e38\u660e\u671d")
  size <- 10.5
  opt <- g[["_options"]]
  thick <- identical(opt$value[[which(opt$parameter == "column_labels_border_top_width")]], "2px")
  wb <- openxlsx2::wb_add_worksheet(wb, sheet, grid_lines = FALSE)
  bh <- g[["_boxhead"]]
  bh <- bh[bh$type != "hidden", , drop = FALSE]
  vars <- bh$var
  nc <- length(vars)
  is_gap <- grepl("^\\.gap", vars)
  is_stub <- grepl("^\\.r_", vars) | vars %in% c("effect", "pair") | seq_len(nc) == 1
  row <- 1L
  # 番号の行とタイトル
  h <- g[["_heading"]]
  for (t in list(h$title, h$subtitle)) {
    if (!is.null(t)) {
      wb <- .anovaflow_xlsx_cell(wb, sheet, row, 1L, .anovaflow_xlsx_label(t), fonts, size)
      row <- row + 1L
    }
  }
  # まとまりの見出しの段（上の段から）
  sp <- g[["_spanners"]]
  head_top <- row
  nlev <- if (nrow(sp)) max(sp$spanner_level) else 0L
  for (lev in rev(seq_len(nlev))) {
    s_lev <- sp[sp$spanner_level == lev, , drop = FALSE]
    for (k in seq_len(nrow(s_lev))) {
      cols <- which(vars %in% s_lev$vars[[k]])
      if (!length(cols)) next
      c1 <- min(cols)
      c2 <- max(cols)
      wb <- .anovaflow_xlsx_cell(wb, sheet, row, c1, .anovaflow_xlsx_label(s_lev$spanner_label[[k]]), fonts, size)
      dims <- openxlsx2::wb_dims(row, c1:c2)
      if (c2 > c1) wb <- openxlsx2::wb_merge_cells(wb, sheet, dims = dims)
      side <- startsWith(s_lev$spanner_id[k], "fh_")
      wb <- openxlsx2::wb_add_cell_style(wb, sheet, dims = dims, horizontal = if (side) "right" else "center",
                                         vertical = "bottom")
      if (!side && spanner_lines) {
        wb <- openxlsx2::wb_add_border(wb, sheet, dims = dims, bottom_border = "thin", top_border = NULL,
                                       left_border = NULL, right_border = NULL)
      }
    }
    row <- row + 1L
  }
  # 列の見出し
  for (j in seq_len(nc)) {
    wb <- .anovaflow_xlsx_cell(wb, sheet, row, j, .anovaflow_xlsx_label(bh$column_label[[j]]), fonts, size)
  }
  wb <- openxlsx2::wb_add_cell_style(wb, sheet, dims = openxlsx2::wb_dims(row, seq_len(nc)), horizontal = "center",
                                     vertical = "bottom", wrap_text = "1")
  if (any(is_stub)) {
    wb <- openxlsx2::wb_add_cell_style(wb, sheet, dims = openxlsx2::wb_dims(row, which(is_stub)),
                                       horizontal = "left", vertical = "bottom")
  }
  head_bottom <- row
  row <- row + 1L
  # 本体（まとまりの行を挟む）
  d <- as.data.frame(g[["_data"]], stringsAsFactors = FALSE)
  stub <- g[["_stub_df"]]
  groups <- g[["_row_groups"]]
  body_top <- row
  order_rows <- if (length(groups)) unlist(lapply(groups, function(gid) which(stub$group_id == gid))) else seq_len(nrow(d))
  last_gid <- NULL
  for (i in order_rows) {
    gid <- stub$group_id[i]
    if (length(groups) && !identical(gid, last_gid)) {
      glab <- .anovaflow_xlsx_label(stub$group_label[[i]])
      wb <- .anovaflow_xlsx_cell(wb, sheet, row, 1L, glab, fonts, size)
      row <- row + 1L
      last_gid <- gid
    }
    for (j in seq_len(nc)) {
      if (!is_gap[j]) wb <- .anovaflow_xlsx_cell(wb, sheet, row, j, d[[vars[j]]][i], fonts, size, numeric = !is_stub[j])
    }
    row <- row + 1L
  }
  body_bottom <- row - 1L
  if (body_bottom >= body_top) {
    wb <- openxlsx2::wb_add_cell_style(wb, sheet, dims = openxlsx2::wb_dims(body_top:body_bottom, seq_len(nc)),
                                       horizontal = "center", vertical = "top", wrap_text = "1")
    if (any(is_stub)) {
      wb <- openxlsx2::wb_add_cell_style(wb, sheet, dims = openxlsx2::wb_dims(body_top:body_bottom, which(is_stub)),
                                         horizontal = "left", vertical = "top", wrap_text = "1")
    }
  }
  # 線（APA の形）
  line <- function(wb, r, where, style) {
    args <- list(wb = wb, sheet = sheet, dims = openxlsx2::wb_dims(r, seq_len(nc)), top_border = NULL,
                 bottom_border = NULL, left_border = NULL, right_border = NULL, update = TRUE)
    args[[paste0(where, "_border")]] <- style
    do.call(openxlsx2::wb_add_border, args)
  }
  wb <- line(wb, head_top, "top", if (thick) "medium" else "thin")
  wb <- line(wb, head_bottom, "bottom", "thin")
  if (body_bottom >= body_top) wb <- line(wb, body_bottom, "bottom", "thin")
  # 注
  for (n in g[["_source_notes"]]) {
    wb <- .anovaflow_xlsx_cell(wb, sheet, row, 1L, .anovaflow_xlsx_label(n), fonts, size)
    row <- row + 1L
  }
  # 列の幅（字数から見積もる．全角は 2 字分）．間の空きの列は狭く
  wid <- vapply(seq_len(nc), function(j) {
    txt <- c(.anovaflow_xlsx_label(bh$column_label[[j]]), as.character(d[[vars[j]]]))
    txt <- gsub("<[^>]+>|\\*|\\\\", "", unlist(strsplit(txt[!is.na(txt)], "<br\\s*/?>|\n", perl = TRUE)))
    w <- if (length(txt)) max(nchar(txt, type = "width"), 0L) else 0L
    max(4, w + 2)
  }, 1)
  wid[is_gap] <- 1.5
  wb <- openxlsx2::wb_set_col_widths(wb, sheet, cols = seq_len(nc), widths = wid)
  # 印刷: A4．列の多い表は横向きにし，幅を 1 ページに収める（Word の書き出しと同じ考え）
  wide <- sum(wid) > 90
  openxlsx2::wb_page_setup(wb, sheet, orientation = if (wide) "landscape" else "portrait", paper_size = 9,
                           fit_to_width = 1, fit_to_height = 0)
}

# Excel のシート名: 31 字まで．使えない字（[]:*?/\）は "_" に替え，重ならないようにする
.anovaflow_sheet_names <- function(x) {
  x <- gsub("[\\[\\]:*?/\\\\]", "_", x, perl = TRUE)
  x <- substr(x, 1, 26)
  x <- gsub("^'+|'+$", "_", x)   # 頭と終わりの ' は Excel で使えない（切った後に終わりに来ることもある）
  out <- x
  seen <- character(0)
  for (k in seq_along(x)) {   # Excel は大文字と小文字を区別しないので，小文字にして重なりを見る
    cand <- x[k]
    i <- 0L
    while (tolower(cand) %in% seen) {
      i <- i + 1L
      cand <- paste0(sub("'+$", "", substr(x[k], 1, 31 - nchar(i) - 1L)), "_", i)
    }
    out[k] <- cand
    seen <- c(seen, tolower(cand))
  }
  out
}

# 表（gt）と図（ggplot）を 1 つの xlsx に書く．items は名前つきのリスト（名前がシート名）
.anovaflow_write_xlsx <- function(items, file, width = 5, height = 3.5, dpi = 300) {
  .anovaflow_need("openxlsx2", gettext("write Excel files"))
  wb <- openxlsx2::wb_workbook()
  sheets <- .anovaflow_sheet_names(names(items))
  figs <- list()
  on.exit(unlink(unlist(figs)), add = TRUE)   # 途中で止まっても一時ファイルを消す
  for (k in seq_along(items)) {
    x <- items[[k]]
    if (inherits(x, "gt_tbl")) {
      wb <- .anovaflow_xlsx_sheet(wb, sheets[k], x)
    } else {
      plots <- if (inherits(x, "ggplot")) list(x) else x
      wb <- openxlsx2::wb_add_worksheet(wb, sheets[k], grid_lines = FALSE)
      for (m in seq_along(plots)) {
        ff <- .anovaflow_fig_files(plots[[m]], width, height, dpi)   # PNG と SVG（R/svgblip.R）
        figs[[length(figs) + 1L]] <- ff
        png <- ff$png
        rows_per <- ceiling(height * 72 / 15) + 2   # 1 行はおよそ 15 pt
        wb <- openxlsx2::wb_add_image(wb, sheets[k], file = png, width = width, height = height, units = "in",
                                      dims = openxlsx2::wb_dims(1 + (m - 1) * rows_per, 1))
      }
    }
  }
  # R_ZIPCMD が指す zip が無いと，openxlsx2 はそれを呼んで失敗する（Windows の R CMD は R_ZIPCMD=zip にするが，
  # Rtools が無ければ zip.exe は無い．R CMD check で確認）．そのときは utils::zip を使わせない
  # （openxlsx2 は Windows の tar か zip パッケージで書く）
  zc <- Sys.getenv("R_ZIPCMD")
  if (nzchar(zc) && !nzchar(Sys.which(zc))) {
    old <- options(openxlsx2.no_utils_zip = TRUE)
    on.exit(options(old), add = TRUE)
  }
  openxlsx2::wb_save(wb, file, overwrite = TRUE)
  if (length(figs)) {
    .anovaflow_ooxml_add_svg(file, vapply(figs, `[[`, "", "png"), vapply(figs, `[[`, "", "svg"))
  }
  invisible(file)
}
