# Word（docx）の表の手直し
#
# gt::gtsave() が書く docx は，HTML と次の点が違う．書き出した後に document.xml を直す．
# - タイトルの頭に Word の自動番号 "Table {SEQ}: " が付く → 外す（番号は number = で出す）．
# - 本体のセルの四方に灰色（D3D3D3）の枠線が付く → 消す．
# - 線の太さが HTML の設定に従わない（どれも 2 pt）→ jpa はいちばん上 1 pt・ほか 0.5 pt，apa はすべて 0.5 pt．
# - 表の最後の線が無い → 本体の最後の行の下（注の上）に引く．
# - タイトルの文字が灰色（333333）で大きい → 黒・本文と同じ大きさ．
# 線の太さ（w:sz）は 1/8 pt 単位．

.anovaflow_table_style <- function(g) {
  o <- g[["_options"]]
  w <- o$value[[which(o$parameter == "column_labels_border_top_width")]]
  if (identical(w, "1px")) "apa" else "jpa"
}

# Word の手直しに渡す情報（anovaflow_table() が表の属性 "anovaflow_docx" に入れる．CSS の文字列から読み戻すと，別の CSS と
# 取り違えたり，字体の組が HTML の字体の並びの重複の除去で崩れたりしたため）:
# - spanner_lines: まとまりの見出しの下の線を引くか
# - side_col: factor_heads = "side" の要因名の列の位置（左から何番目のセルか）．無ければ NA
# - row_gap: 上を空ける本文の行（本文の何行目か）
# - fonts: c(英数字, 日本語) の字体．NULL なら gt の既定のまま
.anovaflow_set_docx_info <- function(g, ...) {
  info <- attr(g, "anovaflow_docx")
  if (is.null(info)) info <- list()
  new <- list(...)
  info[names(new)] <- new
  attr(g, "anovaflow_docx") <- info
  g
}
.anovaflow_docx_info <- function(g, name, default) {
  v <- attr(g, "anovaflow_docx")[[name]]
  if (is.null(v)) default else v
}
.anovaflow_table_spanner_lines <- function(g) isTRUE(.anovaflow_docx_info(g, "spanner_lines", TRUE))
.anovaflow_table_side_col <- function(g) as.integer(.anovaflow_docx_info(g, "side_col", NA_integer_))
.anovaflow_table_row_gap <- function(g) as.integer(.anovaflow_docx_info(g, "row_gap", integer(0)))
.anovaflow_table_fonts <- function(g) .anovaflow_docx_info(g, "fonts", NULL)

# page = "auto": 表の幅でページの向きを決める（縦に収まらなければ A4 横）．"portrait": 縦のまま（anovaflow_save_all() は
# 表を 1 つの文書に埋め込むので向きを変えられない）で，縦に収まらなければ警告する
.anovaflow_gtsave_docx <- function(g, file, page = c("auto", "portrait")) {
  page <- match.arg(page)
  .anovaflow_need("zip", gettext("fix tables written to Word"))
  # 一時のファイルに書いて直してから置き換える（途中で止まっても，前からある出力を直す前の表で上書きしない）
  tmp <- tempfile(fileext = ".docx")
  on.exit(unlink(tmp), add = TRUE)
  gt::gtsave(g, tmp)
  .anovaflow_docx_fix(tmp, .anovaflow_table_style(g), .anovaflow_table_spanner_lines(g), .anovaflow_table_fonts(g), .anovaflow_table_side_col(g),
                .anovaflow_table_row_gap(g), page = page)
  if (!file.copy(tmp, file, overwrite = TRUE)) stop(gettextf("Could not write '%s'.", file), call. = FALSE)
  invisible(file)
}

# XML の属性値のエスケープ（& を先に変える．後にすると &quot; の & まで変えてしまう）
.anovaflow_xml_attr_escape <- function(s) {
  s <- gsub("&", "&amp;", s, fixed = TRUE)
  s <- gsub("<", "&lt;", s, fixed = TRUE)
  s <- gsub(">", "&gt;", s, fixed = TRUE)
  gsub("\"", "&quot;", s, fixed = TRUE)
}

# XML の文字の実体参照を戻す（幅の見積もりで &amp; を 5 字と数えないため）
.anovaflow_xml_unescape <- function(s) {
  s <- gsub("&lt;", "<", s, fixed = TRUE)
  s <- gsub("&gt;", ">", s, fixed = TRUE)
  s <- gsub("&quot;", "\"", s, fixed = TRUE)
  s <- gsub("&apos;", "'", s, fixed = TRUE)
  m <- gregexpr("&#(x[0-9A-Fa-f]+|[0-9]+);", s, perl = TRUE)
  regmatches(s, m) <- lapply(regmatches(s, m), function(e) {
    vapply(e, function(one) {
      code <- sub("^&#(.*);$", "\\1", one)
      intToUtf8(if (startsWith(code, "x")) strtoi(substring(code, 2), 16L) else as.integer(code))
    }, "")
  })
  gsub("&amp;", "&", s, fixed = TRUE)
}

