# A slowly turning globe on which GBIF records accumulate from 1900 to 2025.
#
# What glows is not biodiversity. It is where people have looked, and the point
# of the piece is that the two are not the same: the lights follow roads,
# universities, national recording schemes and holiday coastlines, and whole
# continents stay dark through the century.
#
# Darkness carries a quantity here, which is the condition design/BRIEF.md puts
# on a dark figure: a cell is dark because nobody has recorded anything in it.
#
# Two sources, and they are not interchangeable. The glowing cells come from
# the GBIF map API's density tiles, which are good for where things are but are
# not record counts. Every number printed on screen comes instead from the
# occurrence search API, which returns exact counts for the same filter. See
# design/tools/extract-gbif-effort.R and design/data/README.md.
#
# Land only. The counter and the bars are the records GBIF places on land
# (inside a GADM country); the map keeps only the hexagons with any land in
# them and draws each at the centre of its land part. The criterion and why it
# is that one are written out in extract-gbif-effort.R, which marks each
# hexagon `keep` in gbif-effort-hexes.csv; this script only applies the mark.
#
# Usage, from the root of the repository:
#   Rscript design/tools/make-gbif-globe-animation.R

suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(rnaturalearth)
  library(ragg)
})
suppressMessages(sf_use_s2(FALSE))
invisible(Sys.setlocale("LC_TIME", "C"))

CELLS  <- "design/data/gbif-effort-cells.csv"
COUNTS <- "design/data/gbif-effort-counts.csv"
HEXES  <- "design/data/gbif-effort-hexes.csv"
RELIEF <- "design/data/relief.rds"
OUT    <- "media/gbif-effort-globe.mp4"
POSTER <- "images/derived/gbif-effort-globe-poster.webp"
FRAMES <- file.path(tempdir(), "gbifframes")

W <- 1000L
# The browser's own control strip sits over the foot of the video whenever it
# is paused, which is how everyone meets it: with preload="none" the poster is
# the first and sometimes the only thing seen. The strip is a fixed 40 to 48 px
# however large the video is drawn, so it eats the largest share of the figure
# on the smallest screen: the band is sized for a 390 px phone, where the video
# comes out about 470 px tall, and is more generous than it needs to be on a desktop.
# It is added to the canvas instead of taken out of it, which leaves the
# composition above untouched at its original 1280 px.
BAND <- 160L
H <- 1280L + BAND
FOOT <- BAND / H
up <- function(v) c(v[1], v[2], FOOT + v[3] * (1 - FOOT), FOOT + v[4] * (1 - FOOT))
FPS <- 20L
PER_BIN <- 11L       # frames held on each five-year step
HOLD    <- 24L       # frames held on the finished globe at the end
LAT0 <- 20           # the globe is tilted so the north is a little towards us
SPIN <- 360          # degrees turned over the whole sequence
LON_START <- 20      # opens on Africa and Europe
ACCESS <- format(file.mtime(COUNTS), "%d %B %Y")   # when the counts were pulled

SERIF <- "Georgia"
SANS  <- "Helvetica Neue"

VOID  <- "#05080c"   # outside the globe
OCEAN <- "#070d13"
COAST <- "#4e7b8c"
GRAT  <- "#0e171e"
LIMB  <- "#2a3f4d"
TXT   <- "#eef2f4"
DIM   <- "#93a7b2"
FAINT <- "#5e737f"

# Every record, with no taxonomic split. The figure is about spatial and
# temporal bias in recording effort, so it carries one quantity and therefore
# one colour: a sequential ramp running with the logarithm of the records in a
# patch of ground. The ramp is one hue climbing in lightness, so it reads the
# same under the common forms of colour blindness. Its dark end is lighter than
# the land it sits on, so the poorest patch still shows as a dot and not as a
# hole: a patch with few records is a patch where someone has looked.
RAMP <- colorRamp(c("#3d8496", "#4fb3cc", "#8fe0f2", "#effcff"), space = "Lab")
ramp_col <- function(w, alpha) {
  m <- RAMP(pmin(1, pmax(0, w)))
  rgb(m[, 1] / 255, m[, 2] / 255, m[, 3] / 255, alpha = alpha)
}

