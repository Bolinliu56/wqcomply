# run_benchmark.R - regenerate every number reported in the manuscript
#
# Usage, from the package root:
#   Rscript inst/benchmark/run_benchmark.R                # national record
#   Rscript inst/benchmark/run_benchmark.R path/to.csv    # any record
#   Rscript inst/benchmark/run_benchmark.R --demo         # shipped 250-row sample
#
# By default this reads data-raw/national_20261109.csv, the 1,543-record
# snapshot described in data-raw/PROVENANCE.md. If that file is absent - in an
# installed copy of the package data-raw is not shipped - it falls back to the
# anonymous 250-record sample in inst/extdata.
#
# Nothing below is hard-coded: every rate is computed from the file named on
# the command line. Change one cleaning decision, run it again, and the numbers
# move.

args_all <- commandArgs(trailingOnly = FALSE)
script <- sub("^--file=", "", args_all[grep("^--file=", args_all)])

find_root <- function(start) {
  d <- start
  for (i in 1:6) {
    if (file.exists(file.path(d, "DESCRIPTION"))) return(d)
    d <- dirname(d)
  }
  start
}
root <- if (length(script)) find_root(dirname(normalizePath(script))) else getwd()
if (!file.exists(file.path(root, "DESCRIPTION"))) root <- getwd()

suppressWarnings(require("wqcomply", quietly = TRUE))
if (!exists("wq_grade")) {
  src <- file.path(root, "R")
  if (!dir.exists(src)) stop("run from the package root, or install the package first")
  for (f in list.files(src, pattern = "\\.R$", full.names = TRUE)) source(f, encoding = "UTF-8")
}

argv <- commandArgs(trailingOnly = TRUE)
demo <- "--demo" %in% argv
argv <- setdiff(argv, "--demo")

pick <- function(...) {
  for (p in c(...)) if (file.exists(p)) return(p)
  NA_character_
}
path <- if (length(argv)) argv[1] else if (demo)
  pick(file.path(root, "inst/extdata/demo_gb3838.csv")) else
  pick(file.path(root, "data-raw/national_20261109.csv"),
       file.path(root, "inst/extdata/demo_gb3838.csv"))
if (is.na(path)) stop("no input file found; pass one as the first argument")

national <- !grepl("demo_", path)
cat("input:", path, "\n")
cat("mode :", if (national) "national record" else "anonymous sample", "\n\n")

# ---- read and type --------------------------------------------------------

raw <- read.csv(path, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM",
                check.names = FALSE)
d <- wq_read(path, map = "GB3838", fileEncoding = "UTF-8-BOM", check.names = FALSE)

if (national) {
  site_name <- as.character(raw[["\u65ad\u9762\u540d\u79f0"]])
  chlorophyll <- suppressWarnings(as.numeric(raw[["\u53f6\u7eff\u7d20a"]]))
  algae <- suppressWarnings(as.numeric(raw[["\u85fb\u5bc6\u5ea6"]]))
  published <- suppressWarnings(as.integer(raw[["\u6c34\u8d28\u7c7b\u522b"]]))
} else {
  site_name <- as.character(raw[["site"]])
  chlorophyll <- NULL
  algae <- NULL
  published <- suppressWarnings(as.integer(raw[["official_class"]]))
}

ty <- wq_type(site_name, chlorophyll, algae, evidence = TRUE)
cat("water-body typing\n")
cat(sprintf("  lake/reservoir sites: %d of %d (%.2f%%)\n",
            sum(ty$type == "lake"), nrow(ty), 100 * mean(ty$type == "lake")))
cat(sprintf("  found by name only:   %d\n", sum(ty$by_name & !ty$by_proxy)))
cat(sprintf("  found by proxy only:  %d\n", sum(!ty$by_name & ty$by_proxy)))
cat(sprintf("  found by both:        %d\n", sum(ty$by_name & ty$by_proxy)))
cat(sprintf("  a name-only rule would have missed %d of %d lake sites (%.1f%%)\n",
            sum(!ty$by_name & ty$by_proxy), sum(ty$type == "lake"),
            100 * sum(!ty$by_name & ty$by_proxy) / sum(ty$type == "lake")))
