# 表（gt．APA 形式）

# APA 形式・日本心理学会の手びきの罫線: 横線は，タイトルの下（列の見出しの上）・列の見出しの下・表の最後の 3 本だけ．
# タイトルの上には引かない．本体の横線は引かない．タイトルは本文と同じ大きさで左に寄せる．
# 太さは手びき（2022）の見本の表（見本 3.2・3.3・4.2）に合わせ，いちばん上だけ太く（0.71 pt），
# ほか（列の見出しの下・まとまりの見出しの下・表の最後）は細く（0.34 pt）．表の最後の線は注の上に引く
.anovaflow_gt_apa <- function(g) {
  gt::tab_options(g,
                  table.border.top.style = "none",
                  heading.title.font.size = gt::px(14), heading.subtitle.font.size = gt::px(14),
                  heading.padding = gt::px(4), column_labels.padding = gt::px(2),
                  table.border.bottom.style = "none",
                  heading.border.bottom.style = "none",
                  column_labels.border.top.style = "solid", column_labels.border.top.color = "black",
                  column_labels.border.top.width = gt::px(2),
                  column_labels.border.bottom.style = "solid", column_labels.border.bottom.color = "black",
                  column_labels.border.bottom.width = gt::px(1),
                  table_body.hlines.style = "none", table_body.border.bottom.color = "black",
                  table_body.border.bottom.style = "solid", table_body.border.bottom.width = gt::px(1),
                  table_body.border.top.style = "none", stub.border.style = "none",
                  heading.align = "left", table.font.size = gt::px(14),
                  # 行のまとまり（従属変数ごとの分散分析表）の見出しの行: 横線を引かない
                  row_group.border.top.style = "none", row_group.border.bottom.style = "none",
                  row_group.padding = gt::px(4))
}

# すき間の幅（mm）を c(outer =, inner =) にそろえる．1 つの値（名前の有無を問わない）は両方に使う
.anovaflow_gap_widths <- function(gap) {
  if (!is.numeric(gap) || !length(gap) || length(gap) > 2 || anyNA(gap) || any(gap < 0)) {
    stop("'gap' must be one or two non-negative numbers (mm), e.g. 2 or c(outer = 3, inner = 1.5).", call. = FALSE)
  }
  if (length(gap) == 1) return(c(outer = unname(gap), inner = unname(gap)))
  nm <- names(gap)
  if (is.null(nm) || all(nm == "")) return(c(outer = unname(gap[1]), inner = unname(gap[2])))
  if (!setequal(nm, c("outer", "inner"))) stop("Names of 'gap' must be 'outer' and 'inner'.", call. = FALSE)
  c(outer = unname(gap[["outer"]]), inner = unname(gap[["inner"]]))
}

# ラベル（水準名・要因名・従属変数名）を Markdown に入れる前に，Markdown として読まれる文字を無効にする
# （"1. low" が番号付きの箇条書きに，"x*y*z" が斜体に，"<x>" が HTML の札として消えるのを防ぐ）
.anovaflow_md_escape <- function(x) {
  x <- gsub("([\\\\`*_{}\\[\\]<>#|~])", "\\\\\\1", x, perl = TRUE)
  x <- sub("^(\\s*)(\\d+)([.)])", "\\1\\2\\\\\\3", x, perl = TRUE)   # 行の頭の "1." "1)"
  sub("^(\\s*)([-+])(\\s)", "\\1\\\\\\2\\3", x, perl = TRUE)        # 行の頭の "- " "+ "
}

# 英語の自動のタイトルを APA の Title Case にする．
# 先頭の語，コロンの後の語，4 文字以上の語と主な語は頭を大文字に，3 文字以下の冠詞・接続詞・前置詞は小文字のまま．
# 要因名・従属変数名・水準名も同じ規則で頭だけ大文字にする．大文字を含む語（pH・iPhone・SD）と，文字で始まらない
# 語（(*N* など）は書いたとおり．ハイフンでつないだ語はそれぞれの部分に当てる（Self-Report）．
# 利用者が title = で渡した文字には当てない．options(anovaflow.title_case = FALSE) で止められる
# 名前の語には .anovaflow_tn() で印（\001）を付けておき，小さい語の規則を当てない（要因名 "a" が冠詞と取り違えられて
# "by a and Time" になったため．Word の確認で見つけた）．印はここで必ず外す
.anovaflow_title_case <- function(x, lang = "en") {
  if (lang != "en" || !isTRUE(getOption("anovaflow.title_case", TRUE))) return(gsub("\001", "", x, fixed = TRUE))
  minor <- c("a", "an", "the", "and", "but", "or", "nor", "for", "so", "yet", "as", "at", "by", "in", "of", "off",
             "on", "per", "to", "up", "via", "vs", "vs.")
  cap <- function(w) {   # 頭の括弧・引用符の後の最初の字
    if (!grepl("^[(\"']*[a-z]", w) || grepl("[A-Z]", w)) return(w)
    k <- regexpr("[a-z]", w)
    paste0(substr(w, 1, k - 1), toupper(substr(w, k, k)), substring(w, k + 1))
  }
  core <- function(w) gsub("^[(\"']+|[)\"',.:;]+$", "", w)   # 小さい語かの判定は括弧と句読点を除いて
  words <- strsplit(x, " ", fixed = TRUE)[[1]]
  first <- TRUE
  for (i in seq_along(words)) {
    w <- words[i]
    if (nzchar(w)) {
      name <- startsWith(w, "\001")
      w <- gsub("\001", "", w, fixed = TRUE)
      words[i] <- w
      if (first || name || !(tolower(core(w)) %in% minor)) {
        words[i] <- paste(vapply(strsplit(w, "-", fixed = TRUE)[[1]], cap, ""), collapse = "-")
      }
      first <- grepl(":$", w)
    }
  }
  paste(words, collapse = " ")
}

