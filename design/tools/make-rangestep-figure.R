# The RANGESTEP concept figure: the proposal's own figure, redrawn so that
# everything on it can be published.
#
# The figure in the submitted proposal (RANGESTEP_figure.pptx, slide 10; Figure
# 1 of MemoriaCT-RANGESTEP-2025) mixes the author's own panels with pictures
# taken from the web. This script keeps the first and replaces the second:
#
#   kept, the author's own (PowerPoint and ggplot), cropped as on the slide by
#   design/sources/rangestep-figure/prep-panels.sh: the UAV and plot grid, the
#   Iberian maps of regional occupancy, movement, seasonal dynamics, range
#   dynamics and policy tools;
#   replaced by PhyloPic silhouettes in the public domain (CC0): the little
#   bustard and the pin-tailed sandgrouse (see design/sources/rangestep-figure/
#   README.md for authors and URLs);
#   replaced by drawings made here: the GPS pins, the phone, the binoculars,
#   the fields and the solar panels, and the dispersal kernels;
#   replaced by plain text: the eBird and RangeShiftR logos, so no mark is
#   used and no endorsement implied;
#   redrawn as schematics, because design/BRIEF.md 12.1 does not allow a
#   figure that looks like a result: the calibration map (now real geography
#   with simulated presences, labelled "simulated", from lib-iberia.R) and the
#   forecast (now a line, a band and three scenarios, with no numbers).
#
# The arrangement and the labels are the proposal's. Two layouts: the
# proposal's three rows for the desktop column, and one column for a phone.
#
# Fonts: Georgia and Helvetica Neue, the fallbacks lattice.scss declares after
# Literata and Familjen Grotesk (see design/PENDIENTE.md 3septies).
#
# Usage: Rscript design/tools/make-rangestep-figure.R

suppressPackageStartupMessages({
  library(ragg)
  library(png)
})
source("design/tools/lib-iberia.R")

OUT_WIDE   <- "images/derived/rangestep-figure-1848.webp"
OUT_NARROW <- "images/derived/rangestep-figure-780.webp"
SRC <- "design/sources/rangestep-figure"
SEED <- 20261210

# The site's palette (styles/lattice.scss) and one muted hue per work package,
# as in the proposal's colour coding but desaturated.
INK   <- "#16252d"; SOFT <- "#4a616c"; RULE <- "#ccd6da"; PAPER <- "#f7f8f8"
WP3C  <- "#2f5f7a"   # movement
WP1C  <- "#4a7c59"   # demography
WP2C  <- "#8c5a73"   # regional dynamics
WP4C  <- "#b56a05"   # the model
CALC  <- "#6b7a80"   # calibration
OUTC  <- "#0f5f58"   # what comes out
SERIF <- "Georgia"; SANS <- "Helvetica Neue"

# --- pictures ------------------------------------------------------------------
# The author's panels have white backgrounds; white is made transparent with a
# short ramp so the edges stay soft and nothing shows as a patch on the tint.
read_panel <- function(name) {
  p <- readPNG(file.path(SRC, "panels", paste0(name, ".png")))
  if (dim(p)[3] == 3) p <- array(c(p, rep(1, prod(dim(p)[1:2]))), c(dim(p)[1:2], 4))
  wht <- pmin(p[, , 1], p[, , 2], p[, , 3])
  p[, , 4] <- p[, , 4] * pmin(pmax((1 - wht) / .05, 0), 1)
  p
}
# A PhyloPic silhouette (grey and alpha) in one colour.
read_silhouette <- function(file, col) {
  p <- readPNG(file.path(SRC, file))
  a <- if (dim(p)[3] == 2) p[, , 2] else p[, , 4]
  rgb <- col2rgb(col) / 255
  array(c(rep(rgb[1], length(a)), rep(rgb[2], length(a)), rep(rgb[3], length(a)), a),
        c(dim(a), 4))
}
# Fit a picture inside a box, centred, keeping its proportions.
place <- function(img, x0, y0, x1, y1, hjust = .5, vjust = .5) {
  ar <- dim(img)[1] / dim(img)[2]
  w <- x1 - x0; h <- y1 - y0
  if (h / w > ar) h <- w * ar else w <- h / ar
  xa <- x0 + (x1 - x0 - w) * hjust; ya <- y0 + (y1 - y0 - h) * vjust
  rasterImage(img, xa, ya, xa + w, ya + h, interpolate = TRUE)
  invisible(c(xa, ya, xa + w, ya + h))
}
PAN <- sapply(c("drone", "occupancy", "movement", "seasonal", "range", "policy"),
              read_panel, simplify = FALSE)
