# anovaflow_fig()（ggplot）

make_res <- function(lang = "en") {
  set.seed(1)
  n <- 12
  w <- data.frame(pid = paste0("p", 1:n), group = rep(c("ctrl", "exp"), each = n / 2))
  base <- stats::rnorm(n)
  for (t in c("pre", "mid", "post")) {
    w[[t]] <- base + stats::rnorm(n) + ifelse(w$group == "exp", c(pre = 0, mid = 1.5, post = 3)[t], 0)
  }
  anovaflow(w, dv = score, between = group, within = pre:post, id = pid, within_names = "time", lang = lang)
}

test_that("roles follow within -> between and x -> trace -> panel, with the rest split", {
  r <- anovaflow:::.anovaflow_fig_roles(c("g", "h", "t"), within_names = "t")
  expect_equal(r[c("x", "trace", "panel")], list(x = "t", trace = "g", panel = "h"))
  r <- anovaflow:::.anovaflow_fig_roles(c("g", "t", "u", "v"), within_names = c("t", "u", "v"))
  expect_equal(r$split, "g")
  r <- anovaflow:::.anovaflow_fig_roles(c("g", "t"), within_names = "t", fig_x = "g")
  expect_equal(r[c("x", "trace")], list(x = "g", trace = "t"))
  expect_error(anovaflow:::.anovaflow_fig_roles(c("g", "t"), "t", fig_x = "g", fig_trace = "g"), "two roles")
})

test_that("anovaflow_fig() plots means with the chosen error bars and a note", {
  res <- make_res()
  p <- anovaflow_fig(res, "desc")
  expect_s3_class(p, "ggplot")
  b <- ggplot2::ggplot_build(p)
  d <- res$results$score$desc
  eb <- b$data[[3]]   # geom_errorbar
  expect_equal(sort(eb$ymax - eb$ymin), sort(2 * d$sd), tolerance = 1e-10)
  expect_match(p$labels$caption, "standard deviations")
  # 被験者間の条件をまたいだ平均では SD を SE に切り替えて注記する
  p <- anovaflow_fig(res, "anova/time")
  expect_match(p$labels$caption, "standard errors")
  p <- anovaflow_fig(res, "anova/time", error = "ci")
  expect_match(p$labels$caption, "confidence")
  expect_s3_class(anovaflow_fig(res, "simple/time@group=exp"), "ggplot")
  expect_s3_class(anovaflow_fig(res, "simple/time@*"), "ggplot")
  expect_s3_class(anovaflow_fig(res, "desc", type = "bar"), "ggplot")
  expect_error(anovaflow_fig(res, "mc/time/pre-post"), "no figure")
})

test_that("four factors give one figure per level of the factor left over", {
  set.seed(2)
  n <- 8
  w <- data.frame(id = 1:n, g = rep(c("a", "b"), each = n / 2))
  for (x in c("t1", "t2")) for (y in c("u1", "u2")) for (z in c("v1", "v2")) {
    w[[paste(x, y, z, sep = "_")]] <- stats::rnorm(n)
  }
  res <- anovaflow(w, dv = y, between = g, within = t1_u1_v1:t2_u2_v2, id = id, within_names = c("T", "U", "V"))
  figs <- anovaflow_fig(res, "desc")
  expect_type(figs, "list")
  expect_length(figs, 2)
  expect_equal(names(figs), c("g = a", "g = b"))
})

test_that("cin and cind error bars, the fallback to CI and the one-time hint", {
  res <- make_res()
  d <- res$results$score$desc
  p <- anovaflow_fig(res, "desc", error = "cind")
  eb <- ggplot2::ggplot_build(p)$data[[3]]
  expect_equal(sort(eb$ymax - eb$ymin), sort(d$cind_upper - d$cind_lower), tolerance = 1e-10)
  expect_match(p$labels$caption, "difference-adjusted")
  # time を省くと被験者内の条件が残らないので CI にする
  p <- anovaflow_fig(res, "anova/group", error = "cin")
  expect_match(p$labels$caption, "two or more")
  old <- options(anovaflow.hint_cind_shown = NULL)
  on.exit(options(old))
  expect_message(anovaflow_fig(res, "desc", error = "se"), "cind")
  expect_silent(anovaflow_fig(res, "desc", error = "se"))
})

test_that("figures of simple effects at a within-subject level (regression)", {
  ref_s <- readRDS(test_path("fixtures", "ref_anovakun_simple.rds"))
  case <- ref_s$AsBC232
  res <- anovaflow(case$data, dv = "y", between = "A", within = c("B", "C"), id = "s", format = "long",
                  post_alpha = 0.10, lang = "en")
  l <- anovaflow_list(res)
  ids <- l$id[grepl("fig", l$forms)]
  for (id in ids) {
    p <- anovaflow_fig(res, id)
    expect_true(inherits(p, "ggplot") || is.list(p), info = id)
  }
  # B を固定した C の単純主効果の図: B は計画から外れ，C の水準ごとの平均（A は重みなしで平均）になる
  k <- l$id[grepl("^simple/C@B=", l$id)][1]
  p <- anovaflow_fig(res, k)
  sub <- case$data[case$data$B == sub("^.*B=", "", k), ]
  b <- ggplot2::ggplot_build(p)$data[[2]]
  expect_equal(sort(b$y), unname(sort(colMeans(tapply(sub$y, list(sub$A, sub$C), mean)))), tolerance = 1e-10)
})

