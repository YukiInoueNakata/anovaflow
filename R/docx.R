# Word（docx）の表の手直し（design.md 13 節）
#
# gt::gtsave() が書く docx は，HTML と次の点が違う．書き出した後に document.xml を直す．
# - タイトルの頭に Word の自動番号 "Table {SEQ}: " が付く → 外す（番号は number = で出す）．
# - 本体のセルの四方に灰色（D3D3D3）の枠線が付く → 消す．
# - 線の太さが HTML の設定に従わない（どれも 2 pt）→ jpa はいちばん上 1 pt・ほか 0.5 pt，apa はすべて 0.5 pt．
# - 表の最後の線が無い → 本体の最後の行の下（注の上）に引く．
# - タイトルの文字が灰色（333333）で大きい → 黒・本文と同じ大きさ．
# 線の太さ（w:sz）は 1/8 pt 単位．

.asn_table_style <- function(g) {
  o <- g[["_options"]]
  w <- o$value[[which(o$parameter == "column_labels_border_top_width")]]
  if (identical(w, "1px")) "apa" else "jpa"
}

# spanner_lines = FALSE は CSS で書いてあるので，その印から読む
.asn_table_css <- function(g) {
  css <- unlist(g[["_options"]]$value[g[["_options"]]$parameter == "table_additional_css"])
  unlist(strsplit(css, "\n", fixed = TRUE))
}
.asn_table_spanner_lines <- function(g) {
  !any(grepl("^#\\S+ \\.gt_column_spanner \\{ border-bottom-style: none", .asn_table_css(g)))
}

# factor_heads = "side" の要因名の列の位置（左から何番目のセルか）．無ければ NA
.asn_table_side_col <- function(g) {
  hit <- regmatches(.asn_table_css(g), regexpr("asn-side-col:[0-9]+", .asn_table_css(g)))
  if (!length(hit)) return(NA_integer_)
  as.integer(sub("asn-side-col:", "", hit[1], fixed = TRUE))
}

# 上を空ける本文の行（本文の何行目か）．無ければ integer(0)
.asn_table_row_gap <- function(g) {
  hit <- regmatches(.asn_table_css(g), regexpr("asn-row-gap:[0-9,]+", .asn_table_css(g)))
  if (!length(hit)) return(integer(0))
  as.integer(strsplit(sub("asn-row-gap:", "", hit[1], fixed = TRUE), ",", fixed = TRUE)[[1]])
}

# asn_table(font =) で付けた字体（印として後ろに Hiragino Mincho ProN がある）の前の 2 つ．無ければ NULL
.asn_table_fonts <- function(g) {
  o <- g[["_options"]]
  f <- unlist(o$value[[which(o$parameter == "table_font_names")]])
  if (!"Hiragino Mincho ProN" %in% f) return(NULL)
  f[1:2]
}

.asn_gtsave_docx <- function(g, file) {
  gt::gtsave(g, file)
  .asn_docx_fix(file, .asn_table_style(g), .asn_table_spanner_lines(g), .asn_table_fonts(g), .asn_table_side_col(g),
                .asn_table_row_gap(g))
  invisible(file)
}

# 英数字（ascii・hAnsi）と日本語（eastAsia）の字体
.asn_docx_fonts <- function(x, fonts) {
  if (is.null(fonts)) return(x)
  esc <- function(s) gsub("&", "&amp;", gsub("\"", "&quot;", s, fixed = TRUE), fixed = TRUE)
  new <- sprintf("<w:rFonts w:ascii=\"%s\" w:hAnsi=\"%s\" w:eastAsia=\"%s\"/>", esc(fonts[1]), esc(fonts[1]), esc(fonts[2]))
  gsub("<w:rFonts\\b[^>]*?(?:/>|>\\s*</w:rFonts>)", new, x, perl = TRUE)
}

.asn_border <- function(side, sz) {
  if (is.null(sz)) return(sprintf("<w:%s w:val=\"nil\"/>", side))
  sprintf("<w:%s w:val=\"single\" w:sz=\"%d\" w:space=\"0\" w:color=\"000000\"/>", side, sz)
}

# 1 つの枠線の要素（<w:top .../> か <w:top ...></w:top>）
.asn_border_re <- function(side) sprintf("(?s)<w:%s\\b[^>]*?(?:/>|>\\s*</w:%s>)", side, side)

