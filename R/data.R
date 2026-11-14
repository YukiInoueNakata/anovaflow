#' Example data: a training study (fictitious)
#'
#' A wide data set with one row per participant: a between-subjects factor
#' (`group`), a measured factor (`sex`) and scores at three times (`pre`, `post`,
#' `follow`) that form a within-subject factor. Made with `data-raw/make_example.R`.
#'
#' @format A data frame with 24 rows and 6 columns:
#' \describe{
#'   \item{id}{Participant ID.}
#'   \item{group}{`control` or `training`.}
#'   \item{sex}{`female` or `male`.}
#'   \item{pre, post, follow}{Scores before, after and some time after the training.}
#' }
#' @examples
#' res <- anovasan(asn_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' asn_stat(res, "anova/group:time")
"asn_example"
