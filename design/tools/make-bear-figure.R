# Draw the brown-bear range-expansion figure from the derived table written by
# design/tools/extract-bear-range.R. Nothing here is simulated or invented: the
# cells are the output of the dispersal simulation published in
#
#   Pratzer M, Nill L, Kuemmerle T, Zurell D, Fandos G (2023)
#   Large carnivore range expansion in Iberia in relation to different
#   scenarios of permeability of human-dominated landscapes.
#   Diversity and Distributions 29:75-88. doi:10.1111/ddi.13645 (CC BY)
#
# The one quantity computed here rather than taken from the paper is the arrow:
# the mean displacement from each starting nucleus to the cells colonised from
# it. It is a summary of the cells drawn underneath it, and the caption says so.
#
# Usage, from the root of the repository:
#   Rscript design/tools/make-bear-figure.R

suppressPackageStartupMessages({
  library(ragg)
  library(png)
})

IN   <- "design/data/bear-range-iberia.csv"
SIL  <- "images/silhouettes/ursus-arctos.png"
OUT  <- "images/derived/bear-range-1400.webp"
OUT_PHONE <- "images/derived/bear-range-780.webp"

# The site's own palette (styles/lattice.scss).
INK   <- "#16252d"
SOFT  <- "#4a616c"
RULE  <- "#ccd6da"
LAND  <- "#e4e9ea"
OCHRE <- "#9a5f05"   # the arrows
PALE  <- "#edd3a8"   # suitable habitat never reached
TEAL  <- "#0f5f58"

d <- read.csv(IN)
stopifnot(nrow(d) == 7273L)

CELL <- 10  # km

# Teal ramp for the ten dispersal steps: dark where the front started, pale at
# the edge it reached.
step_cols <- colorRampPalette(c("#0b443f", "#8fc4bd"))(10)

# --- the arrows ------------------------------------------------------------
# Split the starting cells into the two mountain systems. The gap between them
# is wide and unambiguous, but check it rather than assume a cut-off.
ini <- d[d$permissive == 1L, c("x_km", "y_km")]
gap <- diff(sort(unique(ini$x_km)))
cut_at <- sort(unique(ini$x_km))[which.max(gap)] + max(gap) / 2
stopifnot(max(gap) > 150)   # the two systems really are far apart
region_of <- function(x) ifelse(x < cut_at, "Cantabrian", "Pyrenean")

arrows_for <- function(col) {
  start <- d[d[[col]] == 1L, c("x_km", "y_km")]
  new   <- d[d[[col]] >= 101L & d[[col]] <= 110L, c("x_km", "y_km")]
  if (!nrow(new)) return(NULL)
  # Each colonised cell belongs to the nucleus it is closest to.
  nearest <- apply(new, 1L, function(p) {
    which.min((start$x_km - p[["x_km"]])^2 + (start$y_km - p[["y_km"]])^2)
  })
  new$region <- region_of(start$x_km[nearest])
  new$step   <- d[[col]][d[[col]] >= 101L & d[[col]] <= 110L] - 100L
  # The arrow runs from the nucleus to the front of the last three dispersal
  # steps. Averaging over all colonised cells instead would point the same way
  # but barely leave the nucleus, because most cells are adjacent to it.
  do.call(rbind, lapply(split(new, new$region), function(g) {
    src   <- start[region_of(start$x_km) == g$region[1L], ]
    front <- g[g$step >= 8L, ]
    if (!nrow(front)) front <- g[g$step == max(g$step), ]
    data.frame(region = g$region[1L],
               x0 = mean(src$x_km),   y0 = mean(src$y_km),
               x1 = mean(front$x_km), y1 = mean(front$y_km),
               n  = nrow(g), n_front = nrow(front))
  }))
}

panels <- list(
  list(col = "restrictive",
       title = "Low permeability",
       sub   = "human-dominated land passable up to 2.5% cover"),
  list(col = "permissive",
       title = "High permeability",
       sub   = "human-dominated land passable up to 25% cover")
)

