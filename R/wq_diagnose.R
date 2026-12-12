# wq_diagnose: quantify the class shift caused by an incomplete record
#
# This is the diagnostic that motivates the package. The regulatory class is a
# worst-of-parameters operator, so removing a parameter can only make a sample
# look better or leave it unchanged - never worse. The size of that upward
# shift, and the share of samples affected, is a property of the monitoring
# programme rather than of the water body, and it is what the package reports.

#' Diagnose the class shift caused by missing parameters
#'
#' Classifies the same samples twice - once with every parameter the standard
#' requires, once with a subset removed - and reports how far the assigned
#' class moved, in which direction, and which parameter took over as the
#' determining one.
#'
#' Because the class is the worst of the parameter classes, dropping a
#' parameter can only move a sample towards a better class or leave it
#' unchanged. A non-zero share of improved samples is therefore evidence that
#' the incomplete record biases the assessment, not random noise.
#'
#' @param data a data frame with one row per sample, containing every parameter
#'   the standard requires.
#' @param standards classification table, see \code{\link{wq_standards}}.
#' @param water_type as in \code{\link{wq_grade}}.
#' @param drop character vector of parameter codes to remove in the second
#'   classification. Defaults to every parameter that the standard excludes
#'   from classification but that a naive analysis would include.
#' @param include_unlisted logical; if TRUE, \code{drop} may name parameters
#'   that the standard marks \code{evaluated = FALSE} (such as total nitrogen
#'   in GB 3838), and the second run treats them as participating. This models
#'   the opposite error: adding a parameter the rule says to leave out.
#' @return A list of class \code{wq_diagnose} with elements \code{n},
#'   \code{shifted}, \code{improved} (samples moved to a better class),
#'   \code{worsened} (samples moved to a worse class), \code{unchanged},
#'   \code{p_improved}, \code{p_worsened}, \code{median_steps} and
#'   \code{mean_steps} (signed: positive means a better class was assigned),
#'   \code{max_steps} (largest movement in either direction), \code{steps} (a
#'   data frame of from-to counts) and \code{determining} (counts of which
#'   parameter decided the class before and after).
#' @examples
#' d <- data.frame(DO = c(6.2, 4.1, 7.8), CODMn = c(3.1, 5.2, 2.4),
#'                 NH3N = c(0.42, 1.32, 0.21), TP = c(0.08, 0.24, 0.03))
#' str(wq_diagnose(d, water_type = "river", drop = "NH3N"))
#' @export
wq_diagnose <- function(data, standards = wq_standards(),
                        water_type = "river",
                        drop = NULL,
                        include_unlisted = FALSE) {
  full <- wq_grade(data, standards, water_type = water_type)

  if (is.null(drop)) {
    drop <- unique(standards$parameter[!standards$evaluated])
  }

  # Two opposite errors are modelled here. With include_unlisted = FALSE the
  # named parameters are blanked out, which models an incomplete record. With
  # include_unlisted = TRUE the named parameters that the standard excludes are
  # kept and promoted into the classification, which models an analyst adding a
  # parameter the rule says to leave out; blanking them as well would quietly
  # produce a no-op, so promotion takes precedence.
  promote <- if (include_unlisted) {
    intersect(drop, unique(standards$parameter[!standards$evaluated]))
  } else character(0)
  blank <- setdiff(drop, promote)

  reduced <- data
  for (p in blank) {
    if (p %in% names(reduced)) reduced[[p]] <- NA_real_
  }

  std2 <- standards
  if (length(promote)) std2$evaluated[std2$parameter %in% promote] <- TRUE
  red <- wq_grade(reduced, std2, water_type = water_type)

  keep <- !is.na(full$class_order) & !is.na(red$class_order)
  a <- full$class_order[keep]
  b <- red$class_order[keep]
  steps <- a - b                       # positive = class number fell = better
  n <- length(steps)

  improved <- sum(steps > 0)
  worsened <- sum(steps < 0)
  unchanged <- sum(steps == 0)

  steps_tab <- if (n) {
    tb <- table(factor(steps, levels = sort(unique(steps))))
    data.frame(steps = as.integer(as.character(names(tb))),
               n = as.integer(tb),
               stringsAsFactors = FALSE)
  } else {
    data.frame(steps = integer(0), n = integer(0))
  }

  det_before <- if (nrow(full)) table(full$determining_parameter, useNA = "no") else integer(0)
  det_after <- if (nrow(red)) table(red$determining_parameter, useNA = "no") else integer(0)

  res <- list(
    n = n,
    shifted = sum(steps != 0),
    improved = improved,
    worsened = worsened,
    unchanged = unchanged,
    p_improved = if (n) improved / n else NA_real_,
    p_worsened = if (n) worsened / n else NA_real_,
    median_steps = if (n) stats::median(steps) else NA_real_,
    mean_steps = if (n) mean(steps) else NA_real_,
    max_steps = if (n) max(abs(steps)) else NA_real_,
    dropped = drop,
    steps = steps_tab,
    determining = list(before = det_before, after = det_after)
  )
  class(res) <- "wq_diagnose"
  res
}

#' @export
print.wq_diagnose <- function(x, ...) {
  cat("<wq_diagnose>\n")
  cat("  samples compared :", x$n, "\n")
  cat("  class shifted    :", x$shifted,
      sprintf("(%.1f%%)", 100 * x$shifted / max(x$n, 1)), "\n")
  cat("  moved to a better class:", x$improved,
      sprintf("(%.1f%%)", 100 * x$p_improved), "\n")
  cat("  moved to a worse class :", x$worsened,
      sprintf("(%.1f%%)", 100 * x$p_worsened), "\n")
  cat("  median steps     :", x$median_steps,
      " mean:", if (!is.null(x$mean_steps)) round(x$mean_steps, 2) else NA,
      " max:", x$max_steps, "\n")
  cat("  dropped          :", paste(x$dropped, collapse = ", "), "\n")
  if (nrow(x$steps)) {
    cat("  step distribution (positive = better class assigned):\n")
    print(x$steps, row.names = FALSE)
  }
  invisible(x)
}
