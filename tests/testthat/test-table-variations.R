# 記述統計の表を，要因の数（1〜3）・水準の数・被験者間と被験者内・並べ方・言語・M と SD の並べ方を変えて作り，
# 形の決まりと Word の表の組み立てが崩れないかを確かめる

# 計画から長い形のデータを作る．spec は要因ごとに c(種類 "b"/"w", 水準の数)．群の人数はそろえない
var_data <- function(spec, seed = 1) {
  set.seed(seed)
  nm <- names(spec)
  kind <- vapply(spec, `[[`, "", 1)
  nlev <- vapply(spec, function(s) as.integer(s[[2]]), 1L)
  lev <- lapply(seq_along(nm), function(i) paste0(tolower(substr(nm[i], 1, 1)), seq_len(nlev[i])))
  names(lev) <- nm
  b <- nm[kind == "b"]
  w <- nm[kind == "w"]
  cells <- if (length(b)) expand.grid(lev[b], stringsAsFactors = FALSE) else data.frame(.one = 1)
  subj <- do.call(rbind, lapply(seq_len(nrow(cells)), function(k) {
    n <- 3 + (k %% 3)
    cbind(cells[rep(k, n), , drop = FALSE], .k = k)
  }))
  subj$s <- paste0("p", seq_len(nrow(subj)))
  wc <- if (length(w)) expand.grid(lev[w], stringsAsFactors = FALSE) else data.frame(.one2 = 1)
  d <- merge(subj, wc, by = NULL)
  d$y <- stats::rnorm(nrow(d), 10, 2) + d$.k * 0.3
  d[, c("s", b, w, "y"), drop = FALSE]
}

var_designs <- list(
  b2 = list(group = c("b", 2)),
  b4 = list(group = c("b", 4)),
  w2 = list(time = c("w", 2)),
  w3 = list(time = c("w", 3)),
  b2w3 = list(group = c("b", 2), time = c("w", 3)),
  b3b2 = list(group = c("b", 3), sex = c("b", 2)),
  w2w4 = list(time = c("w", 2), task = c("w", 4)),
  b2b3w2 = list(group = c("b", 2), sex = c("b", 3), time = c("w", 2)),
  b2w3w2 = list(group = c("b", 2), time = c("w", 3), task = c("w", 2)),
  w2w2w3 = list(time = c("w", 2), task = c("w", 2), cue = c("w", 3)),
  b2b2b3 = list(group = c("b", 2), sex = c("b", 2), age = c("b", 3))
)

var_res <- function(key, lang) {
  spec <- var_designs[[key]]
  kind <- vapply(spec, `[[`, "", 1)
  b <- names(spec)[kind == "b"]
  w <- names(spec)[kind == "w"]
  d <- var_data(spec, seed = match(key, names(var_designs)))
  anovaflow(d, dv = "y", between = if (length(b)) b else NULL, within = if (length(w)) w else NULL, id = "s",
           format = "long", lang = lang)
}

# 並べ方の一覧（行の要因・列の要因）
var_layouts <- function(f) {
  out <- list(all_rows = list(rows = f, cols = character(0)), all_cols = list(rows = character(0), cols = f))
  if (length(f) >= 2) out$split1 <- list(rows = f[1], cols = f[-1])
  if (length(f) == 3) out$split2 <- list(rows = f[1:2], cols = f[3])
  out
}

# 行・列の要因を名前の文字列で渡す（空なら引数ごと省く）
var_table <- function(res, rows, cols, ...) {
  if (length(rows) && length(cols)) {
    anovaflow_table(res, "desc", table_rows = all_of(rows), table_cols = all_of(cols), ...)
  } else if (length(rows)) {
    anovaflow_table(res, "desc", table_rows = all_of(rows), ...)
  } else {
    anovaflow_table(res, "desc", table_cols = all_of(cols), ...)
  }
}
var_save <- function(res, file, rows, cols, ...) {
  if (length(rows) && length(cols)) {
    anovaflow_save(res, "desc", file, table_rows = all_of(rows), table_cols = all_of(cols), ...)
  } else if (length(rows)) {
    anovaflow_save(res, "desc", file, table_rows = all_of(rows), ...)
  } else {
    anovaflow_save(res, "desc", file, table_cols = all_of(cols), ...)
  }
}

# Word の表の組み立て: どのセルにも段落があり，各行の列の数（gridSpan の和）がそろう
docx_table_ok <- function(x) {
  rows <- regmatches(x, gregexpr("(?s)<w:tr\\b.*?</w:tr>", x, perl = TRUE))[[1]]
  width <- vapply(rows, function(r) {
    cells <- regmatches(r, gregexpr("(?s)<w:tc>.*?</w:tc>", r, perl = TRUE))[[1]]
    if (!all(grepl("<w:p[ >]", cells))) return(NA_real_)
    span <- suppressWarnings(as.numeric(sub(".*<w:gridSpan w:val=\"([0-9]+)\".*", "\\1", cells)))
    sum(ifelse(grepl("<w:gridSpan", cells, fixed = TRUE), span, 1))
  }, 1, USE.NAMES = FALSE)
  # 表の注の行（1 つのセルで全体に掛かる）も同じ幅になる
  length(rows) > 0 && !anyNA(width) && length(unique(width)) == 1
}

