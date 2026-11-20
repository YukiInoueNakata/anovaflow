# 編集できる図
# Word・Excel に貼る図に，PNG に加えて同じ図の SVG を持たせる（Office 2016 以降が読む asvg:svgBlip の拡張）．
# Office は SVG のほうを表示し，図を右クリックして「図形に変換」すると，線・点・文字を 1 つずつ直せる．
# SVG を読めない古い Office は PNG を表示する．SVG は svglite で書くので，svglite が無ければ PNG だけを貼る．
# 試した道: officer::body_add_img() に SVG を渡すと PNG に変えて貼るだけだった（officer 0.7.6）．
# rvg・devEMF・mschart（DrawingML や EMF で書く）は入れていないので使わない．

.anovaflow_svg_ext_uri <- "{96DAC541-7B7A-43D3-8B79-37D633B846F1}"

# 図を PNG（と，書ければ SVG）の一時ファイルに書く
.anovaflow_fig_files <- function(p, width, height, dpi) {
  png <- tempfile(fileext = ".png")
  ok <- FALSE
  on.exit(if (!ok) unlink(c(png, svg)), add = TRUE)   # 途中で止まったら作りかけのファイルを消す
  svg <- NA_character_
  ggplot2::ggsave(png, p, width = width, height = height, dpi = dpi, bg = "white")
  if (requireNamespace("svglite", quietly = TRUE)) {
    svg <- tempfile(fileext = ".svg")
    ggplot2::ggsave(svg, p, width = width, height = height, bg = "white", device = svglite::svglite)
  }
  ok <- TRUE
  list(png = png, svg = svg)
}

.anovaflow_read_utf8 <- function(f) {
  x <- readChar(f, file.size(f), useBytes = TRUE)
  Encoding(x) <- "UTF-8"
  x
}

.anovaflow_write_utf8 <- function(f, x) {
  con <- file(f, open = "wb")
  on.exit(close(con))
  writeBin(charToRaw(enc2utf8(x)), con)
}

