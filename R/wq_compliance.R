# wq_compliance: how much of the water is "in compliance", and by whose line
#
# A class is an ordered label; compliance is a decision rule applied to that
# label. The two are constantly conflated in reporting. "82% of stations meet
# the standard" says nothing until the standard's compliance line is stated,
# because the same measurements can be compliant under one line and
# non-compliant under another. This file makes the dependence explicit and
# measurable.

#' Compliance rate under an explicit class line
#'
#' @param graded output of \code{\link{wq_grade}}.
#' @param line the class_order that still counts as compliant. Samples assigned
#'   a worse (larger) class_order are non-compliant. For GB 3838, line = 3 means
#'   "class III or better", the usual requirement for drinking-water sources.
#' @param by optional column name in \code{graded}; compliance is then reported
#'   per group as well as overall.
#' @return A list with \code{n}, \code{n_compliant}, \code{rate} and, if
#'   \code{by} is given, a per-group data frame.
#' @examples
#' d <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21),
#'                 TP = c(0.08, 0.24, 0.03))
#' g <- wq_grade(d, water_type = "river")
#' wq_compliance(g, line = 3)$rate
#' wq_compliance(g, line = 2)$rate
#' @export
wq_compliance <- function(graded, line = 3, by = NULL) {
  if (!"class_order" %in% names(graded)) {
    stop("input must come from wq_grade")
  }
  ok <- !is.na(graded$class_order)
  n <- sum(ok)
  if (!n) stop("no classifiable samples")
  comp <- graded$class_order[ok] <= line
  out <- list(
    line = line,
    n = n,
    n_compliant = sum(comp),
    rate = mean(comp)
  )
  if (!is.null(by)) {
    if (!by %in% names(graded)) stop("column not found: ", by)
    g <- graded[ok, , drop = FALSE]
    grp <- split(seq_len(nrow(g)), g[[by]])
    out$by_group <- do.call(rbind, lapply(names(grp), function(k) {
      idx <- grp[[k]]
      data.frame(
        group = k,
        n = length(idx),
        n_compliant = sum(g$class_order[idx] <= line),
        rate = mean(g$class_order[idx] <= line),
        stringsAsFactors = FALSE
      )
    }))
    names(out$by_group)[1] <- by
    rownames(out$by_group) <- NULL
  }
  class(out) <- "wq_compliance"
  out
}

#' @export
print.wq_compliance <- function(x, ...) {
  cat("<wq_compliance>\n")
  cat(sprintf("  compliance line : class_order <= %d\n", x$line))
  cat(sprintf("  compliant       : %d of %d (%.1f%%)\n",
              x$n_compliant, x$n, 100 * x$rate))
  if (!is.null(x$by_group)) {
    cat("  by group:\n")
    print(x$by_group, row.names = FALSE)
  }
  invisible(x)
}

#' Compliance rate as a function of the chosen line
#'
#' Sweeps the compliance line across every class defined by the standard and
#' reports the compliant share at each. The resulting curve is the compact
#' statement of how much the headline number depends on a choice that is
#' usually left unstated.
#'
#' @param graded output of \code{\link{wq_grade}}.
#' @param lines integer vector of class_order values to test; defaults to every
#'   class present in \code{graded}.
#' @return A data frame with \code{line}, \code{class_label}, \code{n_compliant}
#'   and \code{rate}.
#' @examples
#' d <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21))
#' wq_compliance_curve(wq_grade(d, water_type = "river"))
#' @export
wq_compliance_curve <- function(graded, lines = NULL) {
  if (!"class_order" %in% names(graded)) {
    stop("input must come from wq_grade")
  }
  ok <- !is.na(graded$class_order)
  co <- graded$class_order[ok]
  lab <- graded$class_label[ok]
  # The overflow class (samples worse than the worst class the standard
  # defines) is not a line a regulator can set: everything is compliant if the
  # line is placed there. It is therefore excluded from the default sweep, and
  # a caller who wants it can name it explicitly.
  if (is.null(lines)) {
    defined <- !grepl("^worse_than_", lab)
    lines <- if (any(defined)) seq_len(max(co[defined])) else sort(unique(co))
  }

  # label that the line corresponds to: the worst class still counted as compliant
  lab_of <- function(l) {
    hit <- lab[co == l]
    if (length(hit)) hit[1] else NA_character_
  }

  out <- data.frame(
    line = lines,
    class_label = vapply(lines, lab_of, character(1)),
    n_compliant = vapply(lines, function(l) sum(co <= l), integer(1)),
    rate = vapply(lines, function(l) mean(co <= l), numeric(1)),
    stringsAsFactors = FALSE
  )
  rownames(out) <- NULL
  out
}
