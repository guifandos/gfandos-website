# Animate one year in the lives of the 35 white storks of Fandos et al. (2020),
# Proc. R. Soc. B 287:20201799, from the daily table written by
# design/tools/extract-procb-storks.R (data: Dryad,
# https://doi.org/10.5061/dryad.x0k6djhgx, CC0).
#
# Why a whole year rather than the autumn: the paper asks whether storks track
# their climatic niche between breeding and wintering grounds, so the winter
# and the spring return belong in the picture as much as the autumn passage;
# and the six birds of the western route never cross the sea, so in autumn
# alone they barely move. A calendar year starts and ends on the wintering
# grounds and closes the loop.
#
# The birds are not contemporaries. Each contributes the calendar year in which
# it has most tracked days, between 2012 and 2017, and the frames are aligned
# on the calendar. Each bird's whole year is drawn faintly under the moving
# part, so the opening frame (1 January) already shows the routes rather than
# an empty map, and the loop closes on the same picture it opens with. The
# figure carries no title and no legend: the colours and
# the counts are in the HTML caption, where they stay legible on a phone. The
# only words drawn are the date, the month initials and the latitudes, all
# large enough to read when the video is shown 350 px wide.
#
# Colour: Okabe-Ito blue (west) and vermilion (east), which stay apart under
# the common colour-vision deficiencies.
#
# Usage, from the root of the repository:
#   Rscript design/tools/make-stork-year-animation.R
# STORK_TEST=<dir> renders five test frames into <dir> and stops.

suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(rnaturalearth)
  library(ragg)
})
set.seed(1)                                # nothing is random; kept by habit
invisible(Sys.setlocale("LC_TIME", "C"))
suppressMessages(sf_use_s2(FALSE))

IN     <- "design/data/stork-procb-daily.csv"
OUT    <- "media/stork-year.mp4"
POSTER <- "images/derived/stork-year-poster.webp"
FPS    <- 24L
TAIL   <- 12L        # days drawn as the bright tail behind each bird
HOLD   <- 48L        # frames held on 31 December (2 s) before the loop restarts
GHOST  <- .07        # alpha of each bird's whole year, drawn under the moving part
W      <- 1200L
H      <- 1200L

SERIF <- "Georgia"
SANS  <- "Helvetica Neue"
INK   <- "#16252d"; SOFT <- "#4a616c"; FAINT <- "#7d8d94"; RULE <- "#ccd6da"
PAPER <- "#f7f8f8"; LAND <- "#e1dccd"; SEA <- "#d7e4e9"; COAST <- "#b4af9f"
GRAT  <- "#c4d6dc"

COLS <- c(west = "#0072B2", east = "#D55E00")
PROJ <- "+proj=laea +lon_0=15 +lat_0=12 +datum=WGS84 +units=m +no_defs"

# --- data --------------------------------------------------------------------
d <- fread(IN)
stopifnot(nrow(d) > 0L, all(c("bird", "route", "date", "lon", "lat") %in% names(d)))
d[, `:=`(date = as.IDate(date), year = year(as.IDate(date)))]
best <- d[, .N, by = .(bird, year)][order(bird, -N)][, .SD[1L], by = bird]
d <- d[best[, .(bird, year)], on = .(bird, year)]
d[, yday := yday(date)]
setorder(d, bird, yday)
message(sprintf("%d birds; days in the chosen year: median %d, min %d; years %s",
                nrow(best), as.integer(median(best$N)), min(best$N),
                paste(sort(unique(best$year)), collapse = " ")))
n_route <- d[, .(birds = uniqueN(bird)), by = route]
print(n_route)

xy <- st_coordinates(st_transform(
  st_as_sf(d[, .(lon, lat)], coords = c("lon", "lat"), crs = 4326), PROJ))
d[, `:=`(x = xy[, 1], y = xy[, 2])]

# A gap of more than a few days is a hole in the tracking, not a flight.
break_gaps <- function(dt, max_gap = 5L) {
  br <- which(c(0L, diff(dt$yday)) > max_gap)
  if (!length(br)) return(dt)
  ins <- dt[br][, `:=`(x = NA_real_, y = NA_real_, lat = NA_real_)]
  ins[, yday := yday - .5]
  rbindlist(list(dt, ins))[order(yday)]
}
by_bird <- lapply(split(d, by = "bird"), break_gaps)
# The western birds are drawn last, so the few of them stay visible on top.
ord <- c(d[route == "east", unique(as.character(bird))], d[route == "west", unique(as.character(bird))])
by_bird <- by_bird[ord]

# --- layout ------------------------------------------------------------------
PAD  <- 0.05
XR   <- range(d$x); YR <- range(d$y)
XLIM <- XR + c(-1, 1) * diff(XR) * PAD
YLIM <- YR + c(-1, 1) * diff(YR) * PAD
PH   <- c(.035, .965)
MAPW <- diff(PH) * H / diff(YLIM) * diff(XLIM) / W
MAPF <- c(.02, .02 + MAPW, PH)
LATF <- c(.02 + MAPW + .075, .975, PH[1] + .045, PH[2])

win  <- c(xmin = -40, xmax = 75, ymin = -45, ymax = 72)
land <- st_transform(st_make_valid(suppressWarnings(st_crop(
  st_union(st_make_valid(ne_countries(scale = 50, returnclass = "sf"))), win))), PROJ)
gl <- c(
  lapply(seq(-30, 60, 15), function(L) st_linestring(cbind(rep(L, 116), seq(-45, 70, 1)))),
  lapply(seq(-30, 60, 15), function(L) st_linestring(cbind(seq(-40, 75, 1), rep(L, 116)))))