cells  <- fread(CELLS)
counts <- fread(COUNTS)
hexes  <- fread(HEXES)
stopifnot(nrow(cells) > 0, nrow(counts) > 0, nrow(hexes) > 0,
          all(c("year_end", "lon", "lat", "total") %in% names(cells)),
          all(c("year_end", "records", "land") %in% names(counts)),
          all(c("lon", "lat", "land_lon", "land_lat", "keep") %in% names(hexes)))
counts[, `:=`(records = as.numeric(records), land = as.numeric(land))]
REL <- readRDS(RELIEF)
on_land <- function(lon, lat) REL$land[cbind(
  pmin(REL$nrow, as.integer((90 - lat) / 180 * REL$nrow) + 1L),
  pmin(REL$ncol, as.integer((lon + 180) / 360 * REL$ncol) + 1L))]

# Hexagons wholly at sea go, and every kept one moves to the centre of its land.
n0 <- nrow(cells)
cells <- hexes[keep == TRUE, .(lon, lat, land_lon, land_lat)][cells, on = .(lon, lat),
                                                             nomatch = NULL]
stopifnot(nrow(cells) > 0, nrow(cells) < n0)
cells[, `:=`(lon = land_lon, lat = land_lat)][, c("land_lon", "land_lat") := NULL]

STEP <- 3.5                                  # degrees of latitude per lattice row
regrid <- function(d) {
  d <- copy(d)
  d[, latb := round(lat / STEP)]
  d[, lonw := STEP / pmax(cos(latb * STEP * pi / 180), .10)]
  d[, lonb := round(lon / lonw)]
  # The dot goes at the centre of mass of the records it stands for, not at the
  # centre of the lattice cell. On a rigid lattice a coastal patch is drawn in
  # the sea as often as on the land, which makes the map look like a grid laid
  # over the world rather than a picture of where anyone has been.
  # Two land parts either side of a strait can average to a point in the
  # water; then the dot goes where the heavier of them is.
  d <- d[, .(total = sum(total),
             lat = weighted.mean(lat, total), lon = weighted.mean(lon, total),
             lat1 = lat[which.max(total)], lon1 = lon[which.max(total)]),
         by = .(latb, lonb)]
  d[!on_land(lon, lat), `:=`(lat = lat1, lon = lon1)]
  d[, c("lat1", "lon1") := NULL]
  d
}
cells <- cells[, regrid(.SD), by = year_end]
by_year <- split(cells, cells$year_end)
ENDS <- sort(unique(cells$year_end))
totals <- counts[, .(records = sum(land)), keyby = year_end]
stopifnot(identical(as.integer(totals$year_end), as.integer(ENDS)))

# Differencing the cumulative counts gives what each five-year step added,
# exactly. That is the temporal half of the bias and the panel's whole subject.
ADDED <- c(totals$records[1L], diff(totals$records))
stopifnot(all(ADDED > 0))

# The panel runs each group's cumulative records on a logarithmic scale, which
# is the only way to show both at once: by 2025 there are forty-four bird
# records for every mammal one. It doubles as the key to the globe's two
# colours, so the figure needs no separate legend for them.
counts[, records := as.numeric(records)]
# Brightness runs with the logarithm of the records in a cell, so that the
# single busiest cell does not flatten everything else to nothing.
#
# The scale is fixed, not fitted, and it saturates at both ends: it runs from
# 100 records (LOG_LO) to 100 million (LOG_HI), a patch with fewer than 100 is
# drawn like one with 100, and one with more than 100 million like one with
# 100 million. In 2025 that clips 3.6 per cent of patches at the bottom and
# 1.7 per cent at the top (in 1905, a third sit at the floor); fitted to the
# full range, 2 records to 450 million, half of the 2025 patches were squeezed
# into a quarter of the scale. Above that, each step of
# the weight is raised to a power (GAMMA) before it sets opacity, size and
# colour, which spends more of the visible range on the rich patches. The
# mapping stays monotone: more records never draws a smaller or dimmer dot.
# The key on screen uses these same functions, so it cannot drift from them.
LOG_LO <- 2
LOG_HI <- 8
GAMMA  <- 2
weight_of <- function(total)
  pmin(1, pmax(0, (log10(total + 1) - LOG_LO) / (LOG_HI - LOG_LO)))
alpha_of  <- function(w) .30 + .70 * w^GAMMA
size_of   <- function(w) .26 + 1.50 * w^GAMMA
tone_of   <- function(w) w^(GAMMA * .75)

