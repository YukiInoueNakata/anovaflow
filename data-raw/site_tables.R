# サイトの記事の gt の表を SVG にし，md の写しの表をその図に置き換える（data-raw/build_site.R から使う）．
#
# pkgdown の md の写し（原稿ビューア・llms.txt が読む）は GitHub の Markdown なので，gt の表を書けない．
# 記述統計の表は「[TABLE]」の 1 語になり，分散分析表は題も罫線も無い表になる．
# そこで，サイトの HTML をブラウザ（chromote）で開き，表をそのまま SVG（foreignObject）にして，
# 写しの表の所に図として入れる．元の表の文字は図の下に折りたたんで残す（LLM が数値を読めるように）．
#
# 写しの中の gt の表は「コードのブロックのすぐ後にある [TABLE] か表」として見つける．
# HTML の gt の表の数と合わなければ止める（黙って崩れたままにしない）．

.site_gt_tables <- function(session, html) {
  url <- paste0("file:///", normalizePath(html, winslash = "/"))
  p <- session$Page$loadEventFired(wait_ = FALSE)
  session$Page$navigate(url, wait_ = FALSE)
  session$wait_for(p)
  js <- "(() => JSON.stringify([...document.querySelectorAll('table.gt_table')].map(t => {
    const c = t.closest('div[id]') || t;
    c.style.overflow = 'visible'; c.style.width = 'max-content'; c.style.background = '#ffffff';
    c.style.padding = '10px 14px'; c.style.margin = '0';
    const r = c.getBoundingClientRect();
    const ttl = t.querySelector('.gt_subtitle') || t.querySelector('.gt_title, caption');   // 題（1 行目は番号の Table）
    return {w: Math.ceil(r.width), h: Math.ceil(r.height), title: ttl ? ttl.textContent.trim() : '',
            x: new XMLSerializer().serializeToString(c)};
  })))()"
  v <- session$Runtime$evaluate(js, returnByValue = TRUE)$result$value
  jsonlite::fromJSON(v, simplifyDataFrame = FALSE)
}

.site_svg_of <- function(tb) {
  paste0('<svg xmlns="http://www.w3.org/2000/svg" width="', tb$w, '" height="', tb$h,
         '" viewBox="0 0 ', tb$w, " ", tb$h, '">',
         '<foreignObject x="0" y="0" width="', tb$w, '" height="', tb$h, '">', tb$x,
         "</foreignObject></svg>\n")
}

# md の行から，gt の表の出力の範囲（開始行と終了行）を順に返す
.site_md_table_spans <- function(x) {
  spans <- list()
  i <- 1L
  n <- length(x)
  in_code <- FALSE
  last_fence_close <- -1L
  code <- character()
  last_code <- ""
  while (i <= n) {
    if (grepl("^```", x[i])) {
      in_code <- !in_code
      if (in_code) code <- character() else {
        last_fence_close <- i
        last_code <- paste(code, collapse = "\n")
      }
      i <- i + 1L
      next
    }
    if (in_code) code <- c(code, x[i])
    if (!in_code && nzchar(trimws(x[i]))) {
      prev <- i - 1L
      while (prev > 0 && !nzchar(trimws(x[prev]))) prev <- prev - 1L
      # 直前のコードが表を作るもの（anovaflow_table・gt の関数）のときだけ，gt の表の出力とみなす
      after_code <- prev == last_fence_close && grepl("anovaflow_table\\(|gt::", last_code)
      if (after_code && (x[i] == "[TABLE]" || startsWith(x[i], "|"))) {
        j <- i
        if (startsWith(x[i], "|")) while (j < n && startsWith(x[j + 1L], "|")) j <- j + 1L
        spans[[length(spans) + 1L]] <- c(i, j)
        i <- j + 1L
        next
      }
    }
    i <- i + 1L
  }
  spans
}

site_tables_to_svg <- function(dest) {
  arts <- file.path(dest, "articles")
  htmls <- list.files(arts, pattern = "[.]html$", full.names = TRUE)
  session <- chromote::ChromoteSession$new(width = 1400, height = 1000)
  on.exit(session$close(), add = TRUE)
  done <- 0L
  for (h in htmls) {
    md <- sub("[.]html$", ".md", h)
    if (!file.exists(md)) next
    tabs <- .site_gt_tables(session, h)
    x <- readLines(md, warn = FALSE, encoding = "UTF-8")
    spans <- .site_md_table_spans(x)
    if (length(tabs) != length(spans)) {
      stop(sprintf("%s: %d gt tables in the HTML but %d tables after code in the md.",
                   basename(h), length(tabs), length(spans)), call. = FALSE)
    }
    if (!length(tabs)) next
    page <- sub("[.]html$", "", basename(h))
    tdir <- file.path(arts, paste0(page, "_files"), "tables")
    dir.create(tdir, recursive = TRUE, showWarnings = FALSE)
    out <- x
    for (k in rev(seq_along(tabs))) {
      rel <- sprintf("%s_files/tables/table-%d.svg", page, k)
      writeLines(enc2utf8(.site_svg_of(tabs[[k]])), file.path(arts, rel), useBytes = TRUE)
      alt <- if (nzchar(tabs[[k]]$title)) tabs[[k]]$title else "表"
      s <- spans[[k]]
      body <- x[s[1]:s[2]]
      rep <- sprintf("![%s](%s)", gsub("[][]", "", alt), rel)
      if (!identical(body, "[TABLE]")) {
        rep <- c(rep, "", "<details>", "<summary>表の中身（文字）</summary>",
                 "", body, "", "</details>")
      }
      out <- c(out[seq_len(s[1] - 1L)], rep, out[-seq_len(s[2])])
    }
    writeLines(enc2utf8(out), md, useBytes = TRUE)
    done <- done + length(tabs)
  }
  message("Tables written as SVG: ", done)
  invisible(done)
}