BUSTARD <- read_silhouette("tetrax_tetrax.png", INK)
SANDGROUSE <- read_silhouette("pterocles_alchata.png", INK)

# Calibration: real coast and relief, presences simulated on a 0.1 degree grid.
geo <- iberia_setup(res = 0.1)
psi <- iberia_sim(geo, SEED, intercept = -1.6)
set.seed(SEED + 1)
pres <- matrix(psi > .45 & runif(length(psi)) < psi, nrow(psi)) & geo$in_ib
ib_col <- matrix(col2rgb("#eef1f2") / 255, length(psi), 3, byrow = TRUE)
ib_col[which(pres), ] <- matrix(col2rgb(OUTC) / 255, sum(pres), 3, byrow = TRUE)
CAL_IMG <- iberia_image(geo, ib_col, sea = NA, relief = .15)

# --- drawing helpers -----------------------------------------------------------
canvas <- function(file, W, H) {
  agg_png(file, width = W, height = H, res = 72, background = PAPER)
  par(mar = rep(0, 4))
  plot(NA, xlim = c(0, W), ylim = c(0, H), xaxs = "i", yaxs = "i",
       axes = FALSE, xlab = "", ylab = "")
}
# A box: a faint wash of its own hue, a hairline of it and a heavier top rule.
box <- function(b, col, wash = .06) {
  rect(b[1], b[2], b[3], b[4], col = adjustcolor(col, wash), border = adjustcolor(col, .45), lwd = 1.2)
  rect(b[1], b[4] - 4, b[3], b[4], col = col, border = NA)
}
label <- function(x, y, s, cex, col = INK, family = SERIF, adj = c(0, .5), font = 1, ...)
  text(x, y, s, cex = cex, col = col, family = family, adj = adj, font = font, ...)
arrow <- function(p0, d0, p1, d1, col = INK, lwd = 3, head = 18, k = NULL) {
  if (is.null(k)) k <- sqrt(sum((p1 - p0)^2)) * .45
  t <- seq(0, 1, length.out = 100)
  bz <- cbind((1 - t)^3, 3 * (1 - t)^2 * t, 3 * (1 - t) * t^2, t^3)
  x <- drop(bz %*% c(p0[1], p0[1] + d0[1] * k, p1[1] - d1[1] * k, p1[1]))
  y <- drop(bz %*% c(p0[2], p0[2] + d0[2] * k, p1[2] - d1[2] * k, p1[2]))
  j <- max(which(sqrt((x - p1[1])^2 + (y - p1[2])^2) > head * .7))
  lines(x[1:j], y[1:j], col = col, lwd = lwd, lend = 1)
  a <- atan2(d1[2], d1[1])
  polygon(p1[1] + head * c(0, cos(a + pi - .4), cos(a + pi + .4)),
          p1[2] + head * c(0, sin(a + pi - .4), sin(a + pi + .4)), col = col, border = NA)
}
# Straight segments with an arrowhead on the last one.
elbow <- function(x, y, col, lwd = 3, head = 18) {
  n <- length(x)
  a <- atan2(y[n] - y[n - 1], x[n] - x[n - 1])
  lines(c(x[-n], x[n] - head * .7 * cos(a)), c(y[-n], y[n] - head * .7 * sin(a)),
        col = col, lwd = lwd, lend = 1, ljoin = 1)
  polygon(x[n] + head * c(0, cos(a + pi - .4), cos(a + pi + .4)),
          y[n] + head * c(0, sin(a + pi - .4), sin(a + pi + .4)), col = col, border = NA)
}

