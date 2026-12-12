# wq_sensitivity: which parameters actually decide the class
#
# Not every parameter in a standard carries the same weight in practice. A
# parameter that is almost never the worst one can be missing from most
# records without changing any class, while a parameter that frequently binds
# dominates the assessment. Ranking the parameters by that influence tells a
# monitoring programme where to spend its analytical budget.

#' Parameter influence on the assigned class
#'
#' Removes one parameter at a time, reclassifies, and records how many samples
#' change class. Parameters are returned in descending order of influence.
#'
#' @param data a data frame with one row per sample.
#' @param standards classification table, see \code{\link{wq_standards}}.
#' @param water_type as in \code{\link{wq_grade}}.
#' @param params parameters to test; defaults to every evaluated parameter in
#'   the standard that is present in \code{data}.
#' @return A data frame with one row per parameter: \code{parameter},
#'   \code{n_shifted}, \code{p_shifted}, \code{max_steps},
#'   \code{binds_share} (share of samples in which it was the determining
#'   parameter with the full record).
#' @examples
#' d <- data.frame(DO = c(6.2, 4.1, 7.8), CODMn = c(3.1, 5.2, 2.4),
#'                 NH3N = c(0.42, 1.32, 0.21), TP = c(0.08, 0.24, 0.03))
#' wq_sensitivity(d, water_type = "river")
#' @export
wq_sensitivity <- function(data, standards = wq_standards(),
                           water_type = "river", params = NULL) {
  full <- wq_grade(data, standards, water_type = water_type)
  if (is.null(params)) {
    params <- unique(standards$parameter[standards$evaluated])
    params <- params[params %in% names(data)]
  }
  base_n <- sum(!is.na(full$class_order))
  if (!base_n) stop("no classifiable samples in data")

  binds <- table(full$determining_parameter)

  rows <- lapply(params, function(p) {
    d2 <- data
    d2[[p]] <- NA_real_
    g2 <- wq_grade(d2, standards, water_type = water_type)
    keep <- !is.na(full$class_order) & !is.na(g2$class_order)
    st <- full$class_order[keep] - g2$class_order[keep]
    data.frame(
      parameter = p,
      n_shifted = sum(st != 0),
      p_shifted = sum(st != 0) / base_n,
      max_steps = if (length(st)) max(st) else NA_integer_,
      binds_share = if (p %in% names(binds)) as.numeric(binds[[p]]) / base_n else 0,
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  out <- out[order(-out$n_shifted, -out$binds_share), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' Compare classifications produced by different standards
#'
#' Applies two or more standards to the same measurements and reports, for each
#' standard, the class distribution, the compliant share under that standard's
#' own compliance line, and how often the standards disagree about whether a
#' sample is compliant at all.
#'
#' Comparing raw class numbers across standards is misleading, because a
#' five-class scheme and a two-outcome scheme do not share a scale. The
#' comparable quantity is the compliance decision each standard implies, so
#' that is what the disagreement matrix reports: on what share of samples does
#' standard A call the water compliant while standard B does not.
#'
#' @param data a data frame with one row per sample.
#' @param standards a named list of classification tables, or a character
#'   vector of built-in names.
#' @param water_type as in \code{\link{wq_grade}}.
#' @param lines compliance line per standard, as a named integer vector; entries
#'   not supplied fall back to half the standard's worst class (rounded down),
#'   which for GB 3838 gives class III.
#' @return A list with \code{distribution} (counts per class, per standard),
#'   \code{compliance} (compliant share under each standard's line),
#'   \code{disagreement} (pairwise shares where one calls compliant and the
#'   other does not) and \code{graded}.
#' @examples
#' d <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21),
#'                 TP = c(0.08, 0.24, 0.03))
#' wq_compare(d, c("GB3838", "EPA_CMC"), water_type = "river")$compliance
#' @export
wq_compare <- function(data, standards = c("GB3838", "EPA_CMC"),
                       water_type = "river", lines = NULL) {
  if (is.character(standards)) {
    stds <- lapply(standards, wq_standards)
    names(stds) <- standards
  } else {
    stds <- standards
    if (is.null(names(stds))) names(stds) <- paste0("std", seq_along(stds))
  }
  if (length(stds) < 2) stop("need at least two standards to compare")

  graded <- lapply(stds, function(s) wq_grade(data, s, water_type = water_type))

  # default compliance line: mid-point of the standard's worst class
  default_line <- function(s) as.integer(floor(max(s$class_order) / 2) + 1L)
  ln <- vapply(names(stds), function(nm) {
    if (!is.null(lines) && nm %in% names(lines)) as.integer(lines[[nm]])
    else default_line(stds[[nm]])
  }, integer(1))
  names(ln) <- names(stds)
  if (!is.null(lines)) {
    extra <- setdiff(names(lines), names(stds))
    if (length(extra)) warning("lines given for unknown standards: ",
                               paste(extra, collapse = ", "))
  }

  dist <- do.call(rbind, lapply(names(graded), function(nm) {
    g <- graded[[nm]]
    tb <- table(g$class_label, useNA = "no")
    data.frame(standard = nm, class_label = names(tb),
               n = as.integer(tb), stringsAsFactors = FALSE,
               row.names = NULL)
  }))

  comp <- do.call(rbind, lapply(names(graded), function(nm) {
    g <- graded[[nm]]
    ok <- !is.na(g$class_order)
    data.frame(
      standard = nm,
      line = ln[[nm]],
      line_label = if (any(ok)) {
        h <- g$class_label[ok][g$class_order[ok] == ln[[nm]]]
        if (length(h)) h[1] else NA_character_
      } else NA_character_,
      n = sum(ok),
      n_compliant = sum(g$class_order[ok] <= ln[[nm]]),
      rate = if (any(ok)) mean(g$class_order[ok] <= ln[[nm]]) else NA_real_,
      stringsAsFactors = FALSE, row.names = NULL
    )
  }))

  k <- length(graded)
  dis <- matrix(NA_real_, k, k, dimnames = list(names(stds), names(stds)))
  for (i in seq_len(k)) {
    for (j in seq_len(k)) {
      a <- graded[[i]]$class_order <= ln[[i]]
      b <- graded[[j]]$class_order <= ln[[j]]
      keep <- !is.na(graded[[i]]$class_order) & !is.na(graded[[j]]$class_order)
      dis[i, j] <- if (any(keep)) mean(a[keep] != b[keep]) else NA_real_
    }
  }

  list(distribution = dist, compliance = comp,
       disagreement = dis, graded = graded)
}

#' Summarise a graded data set
#'
#' @param graded output of \code{\link{wq_grade}}.
#' @return A list with the class distribution, the share of complete records
#'   and the share of records decided by each parameter.
#' @examples
#' d <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21))
#' wq_summary(wq_grade(d, water_type = "river"))
#' @export
wq_summary <- function(graded) {
  if (!"class_order" %in% names(graded)) {
    stop("input must come from wq_grade")
  }
  cls <- table(graded$class_label, useNA = "no")
  det <- table(graded$determining_parameter, useNA = "no")
  list(
    n = nrow(graded),
    class_distribution = data.frame(class_label = names(cls),
                                    n = as.integer(cls),
                                    share = as.numeric(cls) / nrow(graded),
                                    stringsAsFactors = FALSE),
    complete_share = mean(graded$complete),
    determining_share = data.frame(parameter = names(det),
                                   n = as.integer(det),
                                   stringsAsFactors = FALSE)
  )
}