# blip（画像の参照）に SVG の参照を足す．<a:blip .../> と <a:blip ...>…</a:blip> の両方を受ける．
# extLst は blip の子の最後に置く決まりなので，閉じタグの直前（すでにあればその中の最後）に入れる
.anovaflow_blip_add_svg <- function(x, png_id, svg_id) {
  ext <- sprintf(paste0('<a:ext uri="%s"><asvg:svgBlip xmlns:asvg="http://schemas.microsoft.com/office/drawing/2016/SVG/main" ',
                        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" r:embed="%s"/></a:ext>'),
                 .anovaflow_svg_ext_uri, svg_id)
  id_re <- sprintf('\\br:embed="%s"', png_id)
  m <- gregexpr(sprintf('(?s)<a:blip\\b[^>]*?%s[^>]*?(?:/>|>.*?</a:blip>)', id_re), x, perl = TRUE)
  if (m[[1]][1] == -1) return(x)
  regmatches(x, m) <- list(vapply(regmatches(x, m)[[1]], function(b) {
    if (grepl("svgBlip", b, fixed = TRUE)) return(b)
    if (grepl("/>$", b) && !grepl("</a:blip>$", b)) {
      sub("\\s*/>$", sprintf("><a:extLst>%s</a:extLst></a:blip>", ext), b, perl = TRUE)
    } else if (grepl("</a:extLst>", b, fixed = TRUE)) {
      sub("</a:extLst>(?=\\s*</a:blip>$)", paste0(ext, "</a:extLst>"), b, perl = TRUE)
    } else {
      sub("</a:blip>$", sprintf("<a:extLst>%s</a:extLst></a:blip>", ext), b, perl = TRUE)
    }
  }, ""))
  x
}

# 書き終えた docx・xlsx の中で，png[i] と同じ中身の画像に svg[i] を結びつける．
# 画像の名前は officer・openxlsx2 が付け直すので，中身（md5）で照らす．結びつけた数を返す
.anovaflow_ooxml_add_svg <- function(file, png, svg) {
  ok <- !is.na(svg) & file.exists(svg)
  png <- png[ok]
  svg <- svg[ok]
  if (!length(png) || !requireNamespace("zip", quietly = TRUE)) return(invisible(0L))
  dir <- tempfile("anovaflow_svg_")
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  utils::unzip(file, exdir = dir)
  all <- list.files(dir, recursive = TRUE, all.files = TRUE, no.. = TRUE)
  media <- all[grepl("(^|/)media/[^/]+\\.png$", all)]
  hit <- match(unname(tools::md5sum(file.path(dir, media))), unname(tools::md5sum(png)))
  svg_of <- character()   # 画像の名前（png）→ 置いた SVG の名前
  for (k in which(!is.na(hit))) {
    dest <- sub("\\.png$", ".svg", media[k])
    file.copy(svg[hit[k]], file.path(dir, dest), overwrite = TRUE)
    svg_of[basename(media[k])] <- basename(dest)
  }
  if (!length(svg_of)) return(invisible(0L))
  n <- 0L
  for (r in all[grepl("(^|/)_rels/[^/]+\\.rels$", all) & !grepl("^_rels/", all)]) {
    part <- file.path(dirname(dirname(r)), sub("\\.rels$", "", basename(r)))   # word/_rels/document.xml.rels → word/document.xml
    if (!file.exists(file.path(dir, part))) next
    rx <- .anovaflow_read_utf8(file.path(dir, r))
    rel <- regmatches(rx, gregexpr("<Relationship\\b[^>]*>", rx, perl = TRUE))[[1]]
    ids <- sub('.*\\bId="([^"]+)".*', "\\1", rel, perl = TRUE)
    tg <- sub('.*\\bTarget="([^"]+)".*', "\\1", rel, perl = TRUE)
    use <- which(basename(tg) %in% names(svg_of))
    if (!length(use)) next
    px <- .anovaflow_read_utf8(file.path(dir, part))
    add <- character()
    for (i in use) {
      nid <- paste0("rIdAsnSvg", i)
      while (nid %in% ids) nid <- paste0(nid, "x")
      before <- px
      px <- .anovaflow_blip_add_svg(px, ids[i], nid)
      if (identical(px, before)) next
      add <- c(add, sprintf('<Relationship Id="%s" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="%s"/>',
                            nid, sub("[^/]+$", svg_of[[basename(tg[i])]], tg[i])))
      n <- n + 1L
    }
    if (!length(add)) next
    rx <- sub("</Relationships>", paste0(paste(add, collapse = ""), "</Relationships>"), rx, fixed = TRUE)
    .anovaflow_write_utf8(file.path(dir, r), rx)
    .anovaflow_write_utf8(file.path(dir, part), px)
  }
  ct <- file.path(dir, "[Content_Types].xml")
  cx <- .anovaflow_read_utf8(ct)
  if (!grepl('Extension="svg"', cx, fixed = TRUE)) {
    cx <- sub("(<Types\\b[^>]*>)", '\\1<Default Extension="svg" ContentType="image/svg+xml"/>', cx, perl = TRUE)
    .anovaflow_write_utf8(ct, cx)
  }
  # 一時のファイルに書いてから置き換える（zip が途中で失敗しても元の出力を消さない）
  tmp <- tempfile(fileext = paste0(".", tools::file_ext(file)))
  on.exit(unlink(tmp), add = TRUE)
  zip::zip(tmp, files = list.files(dir, recursive = TRUE, all.files = TRUE, no.. = TRUE), root = dir, mode = "mirror")
  if (!file.copy(tmp, normalizePath(file, mustWork = TRUE), overwrite = TRUE)) {
    stop(gettextf("Could not write '%s'.", file), call. = FALSE)
  }
  invisible(n)
}
