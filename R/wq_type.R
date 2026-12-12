# wq_type: decide whether a monitoring site is a river or a lake/reservoir
#
# Many standards apply stricter thresholds to lakes and reservoirs than to
# rivers, but the published monitoring record rarely carries a water-body type
# field. The type therefore has to be inferred, and the inference is itself a
# modelling decision: every site typed as a river that is in fact a reservoir
# is assessed against the wrong threshold. This function makes that step
# explicit and auditable instead of leaving it buried in an analysis script.
#
# Two kinds of evidence are used, and either is sufficient:
#   * the site name contains a reservoir/lake marker;
#   * a chlorophyll-a or algal-density value is present, because those two
#     parameters are only instrumented at lake and reservoir stations.
# They are combined as a union, not as a vote: name matching misses sites
# whose names carry no marker, while proxy matching misses sites whose
# chlorophyll record is missing. On one national data set the two lines of
# evidence agree on only 41 of 146 lake sites, so neither is redundant.

#' Infer the water-body type of monitoring sites
#'
#' @param name character vector of site names.
#' @param chlorophyll optional numeric vector of chlorophyll-a values; a
#'   non-missing value is taken as evidence of a lake or reservoir station.
#' @param algae optional numeric vector of algal-density values, used the same
#'   way as \code{chlorophyll}.
#' @param keywords character vector of substrings that mark a lake or
#'   reservoir site. Matched literally.
#' @param suffix character vector of endings that mark a lake or reservoir
#'   site, matched as a regular expression at the end of the name.
#' @param default type assigned when neither line of evidence fires.
#' @param evidence if \code{TRUE}, return a data frame with the type and the
#'   two lines of evidence kept separate, so that the inference can be audited.
#' @return A character vector of types, or a data frame when
#'   \code{evidence = TRUE}.
#' @examples
#' wq_type(c("Dongting Lake", "Reservoir outlet", "Site 12"),
#'         keywords = c("Lake", "Reservoir"))
#' @export
wq_type <- function(name, chlorophyll = NULL, algae = NULL,
                    keywords = c("\u6c34\u5e93", "\u6e56\u6cca",
                                 "\u6e56\u5fc3", "\u5e93\u533a", "\u5e93\u5fc3"),
                    suffix = "\u6e56",
                    default = "river", evidence = FALSE) {
  if (!is.character(name)) name <- as.character(name)
  n <- length(name)
  if (is.null(n) || n == 0) stop("name must be a non-empty character vector")

  by_name <- rep(FALSE, n)
  for (k in keywords) {
    if (!nzchar(k)) next
    by_name <- by_name | grepl(k, name, fixed = TRUE)
  }
  if (length(suffix) && any(nzchar(suffix))) {
    pat <- paste0("(", paste(suffix[nzchar(suffix)], collapse = "|"), ")$")
    by_name <- by_name | grepl(pat, name)
  }

  has <- function(x) {
    if (is.null(x)) return(rep(FALSE, n))
    if (length(x) != n) stop("chlorophyll and algae must have one value per name")
    !is.na(x)
  }
  by_proxy <- has(chlorophyll) | has(algae)

  is_lake <- by_name | by_proxy
  type <- ifelse(is_lake, "lake", default)

  if (!evidence) return(type)

  data.frame(name = name, type = type,
             by_name = by_name, by_proxy = by_proxy,
             stringsAsFactors = FALSE)
}

#' Print a water-type inference
#'
#' @param x an object returned by \code{\link{wq_type}} with
#'   \code{evidence = TRUE}.
#' @param ... ignored.
#' @return Invisibly returns \code{x}.
#' @export
print.wq_type <- function(x, ...) {
  cat("water-body type inferred for", nrow(x), "sites\n")
  cat("  lake/reservoir:", sum(x$type == "lake"),
      " river:", sum(x$type != "lake"), "\n")
  cat("  evidence: name only", sum(x$by_name & !x$by_proxy),
      "| proxy only", sum(!x$by_name & x$by_proxy),
      "| both", sum(x$by_name & x$by_proxy), "\n")
  cat("  neither line of evidence would have found",
      sum(x$by_name & !x$by_proxy), "of the", sum(x$type == "lake"),
      "lake sites\n")
  invisible(x)
}
