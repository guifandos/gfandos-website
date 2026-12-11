# Dispersal-kernel figure for the home page and research/dispersal.qmd.
#
# Draws the best-supported life-time average dispersal kernel of each European
# bird species as a survival curve: the proportion of individuals dispersing
# farther than a given distance. One thin line per species.
#
# The kernels are rebuilt from the fitted parameters of Table S13 (see
# design/tools/extract-kernels.R).
#
# Source: Fandos G, Talluto L, Fiedler W, Robinson RA, Thorup K, Zurell D
# (2023) Standardised empirical dispersal kernels emphasise the pervasiveness
# of long-distance dispersal in European birds. Journal of Animal Ecology
# 92:158-170. doi:10.1111/1365-2656.13838
# Data: Table S13 of doi:10.5281/zenodo.7191344 (CC BY 4.0), reduced to
# design/data/dispersal-kernels-jae2023.csv by design/tools/extract-kernels.R,
# which also documents how the parameters are read.
#
# Run from the repository root:  Rscript design/tools/make-kernel-figure.R
# Base graphics plus ragg; no other dependency.

set.seed(20261208)
suppressPackageStartupMessages({library(ragg); library(png)})

IN  <- "design/data/dispersal-kernels-jae2023.csv"
OUT <- "images/derived/dispersal-kernels-1400.webp"
OUT_PHONE <- "images/derived/dispersal-kernels-780.webp"
SIL <- "images/silhouettes/gyps-fulvus.png"
# Finch silhouette for the median species. PhyloPic has no Carduelis
# citrinella, so this is a congener standing in for it: Carduelis carduelis by
# Andy Wilson, PhyloPic image 4a4885cb-2ab5-432d-bed7-db7dc0445018, CC0 1.0
# (https://www.phylopic.org/images/4a4885cb-2ab5-432d-bed7-db7dc0445018).
SIL_FINCH <- "images/silhouettes/carduelis-carduelis-phylopic.png"
if (!file.exists(IN)) stop("run this from the repository root; ", IN, " not found")

d <- read.csv(IN)
# All 234 species are drawn.
message(nrow(d), " species drawn")

INK <- "#16252d"; SOFT <- "#4a616c"; TEAL <- "#0f5f58"; OCHRE <- "#b87309"

# Survival function of each fitted kernel. Gamma takes a shape and a RATE;
# Weibull a shape and a scale; the exponential a rate; the half-Cauchy a
# scale. See extract-kernels.R for how this was established.
surv <- function(x, f, p1, p2) switch(f,
  Exponential = pexp(x, rate = p1, lower.tail = FALSE),
  Gamma       = pgamma(x, shape = p1, rate = p2, lower.tail = FALSE),
  Weibull     = pweibull(x, shape = p1, scale = p2, lower.tail = FALSE),
  Hcauchy     = 1 - (2 / pi) * atan(x / p1),
  stop("unknown function: ", f))

# A silhouette PNG filled with one colour: its alpha channel is the mask,
# whatever colour the file itself was drawn in.
tint <- function(png, col) {
  a <- png[, , dim(png)[3]]
  rgb <- col2rgb(col) / 255
  array(c(rep(rgb[1], length(a)), rep(rgb[2], length(a)), rep(rgb[3], length(a)), a),
        dim = c(dim(a), 4))
}

# Draw a silhouette w x-units wide centred on (cx, cy), keeping its own
# proportions on whatever plot shape this is drawn into. Returns its
# half-height in y units, for placing a label under it.
put <- function(img, w, cx, cy) {
  ar <- dim(img)[1] / dim(img)[2]                # height / width
  u <- par("usr"); pin <- par("pin")
  hh <- w * ar / 2 * (diff(u[3:4]) / diff(u[1:2])) * (pin[1] / pin[2])
  rasterImage(img, cx - w/2, cy - hh, cx + w/2, cy + hh)
  hh
}

# Finch: smaller than the vulture, laid out like it (silhouette on top, name
# below), in the gap under the ochre curve and left of the teal one.
FINCH_W <- .40; FINCH_X <- -.25; FINCH_Y <- .50

