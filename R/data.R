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
#' res <- anovaflow(anovaflow_example, dv = score, between = group, within = pre:follow, id = id,
#'                 within_names = "time")
#' anovaflow_stat(res, "anova/group:time")
"anovaflow_example"

#' Example data: between-subjects design (fictitious)
#'
#' A data set with one row per participant and three between-subjects factors:
#' teaching `method`, `feedback` and `grade`. Used in the examples of one-, two- and
#' three-way between-subjects designs. Made with `data-raw/make_examples_design.R`.
#'
#' @format A data frame with 72 rows and 5 columns:
#' \describe{
#'   \item{id}{Participant ID.}
#'   \item{method}{Teaching method: `lecture`, `discussion` or `self` (self-study).}
#'   \item{feedback}{Feedback on the exercises: `no` or `yes`.}
#'   \item{grade}{Year of study: `first` or `second`.}
#'   \item{score}{Test score.}
#' }
#' @examples
#' res <- anovaflow(anovaflow_between, dv = score, between = c(method, feedback))
#' anovaflow_stat(res, "anova/method:feedback")
"anovaflow_between"

#' Example data: two within-subject factors and a group (fictitious)
#'
#' A wide data set from a memory study: the number of words recalled (0 to 20) for
#' two kinds of `word` (concrete, abstract) at three delays (immediate, after a day,
#' after a week). Column names are `<word>_<delay>`. `group` is the way of learning
#' (between subjects). Made with `data-raw/make_examples_design.R`.
#'
#' @format A data frame with 24 rows and 8 columns:
#' \describe{
#'   \item{id}{Participant ID.}
#'   \item{group}{Way of learning: `repetition` or `imagery`.}
#'   \item{concrete_immediate, concrete_day, concrete_week, abstract_immediate, abstract_day, abstract_week}{Words recalled.}
#' }
#' @examples
#' res <- anovaflow(anovaflow_within2, dv = recall, within = concrete_immediate:abstract_week, id = id,
#'                 within_names = c("word", "delay"))
#' anovaflow_stat(res, "anova/word:delay")
"anovaflow_within2"

#' Example data: three within-subject factors (fictitious)
#'
#' A wide data set from a Stroop-like task: reaction times (ms) for
#' `match` of word and colour (congruent, incongruent) x `task` (read the word, name
#' the colour) x `hand` used to respond (right, left). Column names are
#' `<match>_<task>_<hand>`. Made with `data-raw/make_examples_design.R`.
#'
#' @format A data frame with 16 rows and 9 columns:
#' \describe{
#'   \item{id}{Participant ID.}
#'   \item{congruent_read_right, congruent_read_left, congruent_name_right, congruent_name_left,
#'     incongruent_read_right, incongruent_read_left, incongruent_name_right, incongruent_name_left}{Reaction
#'     times in milliseconds.}
#' }
#' @examples
#' res <- anovaflow(anovaflow_within3, dv = rt, within = -id, id = id,
#'                 within_names = c("match", "task", "hand"))
#' anovaflow_stat(res, "anova/match:task:hand")
"anovaflow_within3"
