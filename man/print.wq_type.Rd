\name{print.wq_type}
\alias{print.wq_type}
\title{Print a water-type inference}
\usage{
\method{print}{wq_type}(x, ...)
}
\arguments{
  \item{x}{an object returned by \code{\link{wq_type}} with \code{evidence = TRUE}.}
  \item{...}{ignored.}
}
\description{Reports how many sites were typed as lake or reservoir, and how many of those were found by the name line of evidence alone, by the proxy line alone, and by both. The count found by name alone is the number of sites that a chlorophyll-based rule would have missed.}
\value{Invisibly returns \code{x}.}