xs   <- 10^seq(-1, 3.5, length.out = 300)
imed <- which.min(abs(d$median_km - median(d$median_km)))   # the median species

draw <- function() {
  par(mar = c(3.3, 3.9, .6, .6), bg = NA, family = "serif", cex = .9)
  plot(NA, xlim = c(-1, 3.5), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "")
  axis(1, at = log10(c(.1, 1, 10, 100, 1000)),
       labels = c("100 m", "1 km", "10 km", "100 km", "1000 km"),
       col = SOFT, col.axis = SOFT, lwd = .8, tck = -.015, mgp = c(2, .45, 0))
  axis(2, at = seq(0, 1, .25), labels = c("0", "", "50%", "", "100%"),
       col = SOFT, col.axis = SOFT, lwd = .8, tck = -.015, las = 1, mgp = c(2, .5, 0))
  mtext("dispersal distance", 1, line = 2, col = SOFT, cex = .9)
  mtext("individuals dispersing farther", 2, line = 2.6, col = SOFT, cex = .9)
  for (i in seq_len(nrow(d)))
    lines(log10(xs), surv(xs, d$fitted_function[i], d$parameter1[i], d$parameter2[i]),
          col = adjustcolor(TEAL, .18), lwd = .7)
  # Two curves are named, each with a silhouette in the colour of its line: the
  # median species in teal, as the reference, and the griffon vulture in ochre.
  # The vulture is a threshold of the author's own photograph of a bird in
  # flight. The finch is a PhyloPic drawing of a congener (Carduelis
  # carduelis), since there is none of C. citrinella; see SIL_FINCH above.
  lines(log10(xs), surv(xs, d$fitted_function[imed], d$parameter1[imed], d$parameter2[imed]),
        col = TEAL, lwd = 1.8)
  if (file.exists(SIL_FINCH)) {
    hf <- put(tint(readPNG(SIL_FINCH), TEAL), FINCH_W, FINCH_X, FINCH_Y)
    text(FINCH_X, FINCH_Y - hf - .045, d$species[imed], adj = .5, col = INK, font = 3, cex = .8)
  } else {
    text(log10(d$median_km[imed]) - .14, .40, d$species[imed],
         adj = 1, col = INK, font = 3, cex = .8)
  }

  ig <- which(d$species == "Gyps fulvus")
  if (length(ig) && file.exists(SIL)) {
    lines(log10(xs), surv(xs, d$fitted_function[ig], d$parameter1[ig], d$parameter2[ig]),
          col = OCHRE, lwd = 1.5)
    cx <- 2.46; cy <- .83                         # open space above the bundle
    hh <- put(tint(readPNG(SIL), OCHRE), .32, cx, cy)   # .32 x units (log10 km) wide
    text(cx, cy - hh - .045, "Gyps fulvus", adj = .5, col = INK, font = 3, cex = .8)
  }
}

# cwebp keeps the thin lines sharper than any R device writing webp directly.
cwebp <- Sys.which("cwebp")
if (!nzchar(cwebp)) cwebp <- "/opt/homebrew/bin/cwebp"
if (!file.exists(cwebp)) stop("cwebp not found; install it or write a PNG instead")

# The same drawing twice: wide for screens over 640 px, and a squarer copy for
# phones, where the wide one would shrink the labels below reading size.
render <- function(out, w, h, px) {
  tmp <- tempfile(fileext = ".png")
  agg_png(tmp, width = w, height = h, res = 200, background = "#eceff1")
  draw(); invisible(dev.off())
  small <- tempfile(fileext = ".png")
  system2("sips", c("-Z", px, tmp, "--out", small), stdout = FALSE, stderr = FALSE)
  system2(cwebp, c("-q", "88", shQuote(small), "-o", shQuote(out)), stdout = FALSE, stderr = FALSE)
  message("wrote ", out, " (", round(file.size(out) / 1024), " kB)")
}
render(OUT, 2200, 960, 1400)
render(OUT_PHONE, 1200, 1000, 780)