# セルの中の side の線を置き換える（無ければ足す）
.asn_set_border <- function(cell, side, sz) {
  re <- .asn_border_re(side)
  new <- .asn_border(side, sz)
  if (grepl(re, cell, perl = TRUE)) return(sub(re, new, cell, perl = TRUE))
  if (is.null(sz)) return(cell)
  if (grepl("<w:tcBorders>", cell, fixed = TRUE)) {
    # 子の順（top, start, bottom, end）: top は先頭，bottom は end の前か末尾
    if (side == "top") return(sub("<w:tcBorders>", paste0("<w:tcBorders>", new), cell, fixed = TRUE))
    if (grepl("<w:end\\b", cell, perl = TRUE)) return(sub("<w:end\\b", paste0(new, "<w:end"), cell, perl = TRUE))
    return(sub("</w:tcBorders>", paste0(new, "</w:tcBorders>"), cell, fixed = TRUE))
  }
  tb <- paste0("<w:tcBorders>", new, "</w:tcBorders>")
  if (grepl("<w:tcPr/>", cell, fixed = TRUE)) return(sub("<w:tcPr/>", paste0("<w:tcPr>", tb, "</w:tcPr>"), cell, fixed = TRUE))
  if (grepl("</w:tcPr>", cell, fixed = TRUE)) return(sub("</w:tcPr>", paste0(tb, "</w:tcPr>"), cell, fixed = TRUE))
  sub("<w:tc>", paste0("<w:tc><w:tcPr>", tb, "</w:tcPr>"), cell, fixed = TRUE)
}

# gt は Markdown の斜体・下付き・上付き・太字を，RTF の書き方 {\i ...}・{\sub ...}・{\super ...}・{\b ...}
# のまま run の外に書く（Word は無視する）．中の run の書式（rPr）に移す．入れ子は内側から順に直す
.asn_docx_rtf_groups <- function(x) {
  props <- c(i = "<w:i/>", b = "<w:b/>", sub = "<w:vertAlign w:val=\"subscript\"/>",
             super = "<w:vertAlign w:val=\"superscript\"/>")
  re <- "(?s)\\{\\\\(i|b|sub|super) ((?:(?![{}]).)*)\\}"
  for (k in 1:10) {
    m <- gregexpr(re, x, perl = TRUE)
    hits <- regmatches(x, m)[[1]]
    if (!length(hits)) break
    regmatches(x, m) <- list(vapply(hits, function(h) {
      kind <- sub(re, "\\1", h, perl = TRUE)
      body <- sub(re, "\\2", h, perl = TRUE)
      p <- props[[kind]]
      # 要素の順（schema）: i・b は rFonts の前（gt と同じ），vertAlign は sz の後ろ
      body <- if (kind %in% c("sub", "super")) gsub("</w:rPr>", paste0(p, "</w:rPr>"), body, fixed = TRUE)
              else gsub("<w:rPr>", paste0("<w:rPr>", p), body, fixed = TRUE)
      gsub("<w:r>(?!\\s*<w:rPr>)", paste0("<w:r><w:rPr>", p, "</w:rPr>"), body, perl = TRUE)
    }, "", USE.NAMES = FALSE))
  }
  x
}

.asn_map_cells <- function(row, f) {
  m <- gregexpr("(?s)<w:tc>.*?</w:tc>", row, perl = TRUE)
  regmatches(row, m) <- list(vapply(regmatches(row, m)[[1]], f, "", USE.NAMES = FALSE))
  row
}

