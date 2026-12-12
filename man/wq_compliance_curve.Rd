\name{wq_compliance_curve}
\alias{wq_compliance_curve}
\title{Compliance rate as a function of the chosen line}
\usage{
wq_compliance_curve(graded, lines = NULL)
}
\arguments{
  \item{graded}{output of \code{\link{wq_grade}}.}
  \item{lines}{integer vector of class_order values to test; defaults to every class present in \code{graded}.}
}
\description{Sweeps the compliance line across every class defined by the standard and reports the compliant share at each. The resulting curve is the compact statement of how much the headline number depends on a choice that is usually left unstated.}
\value{A data frame with \code{line}, \code{class_label}, \code{n_compliant} and \code{rate}.}
\examples{
d <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21))
wq_compliance_curve(wq_grade(d, water_type = "river"))
}
