\name{wq_type}
\alias{wq_type}
\title{Infer the water-body type of monitoring sites}
\usage{
wq_type(name, chlorophyll = NULL, algae = NULL, keywords = c("\u6c34\u5e93", "\u6e56\u6cca", "\u6e56\u5fc3", "\u5e93\u533a", "\u5e93\u5fc3"), suffix = "\u6e56", default = "river", evidence = FALSE)
}
\arguments{
  \item{name}{character vector of site names.}
  \item{chlorophyll}{optional numeric vector of chlorophyll-a values; a non-missing value is taken as evidence of a lake or reservoir station.}
  \item{algae}{optional numeric vector of algal-density values, used the same way as \code{chlorophyll}.}
  \item{keywords}{character vector of substrings that mark a lake or reservoir site. Matched literally.}
  \item{suffix}{character vector of endings that mark a lake or reservoir site, matched as a regular expression at the end of the name.}
  \item{default}{type assigned when neither line of evidence fires.}
  \item{evidence}{if TRUE, return a data frame with the type and the two lines of evidence kept separate, so that the inference can be audited.}
}
\description{Many standards apply stricter thresholds to lakes and reservoirs than to rivers, but the published monitoring record rarely carries a water-body type field, so the type has to be inferred. Two kinds of evidence are used and either is sufficient: a reservoir or lake marker in the site name, and the presence of a chlorophyll-a or algal-density value, because those parameters are only instrumented at lake and reservoir stations. They are combined as a union rather than a vote, since name matching misses sites whose names carry no marker and proxy matching misses sites whose chlorophyll record is missing. The function returns the inference so that the step is explicit rather than buried in an analysis script.}
\value{A character vector of types, or a data frame with columns \code{name}, \code{type}, \code{by_name} and \code{by_proxy} when \code{evidence = TRUE}.}
\examples{
wq_type(c("Dongting Lake", "Reservoir outlet", "Site 12"),
        keywords = c("Lake", "Reservoir"))
}