# タイトルに入れる名前（要因名・従属変数名・水準名）の最初の語に印を付ける（英語のときだけ．印の付いた文字には
# 付け直さない）．印の語は小さい語でも頭を大文字にする（要因名 "a" を冠詞と取り違えない）．2 語目より後は
# 小さい語の規則に従う（"number of errors" → "Number of Errors"）
.anovaflow_tn <- function(x, lang = "en") {
  if (lang != "en") return(x)
  ifelse(grepl("\001", x, fixed = TRUE), x, sub("^(\\s*)(?=\\S)", "\\1\001", x, perl = TRUE))
}

# 要因名などを並べる（英語は "A and B"・"A, B, and C"，日本語は中黒）
.anovaflow_join_names <- function(x, lang = "en") {
  if (lang == "ja") return(paste(x, collapse = "\u30fb"))
  n <- length(x)
  if (n <= 2) paste(x, collapse = " and ") else paste0(paste(x[-n], collapse = ", "), ", and ", x[n])
}

# 表のタイトル: text が NULL なら key の雛形から作る．FALSE なら付けない．
# title_n = TRUE なら後ろに (N = ●) を付ける（N は斜体）．英語（APA）はタイトル全体を斜体にする
.anovaflow_title <- function(text, n = NULL, lang = "en", title_n = TRUE) {
  if (isFALSE(text) || is.null(text)) return(NULL)
  ntxt <- if (title_n && !is.null(n) && !is.na(n)) {
    if (lang == "ja") paste0("\uff08*N* = ", n, "\uff09") else paste0(" (*N* = ", n, ")")
  } else ""
  if (lang == "ja") gt::md(paste0(text, ntxt)) else gt::md(paste0("*", text, gsub("*", "", ntxt, fixed = TRUE), "*"))
}
.anovaflow_add_title <- function(g, title) if (is.null(title)) g else gt::tab_header(g, title = title)

# 仕上げ:
# - style = "jpa": 日本心理学会の手びき（2022）の見本どおり，いちばん上の線だけ太く．
#   style = "apa": APA Style の見本どおり，線はすべて同じ細さ．
# - number: 表の番号の行をタイトルの上に出す（APA と日本心理学会の手びきの形．タイトルはその下の行）．APA は太字，jpa は細字．
#   TRUE（既定）は番号を空けた "Table"（文書の側で番号を入れる），数か文字は "Table 1"，FALSE か NULL は出さない．
#   既定は options(anovaflow.number = FALSE) で変えられる
# - font: c(英数字の字体, 日本語の字体)．HTML では後ろに Mac の明朝体と serif を足す．Word では R/docx.R が
#   前の 2 つを rFonts（ascii・hAnsi と eastAsia）に書く
.anovaflow_finish_table <- function(g, style = "jpa", number = NULL, stub_label = NULL, font = NULL) {
  if (length(font)) {
    if (!is.character(font) || length(font) != 2 || anyNA(font)) {
      stop("'font' must be two font names: c(Latin, Japanese), or NULL.", call. = FALSE)
    }
    stack <- unique(c(font, "Yu Mincho", "YuMincho", "Hiragino Mincho ProN", "serif"))
    g <- gt::opt_table_font(g, font = stack, add = FALSE)
    g <- .anovaflow_set_docx_info(g, fonts = unname(font))   # Word には指定どおりの組を書く（HTML の並びは重複を除く）
  }
  # 主な見出しの列（効果・ペア．記述統計は左端の列）の見出しの差し替え（例: "変動因"）
  if (!is.null(stub_label)) {
    vars <- g[["_boxhead"]]$var
    first <- c(intersect(c("effect", "pair"), vars), vars[1])[1]
    g <- gt::cols_label(g, .list = stats::setNames(list(stub_label), first))
  }
  if (style == "apa") g <- gt::tab_options(g, column_labels.border.top.width = gt::px(1))
  if (!is.null(number) && !isFALSE(number)) {
    if (length(number) != 1 || is.na(number)) stop("'number' must be TRUE, FALSE or one table number.", call. = FALSE)
    num <- if (isTRUE(number)) "Table" else paste0("Table ", number)
    num <- if (style == "apa") gt::md(paste0("**", num, "**")) else num
    ttl <- g[["_heading"]]$title
    g <- if (is.null(ttl)) gt::tab_header(g, title = num) else gt::tab_header(g, title = num, subtitle = ttl)
  }
  g
}

.anovaflow_num <- function(x, digits = 2) ifelse(is.na(x), "", formatC(x, digits = digits, format = "f"))