# --- the sphere --------------------------------------------------------------
# Written out rather than taken from PROJ: the orthographic is three lines of
# trigonometry, and doing it here avoids fighting a projection library over
# what to do with the half of the world that is facing away.
ortho <- function(lon, lat, lon0) {
  l <- lon * pi / 180; p <- lat * pi / 180
  l0 <- lon0 * pi / 180; p0 <- LAT0 * pi / 180
  cosc <- sin(p0) * sin(p) + cos(p0) * cos(p) * cos(l - l0)
  list(x = cos(p) * sin(l - l0),
       y = cos(p0) * sin(p) - sin(p0) * cos(p) * cos(l - l0),
       c = cosc)
}

densify <- function(m, step = 1) {
  out <- vector("list", nrow(m) - 1L)
  for (i in seq_len(nrow(m) - 1L)) {
    d <- max(abs(m[i + 1L, ] - m[i, ]))
    n <- max(2L, ceiling(d / step) + 1L)
    out[[i]] <- cbind(seq(m[i, 1], m[i + 1L, 1], length.out = n),
                      seq(m[i, 2], m[i + 1L, 2], length.out = n))
  }
  do.call(rbind, out)
}

# Coastline and graticule as segment endpoints, built once. A segment is drawn
# only when both of its ends are on the near side, which is all the clipping a
# line needs on a sphere.
co <- st_coordinates(ne_coastline(scale = 110, returnclass = "sf"))
co <- split(as.data.frame(co[, c("X", "Y")]), co[, "L1"])
co <- do.call(rbind, lapply(co, function(k) {
  if (nrow(k) < 2L) return(NULL)
  d <- densify(as.matrix(k))
  cbind(d[-nrow(d), , drop = FALSE], d[-1, , drop = FALSE])
}))
gr <- do.call(rbind, c(
  lapply(seq(-180, 150, 30), function(L)
    densify(cbind(rep(L, 2), c(-80, 80)), 2)),
  lapply(seq(-60, 60, 30), function(L)
    densify(cbind(c(-180, 180), rep(L, 2)), 2))))
gr <- cbind(gr[-nrow(gr), , drop = FALSE], gr[-1, , drop = FALSE])
gr <- gr[abs(gr[, 1] - gr[, 3]) < 20 & abs(gr[, 2] - gr[, 4]) < 20, ]

seg_draw <- function(s, lon0, col, lwd) {
  a <- ortho(s[, 1], s[, 2], lon0)
  b <- ortho(s[, 3], s[, 4], lon0)
  k <- a$c > 0 & b$c > 0
  if (any(k)) segments(a$x[k], a$y[k], b$x[k], b$y[k], col = col, lwd = lwd)
}

circle <- function(r, col, border = NA, lwd = 1) {
  th <- seq(0, 2 * pi, length.out = 361)
  polygon(r * cos(th), r * sin(th), col = col, border = border, lwd = lwd)
}

# format="d" silently fails above the integer limit, and GBIF passed that some
# years ago, which is why the first render of this figure printed a flat zero.
fmt <- function(n) formatC(as.numeric(n), format = "f", digits = 0, big.mark = ",")

# --- the surface of the globe ------------------------------------------------
# An outline was not enough to find a continent on a dark globe, so the sphere
# gets a shaded relief and a light. The relief is Natural Earth's, reduced by
# design/tools/extract-relief.R; the light is a plain Lambert term from the
# upper left, which is what makes a flat disc read as a ball.
#
# The rotation is only a shift in longitude, and the latitude a pixel shows
# does not change with it. So the row index into the relief is computed once
# and the column index is that same array shifted and wrapped, which keeps a
# per-frame reprojection down to one modulo.
RES  <- 720L
gxy  <- seq(-1, 1, length.out = RES)
GX   <- rep(gxy, each = 1L); GX <- matrix(gxy, RES, RES, byrow = TRUE)
GY   <- matrix(rev(gxy), RES, RES)
RHO  <- sqrt(GX^2 + GY^2)
INN  <- as.vector(RHO <= 1)
ccr  <- asin(pmin(1, RHO))
p0r  <- LAT0 * pi / 180
latp <- asin(pmin(1, pmax(-1, cos(ccr) * sin(p0r) +
          ifelse(RHO > 0, GY * sin(ccr) * cos(p0r) / RHO, 0)))) * 180 / pi
