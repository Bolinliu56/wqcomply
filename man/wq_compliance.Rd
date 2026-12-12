\name{wq_compliance}
\alias{wq_compliance}
\title{Compliance rate under an explicit class line}
\usage{
wq_compliance(graded, line = 3, by = NULL)
}
\arguments{
  \item{graded}{output of \code{\link{wq_grade}}.}
  \item{line}{the class_order that still counts as compliant. Samples assigned a worse (larger) class_order are non-compliant. For GB 3838, line = 3 means "class III or better", the usual requirement for drinking-water sources.}
  \item{by}{optional column name in \code{graded}; compliance is then reported per group as well as overall.}
}
\description{See the package README for details.}
\value{A list with \code{n}, \code{n_compliant}, \code{rate} and, if \code{by} is given, a per-group data frame.}
\examples{
d <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21),
TP = c(0.08, 0.24, 0.03))
g <- wq_grade(d, water_type = "river")
wq_compliance(g, line = 3)$rate
wq_compliance(g, line = 2)$rate
}