# 記述統計の表
# - 行と列に置く要因: table_rows・table_cols（書いた順に外側 → 内側）．既定は被験者間を行，被験者内を列．
#   片方だけ指定したら残りをもう片方に設計の順で入れる．両方を指定して残った要因は列の一番内側に足して知らせる．
# - stats: "side"（M と SD を横に並べる）・"stack"（SD を括弧で次の行）・"cell"（"3.25 (0.84)" を 1 つのセル）．
# - (n = ●): 被験者間の要因を行に置いたら行の見出しの下，列に置いたら一番内側の見出しの下に書く．
#   行と列の両方に置いたら見出しには書かず，条件ごとの人数を注に書く．
# - spanner_lines = FALSE で，まとまりの見出しの下の線を消す．
.anovaflow_table_desc <- function(r, design, show_n = TRUE, digits = 2, lang = "en", lab = NULL, table_rows = NULL,
                            table_cols = NULL, stats = c("side", "stack", "cell"), spanner_lines = TRUE,
                            gap = 2, factor_heads = c("side", "combined", "each"), title = NULL, title_n = TRUE) {
  stats <- match.arg(stats)
  factor_heads <- match.arg(factor_heads)
  between <- design$between
  wn <- names(design$within_levels)
  all_f <- c(between, wn)
  bad <- setdiff(c(table_rows, table_cols), all_f)
  if (length(bad)) stop(gettextf("Unknown factors in table_rows/table_cols: %s", paste(bad, collapse = ", ")), call. = FALSE)
  if (length(intersect(table_rows, table_cols))) stop("A factor is given to both table_rows and table_cols.", call. = FALSE)
  if (is.null(table_rows) && is.null(table_cols)) {
    rows_f <- between
    cols_f <- wn
  } else if (is.null(table_cols)) {
    rows_f <- table_rows
    cols_f <- setdiff(all_f, rows_f)
  } else if (is.null(table_rows)) {
    cols_f <- table_cols
    rows_f <- setdiff(all_f, cols_f)
  } else {
    rows_f <- table_rows
    cols_f <- table_cols
    left <- setdiff(all_f, c(rows_f, cols_f))
    if (length(left)) {
      message(gettextf("Factors not placed were added to the innermost columns: %s", paste(left, collapse = ", ")))
      cols_f <- c(cols_f, left)
    }
  }
  d <- as.data.frame(r$desc)
  # 従属変数をまとめた表（.anovaflow_table_desc_multi）では，人と従属変数の組ごとに 1 行（.dv の列がある）
  multi <- ".dv" %in% names(r$data)
  key <- if (multi) paste(r$data$.dv, r$data$.id, sep = "\r") else r$data$.id
  ids <- r$data[!duplicated(key), , drop = FALSE]
  # 被験者間の要因が行と列の両方にあると，行や列の見出しの (n = ●) は，もう一方をまたいだ合計の人数になり，
  # 1 つのセルの人数と合わない．そのときは見出しに書かず，条件（セル）ごとの人数を注に書く（図と同じ）
  cell_n_note <- NULL
  if (show_n && any(rows_f %in% between) && any(cols_f %in% between)) {
    show_n <- FALSE
    bk <- if (multi) c(between, ".dv") else between
    cn <- as.integer(table(interaction(ids[bk], drop = TRUE)))
    rng <- if (min(cn) == max(cn)) as.character(cn[1]) else paste0(min(cn), "\u2013", max(cn))
    cell_n_note <- sub("n = ", "*n* = ", sprintf(.anovaflow_tr("note_cell_n", lang), rng), fixed = TRUE)
  }
  n_of <- function(fs, lv) {
    fb <- fs[fs %in% between]
    if (!length(fb)) return(NA_integer_)
    sel <- Reduce(`&`, lapply(fb, function(f) as.character(ids[[f]]) == lv[[f]]))
    if (multi && ".dv" %in% fs) sel <- sel & ids$.dv == lv[[".dv"]]
    length(unique(ids$.id[sel]))   # 従属変数を分けないときは，どれかの従属変数で分析に入った人の数
  }
  # 水準の組を，書いた順に外側の要因から（それぞれ水準の順で）並べる
  combos <- function(fs) {
    if (!length(fs)) return(data.frame(.dummy = 1)[, 0, drop = FALSE][1, , drop = FALSE])
    u <- unique(d[fs])
    ord <- do.call(order, lapply(fs, function(f) match(u[[f]], unique(d[[f]]))))
    u <- u[ord, , drop = FALSE]
    rownames(u) <- NULL
    u
  }
  rc <- combos(rows_f)
  cc <- combos(cols_f)
  n_rows <- max(1, nrow(rc))
  n_cols <- max(1, nrow(cc))
  get_cell <- function(i, j) {
    hit <- rep(TRUE, nrow(d))
    for (f in rows_f) hit <- hit & d[[f]] == rc[i, f]
    for (f in cols_f) hit <- hit & d[[f]] == cc[j, f]
    d[which(hit)[1], ]
  }
  # 行の見出し（要因ごとに 1 列．被験者間の要因があれば一番内側の見出しの下に n）
  stub <- data.frame(row.names = seq_len(n_rows))
  for (f in rows_f) stub[[paste0(".r_", f)]] <- .anovaflow_md_escape(.anovaflow_lab_level(lab, f, rc[[f]]))
  n_col <- NULL
  if (show_n && any(rows_f %in% between)) {
    # 一番内側の被験者間の要因の見出しの下に，その組の人数．stack では SD の行の見出しに置く
    # （M の行を 2 行にすると，SD が M のすぐ下に来ない）
    last_b <- rows_f[max(which(rows_f %in% between))]
    n_col <- paste0(".r_", last_b)
    nn <- vapply(seq_len(n_rows), function(i) n_of(rows_f, as.list(rc[i, , drop = FALSE])), 1L)
    n_txt <- paste0("(<i>n</i> = ", nn, ")")
    if (stats != "stack") stub[[n_col]] <- paste0(stub[[n_col]], "<br>", n_txt)
  }
  # 行の要因が 2 つ以上なら，一番外側の要因の水準が変わる行の上を少し空ける（まとまりを見分けやすく）
  row_gap <- integer(0)
  if (length(rows_f) > 1 && n_rows > 1) {
    outer <- rc[[rows_f[1]]]
    row_gap <- which(c(FALSE, outer[-1] != outer[-n_rows]))
    if (stats == "stack") row_gap <- 2L * row_gap - 1L
  }
  # 外側の見出しは，前の行と同じなら空欄にする（入れ子が分かるように）
  if (length(rows_f) > 1 && n_rows > 1) {
    for (k in seq_len(length(rows_f) - 1)) {
      prefix <- do.call(paste, c(lapply(rows_f[seq_len(k)], function(f) rc[[f]]), sep = "\r"))
      same <- c(FALSE, prefix[-1] == prefix[-n_rows])
      stub[[paste0(".r_", rows_f[k])]][same] <- ""
    }
  }
  vals <- list()
  for (j in seq_len(n_cols)) {
    cells <- lapply(seq_len(n_rows), function(i) get_cell(i, j))
    m <- vapply(cells, function(x) x$mean, 1)
    s <- vapply(cells, function(x) x$sd, 1)
    if (stats == "side") {
      vals[[paste0("M_", j)]] <- .anovaflow_num(m, digits)
      vals[[paste0("SD_", j)]] <- .anovaflow_num(s, digits)
    } else if (stats == "cell") {
      vals[[paste0("V_", j)]] <- paste0(.anovaflow_num(m, digits), " (", .anovaflow_num(s, digits), ")")
    } else {
      vals[[paste0("V_", j)]] <- as.vector(rbind(.anovaflow_num(m, digits), paste0("(", .anovaflow_num(s, digits), ")")))
    }
  }
  if (stats == "stack") {
    stub <- stub[rep(seq_len(n_rows), each = 2), , drop = FALSE]
    if (ncol(stub)) stub[seq(2, nrow(stub), by = 2), ] <- ""
    if (!is.null(n_col)) stub[[n_col]][seq(2, nrow(stub), by = 2)] <- n_txt
  }
  out <- cbind(stub, as.data.frame(vals, stringsAsFactors = FALSE))
  if (!ncol(stub)) out <- cbind(data.frame(.r_ = rep("", nrow(out))), out)
  # すき間の列（A 方式）: 列のまとまりの間に中身が空の細い列を挟み，見出しの下の線を切る．
  # 一番外側の要因の水準が変わるところは outer，それより内側だけが変わるところは inner の幅（mm）
  gap_w <- .anovaflow_gap_widths(gap)
  gaps <- character(0)
  if (length(cols_f) && n_cols > 1 && any(gap_w > 0)) {
    vc <- function(j) if (stats == "side") c(paste0("M_", j), paste0("SD_", j)) else paste0("V_", j)
    order_cols <- names(out)[seq_len(ncol(out) - length(unlist(lapply(seq_len(n_cols), vc))))]
    gap_kind <- character(0)
    for (j in seq_len(n_cols)) {
      order_cols <- c(order_cols, vc(j))
      if (j < n_cols) {
        outer_change <- cc[[cols_f[1]]][j] != cc[[cols_f[1]]][j + 1]
        kind <- if (outer_change) "outer" else "inner"
        if (gap_w[[kind]] > 0) {
          gname <- paste0(".gap_", j)
          out[[gname]] <- ""
          order_cols <- c(order_cols, gname)
          gaps <- c(gaps, gname)
          gap_kind <- c(gap_kind, kind)
        }
      }
    }
    out <- out[, order_cols, drop = FALSE]
  }
  # factor_heads = "side": 行の見出しの列と数値の列のあいだに，列の要因名を置く細い列を挟む
  side <- factor_heads == "side" && length(cols_f) > 0
  n_stub <- sum(grepl("^\\.r_", names(out)))
  if (side) {
    out <- cbind(out[seq_len(n_stub)], data.frame(.fh = rep("", nrow(out))), out[-seq_len(n_stub)])
  }
  g <- gt::gt(out)
  stub_cols <- grep("^\\.r_", names(out), value = TRUE)
  g <- gt::fmt_markdown(g, columns = gt::all_of(stub_cols))
  g <- gt::cols_label(g, .list = stats::setNames(as.list(if (length(rows_f)) .anovaflow_lab_factor(lab, rows_f) else ""),
                                                stub_cols))
  if (side) g <- gt::cols_label(g, .fh = "")
  value_cols <- function(j) if (stats == "side") c(paste0("M_", j), paste0("SD_", j)) else paste0("V_", j)
  if (length(gaps)) {
    g <- gt::cols_label(g, .list = stats::setNames(as.list(rep("", length(gaps))), gaps))
    for (k in seq_along(gaps)) {
      w <- round(gap_w[[gap_kind[k]]] * 96 / 25.4)
      g <- gt::cols_width(g, .list = list(rlang::new_formula(as.name(gaps[k]), rlang::call2(gt::px, w))))
    }
  }
  if (stats == "side") {
    for (j in seq_len(n_cols)) {
      g <- gt::cols_label(g, .list = stats::setNames(list(gt::md("*M*"), gt::md("*SD*")), value_cols(j)))
    }
  } else {
    # 数値の列の見出しに M (SD) を出す（列に要因があっても．空欄だと数値が何の組か表に書かれない）．
    # stack で列に要因が無いときだけ，数値の並びに合わせて 2 行にする
    hdr <- if (stats == "stack" && !length(cols_f)) gt::md("*M*<br>(*SD*)") else gt::md("*M* (*SD*)")
    for (j in seq_len(n_cols)) g <- gt::cols_label(g, .list = stats::setNames(list(hdr), value_cols(j)))
  }
  # 列の見出し: 各段の見出しを，その範囲の最初の列から最後の列まで（間のすき間の列も含めて）掛ける．
  # 段は一番内側の要因が 1，外側ほど大きい（gt の level）．
  # factor_heads = "combined": いちばん上に要因名を 1 段（"C / B"）．
  # factor_heads = "each": 要因ごとに，水準の見出しの上にその要因名の段を挟む（C → c1・c2 → B → b1・b2・b3）
  if (length(cols_f)) {
    L <- length(cols_f)
    inner_b <- if (any(cols_f %in% between)) cols_f[max(which(cols_f %in% between))] else NA_character_
    each <- factor_heads == "each"
    lev_of <- function(depth) if (each) 2 * (L - depth) + 1 else L - depth + 1
    all_cols <- names(out)
    span_cols <- function(js) {
      first <- match(value_cols(min(js))[1], all_cols)
      last_vc <- value_cols(max(js))
      last <- match(last_vc[length(last_vc)], all_cols)
      all_cols[first:last]
    }
    for (depth in L:1) {
      fs <- cols_f[seq_len(depth)]
      key <- do.call(paste, c(lapply(fs, function(f) cc[[f]]), sep = "\r"))
      groups <- unique(key)
      for (k in seq_along(groups)) {
        js <- which(key == groups[k])
        f <- cols_f[depth]
        label <- .anovaflow_md_escape(.anovaflow_lab_level(lab, f, cc[[f]][js[1]]))
        # (n = ●) は列の被験者間の要因のうち一番内側の段だけ（外側の見出しには書かない）
        if (show_n && identical(f, inner_b) && !any(rows_f %in% between)) {
          nn <- n_of(fs, as.list(cc[js[1], fs, drop = FALSE]))
          label <- paste0(label, "<br>(<i>n</i> = ", nn, ")")
        }
        g <- gt::tab_spanner(g, label = gt::md(label), columns = gt::all_of(span_cols(js)),
                             id = paste0("sp", depth, "_", k), level = lev_of(depth))
      }
      if (each) {
        # この要因の名前を，ひとつ外側の水準の組ごとに掛ける
        parent <- if (depth > 1) do.call(paste, c(lapply(cols_f[seq_len(depth - 1)], function(f) cc[[f]]), sep = "\r"))
                  else rep("", n_cols)
        pg <- unique(parent)
        for (k in seq_along(pg)) {
          g <- gt::tab_spanner(g, label = .anovaflow_lab_factor(lab, cols_f[depth]),
                               columns = gt::all_of(span_cols(which(parent == pg[k]))),
                               id = paste0("fn", depth, "_", k), level = lev_of(depth) + 1)
        }
      }
    }
    if (side) {
      # 要因名を，その水準の段と同じ高さに右寄せで置く（線は引かない）
      for (depth in seq_len(L)) {
        g <- gt::tab_spanner(g, label = .anovaflow_lab_factor(lab, cols_f[depth]), columns = ".fh",
                             id = paste0("fh_", depth), level = lev_of(depth))
      }
    } else if (!each) {
      g <- gt::tab_spanner(g, label = paste(.anovaflow_lab_factor(lab, cols_f), collapse = " / "),
                           columns = gt::all_of(span_cols(seq_len(n_cols))), id = "sp_top", level = L + 1)
    }
  }
  # 本文のセルは上にそろえる（Word と同じ．行の見出しが 2 行（水準名と n）のとき，外側の見出しと数値が
  # 水準名の行にそろう）
  g <- gt::tab_style(g, gt::cell_text(v_align = "top"), gt::cells_body())
  if (!spanner_lines || side || length(row_gap)) {
    # HTML・PNG: 見出しの下の線は見出しのセルの中の要素に引かれるので，CSS で消す．CSS はこの表だけに効くよう
    # 表の ID で絞る．ID は表の中身から作る（乱数を使わない．同じ表なら同じ HTML になり，利用者の乱数も動かさない）
    tid <- paste0("asn", .anovaflow_short_hash(paste(c(names(out), unlist(out, use.names = FALSE), factor_heads, stats,
                                                 spanner_lines, gap_w), collapse = "\r")))
    g$`_options`$value[[which(g$`_options`$parameter == "table_id")]] <- tid
    css <- character(0)
    if (!spanner_lines) css <- c(css, paste0("#", tid, " .gt_column_spanner { border-bottom-style: none !important; }"))
    if (side) {
      css <- c(css, paste0("#", tid, " th[id^=\"fh_\"] .gt_column_spanner { border-bottom-style: none !important; }"),
               paste0("#", tid, " th[id^=\"fh_\"] { text-align: right !important; }"))
    }
    if (length(row_gap)) {
      css <- c(css, paste0(paste0("#", tid, " .gt_table_body tr:nth-child(", row_gap, ") > td", collapse = ", "),
                           " { padding-top: 14px !important; }"))
    }
    g <- gt::opt_css(g, css = paste(css, collapse = "\n"))
  }
  # Word の手直し（R/docx.R）に渡す情報は，CSS から読み戻さず，表の属性に持たせる
  g <- .anovaflow_set_docx_info(g, spanner_lines = spanner_lines, side_col = if (side) n_stub + 1L else NA_integer_,
                          row_gap = as.integer(row_gap))
  if (!is.null(cell_n_note)) g <- gt::tab_source_note(g, gt::md(cell_n_note))
  # N はタイトルの後ろに書く．タイトルに書かないとき，被験者間の要因が無ければ表の下に書く
  n_in_title <- title_n && !isFALSE(title)
  if (!n_in_title && !any(c(rows_f, cols_f) %in% between) && !is.na(r$n)) {
    g <- gt::tab_source_note(g, gt::md(paste0("*N* = ", r$n)))
  }
  if (is.null(title)) {
    fs <- .anovaflow_lab_factor(lab, setdiff(all_f, ".dv"))   # 表の並べ方によらず計画の順（従属変数の段は除く）
    title <- .anovaflow_title_case(sprintf(.anovaflow_tr("title_desc", lang), .anovaflow_tn(.anovaflow_md_escape(.anovaflow_lab_dv(lab, r$dv)), lang),
                                     .anovaflow_join_names(.anovaflow_tn(.anovaflow_md_escape(fs), lang), lang)), lang)
  }
  g <- .anovaflow_add_title(g, .anovaflow_title(title, r$n, lang, title_n))
  if (length(gaps)) g <- gt::cols_align(g, align = "center", columns = gt::all_of(gaps))
  g <- gt::cols_align(g, align = "center", columns = -gt::all_of(stub_cols))
  .anovaflow_gt_apa(g)
}