cat(sprintf("  a proxy-only rule would have missed %d of %d lake sites (%.1f%%)\n",
            sum(ty$by_name & !ty$by_proxy), sum(ty$type == "lake"),
            100 * sum(ty$by_name & !ty$by_proxy) / sum(ty$type == "lake")))
d$water_type <- ty$type

g <- wq_grade(d, water_type = "water_type")

# ---- 1. what the record looks like ----------------------------------------

cat("\n=== 1. the record ===\n")
cat("records read:", nrow(g), "\n")
cat(sprintf("classifiable: %d (%.2f%%)\n", sum(!is.na(g$class_order)),
            100 * mean(!is.na(g$class_order))))
cat(sprintf("complete (all required parameters present): %d (%.2f%%)\n",
            sum(g$complete), 100 * mean(g$complete)))
cat("\nmissing rate per required parameter:\n")
for (p in c("pH", "DO", "CODMn", "NH3N", "TP")) {
  if (!p %in% names(g)) next
  cat(sprintf("  %-6s %5.2f%%\n", p, 100 * mean(is.na(g[[p]]))))
}
cat("\nclass distribution as assigned:\n")
print(table(g$class_label, useNA = "ifany"))

# ---- 2. agreement with the published class --------------------------------

agree <- NA_real_
if (any(!is.na(published))) {
  keep <- !is.na(published) & !is.na(g$class_order)
  agree <- mean(published[keep] == g$class_order[keep])
  cat("\n=== 2. agreement with the published class ===\n")
  cat("compared:", sum(keep), "of", nrow(g), "\n")
  cat(sprintf("exact agreement: %.2f%% (%d/%d)\n", 100 * agree,
              sum(published[keep] == g$class_order[keep]), sum(keep)))
  cat(sprintf("within one class: %.2f%%\n",
              100 * mean(abs(published[keep] - g$class_order[keep]) <= 1)))
  cat("assessed looser than published:", sum(published[keep] > g$class_order[keep]), "\n")
  cat("assessed stricter than published:", sum(published[keep] < g$class_order[keep]), "\n")
  cat("\nconfusion matrix (rows published, columns assigned):\n")
  print(table(published = published[keep], assigned = g$class_order[keep]))
}

# ---- 3. drop one parameter ------------------------------------------------

cat("\n=== 3. dropping one required parameter ===\n")
drop_res <- do.call(rbind, lapply(c("DO", "CODMn", "NH3N", "TP", "pH"), function(p) {
  if (!p %in% names(g)) return(NULL)
  r <- wq_diagnose(d, water_type = "water_type", drop = p)
  data.frame(parameter = p,
             shifted = r$shifted,
             share = round(100 * r$shifted / r$n, 2),
             median_steps = r$median_steps,
             max_steps = r$max_steps,
             direction = if (r$improved == r$shifted) "improves only" else "mixed",
             stringsAsFactors = FALSE)
}))
print(drop_res, row.names = FALSE)

# ---- 4. adding a parameter the rule excludes ------------------------------

cat("\n=== 4. adding total nitrogen, which the rule excludes ===\n")
rt <- wq_diagnose(d, water_type = "water_type", drop = "TN", include_unlisted = TRUE)
cat(sprintf("shifted %d of %d (%.2f%%); %d worse, %d better; mean %+.2f class, max %d class\n",
            rt$shifted, rt$n, 100 * rt$shifted / rt$n,
            rt$worsened, rt$improved, -rt$mean_steps, rt$max_steps))
cat("step distribution (negative = a worse class was assigned):\n")
print(rt$steps, row.names = FALSE)

# ---- 5. where the compliance line is drawn --------------------------------

cat("\n=== 5. the compliance line ===\n")
cc <- wq_compliance_curve(g)
print(cc, row.names = FALSE)
cat(sprintf("\ncompliant share runs from %.2f%% to %.2f%% across the five lines\n",
            100 * cc$rate[1], 100 * cc$rate[nrow(cc)]))

# ---- 6. two regulatory frameworks -----------------------------------------

