# wq_standards: built-in regulatory classification tables
#
# Every standard is stored in long format so that the package is not tied to
# any one jurisdiction's number of classes. One row = one parameter at one
# class boundary.
#
#   standard      chr   identifier of the rule set
#   water_type    chr   "river", "lake", or "any"
#   parameter     chr   parameter code
#   class_order   int   1 = best class; larger = worse
#   class_label   chr   the label used by that standard
#   threshold     num   the boundary value
#   direction     chr   "le" (value must be <= threshold),
#                       "ge" (value must be >= threshold),
#                       "range" (value must lie inside [threshold, upper])
#   upper         num   only for direction "range"
#   evaluated     lgl   FALSE where the standard requires the parameter to be
#                       measured but excluded from classification

#' Built-in water quality classification standards
#'
#' Returns a classification table in long format. The same table structure
#' accepts any standard, so a user-defined rule set is simply a data frame
#' with the same columns.
#'
#' @param name one of "GB3838" (China, surface water, five classes plus a
#'   worse-than-class-V category, with lake and river thresholds for total
#'   phosphorus) or "EPA_CMC" (United States, illustrative numeric criteria,
#'   two outcomes).
#' @return A data frame with columns \code{standard}, \code{water_type},
#'   \code{parameter}, \code{class_order}, \code{class_label},
#'   \code{threshold}, \code{direction}, \code{upper}, \code{evaluated}.
#' @examples
#' head(wq_standards("GB3838"))
#' wq_standards("GB3838")[wq_standards("GB3838")$parameter == "TP", ]
#' @export
wq_standards <- function(name = "GB3838") {
  name <- match.arg(name, c("GB3838", "EPA_CMC"))
  if (name == "GB3838") return(.std_gb3838())
  .std_epa_cmc()
}

# One parameter block for a five-class standard.
# threshold is the boundary that a value must satisfy to still belong to that
# class; class 6 means everything beyond class V is exceeded.
.five_class_block <- function(standard, water_type, parameter, direction,
                              thresholds, labels = c("I", "II", "III", "IV", "V"),
                              evaluated = TRUE) {
  data.frame(
    standard = standard,
    water_type = water_type,
    parameter = parameter,
    class_order = seq_along(thresholds),
    class_label = labels,
    threshold = as.numeric(thresholds),
    direction = direction,
    upper = NA_real_,
    evaluated = evaluated,
    stringsAsFactors = FALSE
  )
}

.std_gb3838 <- function() {
  s <- "GB3838"
  blocks <- list(
    .five_class_block(s, "any", "DO", "ge", c(7.5, 6, 5, 3, 2)),
    .five_class_block(s, "any", "CODMn", "le", c(2, 4, 6, 10, 15)),
    .five_class_block(s, "any", "NH3N", "le", c(0.15, 0.5, 1.0, 1.5, 2.0)),
    # total phosphorus: lake thresholds are stricter than river thresholds
    .five_class_block(s, "river", "TP", "le", c(0.02, 0.1, 0.2, 0.3, 0.4)),
    .five_class_block(s, "lake", "TP", "le", c(0.01, 0.025, 0.05, 0.1, 0.2)),
    # total nitrogen is measured but excluded from classification under the
    # 2011 evaluation rules; kept here so its effect can be tested
    .five_class_block(s, "any", "TN", "le", c(0.2, 0.5, 1.0, 1.5, 2.0),
                      evaluated = FALSE)
  )
  out <- do.call(rbind, blocks)
  # pH is a single window shared by every class: inside 6-9 the parameter
  # never determines the class; outside it the water is worse than class V.
  ph <- data.frame(
    standard = s, water_type = "any", parameter = "pH",
    class_order = 1L, class_label = "I",
    threshold = 6, direction = "range", upper = 9,
    evaluated = TRUE, stringsAsFactors = FALSE
  )
  rbind(out, ph)
}

.std_epa_cmc <- function() {
  # Illustrative only: US EPA publishes national recommended criteria but
  # states adopt their own values, and most states classify as
  # supporting / not supporting rather than into ordered classes. This block
  # exists to demonstrate a two-outcome standard, not to represent any
  # particular state's rule.
  s <- "EPA_CMC"
  dat <- data.frame(
    parameter = c("DO", "NH3N", "TP", "pH"),
    threshold = c(5.0, 1.0, 0.1, 6),
    direction = c("ge", "le", "le", "range"),
    upper = c(NA, NA, NA, 9),
    stringsAsFactors = FALSE
  )
  out <- do.call(rbind, lapply(seq_len(nrow(dat)), function(i) {
    data.frame(
      standard = s, water_type = "any", parameter = dat$parameter[i],
      class_order = 1L, class_label = "meets",
      threshold = dat$threshold[i], direction = dat$direction[i],
      upper = dat$upper[i], evaluated = TRUE, stringsAsFactors = FALSE
    )
  }))
  out
}