# 分散分析・単純主効果の F の表
# group・group_labels: 行のまとまり（従属変数ごと）の番号と，その見出し（Markdown）
.anovaflow_table_f <- function(src, effect, at, df1, df2, f, p, peta2, title, digits = 2, lang = "en", group = NULL,
                         group_labels = NULL) {
  out <- data.frame(effect = effect, stringsAsFactors = FALSE)
  if (!is.null(at)) out$at <- at
  out$df <- paste0(.anovaflow_fmt_df(df1), ", ", .anovaflow_fmt_df(df2))
  out$F <- .anovaflow_num(f, digits)
  out$p <- .anovaflow_p_txt(p)
  out$peta2 <- .anovaflow_strip0(.anovaflow_num(peta2, digits))
  g <- gt::gt(out)
  if (!is.null(group)) {
    for (i in seq_along(group_labels)) {
      g <- gt::tab_row_group(g, label = gt::md(group_labels[i]), rows = which(group == i), id = paste0("grp", i))
    }
    g <- gt::row_group_order(g, paste0("grp", seq_along(group_labels)))
  }
  labs <- list(effect = .anovaflow_tr("source", lang), df = gt::md("*df*"), F = gt::md("*F*"), p = gt::md("*p*"),
               peta2 = gt::md("*\u03b7*<sub>p</sub><sup>2</sup>"))
  if (!is.null(at)) labs$at <- .anovaflow_tr("at_col", lang)
  g <- gt::cols_label(g, .list = labs)
  g <- .anovaflow_add_title(g, title)
  g <- gt::cols_align(g, align = "center", columns = -c("effect", if (!is.null(at)) "at"))
  .anovaflow_gt_apa(g)
}