for (p in panels) {
  a <- arrows_for(p$col)
  message(sprintf("%s: %d initial, %d colonised, %d suitable not reached",
                  p$col, sum(d[[p$col]] == 1L),
                  sum(d[[p$col]] >= 101L & d[[p$col]] <= 110L),
                  sum(d[[p$col]] == 30000L)))
  for (i in seq_len(nrow(a))) {
    message(sprintf("   %s: %d cells, %d in years 8-10, front %.0f km from the nucleus",
                    a$region[i], a$n[i], a$n_front[i],
                    sqrt((a$x1[i] - a$x0[i])^2 + (a$y1[i] - a$y0[i])^2)))
  }
}

# --- drawing ---------------------------------------------------------------
sil <- readPNG(SIL)
# PhyloPic serves grey + alpha (two planes); rasterImage wants three or four.
if (length(dim(sil)) == 3L && dim(sil)[3L] == 2L) {
  sil <- array(c(sil[, , 1L], sil[, , 1L], sil[, , 1L], sil[, , 2L]),
               dim = c(dim(sil)[1L], dim(sil)[2L], 4L))
}

xr <- range(d$x_km) + c(-CELL, CELL)
yr <- range(d$y_km) + c(-CELL, CELL)

draw_panel <- function(p, with_silhouette, with_scalebar) {
  v <- d[[p$col]]
  plot(NA, xlim = xr, ylim = yr, asp = 1, axes = FALSE, xlab = "", ylab = "")

  cells <- function(keep, col, border = NA) {
    if (!any(keep)) return(invisible())
    rect(d$x_km[keep] - CELL / 2, d$y_km[keep] - CELL / 2,
         d$x_km[keep] + CELL / 2, d$y_km[keep] + CELL / 2,
         col = col, border = border, lwd = .3)
  }

  cells(rep(TRUE, nrow(d)), LAND)                       # the peninsula
  cells(v == 30000L, PALE)                         # suitable, not reached
  for (s in 1:10) cells(v == 100L + s, step_cols[s])    # colonised, by step
  cells(v == 1L, INK)                                   # occupied at the start

  a <- arrows_for(p$col)
  for (i in seq_len(nrow(a))) {
    arrows(a$x0[i], a$y0[i], a$x1[i], a$y1[i],
           length = .10, angle = 22, lwd = 2.6, col = OCHRE)
  }

  # The study window is a rectangle cut out of Europe, so the eastern edge is a
  # straight line. A frame says that is the window, not a broken coastline.
  box(col = RULE, lwd = 1)

  mtext(p$title, side = 3, line = .45, adj = 0, cex = 1.18, font = 2, col = INK)
  mtext(p$sub,   side = 3, line = -.5, adj = 0, cex = .88, col = SOFT)

  n_col <- sum(v >= 101L & v <= 110L)
  n_out <- sum(v == 30000L)
  text(xr[1] + 26, yr[1] + 310,
       sprintf("%d cells colonised\n%d suitable, never reached", n_col, n_out),
       adj = c(0, 0), cex = .86, col = SOFT)

  if (with_scalebar) {
    bx <- xr[2] - 240; by <- yr[1] + 60
    segments(bx, by, bx + 200, by, lwd = 2.2, col = SOFT)
    segments(c(bx, bx + 200), by - 12, c(bx, bx + 200), by + 12, lwd = 2.2, col = SOFT)
    text(bx + 100, by + 26, "200 km", adj = c(.5, 0), cex = .78, col = SOFT)
  }

  if (with_silhouette) {
    w <- 165; h <- w * dim(sil)[1] / dim(sil)[2]
    rasterImage(sil, xr[1] + 26, yr[1] + 70, xr[1] + 26 + w, yr[1] + 70 + h)
  }
}

