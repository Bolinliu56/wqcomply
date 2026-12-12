# make_figures.R - the three figures in the manuscript, from the same data
#
# Usage, from the package root:
#   Rscript inst/benchmark/make_figures.R
#
# Reads data-raw/national_20261109.csv if present, otherwise the shipped
# sample. Writes vector PDFs (what the journal wants for line art) and 300-dpi
# PNGs (for reading on screen) into figures/.
#
# The figures are drawn in base R on purpose: the package has no dependencies,
# and a figure script that needs ggplot2 would be one more thing that can break
# between submission and revision.

root <- getwd()
if (!file.exists(file.path(root, "DESCRIPTION"))) stop("run from the package root")

suppressWarnings(require("wqcomply", quietly = TRUE))
if (!exists("wq_grade")) {
  for (f in list.files(file.path(root, "R"), pattern = "\\.R$", full.names = TRUE)) {
    source(f, encoding = "UTF-8")
  }
}

path <- file.path(root, "data-raw/national_20261109.csv")
if (!file.exists(path)) path <- file.path(root, "inst/extdata/demo_gb3838.csv")
national <- !grepl("demo_", path)
cat("input:", path, "\n")

outdir <- file.path(root, "figures")
dir.create(outdir, showWarnings = FALSE)

raw <- read.csv(path, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM",
                check.names = FALSE)
d <- wq_read(path, map = "GB3838", fileEncoding = "UTF-8-BOM", check.names = FALSE)

if (national) {
  site_name <- as.character(raw[["\u65ad\u9762\u540d\u79f0"]])
  chlorophyll <- suppressWarnings(as.numeric(raw[["\u53f6\u7eff\u7d20a"]]))
  algae <- suppressWarnings(as.numeric(raw[["\u85fb\u5bc6\u5ea6"]]))
} else {
  site_name <- as.character(raw[["site"]])
  chlorophyll <- NULL
  algae <- NULL
}
d$water_type <- wq_type(site_name, chlorophyll, algae)
g <- wq_grade(d, water_type = "water_type")

open_device <- function(file, w_mm = 170, h_mm = 110) {
  pdf(file, width = w_mm / 25.4, height = h_mm / 25.4, useDingbats = FALSE)
}
save_png <- function(name, w_mm, h_mm, expr) {
  png(file.path(outdir, paste0(name, ".png")),
      width = w_mm / 25.4 * 300, height = h_mm / 25.4 * 300, res = 300)
  expr()
  dev.off()
}

grey_bar <- "grey75"
accent <- "grey25"

# ---- figure 1: the compliance curve --------------------------------------
# A single headline number is a point on this curve; the curve is the object.

cc <- wq_compliance_curve(g)

draw_fig1 <- function() {
  par(mar = c(4.2, 4.4, 2.2, 1.2), las = 1, tcl = -0.3, mgp = c(2.6, 0.6, 0))
  plot(cc$line, 100 * cc$rate, type = "b", pch = 19, cex = 1.1,
       xlab = "compliance line (worst class still counted as compliant)",
       ylab = "records compliant (%)",
       ylim = c(0, 100), xlim = c(0.8, 5.2), axes = FALSE,
       main = "")
  axis(1, at = cc$line, labels = paste0(cc$class_label, "\n(", cc$line, ")"))
  axis(2, at = seq(0, 100, 20))
  box(bty = "l")
  abline(h = seq(0, 100, 20), col = "grey90", lwd = 0.8)
  lines(cc$line, 100 * cc$rate, pch = 19, type = "b", lwd = 1.8)
  text(cc$line, 100 * cc$rate, sprintf("%.1f", 100 * cc$rate),
       pos = 4, cex = 0.75, offset = 0.6, xpd = NA)
  mtext(sprintf("%d records; %.1f%% to %.1f%% depending only on the line",
                nrow(g), 100 * cc$rate[1], 100 * cc$rate[nrow(cc)]),
        side = 3, line = 0.4, cex = 0.78, adj = 0)
}

open_device(file.path(outdir, "fig1_compliance_curve.pdf"), 170, 105)
draw_fig1()
dev.off()
save_png("fig1_compliance_curve", 170, 105, draw_fig1)