.anovaflow_table_mc <- function(m, title, digits = 2, lang = "en", lab = NULL) {
  at <- vapply(m$at, function(a) .anovaflow_lab_at(lab, a), "")
  f <- m$effect[1]
  out <- data.frame(at = at, pair = paste(.anovaflow_lab_level(lab, f, m$level1), "-", .anovaflow_lab_level(lab, f, m$level2)),
                    diff = .anovaflow_num(m$difference, digits),
                    t = .anovaflow_num(abs(m$t), digits), df = .anovaflow_fmt_df(m$df), p = .anovaflow_p_txt(m$p),
                    p_adj = .anovaflow_p_txt(m$p_adj), stringsAsFactors = FALSE)
  if (all(at == "")) out$at <- NULL
  g <- gt::gt(out)
  labs <- list(pair = .anovaflow_tr("pair", lang), diff = "Diff.", t = gt::md("*t*"), df = gt::md("*df*"), p = gt::md("*p*"),
               p_adj = gt::md("*p*<sub>adj</sub>"))
  if (!is.null(out$at)) labs$at <- .anovaflow_tr("at_col", lang)
  g <- gt::cols_label(g, .list = labs)
  g <- .anovaflow_add_title(g, title)
  g <- gt::tab_source_note(g, paste0(.anovaflow_tr("adjust", lang), ": ", .anovaflow_tr(paste0("adj_", m$adjust[1]), lang),
                                     if (m$statistic[1] == "welch") paste0("; ", .anovaflow_tr("welch_used", lang))))
  g <- gt::cols_align(g, align = "center", columns = -c("pair", if (!is.null(out$at)) "at"))
  .anovaflow_gt_apa(g)
}