# Small drawings that replace the web icons: a map pin, a phone, binoculars,
# fields running to the horizon and a row of solar panels. s is the height.
pin <- function(x, y, s, col) {       # (x, y) is the point
  r <- s * .34; cy <- y + s - r
  th <- seq(-.25 * pi, 1.25 * pi, length.out = 40)
  polygon(c(x, x + r * cos(th), x), c(y, cy + r * sin(th), y), col = col, border = NA)
  symbols(x, cy, circles = r * .42, inches = FALSE, add = TRUE, bg = "#ffffff", fg = NA)
}
phone <- function(x, y, s, col) {     # lower-left corner
  w <- s * .55
  rect(x, y, x + w, y + s, col = col, border = NA)
  rect(x + w * .12, y + s * .16, x + w * .88, y + s * .86, col = "#ffffff", border = NA)
  symbols(x + w / 2, y + s * .08, circles = s * .035, inches = FALSE, add = TRUE, bg = "#ffffff", fg = NA)
}
binoculars <- function(x, y, s, col) {
  r <- s * .27
  for (cx in c(x + s * .27, x + s * .73)) {
    rect(cx - r * .62, y + r, cx + r * .62, y + s * .86, col = col, border = NA)
    symbols(cx, y + r, circles = r, inches = FALSE, add = TRUE, bg = col, fg = NA)
    symbols(cx, y + r, circles = r * .55, inches = FALSE, add = TRUE, bg = "#ffffff", fg = NA)
  }
  rect(x + s * .40, y + s * .50, x + s * .60, y + s * .70, col = col, border = NA)
}
fields <- function(x, y, w, h, col) {
  hy <- y + h * .80
  segments(x, hy, x + w, hy, col = col, lwd = 2)
  vx <- x + w * .5
  for (u in seq(-1, 1, length.out = 9))
    segments(vx + u * w * .10, hy, vx + u * w * .48, y, col = col, lwd = 3, lend = 1)
  for (k in 0:2) {
    tx <- x + w * (.74 + k * .08)
    segments(tx, hy, tx, y + h * .90, col = col, lwd = 2)
    symbols(tx, y + h * .95, circles = w * .03, inches = FALSE, add = TRUE, bg = col, fg = NA)
  }
}
solar <- function(x, y, w, h, col) {
  for (k in 0:3) {
    px <- x + k * w * .25; py <- y + h * (.05 + k * .10); pw <- w * .22; ph <- h * .45
    segments(px + pw * .5, py, px + pw * .5, py + ph * .6, col = col, lwd = 2)
    polygon(c(px, px + pw, px + pw * 1.12, px + pw * .12),
            c(py + ph * .5, py + ph * .5, py + ph * 1.1, py + ph * 1.1), col = col, border = NA)
    for (u in c(.37, .62, .87))
      segments(px + pw * u, py + ph * .5, px + pw * (u + .12), py + ph * 1.1, col = "#ffffff", lwd = 1)
  }
}
# Three dispersal kernels, drawn: shape only, no axis values.
kernels <- function(x0, y0, x1, y1) {
  w <- x1 - x0; h <- y1 - y0
  segments(x0, y0, x0, y1, col = SOFT, lwd = 1.5); segments(x0, y0, x1, y0, col = SOFT, lwd = 1.5)
  d <- seq(0, 1, length.out = 200)
  sh <- list(c(2.0, 14), c(3.0, 9), c(4.0, 6.5))
  cols <- c("#a9bfcc", "#6f93a8", WP3C)
  ys <- sapply(sh, function(p) dgamma(d, p[1], p[2]))
  ys <- ys / max(ys)
  for (k in 1:3) lines(x0 + d * w, y0 + ys[, k] * h * .92, col = cols[k], lwd = 3)
}
# A GPS track with pins and the sandgrouse over it.
track <- function(x0, y0, x1, y1) {
  w <- x1 - x0; h <- y1 - y0
  u <- seq(0, 1, length.out = 120)
  tx <- x0 + w * (.08 + .80 * u)
  ty <- y0 + h * (.10 + .42 * u + .12 * sin(u * 2 * pi))
  lines(tx, ty, col = adjustcolor(WP3C, .7), lwd = 4)
  for (k in c(1, 42, 82, 120)) pin(tx[k], ty[k], h * .19, WP3C)
  place(SANDGROUSE, x0 + w * .05, y0 + h * .66, x1, y1, hjust = .6)
}
# Forecast, as a schematic: a past with its band, today, three scenarios.
forecast <- function(x0, y0, x1, y1, cex) {
  w <- x1 - x0; h <- y1 - y0
  segments(x0, y0, x0, y1, col = SOFT, lwd = 1.5); segments(x0, y0, x1, y0, col = SOFT, lwd = 1.5)
  u <- seq(0, .6, length.out = 60)
  m <- .70 - .45 * u + .05 * sin(u * 30) + .03 * sin(u * 71)
  polygon(x0 + w * c(u, rev(u)), y0 + h * c(m + .10, rev(m - .10)),
          col = adjustcolor(SOFT, .18), border = NA)
  lines(x0 + w * u, y0 + h * m, col = SOFT, lwd = 3)
  segments(x0 + w * .6, y0, x0 + w * .6, y1, col = SOFT, lwd = 1.5, lty = 2)
  v <- seq(0, .38, length.out = 30); m0 <- tail(m, 1)
  for (k in 1:3) {
    s <- c(.55, 0, -.45)[k]; col <- c("#7fb3ab", "#3f8f84", OUTC)[k]
    mm <- m0 + s * v; sp <- .03 + .30 * v
    polygon(x0 + w * c(.6 + v, rev(.6 + v)), y0 + h * pmin(pmax(c(mm + sp, rev(mm - sp)), 0), 1),
            col = adjustcolor(col, .16), border = NA)
    lines(x0 + w * (.6 + v), y0 + h * mm, col = col, lwd = 3)
  }
  label(x0 - 14, y0 + h / 2, "abundance", cex, SOFT, srt = 90, adj = c(.5, 0))
  label(x0 + w / 2, y0 - 22, "time", cex, SOFT, adj = c(.5, .5))
}

