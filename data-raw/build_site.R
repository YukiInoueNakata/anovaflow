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
tmp <- file.path(tempdir(), "anovasan")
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
message("Site written to ", dest)