#' Table of a result
#'
#' Returns an APA-style gt table for a result ID from [anovaflow_list()]: descriptive
#' statistics (`"desc"`), the ANOVA table (`"anova"` or one effect), simple effects
#' (`"simple/time@*"` or one test) or multiple comparisons (`"mc/time"`, one pair, ...).
#'
#' With several dependent variables, `"desc"` and `"anova"` without `dv` (or with two or more
#' names in `dv`) give one table for all of them: the descriptive table puts the dependent
#' variables as the outermost column factor, and the ANOVA table groups the effects by
#' dependent variable. When N differs between dependent variables, it is given for each of them
#' (in the notes, or in the group headings of the ANOVA table), and the n of the groups moves to
#' the notes when it differs.
#'
#' @inheritParams anovaflow_stat
#' @param show_n Show (n = ...) under between-subjects conditions in the descriptive table.
#' @param table_rows,table_cols Factors for the rows and the columns of the descriptive table
#'   (outer to inner; bare names or strings). By default between-subjects factors are rows and
#'   within-subject factors are columns.
#' @param stats Placement of M and SD: `"side"` (default), `"stack"` (SD in parentheses below) or
#'   `"cell"` (`3.25 (0.84)` in one cell).
#' @param spanner_lines Draw lines under grouped column headings.
#' @param gap Width (mm) of empty columns between groups of columns, so that the lines under
#'   neighbouring headings do not join: one number, or `c(outer = 3, inner = 1.5)`. The default is 2; 0 adds none.
#' @param factor_heads Headings of the factors over the columns of the descriptive table:
#'   `"side"` (default) puts each factor's name to the left of its row of levels, between the row
#'   headings and the numbers; `"combined"` puts all factor names in one top row (`C / B`); `"each"`
#'   puts each factor's name in its own row above its levels (`C`, then `c1 c2`, then `B` under each,
#'   then `b1 b2 b3`).
#' @param title Title of the table. `NULL` (default) makes one from the dependent variable, the
#'   factors and the kind of table; a string replaces it; `FALSE` gives no title.
#' @param title_n Add (*N* = ...) after the title (descriptive and ANOVA tables).
#' @param style Rules of the table: `"jpa"` (default; the samples of the Japanese Psychological
#'   Association's manual, 2022: a thick rule at the top and thin rules elsewhere) or `"apa"` (the
#'   APA Style samples: all rules equally thin).
#' @param number Table number line above the title (bold in `"apa"`), as in APA Style and the
#'   Japanese Psychological Association's manual. `TRUE` (default) gives "Table" without a number
#'   (to be numbered in the document), a number gives "Table 1", and `FALSE` gives no line. The
#'   default can be changed with `options(anovaflow.number = FALSE)`.
#' @param stub_label Heading of the effect or pair column (the leftmost column of descriptive tables), replacing the default (`"Source"` in ANOVA and
#'   simple-effect tables, `"Pair"` in multiple comparisons, the factor name in descriptive tables).
#' @param font Fonts: `c(latin, ja)`, the font for Latin letters and numbers and the font for Japanese.
#'   The default is Times New Roman and Yu Mincho. `NULL` keeps gt's fonts. Applied to HTML, PNG
#'   and Word files.
#' @param digits Number of decimals.
#' @return A `gt_tbl` object.
#' @examples
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' anovaflow_table(res, "desc")
#' anovaflow_table(res, "desc", stats = "cell")
#' anovaflow_table(res, "mc/time@group=training")
#' @export
anovaflow_table <- function(res, id = "desc", dv = NULL, effect = NULL, at = NULL, pair = NULL, show_n = TRUE,
                      digits = 2, table_rows = NULL, table_cols = NULL, stats = c("side", "stack", "cell"),
                      spanner_lines = TRUE, gap = 2, factor_heads = c("side", "combined", "each"), title = NULL,
                      title_n = TRUE, style = c("jpa", "apa"), number = getOption("anovaflow.number", TRUE),
                      stub_label = NULL, font = c("Times New Roman", "\u6e38\u660e\u671d")) {
  stats <- match.arg(stats)
  factor_heads <- match.arg(factor_heads)
  style <- match.arg(style)
  fin <- function(g) .anovaflow_finish_table(g, style, number, stub_label, font)
  tr_q <- rlang::enquo(table_rows)
  tc_q <- rlang::enquo(table_cols)
  table_rows <- if (rlang::quo_is_null(tr_q)) NULL else .anovaflow_names_of(tr_q, NULL)
  table_cols <- if (rlang::quo_is_null(tc_q)) NULL else .anovaflow_names_of(tc_q, NULL)
  stopifnot(inherits(res, "anovaflow"))
  lang <- res$settings$lang
  # 従属変数が複数で dv を指定しない（2 つ以上指定した）記述統計と分散分析表は，1 つの表にまとめる
  multi <- .anovaflow_multi_dvs(res, id, dv)
  if (!is.null(multi)) {
    if (id == "desc") {
      return(fin(.anovaflow_table_desc_multi(res, multi, res$labels, lang, title = title, title_n = title_n,
                                       show_n = show_n, digits = digits, table_rows = table_rows,
                                       table_cols = table_cols, stats = stats, spanner_lines = spanner_lines,
                                       gap = gap, factor_heads = factor_heads)))
    }
    return(fin(.anovaflow_table_anova_multi(res, multi, res$labels, lang, digits = digits, title = title, title_n = title_n)))
  }
  sp <- .anovaflow_split_dv(res, id, dv)
  if (sp$bare %in% c("desc", "anova")) {
    v <- sp$dv
    id <- sp$bare
    row <- data.frame(id = id, dv = v, kind = id, effect = "", at = "", forms = "table", part = NA, ref = NA)
  } else {
    row <- .anovaflow_locate(res, id, dv, effect = effect, at = at, pair = pair)
  }
  r <- res$results[[row$dv]]
  lab <- res$labels
  if (row$kind == "desc") return(fin(.anovaflow_table_desc(r, res$design, show_n = show_n, digits = digits, lang = lang,
                                                 lab = lab, table_rows = table_rows, table_cols = table_cols,
                                                 stats = stats, spanner_lines = spanner_lines, gap = gap,
                                                 factor_heads = factor_heads, title = title, title_n = title_n)))
  dv_lab <- .anovaflow_tn(.anovaflow_md_escape(.anovaflow_lab_dv(lab, row$dv)), lang)   # タイトル（Markdown）にだけ使う（英語は名前の印つき）
  make_title <- function(text, n = NULL) {
    if (isFALSE(title)) return(NULL)
    .anovaflow_title(if (is.null(title)) .anovaflow_title_case(text, lang) else title, n, lang, title_n)
  }
  a <- r$anova
  if (row$kind == "anova") {
    k <- if (is.na(row$ref)) which(a$type == "effect" & a$status == "tested") else row$ref
    return(fin(.anovaflow_table_f(NULL, .anovaflow_lab_effect(lab, a$effect[k]), NULL, a$df_corr[k], a$df_error_corr[k], a$f[k],
                        a$p_corr[k], a$peta2[k],
                        make_title(sprintf(.anovaflow_tr("title_anova", lang), dv_lab), r$n), digits, lang)))
  }
  if (row$kind == "simple") {
    s <- r$simple
    k <- if (!is.na(row$ref)) row$ref else which(s$effect == row$effect)
    at_txt <- vapply(s$at[k], function(a) .anovaflow_lab_at(lab, a), "")
    return(fin(.anovaflow_table_f(NULL, .anovaflow_lab_effect(lab, s$effect[k]), at_txt, s$df_corr[k], s$df_error_corr[k], s$f[k], s$p_corr[k],
                        s$peta2[k], make_title(sprintf(.anovaflow_tr("title_simple", lang), dv_lab)), digits, lang)))
  }
  m <- r$mc
  k <- if (row$kind == "pair") row$ref else if (row$at == "*") which(m$effect == row$effect & lengths(m$at) > 0)
       else which(m$group_id == .anovaflow_strip_dv(row$id, row$dv))
  eff <- .anovaflow_lab_effect(lab, row$effect)
  ats <- unique(vapply(m$at[k], function(a) .anovaflow_lab_at(lab, a), ""))
  if (length(ats) == 1 && nzchar(ats)) eff <- paste0(eff, " (", ats, ")")
  fin(.anovaflow_table_mc(m[k, ], make_title(sprintf(.anovaflow_tr("title_mc", lang), dv_lab, .anovaflow_tn(.anovaflow_md_escape(eff), lang))), digits, lang, lab))
}

