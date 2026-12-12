\name{wq_compare}
\alias{wq_compare}
\title{Compare classifications produced by different standards}
\usage{
wq_compare(data, standards = c("GB3838", "EPA_CMC"), water_type = "river", lines = NULL)
}
\arguments{
  \item{data}{a data frame with one row per sample.}
  \item{standards}{a named list of classification tables, or a character vector of built-in names.}
  \item{water_type}{as in \code{\link{wq_grade}}.}
  \item{lines}{compliance line per standard, as a named integer vector; entries not supplied fall back to half the standard's worst class (rounded down), which for GB 3838 gives class III.}
}
\description{Applies two or more standards to the same measurements and reports, for each standard, the class distribution, the compliant share under that standard's own compliance line, and how often the standards disagree about whether a sample is compliant at all. Comparing raw class numbers across standards is misleading, because a five-class scheme and a two-outcome scheme do not share a scale. The comparable quantity is the compliance decision each standard implies, so that is what the disagreement matrix reports: on what share of samples does standard A call the water compliant while standard B does not.}
\value{A list with \code{distribution} (counts per class, per standard), \code{compliance} (compliant share under each standard's line), \code{disagreement} (pairwise shares where one calls compliant and the other does not) and \code{graded}.}
\examples{
d <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21),
TP = c(0.08, 0.24, 0.03))
wq_compare(d, c("GB3838", "EPA_CMC"), water_type = "river")$compliance
}