dlon <- atan2(GX * sin(ccr),
              RHO * cos(ccr) * cos(p0r) - GY * sin(ccr) * sin(p0r)) * 180 / pi
ROWI <- as.vector(pmin(REL$nrow, pmax(1L,
          as.integer((90 - latp) / 180 * REL$nrow) + 1L)))
COL0 <- as.vector((dlon + 180) / 360 * REL$ncol)
NZ   <- sqrt(pmax(0, 1 - GX^2 - GY^2))
LV   <- c(-.26, .28, .92); LV <- LV / sqrt(sum(LV^2))
LIGHT <- as.vector(pmax(0, GX * LV[1] + GY * LV[2] + NZ * LV[3]))

LANDC <- "#24444d"
RQ   <- as.numeric(quantile(REL$relief[REL$land], c(.02, .98)))
OCRGB <- as.vector(col2rgb(OCEAN)) / 255
LDRGB <- as.vector(col2rgb(LANDC)) / 255

globe_raster <- function(lon0) {
  ci  <- as.integer((COL0 + lon0 / 360 * REL$ncol) %% REL$ncol) + 1L
  idx <- ROWI + (pmin(ci, REL$ncol) - 1L) * REL$nrow
  rel <- pmin(1, pmax(0, (REL$relief[idx] - RQ[1]) / (RQ[2] - RQ[1])))
  isl <- REL$land[idx]
  lum <- .70 + .30 * LIGHT
  arr <- array(0, dim = c(RES, RES, 4L))
  for (ch in 1:3)
    arr[, , ch] <- pmin(1, ifelse(isl, LDRGB[ch] * (.62 + .72 * rel),
                                       OCRGB[ch]) * lum)
  arr[, , 4L] <- as.numeric(INN)
  as.raster(arr)
}

# --- frames ------------------------------------------------------------------
unlink(FRAMES, recursive = TRUE); dir.create(FRAMES, recursive = TRUE)
plan <- rep(seq_along(ENDS), each = PER_BIN)
plan <- c(plan, rep(length(ENDS), HOLD))
lons <- LON_START + SPIN * (seq_along(plan) - 1L) / (length(plan) - HOLD)

GLOW_R <- c(2.6, 1.7, 1.15, .72)
GLOW_A <- c(.055, .13, .30, 1)