# ---- 従属変数をまとめた表 ----
# 従属変数が複数あり，id が "desc" か "anova" で，dv を指定しない（または 2 つ以上指定した）とき，まとめる従属変数．
# まとめないときは NULL
.anovaflow_multi_dvs <- function(res, id, dv) {
  dvs <- names(res$results)
  if (!id %in% c("desc", "anova") || length(dvs) < 2) return(NULL)
  if (is.null(dv)) return(dvs)
  if (length(dv) < 2) return(NULL)
  .anovaflow_check_dv(res, dv)   # 無い名前・分析できなかった従属変数（理由を添えて止める）
  dv
}

# 記述統計: 従属変数を，列のいちばん外側の要因（内部の名前 .dv．見出しは「従属変数」）として扱う．
# 人数は従属変数ごとに数える（欠損で除いた人が違うことがある）．N が違えば表の注に従属変数ごとの N を書く
.anovaflow_table_desc_multi <- function(res, dvs, lab, lang, title = NULL, title_n = TRUE, ...) {
  rs <- res$results[dvs]
  dv_lab <- make.unique(vapply(dvs, function(v) .anovaflow_lab_dv(lab, v), ""), sep = " ")
  bt <- res$design$between
  desc <- do.call(rbind, lapply(seq_along(dvs), function(i) {
    d <- as.data.frame(rs[[i]]$desc)
    d$.dv <- dv_lab[i]
    d
  }))
  data <- do.call(rbind, lapply(seq_along(dvs), function(i) {
    d <- rs[[i]]$data[, c(".id", bt), drop = FALSE]
    d <- d[!duplicated(d$.id), , drop = FALSE]
    d$.dv <- dv_lab[i]
    d
  }))
  ns <- vapply(rs, function(r) r$n, 1)
  same_n <- length(unique(ns)) == 1
  r <- list(desc = desc, data = data, n = if (same_n) ns[[1]] else NA, dv = .anovaflow_join_names(.anovaflow_tn(dv_lab, lang), lang))
  design <- res$design
  design$within_levels <- c(list(.dv = dv_lab), design$within_levels)
  dv_head <- data.frame(kind = "factor", factor = ".dv", level = NA_character_, label = .anovaflow_tr("dv", lang),
                        stringsAsFactors = FALSE)
  lab2 <- if (is.null(lab)) dv_head else {
    add <- lab[rep(1, 1), , drop = FALSE]
    add[] <- NA
    add[names(dv_head)] <- dv_head
    rbind(lab, add)
  }
  # 被験者間の組ごとの人数が従属変数のあいだでそろわなければ，行・列の見出しに (n = ●) を書かず，注に書く
  # （見出しには 1 つの数しか書けず，どれかの従属変数では違う数になるため）
  args <- list(...)
  n_note <- NULL
  if (length(bt)) {
    cell_n <- lapply(seq_along(dvs), function(i) {
      d <- data[data$.dv == dv_lab[i], , drop = FALSE]
      key <- do.call(paste, c(lapply(bt, function(f) .anovaflow_lab_level(lab, f, as.character(d[[f]]))), sep = " \u00d7 "))
      tb <- table(factor(key, levels = unique(key)))
      tb[order(names(tb))]
    })
    if (!all(vapply(cell_n, function(x) identical(x, cell_n[[1]]), TRUE))) {
      args$show_n <- FALSE
      n_note <- paste0("*n* = ", paste0(.anovaflow_md_escape(dv_lab), ": ",
                                        vapply(cell_n, function(x) paste0(.anovaflow_md_escape(names(x)), " ", as.integer(x),
                                                                          collapse = ", "), ""),
                                        collapse = "; "))
    }
  }
  g <- do.call(.anovaflow_table_desc, c(list(r, design, lang = lang, lab = lab2, title = title,
                                       title_n = title_n && same_n), args))
  if (!same_n) {
    g <- gt::tab_source_note(g, gt::md(paste0("*N* = ", paste0(.anovaflow_md_escape(dv_lab), ": ", ns, collapse = ", "))))
  }
  if (!is.null(n_note)) g <- gt::tab_source_note(g, gt::md(n_note))
  g
}