# --- one legend for both panels --------------------------------------------
legend_wide <- function() {
  par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "")
  y <- .035
  sw <- .016
  key <- function(x, col, lab) {
    rect(x, y - sw / 2, x + sw, y + sw / 2, col = col, border = NA)
    text(x + sw + .007, y, lab, adj = c(0, .5), cex = .78, col = SOFT)
  }
  key(.045, INK, "range at the start")
  for (s in 1:10) {
    rect(.215 + (s - 1) * sw / 2.2, y - sw / 2, .215 + s * sw / 2.2, y + sw / 2,
         col = step_cols[s], border = NA)
  }
  text(.215 + 10 * sw / 2.2 + .007, y, "colonised, year 1 to 10",
       adj = c(0, .5), cex = .78, col = SOFT)
  key(.545, PALE, "suitable habitat never reached")
  arrows(.80, y, .83, y, length = .05, angle = 22, lwd = 2.6, col = OCHRE)
  text(.837, y, "nucleus to the front of years 8-10", adj = c(0, .5), cex = .78, col = SOFT)
}

# The same legend as four short rows, for the phone copy.
legend_tall <- function(bottom) {
  par(fig = c(0, 1, 0, bottom), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "")
  ys <- c(.82, .60, .38, .16); x <- .03; sw <- .035; sh <- .10
  rect(x, ys[1] - sh / 2, x + sw, ys[1] + sh / 2, col = INK, border = NA)
  for (s in 1:10) rect(x + (s - 1) * sw / 5, ys[2] - sh / 2, x + s * sw / 5, ys[2] + sh / 2,
                       col = step_cols[s], border = NA)
  rect(x, ys[3] - sh / 2, x + sw, ys[3] + sh / 2, col = PALE, border = NA)
  arrows(x, ys[4], x + sw * 1.4, ys[4], length = .06, angle = 22, lwd = 2.6, col = OCHRE)
  text(x + sw * 2.2 + .02, ys,
       c("range at the start", "colonised, year 1 to 10",
         "suitable habitat never reached", "nucleus to the front of years 8-10"),
       adj = c(0, .5), cex = .95, col = SOFT)
}

# Downsize and convert, the same way as the dispersal-kernel figure.
finish <- function(tmp, out, px) {
  system2("sips", c("--resampleWidth", px, shQuote(tmp), "--out", shQuote(tmp)),
          stdout = NULL, stderr = NULL)
  system2("/opt/homebrew/bin/cwebp", c("-q", "90", shQuote(tmp), "-o", shQuote(out)),
          stdout = NULL, stderr = NULL)
  message(sprintf("wrote %s (%.0f kB)", out, file.size(out) / 1024))
}

# Wide: the two scenarios side by side, for screens over 640 px.
TMP <- tempfile(fileext = ".png")
agg_png(TMP, width = 1800, height = 900, res = 160, background = "#f7f8f8")
op <- par(mfrow = c(1, 2), mar = c(0, 0, 0, 0), oma = c(2.6, .8, 2.6, .8),
          xaxs = "i", yaxs = "i", family = "sans")
draw_panel(panels[[1]], TRUE,  FALSE)
draw_panel(panels[[2]], FALSE, TRUE)
legend_wide()
par(op)
invisible(dev.off())
finish(TMP, OUT, 1400)

# Phone: the same two panels stacked, so each keeps most of the screen width.
TMP2 <- tempfile(fileext = ".png")
agg_png(TMP2, width = 900, height = 1640, res = 160, background = "#f7f8f8")
LEG <- .14   # share of the height kept for the legend
op <- par(fig = c(0, 1, LEG + (1 - LEG) / 2, 1), mar = c(0, 0, 2.6, 0), oma = c(0, .8, 0, .8),
          xaxs = "i", yaxs = "i", family = "sans")
draw_panel(panels[[1]], TRUE, FALSE)
par(fig = c(0, 1, LEG, LEG + (1 - LEG) / 2), mar = c(0, 0, 2.6, 0), new = TRUE)
draw_panel(panels[[2]], FALSE, TRUE)
legend_tall(LEG)
par(op)
invisible(dev.off())
finish(TMP2, OUT_PHONE, 780)