# 英数字（ascii・hAnsi）と日本語（eastAsia）の字体
.anovaflow_docx_fonts <- function(x, fonts) {
  if (is.null(fonts)) return(x)
  esc <- .anovaflow_xml_attr_escape
  new <- sprintf("<w:rFonts w:ascii=\"%s\" w:hAnsi=\"%s\" w:eastAsia=\"%s\"/>", esc(fonts[1]), esc(fonts[1]), esc(fonts[2]))
  gsub("<w:rFonts\\b[^>]*?(?:/>|>\\s*</w:rFonts>)", new, x, perl = TRUE)
}

.anovaflow_border <- function(side, sz) {
  if (is.null(sz)) return(sprintf("<w:%s w:val=\"nil\"/>", side))
  sprintf("<w:%s w:val=\"single\" w:sz=\"%d\" w:space=\"0\" w:color=\"000000\"/>", side, sz)
}

# 1 つの枠線の要素（<w:top .../> か <w:top ...></w:top>）
.anovaflow_border_re <- function(side) sprintf("(?s)<w:%s\\b[^>]*?(?:/>|>\\s*</w:%s>)", side, side)

# セルの中の side の線を置き換える（無ければ足す）
.anovaflow_set_border <- function(cell, side, sz) {
  re <- .anovaflow_border_re(side)
  new <- .anovaflow_border(side, sz)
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
.anovaflow_docx_rtf_groups <- function(x) {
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

.anovaflow_map_cells <- function(row, f) {
  m <- gregexpr("(?s)<w:tc>.*?</w:tc>", row, perl = TRUE)
  regmatches(row, m) <- list(vapply(regmatches(row, m)[[1]], f, "", USE.NAMES = FALSE))
  row
}

.anovaflow_docx_fix_xml <- function(x, style = "jpa", spanner_lines = TRUE, fonts = NULL, side_col = NA_integer_,
                              row_gap = integer(0)) {
  thick <- if (style == "apa") 4L else 8L
  thin <- 4L
  # タイトルの頭の "Table {SEQ}: " を外す
  x <- sub("(?s)<w:r>(?:(?!</w:r>).)*?<w:t[^>]*>Table </w:t>\\s*</w:r>.*?<w:t[^>]*>: </w:t>\\s*</w:r>", "", x, perl = TRUE)
  # 灰色の字を黒に．タイトルの段落の字の大きさを本文にそろえる
  x <- gsub("w:color w:val=\"333333\"", "w:color w:val=\"000000\"", x, fixed = TRUE)
  cap <- gregexpr("(?s)<w:p>(?:(?!</w:p>).)*?w:val=\"caption\".*?</w:p>", x, perl = TRUE)
  regmatches(x, cap) <- list(gsub("<w:sz w:val=\"24\"/>", "<w:sz w:val=\"20\"/>", regmatches(x, cap)[[1]], fixed = TRUE))
  x <- .anovaflow_docx_rtf_groups(x)
  # 文字の空白を保つ（gt は xml:space="default" で書くので，Word が行の頭の空白（字下げの全角の空白）を捨てる）
  x <- gsub("xml:space=\"default\"", "xml:space=\"preserve\"", x, fixed = TRUE)
  # 行の頭の全角の空白（従属変数ごとの分散分析表の効果の行の字下げ）は，Word では段落の字下げにする
  # （空白のままだと Word が詰めて 3 pt ほどしか下がらない）．pPr の子の順: spacing → ind → jc
  x <- .anovaflow_docx_lead_indent(x)
  x <- .anovaflow_docx_fonts(x, fonts)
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
    hit <- regmatches(cell, regexpr(.anovaflow_border_re(side), cell, perl = TRUE))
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
    rows[i] <- .anovaflow_map_cells(rows[i], function(cell) {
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
      for (s in sides) cell <- .anovaflow_set_border(cell, s, NULL)
      if (keep_top) cell <- .anovaflow_set_border(cell, "top", if (!is.na(first_head) && i == first_head) thick else thin)
      if (keep_bottom) cell <- .anovaflow_set_border(cell, "bottom", thin)
      if (!is.na(last_body) && i == last_body) cell <- .anovaflow_set_border(cell, "bottom", thin)
      cell
    })
  }
  regmatches(x, m) <- list(rows)
  x
}

.anovaflow_docx_fix <- function(file, style = "jpa", spanner_lines = TRUE, fonts = NULL, side_col = NA_integer_,
                         row_gap = integer(0), page = c("auto", "portrait")) {
  page <- match.arg(page)
  .anovaflow_need("zip", gettext("fix tables written to Word"))
  dir <- tempfile("anovaflow_docx_")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  utils::unzip(file, exdir = dir)
  f <- file.path(dir, "word", "document.xml")
  x <- readChar(f, file.size(f), useBytes = TRUE)
  Encoding(x) <- "UTF-8"
  x <- .anovaflow_docx_fix_xml(x, style, spanner_lines, fonts, side_col, row_gap)
  x <- .anovaflow_docx_page_for_width(x, page)
  con <- file(f, open = "wb")
  writeBin(charToRaw(enc2utf8(x)), con)
  close(con)
  files <- list.files(dir, recursive = TRUE, all.files = TRUE, no.. = TRUE)
  # 一時のファイルに書いてから置き換える（zip が途中で失敗しても元の出力を消さない）
  out <- normalizePath(file, mustWork = TRUE)
  tmp <- tempfile(fileext = ".docx")
  on.exit(unlink(tmp), add = TRUE)
  zip::zip(tmp, files = files, root = dir, mode = "mirror")
  if (!file.copy(tmp, out, overwrite = TRUE)) stop(gettextf("Could not write '%s'.", file), call. = FALSE)
  invisible(file)
}

# ---- 表の幅とページの向き ----
# Word は，ページの本文の幅に収まらない表の列を細く詰め，字を 1〜2 字ずつ折り返して読めなくする
# （折り返し禁止・自動調整・列の定義を足しても直らなかった）．そこで表の幅を見積もり，
# 縦のページに収まらなければ横向き（A4）にし，横向きにも収まらなければ警告する．
.anovaflow_twips_portrait <- 9026    # A4 縦（11906）と Letter 縦（12240）のうち狭い A4 から，左右の余白 1440 ずつを引いた幅
.anovaflow_twips_landscape <- 13958  # A4 横（16838）から左右の余白を引いた幅

# 10 pt の字の幅（twip．1 pt = 20）の見積もり．Times New Roman の数字・小文字はおよそ 5 pt，ピリオド・コンマ・
# 空白は 2.5 pt，括弧は 3.3 pt，大文字は 7 pt，日本語（全角）は 10 pt
.anovaflow_text_twips <- function(txt) {
  cp <- utf8ToInt(enc2utf8(txt))
  if (!length(cp) || anyNA(cp)) return(0)
  ch <- intToUtf8(cp, multiple = TRUE)
  w <- ifelse(cp >= 128, 200,
              ifelse(ch %in% c(".", ",", " ", ":", ";"), 50,
                     ifelse(ch %in% c("(", ")", "[", "]"), 67,
                            ifelse(ch %in% LETTERS, 140, 100))))
  sum(w)
}

# 表の幅の見積もり（twip．1 cm = 567）: 列ごとに，1 列だけのセルの字の幅の最大に，セルの左右の余白 120 を足す
.anovaflow_docx_table_width <- function(x) {
  rows <- regmatches(x, gregexpr("(?s)<w:tr\\b.*?</w:tr>", x, perl = TRUE))[[1]]
  if (!length(rows)) return(0)
  w <- numeric(0)
  spans <- list()
  for (r in rows) {
    cells <- regmatches(r, gregexpr("(?s)<w:tc>.*?</w:tc>", r, perl = TRUE))[[1]]
    pos <- 0
    for (cell in cells) {
      span <- if (grepl("<w:gridSpan", cell, fixed = TRUE)) {
        as.integer(sub("(?s).*<w:gridSpan w:val=\"([0-9]+)\".*", "\\1", cell, perl = TRUE))
      } else 1L
      paras <- regmatches(cell, gregexpr("(?s)<w:p\\b.*?</w:p>", cell, perl = TRUE))[[1]]
      len <- 0
      for (p in paras) {
        ts <- regmatches(p, gregexpr("<w:t(?:\\s[^>]*)?>[^<]*</w:t>", p, perl = TRUE))[[1]]
        txt <- .anovaflow_xml_unescape(paste(gsub("<[^>]*>", "", ts), collapse = ""))
        len <- max(len, .anovaflow_text_twips(txt))
      }
      need <- len + 120
      if (span == 1L) {
        k <- pos + 1
        if (length(w) < k) w[k] <- 0
        w[k] <- max(w[k], need, na.rm = TRUE)
      } else {
        spans[[length(spans) + 1L]] <- c(pos + 1, pos + span, need)
      }
      pos <- pos + span
    }
    if (length(w) < pos) w[(length(w) + 1):pos] <- 0
  }
  w[is.na(w)] <- 0
  # 複数の列にまたがる見出し（長い水準名など）: またがる列の幅の合計が足りなければ，その差を等しく配る
  for (sp in spans) {
    idx <- sp[1]:sp[2]
    short <- sp[3] - sum(w[idx])
    if (short > 0) w[idx] <- w[idx] + short / length(idx)
  }
  sum(w)
}

.anovaflow_docx_page_for_width <- function(x, page = c("auto", "portrait")) {
  page <- match.arg(page)
  w <- .anovaflow_docx_table_width(x)
  cm <- function(t) sprintf("%.0f cm", t / 567)
  landscape <- FALSE
  if (w <= .anovaflow_twips_portrait) {
    # 縦に収まる
  } else if (page == "portrait") {
    # 訳（po/）は文字列 1 つごとに当てるので，文を分けずに 1 つの文字列で書く
    warning(gettextf("The table is about %s wide, wider than a portrait page (%s), so Word squeezes its columns. Save it alone with anovaflow_save() (landscape page), put SD under M (stats = \"stack\"), or put some factors in the rows (table_rows).",
                     cm(w), cm(.anovaflow_twips_portrait)), call. = FALSE)
  } else if (w > .anovaflow_twips_landscape) {
    landscape <- TRUE
    warning(gettextf("The table is about %s wide, wider than a landscape page (%s), so Word squeezes its columns. Put SD under M (stats = \"stack\"), or put some factors in the rows (table_rows).",
                     cm(w), cm(.anovaflow_twips_landscape)), call. = FALSE)
  } else {
    landscape <- TRUE
    message(gettextf("The table is about %s wide, so the Word page is set to landscape (A4).", cm(w)))
  }
  # ページはいつも A4・余白 2.54 cm で書く（書かないと Word の既定になり，上の判定の前提とずれる）
  pg <- if (landscape) "<w:pgSz w:w=\"16838\" w:h=\"11906\" w:orient=\"landscape\"/>" else
    "<w:pgSz w:w=\"11906\" w:h=\"16838\"/>"
  sect <- paste0("<w:sectPr>", pg,
                 "<w:pgMar w:top=\"1440\" w:right=\"1440\" w:bottom=\"1440\" w:left=\"1440\" w:header=\"720\" ",
                 "w:footer=\"720\" w:gutter=\"0\"/></w:sectPr>")
  if (grepl("<w:sectPr", x, fixed = TRUE)) {
    # gt のページの設定（脚注の番号の振り方だけ）を残し，その後ろにページの大きさ・向き・余白を足す
    # （sectPr の子の順: footnotePr → pgSz → pgMar）．すでに pgSz・pgMar があれば除く
    x <- gsub("(?s)<w:pgSz\\b[^>]*/>|<w:pgMar\\b[^>]*/>", "", x, perl = TRUE)
    x <- sub("</w:sectPr>", sub("^<w:sectPr>", "", sect), x, fixed = TRUE)
  } else {
    x <- sub("</w:body>", paste0(sect, "</w:body>"), x, fixed = TRUE)
  }
  x
}

# 段落の最初の文字のかたまり（w:t）の頭の空白（gt は全角の空白を半角に替えて書く）を外し，その段落に字下げ
# （1 字 = 200 twip）を付ける．効果の名前などの頭に空白は無いので，字下げのために入れた空白だけが当たる
.anovaflow_docx_lead_indent <- function(x) {
  m <- gregexpr("(?s)<w:p>(?:(?!</w:p>).)*?</w:p>", x, perl = TRUE)
  paras <- regmatches(x, m)[[1]]
  if (!length(paras)) return(x)
  first_t <- "(?s)^((?:(?!<w:t[ >]).)*<w:t[^>]*>) +(?=[^ <])"
  hit <- grepl(first_t, paras, perl = TRUE)
  paras[hit] <- vapply(paras[hit], function(p) {
    p <- sub(first_t, "\\1", p, perl = TRUE)
    ind <- "<w:ind w:left=\"200\"/>"
    if (grepl("<w:jc ", p, fixed = TRUE)) sub("<w:jc ", paste0(ind, "<w:jc "), p, fixed = TRUE)
    else if (grepl("</w:pPr>", p, fixed = TRUE)) sub("</w:pPr>", paste0(ind, "</w:pPr>"), p, fixed = TRUE)
    else sub("<w:p>", paste0("<w:p><w:pPr>", ind, "</w:pPr>"), p, fixed = TRUE)
  }, "", USE.NAMES = FALSE)
  regmatches(x, m) <- list(paras)
  x
}
