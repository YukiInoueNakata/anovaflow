# 編集できる図（R/svgblip.R）: Word・Excel の図に SVG を添える

test_that("an SVG reference is added to self-closing and open blips", {
  x <- '<a:blip r:embed="rId7"/><a:blip r:embed="rId70"/>'
  y <- .anovaflow_blip_add_svg(x, "rId7", "rIdS")
  expect_match(y, '<a:blip r:embed="rId7"><a:extLst><a:ext uri="{96DAC541-7B7A-43D3-8B79-37D633B846F1}">', fixed = TRUE)
  expect_match(y, 'r:embed="rIdS"/></a:ext></a:extLst></a:blip><a:blip r:embed="rId70"/>', fixed = TRUE)   # rId70 は触らない
  expect_identical(.anovaflow_blip_add_svg(y, "rId7", "rIdS"), y)                     # 2 度目は足さない
  x <- '<a:blip xmlns:r="r" r:embed="rId1" cstate="print"><a:lum/></a:blip>'
  expect_match(.anovaflow_blip_add_svg(x, "rId1", "rIdS"), '<a:lum/><a:extLst><a:ext uri=', fixed = TRUE)
  x <- '<a:blip r:embed="rId1"><a:extLst><a:ext uri="{X}"/></a:extLst></a:blip>'
  expect_match(.anovaflow_blip_add_svg(x, "rId1", "rIdS"), '<a:ext uri="{X}"/><a:ext uri="{96DAC541', fixed = TRUE)
})

svg_parts <- function(f) {
  n <- utils::unzip(f, list = TRUE)$Name
  list(svg = n[grepl("[.]svg$", n)], png = n[grepl("[.]png$", n)], names = n)
}

test_that("figures in Word and Excel carry an SVG next to the PNG", {
  skip_if_not_installed("svglite")
  skip_if_not_installed("officer")
  skip_if_not_installed("openxlsx2")
  skip_if_not_installed("zip")
  set.seed(1)
  d <- data.frame(id = 1:8, g = rep(c("c", "e"), 4), t1 = stats::rnorm(8), t2 = stats::rnorm(8))
  res <- suppressMessages(anovaflow(d, between = g, within = t1:t2, id = id, within_names = "time"))
  p <- suppressMessages(anovaflow_fig(res, "desc"))
  for (ext in c("docx", "xlsx")) {
    f <- tempfile(fileext = paste0(".", ext))
    anovaflow_save(p, file = f)
    s <- svg_parts(f)
    expect_length(s$svg, 1)
    expect_length(s$png, 1)
    expect_match(paste(readLines(unz(f, "[Content_Types].xml"), warn = FALSE), collapse = ""), 'Extension="svg"', fixed = TRUE)
    part <- if (ext == "docx") "word/document.xml" else "xl/drawings/drawing1.xml"
    x <- paste(readLines(unz(f, part), warn = FALSE), collapse = "")
    expect_match(x, "asvg:svgBlip", fixed = TRUE)
    rel <- paste0(dirname(part), "/_rels/", basename(part), ".rels")
    r <- paste(readLines(unz(f, rel), warn = FALSE), collapse = "")
    expect_match(r, sprintf('Target="[^"]*%s"', basename(s$svg)))
    sv <- paste(readLines(unz(f, s$svg), warn = FALSE), collapse = "")
    expect_match(sv, "<svg", fixed = TRUE)
  }
})
