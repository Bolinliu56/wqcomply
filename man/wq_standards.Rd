\name{wq_standards}
\alias{wq_standards}
\title{Built-in water quality classification standards}
\usage{
wq_standards(name = "GB3838")
}
\arguments{
  \item{name}{one of "GB3838" (China, surface water, five classes plus a worse-than-class-V category, with lake and river thresholds for total phosphorus) or "EPA_CMC" (United States, illustrative numeric criteria, two outcomes).}
}
\description{Returns a classification table in long format. The same table structure accepts any standard, so a user-defined rule set is simply a data frame with the same columns.}
\value{A data frame with columns \code{standard}, \code{water_type}, \code{parameter}, \code{class_order}, \code{class_label}, \code{threshold}, \code{direction}, \code{upper}, \code{evaluated}.}
\examples{
head(wq_standards("GB3838"))
wq_standards("GB3838")[wq_standards("GB3838")$parameter == "TP", ]
}
