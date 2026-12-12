# Smoke test: load every source file and exercise the public interface.
# Run with:  Rscript tests/test_wqcomply.R

# Under R CMD check the package is already installed; when run by hand from
# the source tree it is not, so fall back to sourcing the source files.
if (!suppressWarnings(require("wqcomply", quietly = TRUE))) {
  args <- commandArgs(trailingOnly = FALSE)
  script <- sub("^--file=", "", args[grep("^--file=", args)])
  here <- if (length(script)) dirname(dirname(normalizePath(script))) else getwd()
  files <- list.files(file.path(here, "R"), pattern = "\\.R$", full.names = TRUE)
  if (!length(files)) stop("cannot locate package sources")
  for (f in files) source(f, encoding = "UTF-8")
}

ok <- function(label, cond) {
  cat(sprintf("%-46s %s\n", label, if (isTRUE(cond)) "PASS" else "FAIL"))
  if (!isTRUE(cond)) assign("failed", TRUE, envir = .GlobalEnv)
}

cat("== standards ==\n")
g <- wq_standards("GB3838")
ok("GB3838 rows == 31", nrow(g) == 31)
ok("GB3838 has river and lake TP",
   all(c("river", "lake") %in% g$water_type[g$parameter == "TP"]))
ok("GB3838 TN not evaluated", all(!g$evaluated[g$parameter == "TN"]))
ok("pH is a range", g$direction[g$parameter == "pH"] == "range")

cat("\n== grade ==\n")
# class III sample: DO 5.2 (>=5 -> class III), CODMn 4.5 (<=6 -> III),
# NH3N 0.8 (<=1.0 -> III), TP 0.15 (<=0.2 -> III)
d1 <- data.frame(site = "A", DO = 5.2, CODMn = 4.5, NH3N = 0.8, TP = 0.15, pH = 7.2)
r1 <- wq_grade(d1, water_type = "river")
ok("class III sample grades as III", r1$class_label == "III")
ok("5 required (incl. pH), 5 available", r1$n_required == 5 && r1$n_available == 5)

# one bad parameter dominates: NH3N 1.8 falls between the IV (1.5) and V (2.0) limits -> V
d2 <- data.frame(site = "B", DO = 7.5, CODMn = 2.0, NH3N = 1.8, TP = 0.03)
r2 <- wq_grade(d2, water_type = "river")
ok("worst-of rule: NH3N 1.8 -> V", r2$class_label == "V")
ok("determining parameter is NH3N", r2$determining_parameter == "NH3N")

# lake thresholds are stricter for TP: 0.12 is III in a river, V in a lake
d3 <- data.frame(site = "C", DO = 7.5, CODMn = 2.0, NH3N = 0.2, TP = 0.12)
river <- wq_grade(d3, water_type = "river")
lake  <- wq_grade(d3, water_type = "lake")
ok("same TP 0.12 -> III in river", river$class_label == "III")
ok("same TP 0.12 -> V in lake", lake$class_label == "V")

# beyond class V
d4 <- data.frame(site = "D", DO = 7.5, CODMn = 2.0, NH3N = 3.0, TP = 0.03)
r4 <- wq_grade(d4, water_type = "river")
ok("beyond class V labelled", grepl("worse_than", r4$class_label))

# missing parameter is recorded, not silently ignored
d5 <- data.frame(site = "E", DO = 7.5, CODMn = 2.0, NH3N = NA, TP = 0.03)
r5 <- wq_grade(d5, water_type = "river")
ok("missing NH3N detected", r5$n_available == 3 && !r5$complete)

cat("\n== diagnose ==\n")
set.seed(1)
n <- 400
sim <- data.frame(
  DO    = runif(n, 3, 9),
  CODMn = runif(n, 1, 12),
  NH3N  = runif(n, 0.05, 2.5),
  TP    = runif(n, 0.01, 0.45)
)
dg <- wq_diagnose(sim, water_type = "river", drop = "NH3N")
ok("diagnose returns an object", inherits(dg, "wq_diagnose"))
ok("drop can only improve or hold", dg$improved >= 0 && dg$improved <= dg$n)
ok("shifted == improved (worst-of rule)", dg$shifted == dg$improved)
ok("median steps non-negative", dg$median_steps >= 0)