.asn_docx_fix_xml <- function(x, style = "jpa", spanner_lines = TRUE, fonts = NULL, side_col = NA_integer_,
                              row_gap = integer(0)) {
  thick <- if (style == "apa") 4L else 8L
  thin <- 4L
  # タイトルの頭の "Table {SEQ}: " を外す
  x <- sub("(?s)<w:r>(?:(?!</w:r>).)*?<w:t[^>]*>Table </w:t>\\s*</w:r>.*?<w:t[^>]*>: </w:t>\\s*</w:r>", "", x, perl = TRUE)
  # 灰色の字を黒に．タイトルの段落の字の大きさを本文にそろえる
  x <- gsub("w:color w:val=\"333333\"", "w:color w:val=\"000000\"", x, fixed = TRUE)
  cap <- gregexpr("(?s)<w:p>(?:(?!</w:p>).)*?w:val=\"caption\".*?</w:p>", x, perl = TRUE)
  regmatches(x, cap) <- list(gsub("<w:sz w:val=\"24\"/>", "<w:sz w:val=\"20\"/>", regmatches(x, cap)[[1]], fixed = TRUE))
  x <- .asn_docx_rtf_groups(x)
  x <- .asn_docx_fonts(x, fonts)
  # 表を左寄せに（タイトルの左端とそろえる）
  x <- gsub("(<w:tblPr>(?:(?!</w:tblPr>).)*?)<w:jc w:val=\"center\">\\s*</w:jc>", "\\1<w:jc w:val=\"start\"></w:jc>",
            x, perl = TRUE)
  x <- gsub("(<w:tblPr>(?:(?!</w:tblPr>).)*?)<w:jc w:val=\"center\"/>", "\\1<w:jc w:val=\"start\"/>", x, perl = TRUE)
  # 表の行
  m <- gregexpr("(?s)<w:tr\\b.*?</w:tr>", x, perl = TRUE)
  rows <- regmatches(x, m)[[1]]
  if (!length(rows)) return(x)
  is_head <- grepl("<w:tblHeader", rows, fixed = TRUE)
  n_cells <- lengths(regmatches(rows, gregexpr("<w:tc>", rows, fixed = TRUE)))
  is_note <- !is_head & n_cells == 1 & grepl("gridSpan", rows, fixed = TRUE) & max(n_cells) > 1
  body <- which(!is_head & !is_note)
  last_body <- if (length(body)) max(body) else NA
  sides <- c("top", "bottom", "start", "end", "left", "right")
  black <- function(cell, side) {
    hit <- regmatches(cell, regexpr(.asn_border_re(side), cell, perl = TRUE))
    length(hit) && grepl("w:val=\"single\"", hit) && !grepl("D3D3D3", hit, fixed = TRUE)
  }
  first_head <- which(is_head)[1]
  last_head <- if (any(is_head)) max(which(is_head)) else NA
  # 段落の余白: gt はどのセルにも字の下に 3 pt（after = 60）を付けるので，字が上の線に寄る．
  # 見出しの行は字をその下の線に寄せ（上に 2 pt・下に 0），本文の行は上下に 1.5 pt ずつ分ける
  sp_old <- "<w:spacing w:before=\"0\" w:after=\"60\"/>"
  sp_head <- "<w:spacing w:before=\"40\" w:after=\"0\" w:line=\"240\" w:lineRule=\"exact\"/>"
  sp_body <- "<w:spacing w:before=\"30\" w:after=\"30\"/>"
  # 行の要因が 2 つ以上のとき，一番外側の水準が変わる行の上を空ける（row_gap．本文の何行目か）
  sp_gap <- "<w:spacing w:before=\"200\" w:after=\"30\"/>"
  for (i in seq_along(rows)) {
    rows[i] <- gsub(sp_old, if (is_head[i]) sp_head else sp_body, rows[i], fixed = TRUE)
    gap_row <- !is_head[i] && match(i, body, 0L) %in% row_gap
    k <- 0L
    rows[i] <- .asn_map_cells(rows[i], function(cell) {
      k <<- k + 1L
      # 空きは各セルの最初の段落の上だけに付ける（水準名と (n = ●) は別の段落）
      if (gap_row) cell <- sub(sp_body, sp_gap, cell, fixed = TRUE)
      # 中身が空のセル（行の外側の見出しを空欄にしたところ）は，gt が段落の無いセルとして書く．
      # Word は段落の無いセルを「壊れている」とみなすので，空の段落を入れる
      if (!grepl("<w:p[ >]", cell)) cell <- sub("</w:tc>$", "<w:p></w:p></w:tc>", cell)
      keep_top <- is_head[i] && black(cell, "top")
      keep_bottom <- is_head[i] && black(cell, "bottom") && (spanner_lines || identical(i, last_head))
      # factor_heads = "side": 要因名の列（とその左）の見出しの下には線を引かない（いちばん下の見出しの行は除く）
      if (!is.na(side_col) && k <= side_col && !identical(i, last_head)) keep_bottom <- FALSE
      for (s in sides) cell <- .asn_set_border(cell, s, NULL)
      if (keep_top) cell <- .asn_set_border(cell, "top", if (!is.na(first_head) && i == first_head) thick else thin)
      if (keep_bottom) cell <- .asn_set_border(cell, "bottom", thin)
      if (!is.na(last_body) && i == last_body) cell <- .asn_set_border(cell, "bottom", thin)
      cell
    })
  }
  regmatches(x, m) <- list(rows)
  x
}

.asn_docx_fix <- function(file, style = "jpa", spanner_lines = TRUE, fonts = NULL, side_col = NA_integer_,
                         row_gap = integer(0)) {
  .asn_need("zip", "fix tables written to Word")
  dir <- tempfile("asn_docx_")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  utils::unzip(file, exdir = dir)
  f <- file.path(dir, "word", "document.xml")
  x <- readChar(f, file.size(f), useBytes = TRUE)
  Encoding(x) <- "UTF-8"
  x <- .asn_docx_fix_xml(x, style, spanner_lines, fonts, side_col, row_gap)
  con <- file(f, open = "wb")
  writeBin(charToRaw(enc2utf8(x)), con)
  close(con)
  files <- list.files(dir, recursive = TRUE, all.files = TRUE, no.. = TRUE)
  out <- normalizePath(file, mustWork = TRUE)
  unlink(out)
  zip::zip(out, files = files, root = dir, mode = "mirror")
  invisible(file)
}
