\name{wq_sensitivity}
\alias{wq_sensitivity}
\title{Parameter influence on the assigned class}
\usage{
wq_sensitivity(data, standards = wq_standards(), water_type = "river", params = NULL)
}
\arguments{
  \item{data}{a data frame with one row per sample.}
  \item{standards}{classification table, see \code{\link{wq_standards}}.}
  \item{water_type}{as in \code{\link{wq_grade}}.}
  \item{params}{parameters to test; defaults to every evaluated parameter in the standard that is present in \code{data}.}
}
\description{Removes one parameter at a time, reclassifies, and records how many samples change class. Parameters are returned in descending order of influence.}
\value{A data frame with one row per parameter: \code{parameter}, \code{n_shifted}, \code{p_shifted}, \code{max_steps}, \code{binds_share} (share of samples in which it was the determining parameter with the full record).}
\examples{
d <- data.frame(DO = c(6.2, 4.1, 7.8), CODMn = c(3.1, 5.2, 2.4),
NH3N = c(0.42, 1.32, 0.21), TP = c(0.08, 0.24, 0.03))
wq_sensitivity(d, water_type = "river")
}
