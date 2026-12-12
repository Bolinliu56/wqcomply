# wq_grade: assign the regulatory class of each record
#
# The classification rule is the one regulators actually use: a fixed subset
# of parameters, thresholds that may depend on water-body type, and the worst
# of the individual parameter classes. The function reports not only the final
# class but which parameter produced it and how many of the required
# parameters were actually available, because those two facts are what the
# diagnostic functions work on.

# Class of a single value against one parameter's block of thresholds.
# Returns NA for a missing value; returns overall_max + 1 when the value
# exceeds every class boundary of the standard.
.class_of_value <- function(value, block, overall_max) {
  if (length(value) == 0 || is.na(value)) return(NA_integer_)
  for (i in seq_len(nrow(block))) {
    d <- block$direction[i]
    ok <- switch(
      d,
      le = value <= block$threshold[i],
      ge = value >= block$threshold[i],
      range = value >= block$threshold[i] && value <= block$upper[i],
      stop("unknown direction: ", d)
    )
    if (isTRUE(ok)) return(as.integer(block$class_order[i]))
  }
  as.integer(overall_max + 1L)
}

#' Classify water samples against a regulatory standard
#'
#' @param data a data frame with one row per sample. Parameter columns are
#'   matched by name against the \code{parameter} column of \code{standards};
#'   any other columns are carried through unchanged.
#' @param standards a classification table as produced by
#'   \code{\link{wq_standards}}, or a user-supplied data frame with the same
#'   columns.
#' @param water_type either a single value ("river" or "lake") applied to every
#'   row, or the name of a column in \code{data} holding it per row.
#' @param na_action how to treat samples with a required parameter missing:
#'   "classify" (default) classifies on what is available and records the
#'   shortfall, "drop" removes such samples, "flag" keeps them but leaves the
#'   class NA.
#' @return \code{data} with columns \code{class_order}, \code{class_label},
#'   \code{determining_parameter}, \code{n_required}, \code{n_available} and
#'   \code{complete} appended.
#' @examples
#' d <- data.frame(site = "A", DO = 6.2, CODMn = 3.1, NH3N = 0.42, TP = 0.08)
#' wq_grade(d, water_type = "river")
#' @export
wq_grade <- function(data, standards = wq_standards(),
                     water_type = "river",
                     na_action = c("classify", "drop", "flag")) {
  na_action <- match.arg(na_action)
  if (!is.data.frame(data)) stop("data must be a data frame")
  if (!is.data.frame(standards)) stop("standards must be a data frame")
  need <- c("standard", "water_type", "parameter", "class_order",
            "class_label", "threshold", "direction", "upper", "evaluated")
  miss <- setdiff(need, names(standards))
  if (length(miss)) {
    stop("standards is missing column(s): ", paste(miss, collapse = ", "))
  }

  wt <- if (length(water_type) == 1 && water_type %in% names(data)) {
    as.character(data[[water_type]])
  } else {
    rep(as.character(water_type)[1], nrow(data))
  }

  overall_max <- max(standards$class_order, na.rm = TRUE)
  labels <- unique(standards[, c("class_order", "class_label")])
  labels <- labels[order(labels$class_order), ]

  out <- data
  n <- nrow(out)
  cls <- integer(n)
  who <- character(n)
  n_req <- integer(n)
  n_av <- integer(n)

  for (i in seq_len(n)) {
    type <- wt[i]
    sub <- standards[standards$water_type %in% c("any", type), , drop = FALSE]
    params <- unique(sub$parameter)
    req <- unique(sub$parameter[sub$evaluated])
    n_req[i] <- length(req)

    worst <- NA_integer_
    worst_param <- NA_character_
    n_ok <- 0L

    for (p in req) {
      block <- sub[sub$parameter == p & sub$evaluated, , drop = FALSE]
      if (!nrow(block)) next
      block <- block[order(block$class_order), , drop = FALSE]
      if (!p %in% names(out)) {
        # parameter required by the standard but absent from the data entirely
        next
      }
      v <- out[[p]][i]
      if (is.na(v)) next
      n_ok <- n_ok + 1L
      c_p <- .class_of_value(v, block, overall_max)
      if (is.na(c_p)) next
      if (is.na(worst) || c_p > worst) {
        worst <- c_p
        worst_param <- p
      }
    }

    n_av[i] <- n_ok
    cls[i] <- worst
    who[i] <- worst_param
  }

  lab <- rep(NA_character_, n)
  for (i in seq_len(n)) {
    if (is.na(cls[i])) next
    hit <- labels$class_label[labels$class_order == cls[i]]
    lab[i] <- if (length(hit)) hit[1] else paste0("worse_than_", labels$class_label[nrow(labels)])
  }

  out$class_order <- cls
  out$class_label <- lab
  out$determining_parameter <- who
  out$n_required <- n_req
  out$n_available <- n_av
  out$complete <- n_av == n_req

  if (na_action == "drop") {
    out <- out[out$complete & !is.na(out$class_order), , drop = FALSE]
  } else if (na_action == "flag") {
    out$class_order[!out$complete] <- NA_integer_
    out$class_label[!out$complete] <- NA_character_
  }
  rownames(out) <- NULL
  out
}