cat("\n== sensitivity ==\n")
se <- wq_sensitivity(sim, water_type = "river")
ok("sensitivity covers 4 parameters", nrow(se) == 4)
ok("sensitivity sorted by n_shifted", !is.unsorted(rev(se$n_shifted)))

cat("\n== compare ==\n")
d6 <- data.frame(DO = c(6.2, 4.1, 7.8), NH3N = c(0.42, 1.32, 0.21),
                 TP = c(0.08, 0.24, 0.03))
cp <- wq_compare(d6, c("GB3838", "EPA_CMC"), water_type = "river")
ok("disagreement matrix 2x2", all(dim(cp$disagreement) == c(2, 2)))
ok("self disagreement is 0", isTRUE(all.equal(unname(cp$disagreement[1, 1]), 0)))
ok("compliance reported per standard", nrow(cp$compliance) == 2)

# compliance moves with the chosen line
cc <- wq_compliance_curve(wq_grade(sim, water_type = "river"))
ok("compliance curve is monotone", !is.unsorted(cc$rate))
ok("curve endpoints 0 and 1 style", cc$rate[1] <= cc$rate[nrow(cc)])

cat("\n== summary ==\n")
sm <- wq_summary(wq_grade(sim, water_type = "river"))
ok("summary reports class distribution", nrow(sm$class_distribution) > 0)

cat("\n== water-body type ==\n")
ok("name keyword finds a reservoir",
   wq_type("Miyun Reservoir", keywords = "Reservoir") == "lake")
ok("a different keyword set is honoured", wq_type("Miyun Reservoir") == "river")
ok("proxy finds a lake the name misses",
   wq_type("Station 7", chlorophyll = 3.2) == "lake")
ok("no evidence falls back to river", wq_type("Station 7") == "river")
ty <- wq_type(c("A Reservoir", "B"), chlorophyll = c(NA, 1.1),
              keywords = "Reservoir", evidence = TRUE)
ok("evidence keeps the two lines separate",
   isTRUE(ty$by_name[1]) && !isTRUE(ty$by_proxy[1]) &&
     !isTRUE(ty$by_name[2]) && isTRUE(ty$by_proxy[2]))
ok("union, not vote: either line suffices", all(ty$type == "lake"))

cat("\n== promoting an excluded parameter ==\n")
# Regression: wq_diagnose(drop = "TN", include_unlisted = TRUE) used to blank
# the parameter and then mark it evaluated, which made the run a silent no-op.
dn <- data.frame(DO = 8, CODMn = 2, NH3N = 0.1, TP = 0.02, TN = 3, pH = 7)
rn <- wq_diagnose(dn, water_type = "river", drop = "TN", include_unlisted = TRUE)
ok("promotion actually shifts the class", rn$shifted == 1)
ok("promotion moves the class the wrong way", rn$worsened == 1 && rn$improved == 0)
ok("promoted run reports the magnitude", rn$max_steps >= 1)

cat("\n== overflow class is not a compliance line ==\n")
gx <- wq_grade(data.frame(DO = c(8, 2.5, 1), CODMn = c(2, 10, 20),
                          NH3N = c(0.1, 1.5, 5), TP = c(0.02, 0.3, 1), pH = 7),
               water_type = "river")
ok("a record worse than class V is produced", max(gx$class_order) == 6)
ccx <- wq_compliance_curve(gx)
ok("curve stops at the worst class the standard defines", max(ccx$line) == 5)

if (exists("failed")) {
  cat("\nRESULT: FAILURES PRESENT\n"); quit(status = 1)
} else {
  cat("\nRESULT: ALL CHECKS PASSED\n")
}