test_that("box and violin plots use participants' scores; points can be overlaid", {
  old <- options(anovaflow.hint_cind_shown = TRUE)
  on.exit(options(old))
  res <- make_res()
  p <- anovaflow_fig(res, "desc", type = "box")
  b <- ggplot2::ggplot_build(p)$data[[1]]
  d <- res$results$score$data
  med <- tapply(d$score, list(d$time, d$group), stats::median)
  expect_equal(sort(b$middle), sort(as.vector(med)), tolerance = 1e-10)
  expect_match(p$labels$caption, "interquartile")
  expect_s3_class(anovaflow_fig(res, "anova/time", type = "violin"), "ggplot")
  p <- anovaflow_fig(res, "desc", points = TRUE)
  layers <- vapply(p$layers, function(l) class(l$geom)[1], "")
  expect_equal(sum(layers == "GeomPoint"), 2)
  # 省いた被験者内の要因は被験者ごとに平均する
  sc <- anovaflow:::.anovaflow_subject_scores(d, "score", "group", list(time = c("pre", "mid", "post")), keep = "group")
  expect_equal(nrow(sc), 12)
  expect_equal(sort(sc$value), sort(as.vector(tapply(d$score, d$.id, mean))), tolerance = 1e-12)
})

test_that("multiple-comparison figures draw lines for significant pairs", {
  old <- options(anovaflow.hint_cind_shown = TRUE)
  on.exit(options(old))
  ref_mc <- readRDS(test_path("fixtures", "ref_anovakun_mc.rds"))
  case <- ref_mc$AsB4
  res <- anovaflow(case$data, dv = "y", between = "A", within = "B", id = "s", format = "long", lang = "en")
  m <- res$results$y$mc
  n_sig <- sum(m$group_id == "mc/B" & m$p_adj < 0.05)
  p <- anovaflow_fig(res, "mc/B")
  txt <- p$layers[vapply(p$layers, function(l) inherits(l$geom, "GeomText"), TRUE)]
  expect_length(txt, 1)
  expect_equal(nrow(txt[[1]]$data), n_sig)
  expect_match(p$labels$caption, "adjusted p < .05", fixed = TRUE)
  p0 <- anovaflow_fig(res, "mc/B", sig_lines = FALSE)
  expect_false(any(vapply(p0$layers, function(l) inherits(l$geom, "GeomText"), TRUE)))
})

test_that("(n = ...) labels put n in italics with plotmath (one line in legends and strips, two on the x axis)", {
  e1 <- .anovaflow_n_exprs(c("ctrl\n(n = 6)", "plain"))
  expect_type(e1, "expression")
  expect_equal(paste(deparse(e1[[1]]), collapse = ""), "\"ctrl\" ~ \"(\" * italic(n) ~ \"=\" ~ \"6\" * \")\"")
  expect_identical(e1[[2]], "plain")
  e2 <- .anovaflow_n_exprs("a+b*c\n(n = 12)", two_lines = TRUE)
  expect_equal(as.character(e2[[1]][[1]]), "atop")
  expect_identical(e2[[1]][[2]], "a+b*c")            # 記号を含む水準名も文字のまま
  expect_identical(.anovaflow_n_exprs(c("x", "y")), c("x", "y"))
})

test_that("figures work for dependent variables with regex characters and split titles use labels", {
  set.seed(4)
  d <- data.frame(id = 1:12, g = rep(c("a", "b"), 6), t1 = stats::rnorm(12), t2 = stats::rnorm(12),
                  t3 = stats::rnorm(12), u1 = stats::rnorm(12), u2 = stats::rnorm(12), u3 = stats::rnorm(12))
  names(d)[3:8] <- c("s[1]_1", "s[1]_2", "s[1]_3", "v_1", "v_2", "v_3")
  res <- suppressMessages(anovaflow(d, between = g, within = 3:8, id = id, dv = c("s[1]", "v"), within_names = "time",
                                   post_alpha = 1))
  expect_equal(.anovaflow_strip_dv("s[1]/mc/time", "s[1]"), "mc/time")
  ids <- anovaflow_list(res)$id
  mc <- ids[startsWith(ids, "s[1]/mc/")]
  if (length(mc)) expect_s3_class(suppressMessages(anovaflow_fig(res, mc[1])), "ggplot")
  lab <- data.frame(kind = c("factor", "level"), factor = c("g", "g"), level = c("", "a"), label = c("Group", "Alpha"))
  expect_equal(.anovaflow_split_key(data.frame(g = c("a", "b")), "g", lab), c("Group = Alpha", "Group = b"))
})

