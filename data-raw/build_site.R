# pkgdown のサイトを手元で作る（site/ に出す．git には入れない）．
#
# 使い方（パッケージのフォルダで）: Rscript data-raw/build_site.R
#
# pkgdown は直下の .md をすべてページにする（外す設定は無い．pkgdown:::package_mds）．
# このフォルダには公開しない CLAUDE.md・WORKLOG.md があるので，git が追っているファイル（と，まだ
# コミットしていないが .gitignore で外していないファイル）だけを一時のフォルダに写し，そこから作る．
# 公開のリポジトリで GitHub Actions が作るサイトと同じ中身になる．
repo <- normalizePath(".", winslash = "/")
if (!file.exists(file.path(repo, "_pkgdown.yml"))) stop("Run this in the package folder.", call. = FALSE)
files <- system2("git", c("-C", shQuote(repo), "ls-files", "--cached", "--others", "--exclude-standard"), stdout = TRUE)
files <- files[file.exists(file.path(repo, files))]   # 消したがまだコミットしていないファイルを除く
leak <- intersect(files, c("CLAUDE.md", "WORKLOG.md"))
if (length(leak)) stop("Internal files would be published: ", paste(leak, collapse = ", "), call. = FALSE)
tmp <- file.path(tempdir(), "anovaflow")
unlink(tmp, recursive = TRUE)
for (f in files) {
  dir.create(dirname(file.path(tmp, f)), recursive = TRUE, showWarnings = FALSE)
  file.copy(file.path(repo, f), file.path(tmp, f))
}
dest <- file.path(repo, "site")
unlink(dest, recursive = TRUE)   # 前のサイトを残さない（消したページや索引が残るため）
pkgdown::build_site(tmp, preview = FALSE, install = TRUE, override = list(destination = dest))
bad <- list.files(dest, pattern = "CLAUDE|WORKLOG", recursive = TRUE, ignore.case = TRUE)
if (length(bad)) stop("Internal files found in the site: ", paste(bad, collapse = ", "), call. = FALSE)
hit <- vapply(list.files(dest, recursive = TRUE, full.names = TRUE, pattern = "[.](html|json|md|txt)$"),
              function(f) any(grepl("WORKLOG|CLAUDE[.]md", readLines(f, warn = FALSE, encoding = "UTF-8"))), TRUE)
if (any(hit)) stop("Internal file names appear in: ", paste(basename(names(hit)[hit]), collapse = ", "), call. = FALSE)
# md の写しの gt の表を SVG の図にする（data-raw/site_tables.R）
source(file.path(repo, "data-raw", "site_tables.R"), encoding = "UTF-8")
site_tables_to_svg(dest)
# pkgdown が作る md の写し（llms.txt・原稿ビューアが読む）は，下付きを *MS*_(e) のように書く．
# GitHub の Markdown では下付きが書けないため．HTML の <sub> に直す（原稿ビューアの marked は <sub> を通す）．
for (f in list.files(dest, pattern = "[.]md$", recursive = TRUE, full.names = TRUE)) {
  x <- readLines(f, warn = FALSE, encoding = "UTF-8")
  y <- gsub("\\*_\\(([^()]{1,12})\\)", "*<sub>\\1</sub>", x, perl = TRUE)
  if (!identical(x, y)) writeLines(enc2utf8(y), f, useBytes = TRUE)
}
message("Site written to ", dest)
