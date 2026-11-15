# 表のタイトルを取り出す（既定で上に "Table" の行が付き，タイトルは subtitle に入る）
tbl_title <- function(g) {
  h <- g[["_heading"]]
  if (!is.null(h$subtitle)) return(as.character(h$subtitle))
  if (is.null(h$title) || grepl("^[*]*Table( [^*]+)?[*]*$", as.character(h$title))) return(NULL)
  as.character(h$title)
}