grat <- st_transform(st_sfc(gl, crs = 4326), PROJ)
coast <- st_boundary(land)

taper <- function(x, y, col, n = 8L) {
  k <- length(x)
  if (k < 2L) return(invisible(NULL))
  cut <- unique(round(seq(1, k, length.out = min(n, k - 1L) + 1L)))
  for (i in seq_len(length(cut) - 1L)) {
    seg <- cut[i]:cut[i + 1L]
    a <- i / (length(cut) - 1L)
    lines(x[seg], y[seg], col = adjustcolor(col, .15 + .85 * a), lwd = 1.6 + 2.4 * a)
  }
}

month_mid <- as.integer(format(as.Date(sprintf("2013-%02d-15", 1:12)), "%j"))
days <- 1:365
frames <- Sys.getenv("STORK_TEST")
test <- nzchar(frames)
if (!test) frames <- tempfile("storkyear")
dir.create(frames, showWarnings = FALSE, recursive = TRUE)
if (test) days <- c(1L, 75L, 150L, 260L, 365L)

draw <- function(dd, file) {
  agg_png(file, width = W, height = H, res = 72, background = PAPER)

  # ---- map --------------------------------------------------------------------
  par(fig = MAPF, mar = c(0, 0, 0, 0), family = SANS)
  plot(NA, xlim = XLIM, ylim = YLIM, asp = 1, axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  u <- par("usr")
  rect(u[1], u[3], u[2], u[4], col = SEA, border = NA)
  plot(grat, col = GRAT, lwd = .8, add = TRUE)
  plot(land, col = LAND, border = NA, add = TRUE)
  plot(coast, col = COAST, lwd = .8, add = TRUE)
  # Every bird's whole year, faint, under everything: the first frame already
  # shows where the routes run, and nothing is drawn that is not in the data.
  for (b in names(by_bird)) {
    t <- by_bird[[b]]
    lines(t$x, t$y, col = adjustcolor(COLS[[t$route[1L]]], GHOST), lwd = 1.4)
  }
  for (b in names(by_bird)) {
    t <- by_bird[[b]]; col <- COLS[[t$route[1L]]]
    past <- t[yday <= dd]
    if (nrow(past) >= 2L) lines(past$x, past$y, col = adjustcolor(col, .24), lwd = 1.6)
    tl <- past[yday > dd - TAIL]
    if (nrow(tl) >= 2L) taper(tl$x, tl$y, col)
    here <- past[!is.na(x)]
    if (nrow(here) && here$yday[nrow(here)] > dd - 3L) {
      points(here$x[nrow(here)], here$y[nrow(here)], pch = 21, bg = col,
             col = PAPER, cex = 2.1, lwd = 1.6)
    }
  }
  # the date sits in the empty South Atlantic, clear of every track
  text(u[1] + .05 * (u[2] - u[1]), u[3] + .045 * (u[4] - u[3]),
       format(as.Date(dd - 1L, origin = "2013-01-01"), "%e %B"),
       adj = c(0, .5), cex = 3.2, col = SOFT, family = SERIF)
  box(col = RULE, lwd = 1.2)

  # ---- latitude through the year -----------------------------------------------
  par(fig = LATF, mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(1, 365), ylim = c(-35, 62), axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  abline(h = c(0, 20, 40), col = RULE, lwd = 1.2, lty = c(3, 1, 1))
  abline(v = c(1, month_mid[-1] - 14), col = adjustcolor(RULE, .6), lwd = 1)
  text(1, c(0, 20, 40) + 2.4, c("equator", "20°N", "40°N"), adj = c(0, .5),
       cex = 2.1, col = FAINT)
  text(month_mid, -33, c("J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"),
       cex = 2.2, col = FAINT)
  for (b in names(by_bird)) {
    t <- by_bird[[b]]
    lines(t$yday, t$lat, col = adjustcolor(COLS[[t$route[1L]]], GHOST * 1.6), lwd = 1.6)
    past <- t[yday <= dd]
    if (nrow(past) >= 2L)
      lines(past$yday, past$lat, col = adjustcolor(COLS[[t$route[1L]]], .55), lwd = 1.8)
  }
  abline(v = dd, col = adjustcolor(INK, .45), lwd = 1.6)

  invisible(dev.off())
}

for (dd in days) draw(dd, file.path(frames, sprintf("f%04d.png", dd)))
message(sprintf("rendered %d frames", length(days)))
if (test) { message("test frames in ", frames); quit(save = "no") }

# hold the last frame, then the poster from it
for (k in seq_len(HOLD)) file.copy(file.path(frames, "f0365.png"),
                                   file.path(frames, sprintf("f%04d.png", 365L + k)))
system2("cwebp", c("-q", "86", shQuote(file.path(frames, "f0365.png")), "-o", shQuote(POSTER)),
        stdout = NULL, stderr = NULL)
dir.create(dirname(OUT), showWarnings = FALSE, recursive = TRUE)
status <- system2("ffmpeg",
  c("-v", "error", "-y", "-framerate", FPS, "-start_number", 1,
    "-i", shQuote(file.path(frames, "f%04d.png")),
    "-c:v", "libx264", "-preset", "veryslow", "-crf", "26",
    "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", shQuote(OUT)))
stopifnot(status == 0L)
message(sprintf("wrote %s (%.0f kB, %.1f s) and %s", OUT, file.size(OUT) / 1024,
                (365 + HOLD) / FPS, POSTER))
unlink(frames, recursive = TRUE)
sessionInfo()
