# wq_read: bring a monitoring export into the shape wq_grade expects
#
# National monitoring portals export their own column names, in their own
# language, and a standard refers to parameters by code. Rather than force the
# user to rename columns by hand, this helper maps a small set of known
# aliases to parameter codes and leaves everything else untouched.

#' Read a monitoring export and map its parameter columns to standard codes
#'
#' @param path path to a delimited text file.
#' @param map either "GB3838" for the Chinese national standard column names,
#'   "EPA_CMC" for common English names, a named character vector mapping
#'   column name to parameter code, or NULL to apply no mapping.
#' @param ... passed to \code{\link[utils]{read.csv}}.
#' @return A data frame with parameter columns renamed to codes.
#' @examples
#' \dontrun{
#' d <- wq_read("realtime.csv", map = "GB3838")
#' names(d)
#' }
#' @export
wq_read <- function(path, map = "GB3838", ...) {
  d <- utils::read.csv(path, stringsAsFactors = FALSE, ...)
  if (is.null(map)) return(d)

  if (is.character(map) && length(map) == 1 && map %in% c("GB3838", "EPA_CMC")) {
    map <- if (map == "GB3838") .alias_gb3838() else .alias_epa()
  }
  if (is.null(names(map))) stop("map must be a named vector of column -> code")

  for (nm in names(map)) {
    if (nm %in% names(d)) names(d)[names(d) == nm] <- map[[nm]]
  }
  d
}

.alias_gb3838 <- function() {
  c(
    "\u6eb6\u89e3\u6c27" = "DO",
    "\u9ad8\u9530\u9178\u76d0\u6307\u6570" = "CODMn",
    "\u6c28\u6c2e" = "NH3N",
    "\u603b\u78f7" = "TP",
    "\u603b\u6c2e" = "TN",
    "pH" = "pH",
    "ph" = "pH",
    "PH" = "pH"
  )
}

.alias_epa <- function() {
  c(
    "Dissolved oxygen (DO)" = "DO",
    "Dissolved oxygen" = "DO",
    "DO" = "DO",
    "Ammonia" = "NH3N",
    "Ammonia-nitrogen" = "NH3N",
    "Total phosphorus" = "TP",
    "TP" = "TP",
    "pH" = "pH"
  )
}
