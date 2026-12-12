# wqcomply

`wqcomply` assigns surface-water quality classes exactly as a regulatory
standard defines them, and then measures how far that assignment moves when the
monitoring record is incomplete or when a different standard is applied.

The package exists because of a specific mismatch. A regulatory class is not a
property of the water alone. It is produced by three things acting together:

1. **a parameter subset** — which of the measured parameters are allowed to
   influence the class at all;
2. **type-specific thresholds** — the same concentration may belong to
   different classes depending on whether the water body is a river or a lake;
3. **an aggregation rule** — usually the worst of the individual parameter
   classes, so that one failing parameter determines the outcome.

Analyses that feed whatever parameters happen to be available into a model, and
report overall accuracy as the only measure of success, are implicitly assuming
that none of the three matters. When the data do not match the rule, the class
shifts — and because the rule is a worst-of operator, it can only shift towards
a *better* class. The shift is directional and reproducible, not noise.

`wqcomply` makes that shift a measured quantity.

Archived at [10.5281/zenodo.24898693](https://doi.org/10.5281/zenodo.24898693)
(source, tests, benchmark, figures and the archived monitoring record).

## Installation

```r
# from a local source archive
install.packages("wqcomply_0.1.0.tar.gz", repos = NULL, type = "source")
```

The package uses base R only. It has no compiled code and no dependencies
outside `stats` and `utils`, so it installs anywhere R runs.

## Quick start

```r
library(wqcomply)

# one sample, four parameters
d <- data.frame(site = "A", DO = 5.2, CODMn = 4.5, NH3N = 0.8, TP = 0.15, pH = 7.2)
wq_grade(d, water_type = "river")
#>   class_order class_label determining_parameter n_required n_available complete
#> 1           3         III                   DO          5           5     TRUE
```

The same sample classified as a lake, where the total-phosphorus thresholds are
stricter:

```r
wq_grade(d, water_type = "lake")$class_label
#> "IV"
```

## The diagnostic

`wq_diagnose()` classifies the same samples twice — once with every parameter
the standard requires, once with one removed — and reports how far the class
moved:

```r
demo <- wq_read(system.file("extdata", "demo_gb3838.csv", package = "wqcomply"),
                map = NULL)
res <- wq_diagnose(demo, water_type = "water_type", drop = "TP")
res
#> <wq_diagnose>
#>   samples compared : 249
#>   class shifted    : 84 (33.7%)
#>   moved to a better class: 84 (33.7%)
#>   moved to a worse class : 0 (0.0%)
#>   median steps     : 0  mean: 0.39  max: 4
#>   dropped          : TP
```

Because the class is the worst of the parameter classes, dropping a parameter
can only improve a sample or leave it unchanged. A non-zero share of improved
samples is therefore evidence of bias in the assessment, not random error.

The reverse error has its own switch. Setting `include_unlisted = TRUE` keeps a
parameter that the rule excludes — total nitrogen under GB 3838 — and promotes
it into the classification, which models an analyst adding a parameter the rule
says to leave out:

```r
wq_diagnose(demo, water_type = "water_type", drop = "TN", include_unlisted = TRUE)
#>   class shifted    : 223 (89.2%), every one of them to a worse class
#>   mean steps       : -2.50   max: 5
```

## Which parameters actually decide the class

```r
wq_sensitivity(demo, water_type = "water_type")
#>   parameter n_shifted p_shifted max_steps binds_share
#> 1      NH3N        18     0.012         3       0.041
#> 2      CODMn         9     0.006         2       0.152
#> ...
```

A parameter that is rarely the binding one can be missing from most records
without changing any class. Ranking parameters by influence tells a monitoring
programme where the analytical budget matters.

## Which water body is it?

Standards apply stricter thresholds to lakes and reservoirs, but the monitoring
record usually has no water-body field, so the type has to be inferred. That
inference is itself a decision, so the package makes it an explicit, auditable
step rather than a line buried in an analysis script:

```r
wq_type(c("Miyun Reservoir", "Yuqiao reservoir centre", "Yuxi", "Gubeikou"),
        keywords = c("Reservoir", "reservoir"))
#> [1] "lake"  "lake"  "river" "river"
```

Two lines of evidence are combined as a union: a reservoir or lake marker in the
name, and the presence of a chlorophyll-a or algal-density value, since those two
parameters are only instrumented at lake stations. On one national record of
1,543 sites the two lines agreed on only 41 of the 146 lake sites — neither is
redundant, and a name-only rule would have missed 65 of them. `evidence = TRUE`
returns the two lines separately so the inference can be audited.

## The compliance rate is not a property of the water

A class is an ordered label; compliance is a decision made by comparing that
label with a line. The line is usually left unstated, so the headline number is
reproducible only by accident:

```r
wq_compliance_curve(wq_grade(demo, water_type = "water_type"))
#>  line class_label n_compliant  rate
#>     1           I          27 0.108
#>     2          II         143 0.572
#>     3         III         215 0.860
#>     4          IV         242 0.968
#>     5           V         246 0.984
```

On one data set the compliant share runs from 10.8% to 98.4% across the five
lines the standard already defines. Nothing about the water changed.

The same applies across frameworks. `wq_compare()` applies several standards to
identical measurements and reports where their compliance decisions disagree:

```r
cp <- wq_compare(demo, c("GB3838", "EPA_CMC"), water_type = "water_type",
                 lines = c(GB3838 = 3L, EPA_CMC = 1L))
cp$disagreement
#>         GB3838 EPA_CMC
#> GB3838   0.000   0.224
#> EPA_CMC  0.224   0.000
```

22.4% of samples are compliant under one framework and not under the other.
Reporting a single compliance rate without naming the framework hides that.

## Standards are data, not code

Nothing about any one jurisdiction is hard-coded. A standard is a data frame:

```r
std <- data.frame(
  standard    = "MY_RULE",
  water_type  = "any",
  parameter   = c("DO", "NH3N"),
  class_order = c(1L, 1L),
  class_label = c("pass", "pass"),
  threshold   = c(5.0, 1.0),
  direction   = c("ge", "le"),
  upper       = c(NA, NA),
  evaluated   = c(TRUE, TRUE)
)
wq_grade(d, standards = std)
```

`direction` takes `"le"`, `"ge"` or `"range"` (with `upper` supplying the second
bound). `class_order` is 1 for the best class and increases as quality
deteriorates, so standards with two classes and standards with six work the
same way. Setting `evaluated = FALSE` marks a parameter that the standard
requires to be measured but excludes from classification — the case of total
nitrogen under the 2011 Chinese evaluation rules — so that its effect can be
tested.

Two tables ship with the package:

- `wq_standards("GB3838")` — China's GB 3838-2002 surface-water standard, five
  classes plus a worse-than-class-V category, with the evaluation rules of the
  2011 ministry circular (a fixed parameter subset, worst-of aggregation,
  separate lake and river thresholds for total phosphorus).
- `wq_standards("EPA_CMC")` — a two-outcome illustrative table. US EPA publishes
  national recommended criteria but states adopt their own values and most
  classify as supporting / not supporting rather than into ordered classes;
  this table demonstrates that shape, not any particular state's rule.

## Reading a monitoring export

```r
d <- wq_read("realtime.csv", map = "GB3838")   # maps Chinese column names to codes
```

## Reproducing the benchmark

`inst/benchmark/run_benchmark.R` regenerates every number reported in the
accompanying manuscript from the deposited data. It requires no network access.

## Licence

MIT. See `LICENSE`.