# ---- figure 2: what one missing parameter costs --------------------------

drop_res <- do.call(rbind, lapply(c("TP", "CODMn", "DO", "NH3N", "pH"), function(p) {
  r <- wq_diagnose(d, water_type = "water_type", drop = p)
  data.frame(parameter = p, share = 100 * r$shifted / r$n, max_steps = r$max_steps)
}))
drop_res <- drop_res[order(drop_res$share), ]

draw_fig2 <- function() {
  par(mar = c(4.2, 4.6, 2.2, 3.4), las = 1, tcl = -0.3, mgp = c(2.6, 0.6, 0))
  bp <- barplot(drop_res$share, horiz = TRUE, names.arg = drop_res$parameter,
                xlim = c(0, max(drop_res$share) * 1.35), col = grey_bar,
                border = NA, xlab = "records whose class improves (%)",
                main = "")
  abline(v = seq(0, 30, 10), col = "white", lwd = 1.2)
  text(drop_res$share, bp, sprintf("%.1f%%", drop_res$share),
       pos = 4, cex = 0.78, xpd = NA)
  text(max(drop_res$share) * 1.18, bp,
       sprintf("up to %d class%s", drop_res$max_steps,
               ifelse(drop_res$max_steps > 1, "es", "")),
       cex = 0.72, col = accent, xpd = NA, adj = 0)
  mtext("each bar: the same water classified with that parameter removed",
        side = 3, line = 0.4, cex = 0.78, adj = 0)
}

open_device(file.path(outdir, "fig2_drop_one.pdf"), 170, 95)
draw_fig2()
dev.off()
save_png("fig2_drop_one", 170, 95, draw_fig2)

# ---- figure 3: the same water, five decision rules -----------------------
# One panel, five bars: every bar is defensible, and they disagree.

cp <- wq_compare(d, c("GB3838", "EPA_CMC"), water_type = "water_type",
                 lines = c(GB3838 = 3L, EPA_CMC = 1L))
d_r <- d; d_r$water_type <- "river"
d_l <- d; d_l$water_type <- "lake"
g_r <- wq_grade(d_r, water_type = "water_type")
g_l <- wq_grade(d_l, water_type = "water_type")

rules <- data.frame(
  label = c("GB 3838, class III,\ntyped water body",
            "GB 3838, class III,\nevery site a river",
            "GB 3838, class III,\nevery site a lake",
            "US EPA CMC,\ncriterion met",
            "GB 3838, class IV,\ntyped water body"),
  rate = 100 * c(wq_compliance(g, 3)$rate,
                 wq_compliance(g_r, 3)$rate,
                 wq_compliance(g_l, 3)$rate,
                 cp$compliance$rate[cp$compliance$standard == "EPA_CMC"],
                 wq_compliance(g, 4)$rate),
  stringsAsFactors = FALSE
)

draw_fig3 <- function() {
  par(mar = c(6.2, 4.6, 2.2, 1.2), las = 1, tcl = -0.3, mgp = c(2.6, 0.6, 0))
  bp <- barplot(rules$rate, names.arg = rules$label, col = grey_bar, border = NA,
                ylim = c(0, 100), ylab = "records compliant (%)", cex.names = 0.72)
  abline(h = seq(0, 100, 20), col = "white", lwd = 1.2)
  text(bp, rules$rate, sprintf("%.1f%%", rules$rate), pos = 3, cex = 0.8, xpd = NA)
  mtext(sprintf("same %d records, five defensible decision rules", nrow(g)),
        side = 3, line = 0.4, cex = 0.78, adj = 0)
}

open_device(file.path(outdir, "fig3_decision_rules.pdf"), 170, 115)
draw_fig3()
dev.off()
save_png("fig3_decision_rules", 170, 115, draw_fig3)

cat("\nwrote to", outdir, ":\n")
print(basename(list.files(outdir, pattern = "\\.(pdf|png)$")))
cat("\nfigure 3 bars:\n")
rules$label <- gsub("\n", " ", rules$label)
print(rules, row.names = FALSE)