# --- the boxes -------------------------------------------------------------------
# Each takes its rectangle b = c(x0, y0, x1, y1) and the type size s.
tag <- function(b, s, wp, col, sym = NULL) {
  label(b[1] + 22, b[4] - 36, wp, s * 1.15, col, SANS, font = 2)
  if (!is.null(sym)) label(b[3] - 22, b[4] - 36, sym, s * 1.15, col, SERIF, adj = c(1, .5), font = 3)
}
wp3_box <- function(b, s) {
  box(b, WP3C); tag(b, s, "WP3", WP3C, "δ")
  w <- b[3] - b[1]
  kernels(b[1] + 30, b[2] + 90, b[1] + w * .46, b[4] - 120)
  track(b[1] + w * .50, b[2] + 80, b[3] - 20, b[4] - 70)
  label(b[1] + 22, b[2] + 40, "GPS tracks, read as dispersal kernels", s, SOFT)
}
wp1_box <- function(b, s) {
  box(b, WP1C); tag(b, s, "WP1", WP1C, "K(s)")
  w <- b[3] - b[1]
  place(BUSTARD, b[1] + 30, b[2] + 80, b[1] + w * .34, b[4] - 70)
  place(PAN$drone, b[1] + w * .38, b[2] + 90, b[3] - 24, b[4] - 80)
  label(b[1] + 22, b[2] + 40, "UAV microstructure, read as carrying capacity", s, SOFT)
}
wp2_box <- function(b, s) {
  box(b, WP2C); tag(b, s, "WP2", WP2C, "ψ, γ/ε")
  w <- b[3] - b[1]; sub_h <- s * 50
  m <- place(PAN$occupancy, b[1] + 30, b[2] + sub_h + 30, b[3] - 30, b[4] - 70)
  # survey points on the map: a few dots, schematic
  set.seed(SEED + 2)
  dx <- m[1] + (m[3] - m[1]) * c(.40, .55, .68, .50, .35, .62, .78)
  dy <- m[2] + (m[4] - m[2]) * c(.62, .70, .55, .40, .30, .25, .72)
  symbols(dx, dy, circles = rep(s * 4.5, 7), inches = FALSE, add = TRUE, bg = adjustcolor(INK, .75), fg = NA)
  sb <- list(c(b[1], b[2], b[1] + w * .5 - 6, b[2] + sub_h), c(b[1] + w * .5 + 6, b[2], b[3], b[2] + sub_h))
  for (k in 1:2) rect(sb[[k]][1], sb[[k]][2], sb[[k]][3], sb[[k]][4],
                      col = adjustcolor(WP2C, .16), border = NA)
  gh <- sub_h * .62
  phone(sb[[1]][1] + 20, b[2] + (sub_h - gh) / 2, gh, WP2C)
  label(sb[[1]][1] + 20 + gh * .55 + 18, b[2] + sub_h / 2, "eBird", s * 1.1, INK, SANS, font = 2)
  binoculars(sb[[2]][1] + 18, b[2] + (sub_h - gh) / 2, gh, WP2C)
  label(sb[[2]][1] + 18 + gh + 14, b[2] + sub_h / 2 + s * 7.5, "Structured", s * .95, INK, SANS, font = 2)
  label(sb[[2]][1] + 18 + gh + 14, b[2] + sub_h / 2 - s * 7.5, "surveys", s * .95, INK, SANS, font = 2)
  invisible(sb)
}
wp4_box <- function(b, s, stack = FALSE) {
  box(b, WP4C); tag(b, s, "WP4", WP4C)
  w <- b[3] - b[1]
  if (!stack) {
    mw <- w * .36
    place(PAN$movement, b[1] + 24, b[2] + 70, b[1] + 24 + mw, b[4] - 70)
    place(PAN$seasonal, b[3] - 24 - mw, b[2] + 70, b[3] - 24, b[4] - 70)
    label(b[1] + 24 + mw / 2, b[2] + 40, "Movement", s, INK, adj = c(.5, .5))
    label(b[3] - 24 - mw / 2, b[2] + 40, "Regional seasonal dynamics", s, INK, adj = c(.5, .5))
    cx <- (b[1] + b[3]) / 2; cy <- (b[2] + b[4]) / 2 + 20
  } else {
    mw <- (w - 72) / 2; top <- b[4] - 70; mh <- mw * .78
    place(PAN$movement, b[1] + 24, top - mh, b[1] + 24 + mw, top)
    place(PAN$seasonal, b[3] - 24 - mw, top - mh, b[3] - 24, top)
    label(b[1] + 24 + mw / 2, top - mh - 30, "Movement", s, INK, adj = c(.5, .5))
    label(b[3] - 24 - mw / 2, top - mh - 30, "Seasonal dynamics", s, INK, adj = c(.5, .5))
    cx <- (b[1] + b[3]) / 2; cy <- b[2] + 110
  }
  label(cx, cy + s * 20, "RangeShiftR", s * 1.35, WP4C, SANS, adj = c(.5, .5), font = 2)
  label(cx, cy - s * 8, "individual-based model", s, SOFT, adj = c(.5, .5))
  label(cx, cy - s * 30, "habitat quality and K(x)", s, SOFT, adj = c(.5, .5))
}
cal_box <- function(b, s) {
  box(b, CALC)
  label(b[1] + 22, b[4] - 36, "Calibration and validation", s * 1.15, INK, SERIF)
  label(b[1] + 22, b[4] - 72, "against structured surveys", s, SOFT, SERIF)
  w <- b[3] - b[1]
  mw <- min(w - 60, (b[4] - b[2] - 150) / geo$aspect)
  x0 <- b[1] + (w - mw) / 2
  iberia_draw(geo, CAL_IMG, x0, b[2] + 52, mw, line = SOFT, frame = NA)
  label(b[1] + 22, b[2] + 30, "presences, simulated", s, SOFT, font = 3)
}
out_box <- function(b, s, stack = FALSE) {
  box(b, OUTC)
  label(b[1] + 22, b[4] - 36, "Outcomes", s * 1.15, OUTC, SANS, font = 2)
  heads <- c("Range dynamics", "Forecasting", "Policy tools")
  if (!stack) {                         # three side by side
    w <- (b[3] - b[1] - 48) / 3
    cells <- lapply(1:3, function(k) c(b[1] + 24 + (k - 1) * w, b[2] + 30, b[1] + 24 + k * w, b[4] - 70))
  } else {                              # three one under another
    h <- (b[4] - 70 - b[2] - 20) / 3
    cells <- lapply(1:3, function(k) c(b[1] + 24, b[4] - 70 - k * h, b[3] - 24, b[4] - 70 - (k - 1) * h))
  }
  for (k in 1:3) {
    x0 <- cells[[k]][1]; x1 <- cells[[k]][3]; w <- x1 - x0
    label((x0 + x1) / 2, cells[[k]][4] - 16, heads[k], s * 1.05, INK, adj = c(.5, .5))
    p0 <- cells[[k]][2] + if (stack) 50 else 10; p1 <- cells[[k]][4] - 50
    if (k == 1) {
      for (j in 2:0) {
        off <- j * (p1 - p0) * .09
        place(PAN$range, x0 + off, p0 + 40 - off * .5, x1 - w * .2 + off, p1 - off * .5)
      }
      arrow(c(x0 + w * .22, p0 + 34), c(1, -.35), c(x0 + w * .50, p0 + 4), c(1, -.35), SOFT, 2, 14)
      label(x0 + w * .53, p0 + 2, "years", s, SOFT, adj = c(0, .5), font = 3)
    } else if (k == 2) {
      forecast(x0 + w * .16, p0 + 40, x1 - w * .08, p1 - 10, s)
    } else {
      place(PAN$policy, x0, p0, x0 + w * .66, p1)
      fields(x0 + w * .70, (p0 + p1) / 2 + 12, w * .28, (p1 - p0) * .32, SOFT)
      solar(x0 + w * .70, p0 + 16, w * .27, (p1 - p0) * .34, SOFT)
    }
  }
}
webp <- function(png, out) {
  ok <- system2("cwebp", c("-q", "90", "-quiet", shQuote(png), "-o", shQuote(out)))
  if (ok != 0) stop("cwebp failed for ", out)
  cat(sprintf("%s, %.0f kB\n", out, file.info(out)$size / 1024))
}