test_that("図の注の折り返しは幅で数え，語や不等式の中・括弧の前後で切らない", {
  nl <- intToUtf8(10)
  ja <- .anovaflow_tr("note_sig", "ja")
  w <- strsplit(.anovaflow_wrap(ja), nl, fixed = TRUE)[[1]]
  expect_gt(length(w), 1)
  expect_equal(paste(w, collapse = ""), ja)                     # 字は落ちない
  wid <- vapply(w, function(x) sum(ifelse(utf8ToInt(x) < 128, 0.6, 1)), 0)
  expect_true(all(wid <= 32 + 1))
  expect_false(any(grepl("<$", w)))                            # p < .01 を分けない
  cind <- strsplit(.anovaflow_wrap(.anovaflow_tr("error_cind", "ja")), nl, fixed = TRUE)[[1]]
  expect_true(any(grepl("Cousineau-Morey-Baguley", cind, fixed = TRUE)))   # 英字の語を切らない
  expect_false(any(grepl(paste0(intToUtf8(0xff08), "$"), cind)))
  expect_false(any(grepl("^[、。，．）]", w)))
})

test_that("多重比較の図の注は印の説明まで折り返す", {
  op <- options(anovaflow.lang = "ja"); on.exit(options(op), add = TRUE)
  res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
                  within_names = "time")
  p <- suppressMessages(anovaflow_fig(res, "mc/time@group=training"))
  ln <- strsplit(p$labels$caption, intToUtf8(10), fixed = TRUE)[[1]]
  wid <- vapply(ln, function(x) sum(ifelse(utf8ToInt(x) < 128, 0.6, 1)), 0)
  expect_true(all(wid <= 33))
})

test_that("図の要因の指定と measured は引用符なしでも文字列でもよい", {
  res <- anovaflow(anovaflow_within2, dv = recall, between = group, within = concrete_immediate:abstract_week,
                  id = id, within_names = c("word", "delay"))
  p1 <- suppressMessages(anovaflow_fig(res, "desc", fig_x = delay, fig_trace = group, fig_panel = word))
  p2 <- suppressMessages(anovaflow_fig(res, "desc", fig_x = "delay", fig_trace = "group", fig_panel = "word"))
  expect_equal(p1$labels$x, p2$labels$x)
  expect_equal(ggplot2::ggplot_build(p1)$data[[1]], ggplot2::ggplot_build(p2)$data[[1]])
  r1 <- anovaflow(anovaflow_example, dv = score, between = c(group, sex), within = pre:follow, id = id,
                 within_names = "time", measured = sex)
  r2 <- anovaflow(anovaflow_example, dv = score, between = c(group, sex), within = pre:follow, id = id,
                 within_names = "time", measured = "sex")
  expect_equal(r1$results$score$anova$geta2, r2$results$score$anova$geta2)
  expect_equal(r1$settings$measured, "sex")
})

test_that("被験者間の要因が図に 2 つ以上あると，水準の n を外して条件ごとの人数を注に書く", {
  op <- options(anovaflow.lang = "ja", anovaflow.hint_cind_shown = TRUE); on.exit(options(op), add = TRUE)
  r <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback, grade))
  p <- anovaflow_fig(r, "desc")
  expect_match(p$labels$caption, "n = 6", fixed = TRUE)
  b <- ggplot2::ggplot_build(p)
  expect_false(any(grepl("n = ", unlist(lapply(b$layout$panel_params, function(x) x$x$get_labels())))))
  r1 <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time")
  expect_false(grepl("n = ", anovaflow_fig(r1, "desc")$labels$caption, fixed = TRUE))   # 1 つなら従来どおり
})

test_that("パネルは水準の順に並ぶ", {
  r <- anovaflow(anovaflow_within2, dv = recall, between = group, within = concrete_immediate:abstract_week,
                id = id, within_names = c("word", "delay"))
  p <- suppressMessages(anovaflow_fig(r, "desc", fig_x = delay, fig_trace = group, fig_panel = word))
  expect_equal(levels(p$data$word), c("concrete", "abstract"))
})

test_that("the default figure is a bar chart when the x axis is a between-subjects factor", {
  geoms <- function(p) vapply(p$layers, function(l) class(l$geom)[1], "")
  rb <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback), id = id)
  expect_true("GeomCol" %in% geoms(anovaflow_fig(rb, "desc")))
  expect_false("GeomLine" %in% geoms(anovaflow_fig(rb, "desc")))
  rm <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id, within_names = "time")
  expect_true("GeomLine" %in% geoms(anovaflow_fig(rm, "desc")))
  # 横軸を被験者間の要因にすると棒，形を指定すればそのまま
  expect_true("GeomCol" %in% geoms(anovaflow_fig(rm, "desc", fig_x = group, fig_trace = time)))
  expect_true("GeomLine" %in% geoms(anovaflow_fig(rb, "desc", type = "line")))
})