cat("\n=== 6. the same water under two frameworks ===\n")
cp <- wq_compare(d, c("GB3838", "EPA_CMC"), water_type = "water_type",
                 lines = c(GB3838 = 3L, EPA_CMC = 1L))
print(cp$compliance[, c("standard", "line", "line_label", "n", "n_compliant", "rate")],
      row.names = FALSE)
cat("\nshare of records where the two frameworks disagree about compliance:\n")
print(round(cp$disagreement, 3))

# ---- 7. the typing assumption --------------------------------------------

cat("\n=== 7. the typing assumption ===\n")
d_all_river <- d; d_all_river$water_type <- "river"
d_all_lake <- d; d_all_lake$water_type <- "lake"
g_r <- wq_grade(d_all_river, water_type = "water_type")
g_l <- wq_grade(d_all_lake, water_type = "water_type")
cat(sprintf("class III or better: %.2f%% (typed) | %.2f%% (all river) | %.2f%% (all lake)\n",
            100 * wq_compliance(g, 3)$rate,
            100 * wq_compliance(g_r, 3)$rate,
            100 * wq_compliance(g_l, 3)$rate))
typing_moves <- 100 * mean(g_r$class_order != g_l$class_order, na.rm = TRUE)
cat(sprintf("records whose class differs between the two assumptions: %d of %d (%.2f%%)\n",
            sum(g_r$class_order != g_l$class_order, na.rm = TRUE),
            sum(!is.na(g_r$class_order) | !is.na(g_l$class_order)),
            typing_moves))

# ---- 8. which parameter decides the class --------------------------------

cat("\n=== 8. which parameter decides the class ===\n")
sens <- wq_sensitivity(d, water_type = "water_type")
print(sens, row.names = FALSE)

# ---- 9. everything in one block, for quoting -----------------------------

cat("\n=== 9. summary ===\n")
summ <- c(
  records = nrow(g),
  classifiable = sum(!is.na(g$class_order)),
  complete_pct = round(100 * mean(g$complete), 2),
  lake_sites = sum(d$water_type == "lake"),
  lake_name_only = sum(ty$by_name & !ty$by_proxy),
  agreement_pct = round(100 * agree, 2),
  drop_TP_pct = drop_res$share[drop_res$parameter == "TP"],
  drop_DO_pct = drop_res$share[drop_res$parameter == "DO"],
  sum_compliance_min_pct = round(100 * cc$rate[1], 2),
  sum_compliance_max_pct = round(100 * cc$rate[nrow(cc)], 2),
  cross_standard_pct = round(100 * cp$disagreement[1, 2], 2),
  typing_moves_pct = round(typing_moves, 2)
)
print(summ)

out <- file.path(root, "results")
if (dir.exists(out)) {
  # the five decision rules compared in figure 3, exported so that the figure
  # is drawn from these numbers rather than recomputing them
  rules <- data.frame(
    label = c("GB3838 class III, water body typed",
              "GB3838 class III, every site a river",
              "GB3838 class III, every site a lake",
              "EPA CMC criterion met",
              "GB3838 class IV, water body typed"),
    rate = c(wq_compliance(g, 3)$rate, wq_compliance(g_r, 3)$rate,
             wq_compliance(g_l, 3)$rate,
             cp$compliance$rate[cp$compliance$standard == "EPA_CMC"],
             wq_compliance(g, 4)$rate),
    stringsAsFactors = FALSE
  )
  write.csv(drop_res, file.path(out, "drop_one.csv"), row.names = FALSE)
  write.csv(cc, file.path(out, "compliance_curve.csv"), row.names = FALSE)
  write.csv(cp$compliance, file.path(out, "cross_standard.csv"), row.names = FALSE)
  write.csv(sens, file.path(out, "sensitivity.csv"), row.names = FALSE)
  write.csv(rules, file.path(out, "rules.csv"), row.names = FALSE)
  write.csv(t(as.data.frame(summ)), file.path(out, "summary.csv"), row.names = FALSE)
  cat("\nwrote csv files to", out, "\n")
  print(rules, row.names = FALSE)
}

cat("\ndone\n")