# --- wide: the proposal's three rows ----------------------------------------------
W <- 1848L; H <- 1600L; S <- 2.0
Yt <- function(t) H - t                       # from the top
cw <- 564; gx <- (W - 80 - 3 * cw) / 2
cx <- 40 + (0:2) * (cw + gx)
top <- c(Yt(560), Yt(100))                    # y0, y1 of the top row
mid <- c(Yt(1080), Yt(640))
bot <- c(Yt(1560), Yt(1160))
b3 <- c(cx[1], top[1], cx[1] + cw, top[2])
b1 <- c(cx[2], top[1], cx[2] + cw, top[2])
b2 <- c(cx[3], top[1], cx[3] + cw, top[2])
b4 <- c(40, mid[1], cx[3] - 70, mid[2])
bc <- c(cx[3], mid[1], W - 40, mid[2])
bo <- c(40, bot[1], W - 40, bot[2])
png_w <- tempfile(fileext = ".png")
canvas(png_w, W, H)
heads <- c("Individual movement", "Local demography", "Regional dynamics")
for (k in 1:3) label(cx[k], Yt(68), heads[k], S * 1.2, INK)
wp3_box(b3, S); wp1_box(b1, S); sb <- wp2_box(b2, S)
wp4_box(b4, S); cal_box(bc, S); out_box(bo, S)
G <- 10
arrow(c(mean(b3[c(1, 3)]), b3[2] - G), c(0, -1), c(mean(b3[c(1, 3)]), b4[4] + G), c(0, -1), WP3C)
arrow(c(mean(b1[c(1, 3)]), b1[2] - G), c(0, -1), c(mean(b1[c(1, 3)]), b4[4] + G), c(0, -1), WP1C)
ex <- mean(sb[[1]][c(1, 3)]); ey <- (b2[2] + b4[4]) / 2
elbow(c(ex, ex, b4[3] - 120, b4[3] - 120), c(b2[2] - G, ey, ey, b4[4] + G), WP2C)
sx <- mean(sb[[2]][c(1, 3)])
arrow(c(sx, b2[2] - G), c(0, -1), c(sx, bc[4] + G), c(0, -1), WP2C)
loop <- function(a, b, cy, gap) {     # two arcs between boxes a (left) and b
  arrow(c(a, cy + gap), c(0, 1), c(b, cy + gap), c(0, -1), CALC, 4, 20, k = 70)
  arrow(c(b, cy - gap), c(0, -1), c(a, cy - gap), c(0, 1), CALC, 4, 20, k = 70)
}
loop(b4[3] - 28, bc[1] + 28, mean(bc[c(2, 4)]), 26)
arrow(c(mean(b4[c(1, 3)]), b4[2] - G), c(0, -1), c(mean(b4[c(1, 3)]), bo[4] + G), c(0, -1), WP4C)
invisible(dev.off())
webp(png_w, OUT_WIDE)

