\name{wq_diagnose}
\alias{wq_diagnose}
\title{Diagnose the class shift caused by missing parameters}
\usage{
wq_diagnose(data, standards = wq_standards(), water_type = "river", drop = NULL, include_unlisted = FALSE)
}
\arguments{
  \item{data}{a data frame with one row per sample, containing every parameter the standard requires.}
  \item{standards}{classification table, see \code{\link{wq_standards}}.}
  \item{water_type}{as in \code{\link{wq_grade}}.}
  \item{drop}{character vector of parameter codes to remove in the second classification. Defaults to every parameter that the standard excludes from classification but that a naive analysis would include.}
  \item{include_unlisted}{logical; if TRUE, \code{drop} may name parameters that the standard marks \code{evaluated = FALSE} (such as total nitrogen in GB 3838), and the second run treats them as participating. This models the opposite error: adding a parameter the rule says to leave out.}
}
\description{Classifies the same samples twice - once with every parameter the standard requires, once with a subset removed - and reports how far the assigned class moved, in which direction, and which parameter took over as the determining one. Because the class is the worst of the parameter classes, dropping a parameter can only move a sample towards a better class or leave it unchanged. A non-zero share of improved samples is therefore evidence that the incomplete record biases the assessment, not random noise.}
\value{A list of class \code{wq_diagnose} with elements \code{n}, \code{shifted}, \code{improved}, \code{unchanged}, \code{p_improved}, \code{median_steps}, \code{max_steps}, \code{steps} (a data frame of from-to counts) and \code{determining} (counts of which parameter decided the class before and after).}
\examples{
d <- data.frame(DO = c(6.2, 4.1, 7.8), CODMn = c(3.1, 5.2, 2.4),
NH3N = c(0.42, 1.32, 0.21), TP = c(0.08, 0.24, 0.03))
str(wq_diagnose(d, water_type = "river", drop = "NH3N"))
}