# 分散分析表: 従属変数ごとに行のまとまりを作る（見出しの行に従属変数の名前．N が違えば (N = ●) も）
.anovaflow_table_anova_multi <- function(res, dvs, lab, lang, digits = 2, title = NULL, title_n = TRUE) {
  rs <- res$results[dvs]
  dv_lab <- vapply(dvs, function(v) .anovaflow_lab_dv(lab, v), "")
  ns <- vapply(rs, function(r) r$n, 1)
  same_n <- length(unique(ns)) == 1
  parts <- lapply(seq_along(dvs), function(i) {
    a <- rs[[i]]$anova
    k <- which(a$type == "effect" & a$status == "tested")
    # 効果の行は，従属変数の見出しの行より 1 字下げる（全角の空白 U+3000．em スペースは Word で幅が狭かった）
    data.frame(grp = i, effect = paste0("\u3000", .anovaflow_lab_effect(lab, a$effect[k])), df1 = a$df_corr[k],
               df2 = a$df_error_corr[k],
               f = a$f[k], p = a$p_corr[k], peta2 = a$peta2[k], stringsAsFactors = FALSE)
  })
  tb <- do.call(rbind, parts)
  glab <- .anovaflow_md_escape(dv_lab)
  if (!same_n) glab <- paste0(glab, " (*N* = ", ns, ")")
  ttl <- if (isFALSE(title)) NULL else .anovaflow_title(
    if (is.null(title)) .anovaflow_title_case(sprintf(.anovaflow_tr("title_anova", lang), .anovaflow_join_names(.anovaflow_tn(.anovaflow_md_escape(dv_lab), lang), lang)), lang) else title,
    if (same_n) ns[[1]] else NULL, lang, title_n)
  .anovaflow_table_f(NULL, tb$effect, NULL, tb$df1, tb$df2, tb$f, tb$p, tb$peta2, ttl, digits, lang,
               group = tb$grp, group_labels = glab)
}
