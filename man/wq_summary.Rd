\name{wq_summary}
\alias{wq_summary}
\title{Summarise a graded data set}
\usage{
wq_summary(graded)
}
\arguments{
  \item{graded}{output of \code{\link{wq_grade}}.}
}
\description{See the package README for details.}
\value{A list with the class distribution, the share of complete records and the share of records decided by each parameter.}
\examples{
d <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21))
wq_summary(wq_grade(d, water_type = "river"))
}