# --- narrow: one column ----------------------------------------------------------
# The three work packages one under another, joined to the model by a rail
# down the right-hand side; then the model, its calibration and the outcomes.
WN <- 780L; SN <- 2.3; XL <- 40; XR <- 680; RAIL <- 730
hs <- c(top = 420, wp4 = 600, cal = 600, out = 1180)
HN <- 40 + 3 * (60 + hs[["top"]] + 24) + 40 + hs[["wp4"]] + 120 + hs[["cal"]] + 90 + hs[["out"]] + 40
png_n <- tempfile(fileext = ".png")
canvas(png_n, WN, HN)
y <- HN - 40
bt <- list()
for (k in 1:3) {
  label(XL, y - 26, heads[c(1, 2, 3)][k], SN * 1.15, INK)
  bt[[k]] <- c(XL, y - 60 - hs[["top"]], XR, y - 60)
  y <- y - 60 - hs[["top"]] - 24
}
wp3_box(bt[[1]], SN); wp1_box(bt[[2]], SN); sbn <- wp2_box(bt[[3]], SN)
y <- y - 40
bn4 <- c(XL, y - hs[["wp4"]], XR, y); y <- y - hs[["wp4"]] - 120
bnc <- c(XL, y - hs[["cal"]], XR, y); y <- y - hs[["cal"]] - 90
bno <- c(XL, y - hs[["out"]], XR, y)
wp4_box(bn4, SN, stack = TRUE); cal_box(bnc, SN); out_box(bno, SN, stack = TRUE)
cols <- c(WP3C, WP1C, WP2C)
for (k in 1:3) {
  my <- mean(bt[[k]][c(2, 4)])
  segments(XR + 8, my, RAIL, my, col = cols[k], lwd = 3, lend = 1)
}
segments(RAIL, mean(bt[[1]][c(2, 4)]), RAIL, bn4[4] - 60, col = SOFT, lwd = 3, lend = 1)
elbow(c(RAIL, RAIL, XR + 10), c(bn4[4] - 59, bn4[4] - 60, bn4[4] - 60), SOFT)
loopv <- function(top, bottom, cx, gap) {  # two arcs between a box above and one below
  arrow(c(cx - gap, top), c(-1, 0), c(cx - gap, bottom), c(1, 0), CALC, 4, 20, k = 70)
  arrow(c(cx + gap, bottom), c(1, 0), c(cx + gap, top), c(-1, 0), CALC, 4, 20, k = 70)
}
# In the gap between the boxes and off-centre, clear of the centred model
# labels above and the calibration title below.
loopv(bn4[2] - 6, bnc[4] + 6, XR - 150, 0)
arrow(c(mean(bnc[c(1, 3)]), bnc[2] - 10), c(0, -1), c(mean(bnc[c(1, 3)]), bno[4] + 10), c(0, -1), WP4C)
stopifnot(bno[2] >= 30)
invisible(dev.off())
webp(png_n, OUT_NARROW)
cat("narrow height:", HN, "\n")

sessionInfo()