test_that("descriptive tables keep their shape over designs, layouts, languages and stats", {
  for (key in names(var_designs)) {
    spec <- var_designs[[key]]
    f <- names(spec)
    nlev <- stats::setNames(vapply(spec, function(s) as.integer(s[[2]]), 1L), f)
    for (lang in c("en", "ja")) {
      res <- var_res(key, lang)
      for (lay_name in names(var_layouts(f))) {
        lay <- var_layouts(f)[[lay_name]]
        for (st in c("side", "stack", "cell")) {
          info <- paste(key, lang, lay_name, st)
          g <- suppressMessages(var_table(res, lay$rows, lay$cols, stats = st))
          d <- g[["_data"]]
          n_rows <- if (length(lay$rows)) prod(nlev[lay$rows]) else 1
          n_cols <- if (length(lay$cols)) prod(nlev[lay$cols]) else 1
          expect_equal(nrow(d), n_rows * if (st == "stack") 2 else 1, info = info)
          vc <- grep(if (st == "side") "^M_" else "^V_", names(d), value = TRUE)
          expect_length(vc, n_cols)
          n_stub <- max(1, length(lay$rows))
          expect_true(all(startsWith(names(d)[seq_len(n_stub)], ".r_")), info = info)
          sp <- g[["_spanners"]]
          lab <- if (is.null(sp) || !nrow(sp)) character(0) else vapply(sp$spanner_label, as.character, "")
          if (length(lay$cols)) {
            # 要因名の列は行の見出しのすぐ右．列の要因名はすべて，その段（level）に 1 つずつ
            expect_equal(names(d)[n_stub + 1], ".fh", info = info)
            expect_equal(anovaflow:::.anovaflow_table_side_col(g), n_stub + 1L, info = info)
            fh <- sp[startsWith(sp$spanner_id, "fh_"), ]
            expect_setequal(vapply(fh$spanner_label, as.character, ""), lay$cols)
            expect_equal(sort(fh$spanner_level), seq_along(lay$cols), info = info)
            # 水準の見出しは，外側の要因ほど上の段に，水準の組の数だけ
            for (depth in seq_along(lay$cols)) {
              expect_equal(sum(startsWith(sp$spanner_id, paste0("sp", depth, "_"))),
                           prod(nlev[lay$cols[seq_len(depth)]]), info = info)
            }
          } else {
            expect_false(".fh" %in% names(d), info = info)
          }
          # 行の要因が 2 つ以上なら，一番外側の要因の水準の変わり目（水準の数 - 1 か所）の上を空ける
          gap_rows <- anovaflow:::.anovaflow_table_row_gap(g)
          if (length(lay$rows) >= 2) {
            expect_length(gap_rows, nlev[[lay$rows[1]]] - 1)
            expect_true(all(gap_rows <= nrow(d)), info = info)
          } else {
            expect_length(gap_rows, 0)
          }
        }
      }
      # 要因名の出し方の別の形（列に 2 つ以上の要因があるとき）
      if (length(f) >= 2) {
        for (fh in c("combined", "each")) {
          g <- var_table(res, f[1], f[-1], factor_heads = fh)
          lab <- vapply(g[["_spanners"]]$spanner_label, as.character, "")
          if (fh == "combined") expect_true(paste(f[-1], collapse = " / ") %in% lab, info = paste(key, lang, fh))
          if (fh == "each") expect_true(all(f[-1] %in% lab), info = paste(key, lang, fh))
          expect_false(".fh" %in% names(g[["_data"]]))
        }
      }
    }
  }
})

test_that("Word tables are well formed over designs, layouts, languages and stats", {
  skip_on_cran()
  skip_if_not_installed("zip")
  dir <- tempfile("anovaflow_var_")
  dir.create(dir)
  read_doc <- function(f) {
    ex <- tempfile("x_")
    utils::unzip(f, exdir = ex)
    p <- file.path(ex, "word", "document.xml")
    readChar(p, file.size(p), useBytes = TRUE)
  }
  for (key in names(var_designs)) {
    f <- names(var_designs[[key]])
    for (lang in c("en", "ja")) {
      res <- var_res(key, lang)
      lays <- var_layouts(f)
      lay <- lays[[if (length(f) >= 2) "split1" else "all_cols"]]
      for (st in c("side", "stack", "cell")) {
        out <- file.path(dir, paste0(key, "_", lang, "_", st, ".docx"))
        suppressMessages(var_save(res, out, lay$rows, lay$cols, stats = st))
        expect_true(docx_table_ok(read_doc(out)), info = basename(out))
      }
      # 行に全部の要因を置いた表（行に 2・3 要因で外側の見出しが空欄になる）
      out <- file.path(dir, paste0(key, "_", lang, "_rows.docx"))
      suppressMessages(var_save(res, out, f, character(0), stats = "stack"))
      expect_true(docx_table_ok(read_doc(out)), info = basename(out))
    }
  }
})