for (f in seq_along(plan)) {
  i <- plan[f]; yr <- ENDS[i]; lon0 <- lons[f]
  d <- by_year[[as.character(yr)]]

  agg_png(file.path(FRAMES, sprintf("f%04d.png", f)),
          width = W, height = H, res = 110, background = VOID)
  par(fig = up(c(0, 1, .275, .908)), mar = c(0, 0, 0, 0), family = SANS)
  plot(NA, xlim = c(-1.04, 1.04), ylim = c(-1.04, 1.04), asp = 1, axes = FALSE,
       xlab = "", ylab = "", xaxs = "i", yaxs = "i")
  rasterImage(globe_raster(lon0), -1, -1, 1, 1, interpolate = TRUE)
  seg_draw(gr, lon0, GRAT, .35)
  seg_draw(co, lon0, COAST, .45)
  circle(1, NA, border = LIMB, lwd = .8)

  p <- ortho(d$lon, d$lat, lon0)
  k <- p$c > .02 & abs(d$lat) < 84
  if (any(k)) {
    # The dot shrinks towards the limb in the same way the ground does, so a
    # cell at the edge does not read as larger than one facing us.
    # sqrt(cos lat) for the ground the cell covers, sqrt(cos c) for the
    # foreshortening of the sphere towards its limb.
    w   <- weight_of(d$total[k])
    sz  <- sqrt(p$c[k]) * size_of(w)
    al  <- alpha_of(w)
    ord <- order(al)                      # faint cells first, bright ones on top
    for (j in seq_along(GLOW_R)) {
      points(p$x[k][ord], p$y[k][ord], pch = 19, cex = GLOW_R[j] * sz[ord],
             col = ramp_col(tone_of(w[ord]), pmin(1, GLOW_A[j] * al[ord])))
    }
  }

  # --- the temporal half of the bias ----------------------------------------
  # Bars on a linear scale, which is the whole argument: everything before 1990
  # is invisible beside what the last twenty years added. A logarithmic axis
  # would make that look like steady growth, which it is not.
  par(fig = up(c(.035, .965, .095, .205)), mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(.3, length(ENDS) + .7), ylim = c(0, max(ADDED) * 1.08),
       axes = FALSE, xlab = "", ylab = "", xaxs = "i", yaxs = "i")
  rect(seq_len(i) - .36, 0, seq_len(i) + .36, ADDED[seq_len(i)],
       col = "#2a93b2", border = NA)
  rect(i - .36, 0, i + .36, ADDED[i], col = "#8FE3F5", border = NA)

  par(fig = up(c(0, 1, 0, 1)), mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  # No title, and no sentence the caption already says: what stays is read
  # off the figure itself, at a size that survives a phone screen.
  text(.035, .082, "1900", adj = c(0, .5), cex = 1.05, col = FAINT, family = SANS)
  text(.965, .082, "2025", adj = c(1, .5), cex = 1.05, col = FAINT, family = SANS)

  # --- what a dot's size and brightness mean --------------------------------
  # The cells are not records: each is one patch of ground, and it grows and
  # brightens with the records inside it. The caption says so in words; the
  # key shows the scale.
  key_at <- c(1e2, 1e4, 1e6, 1e8)
  klab   <- c("\u2264100", "10k", "1M", "\u2265100M")
  text(.035, .962, "records per dot", adj = c(0, .5), cex = 1.0, col = DIM, family = SANS)
  kx <- .075
  for (q in seq_along(key_at)) {
    w <- weight_of(key_at[q])
    for (j in seq_along(GLOW_R))
      points(kx, .929, pch = 19, cex = GLOW_R[j] * size_of(w) * 1.5,
             col = ramp_col(tone_of(w), pmin(1, GLOW_A[j] * alpha_of(w))))
    text(kx, .897, klab[q], adj = c(.5, .5), cex = .95, col = FAINT, family = SANS)
    kx <- kx + .095
  }

  text(.035, .040, as.character(yr), adj = c(0, .5), cex = 2.4, col = TXT,
       family = SERIF)
  text(.200, .052, fmt(totals$records[i]), adj = c(0, .5), cex = 1.25, col = TXT,
       family = SANS)
  text(.200, .022, "records so far", adj = c(0, .5), cex = 1.0, col = FAINT, family = SANS)
  invisible(dev.off())
}

# The globe's region is square and the bars' label sits a little below it, so
# the frames carry an empty strip between the two. It is cut from the video and
# the poster alike rather than designed out, which would mean placing every
# label again: rows CUT[1] to CUT[2] (counted from the top, from 0) go.
CUT <- c(925L, 980L)
H_OUT <- H - (CUT[2] - CUT[1] + 1L)
stopifnot(H_OUT %% 2L == 0L)              # yuv420p wants an even height
VF <- sprintf("split[a][b];[a]crop=%d:%d:0:0[t];[b]crop=%d:%d:0:%d[u];[t][u]vstack",
              W, CUT[1], W, H - CUT[2] - 1L, CUT[2] + 1L)

png1 <- file.path(FRAMES, sprintf("f%04d.png", length(plan)))
png1_cut <- file.path(FRAMES, "poster.png")
ok <- system2("ffmpeg", c("-y", "-loglevel", "error", "-i", shQuote(png1),
                          "-vf", shQuote(VF), shQuote(png1_cut)))
if (ok != 0) stop("ffmpeg failed on the poster")
system2("cwebp", c("-q", "88", shQuote(png1_cut), "-o", shQuote(POSTER)),
        stdout = NULL, stderr = NULL)

dir.create(dirname(OUT), showWarnings = FALSE, recursive = TRUE)
unlink(OUT)
ok <- system2("ffmpeg", c("-y", "-loglevel", "error",
  "-framerate", FPS, "-i", shQuote(file.path(FRAMES, "f%04d.png")), "-vf", shQuote(VF),
  "-c:v", "libx264", "-preset", "veryslow", "-crf", "32",
  "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", shQuote(OUT)))
if (ok != 0) stop("ffmpeg failed")

message(sprintf("wrote %s (%.0f kB, %.1f s) and %s (%.0f kB)",
                OUT, file.size(OUT) / 1024, length(plan) / FPS,
                POSTER, file.size(POSTER) / 1024))
sessionInfo()
