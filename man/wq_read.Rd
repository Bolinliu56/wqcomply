\name{wq_read}
\alias{wq_read}
\title{Read a monitoring export and map its parameter columns to standard codes}
\usage{
wq_read(path, map = "GB3838", ...)
}
\arguments{
  \item{path}{path to a delimited text file.}
  \item{map}{either "GB3838" for the Chinese national standard column names, "EPA_CMC" for common English names, a named character vector mapping column name to parameter code, or NULL to apply no mapping.}
  \item{...}{passed to \code{\link[utils]{read.csv}}.}
}
\description{See the package README for details.}
\value{A data frame with parameter columns renamed to codes.}
\examples{
\dontrun{
d <- wq_read("realtime.csv", map = "GB3838")
names(d)
}
}
