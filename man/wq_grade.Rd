\name{wq_grade}
\alias{wq_grade}
\title{Classify water samples against a regulatory standard}
\usage{
wq_grade(data, standards = wq_standards(), water_type = "river", na_action = c("classify", "drop", "flag"))
}
\arguments{
  \item{data}{a data frame with one row per sample. Parameter columns are matched by name against the \code{parameter} column of \code{standards}; any other columns are carried through unchanged.}
  \item{standards}{a classification table as produced by \code{\link{wq_standards}}, or a user-supplied data frame with the same columns.}
  \item{water_type}{either a single value ("river" or "lake") applied to every row, or the name of a column in \code{data} holding it per row.}
  \item{na_action}{how to treat samples with a required parameter missing: "classify" (default) classifies on what is available and records the shortfall, "drop" removes such samples, "flag" keeps them but leaves the class NA.}
}
\description{See the package README for details.}
\value{\code{data} with columns \code{class_order}, \code{class_label}, \code{determining_parameter}, \code{n_required}, \code{n_available} and \code{complete} appended.}
\examples{
d <- data.frame(site = "A", DO = 6.2, CODMn = 3.1, NH3N = 0.42, TP = 0.08)
wq_grade(d, water_type = "river")
}
