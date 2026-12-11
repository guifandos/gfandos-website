# Animate the autumn migration of white storks down the two European flyways,
# from the table written by design/tools/extract-movebank-storks.R.
#
# Data: Data from: Study "MPIAB Argos white stork tracking (1991-2017)",
# Movebank Data Repository, https://datarepository.movebank.org/handle/10255/move.743,
# CC0 1.0. Provenance in design/data/README.md.
#
# The birds are not contemporaries. Each one contributes the autumn it was best
# tracked, between 2008 and 2014, and the frames are aligned on the calendar.
# What the animation shows is the shape of the season, not a single year.
#
# Typography: Georgia and Helvetica Neue are the fallbacks the site's own font
# stacks declare after Literata and Familjen Grotesk (styles/lattice.scss, lines
# 20-21). The web fonts themselves ship as woff2, which FreeType cannot read, so
# the figure uses the next font in the same stack rather than a foreign one.
#
# Usage, from the root of the repository:
#   Rscript design/tools/make-stork-flyway-animation.R

suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(rnaturalearth)
  library(ragg)
})

invisible(Sys.setlocale("LC_TIME", "C"))  # month names, not the machine locale
suppressMessages(sf_use_s2(FALSE))        # s2 rejects some Natural Earth loops

IN   <- "design/data/stork-flyway-positions.csv"
OUT  <- "media/stork-flyways.mp4"
FPS  <- 20
TAIL <- 16L          # days drawn as the bright tail behind each bird
W    <- 1280L
H    <- 860L

SERIF <- "Georgia"
SANS  <- "Helvetica Neue"

INK    <- "#16252d"
SOFT   <- "#4a616c"
FAINT  <- "#8c9aa1"
RULE   <- "#ccd6da"
PAPER  <- "#f7f8f8"
LAND   <- "#e1dccd"
SEA    <- "#d7e4e9"
COAST  <- "#b4af9f"
GRAT   <- "#c4d6dc"
DESERT <- "#ece6d2"   # a pale field, not a vegetation map: see design/data/README.md
SAND   <- "#b0a07a"

COLS <- c(west = "#0f5f58", east = "#b56a05")
LAB  <- c(west = "through the Strait of Gibraltar",
          east = "down the Levant and the Nile")

PROJ <- "+proj=laea +lon_0=15 +lat_0=12 +datum=WGS84 +units=m +no_defs"

# --- data --------------------------------------------------------------------
d <- fread(IN)
stopifnot(nrow(d) > 0L, all(c("bird", "route", "year", "yday", "lon", "lat") %in% names(d)))
setorder(d, bird, yday)
days <- seq.int(min(d$yday), max(d$yday))
n_route <- d[, .(birds = uniqueN(bird)), by = route]

xy <- st_coordinates(st_transform(
  st_as_sf(d[, .(lon, lat)], coords = c("lon", "lat"), crs = 4326), PROJ))
d[, `:=`(x = xy[, 1], y = xy[, 2])]

message(sprintf("%d birds, %s, %d frames", uniqueN(d$bird),
                paste(n_route[, sprintf("%s %d", route, birds)], collapse = ", "),
                length(days)))

# A gap of more than a few days is a hole in the tracking, not a flight.
break_gaps <- function(dt, max_gap = 5L) {
  if (nrow(dt) < 2L) return(dt)
  br <- which(c(0L, diff(dt$yday)) > max_gap)
  if (!length(br)) return(dt)
  ins <- dt[br][, `:=`(x = NA_real_, y = NA_real_)]
  rbindlist(list(dt, ins))[order(yday, !is.na(x))]
}
by_bird <- lapply(split(d, by = "bird"), break_gaps)
birds <- names(by_bird)

# --- map window --------------------------------------------------------------
# Taken from the tracks with a margin rather than from round numbers, so the
# map is as tight as the data allow and fills its panel.
PAD  <- 0.07
XR   <- range(d$x); YR <- range(d$y)
XLIM <- XR + c(-1, 1) * diff(XR) * PAD
YLIM <- YR + c(-1, 1) * diff(YR) * PAD

PH   <- c(.045, .885)                                     # panel bottom and top
MAPW <- diff(PH) * H / diff(YLIM) * diff(XLIM) / W
MAPF <- c(.015, .015 + MAPW, PH)
LATF <- c(.015 + MAPW + .045, .985, PH)

# --- basemap -----------------------------------------------------------------
win  <- c(xmin = -40, xmax = 75, ymin = -45, ymax = 72)
land <- st_transform(st_make_valid(suppressWarnings(st_crop(
  st_union(st_make_valid(ne_countries(scale = 110, returnclass = "sf"))), win))), PROJ)

# Meridians and parallels as projected curves, drawn under the land so they show
# on the sea only. Sampling every degree keeps the curvature smooth.
gl <- c(
  lapply(seq(-30, 60, 15), function(L) st_linestring(cbind(rep(L, 116), seq(-45, 70, 1)))),
  lapply(seq(-30, 60, 15), function(L) st_linestring(cbind(seq(-40, 75, 1), rep(L, 116)))))
grat <- st_transform(st_sfc(gl, crs = 4326), PROJ)

# The Sahara as a pale field behind the tracks: the barrier the figure is about.
# A rectangle in degrees, not a vegetation map, and the caption does not claim
# otherwise.
sahara <- st_transform(st_sfc(st_polygon(list(rbind(
  c(-17, 18), c(37, 18), c(37, 31), c(-17, 31), c(-17, 18)))), crs = 4326), PROJ)
sahara <- suppressWarnings(st_intersection(sahara, land))

place <- function(lon, lat) st_coordinates(
  st_transform(st_sfc(st_point(c(lon, lat)), crs = 4326), PROJ))

# --- helpers -----------------------------------------------------------------
# Base R has no letter spacing, and a wide-set word is what makes a label read
# as a region rather than as a point.
text_spaced <- function(p, s, cex, col, gap = .45, family = SERIF) {
  ch  <- strsplit(s, "")[[1]]
  wd  <- vapply(ch, strwidth, numeric(1), cex = cex, family = family)
  adv <- wd + gap * strwidth("n", cex = cex, family = family)
  at  <- p[1] + cumsum(adv) - adv / 2 - sum(adv) / 2
  text(at, p[2], ch, cex = cex, col = col, family = family, adj = c(.5, .5))
}

# A tail that fades towards its oldest end reads as direction without an arrow.
taper <- function(x, y, col, n = 10L) {
  k <- length(x)
  if (k < 2L) return(invisible(NULL))
  cut <- unique(round(seq(1, k, length.out = min(n, k - 1L) + 1L)))
  for (i in seq_len(length(cut) - 1L)) {
    seg <- cut[i]:cut[i + 1L]
    a <- i / (length(cut) - 1L)
    if (a > .55) lines(x[seg], y[seg], col = adjustcolor(col, .13 * a), lwd = 6)
    lines(x[seg], y[seg], col = adjustcolor(col, .10 + .90 * a), lwd = .8 + 1.4 * a)
  }
}

month_at <- as.integer(format(as.Date(sprintf("2011-%02d-01", 7:12)), "%j"))

frames <- Sys.getenv("STORK_TEST")
if (!nzchar(frames)) frames <- tempfile("flywayframes")
dir.create(frames, showWarnings = FALSE, recursive = TRUE)
if (nzchar(Sys.getenv("STORK_TEST"))) days <- days[c(1L, 40L, 80L, 130L, length(days))]

# --- frames ------------------------------------------------------------------
for (dd in days) {
  agg_png(file.path(frames, sprintf("f%04d.png", dd)),
          width = W, height = H, res = 110, background = PAPER)

  # ---- map ------------------------------------------------------------------
  par(fig = MAPF, mar = c(0, 0, 0, 0), new = FALSE, family = SERIF)
  plot(NA, xlim = XLIM, ylim = YLIM, asp = 1, axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  u <- par("usr")
  rect(u[1], u[3], u[2], u[4], col = SEA, border = NA)
  plot(grat, col = GRAT, lwd = .5, add = TRUE)
  plot(land, col = LAND, border = NA, add = TRUE)
  plot(sahara, col = DESERT, border = NA, add = TRUE)
  plot(st_boundary(land), col = COAST, lwd = .6, add = TRUE)

  text_spaced(place(11, 24.5), "SAHARA", cex = .88, col = SAND, gap = .8)

  for (b in birds) {
    t    <- by_bird[[b]]
    col  <- COLS[[t$route[1L]]]
    past <- t[yday <= dd]
    if (nrow(past) < 2L) next
    lines(past$x, past$y, col = adjustcolor(col, .20), lwd = 1.3)
    tl <- past[yday > dd - TAIL]
    if (nrow(tl) >= 2L) taper(tl$x, tl$y, col)
    here <- past[!is.na(x)]
    if (nrow(here) && here$yday[nrow(here)] > dd - 3L) {
      points(here$x[nrow(here)], here$y[nrow(here)], pch = 19,
             col = adjustcolor(col, .18), cex = 2.4)
      points(here$x[nrow(here)], here$y[nrow(here)], pch = 21,
             bg = col, col = PAPER, cex = .95, lwd = .9)
    }
  }
  box(col = RULE, lwd = .8)

  # ---- latitude through the season -----------------------------------------
  par(fig = LATF, mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = range(days), ylim = c(-28, 57), axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  rect(par("usr")[1], 18, par("usr")[2], 31, col = "#f3eee2", border = NA)
  text(max(days) - 3, 24.5, "Sahara", adj = c(1, .5), cex = .66, col = SAND, family = SANS)
  abline(h = 0, col = RULE, lwd = .8, lty = 3)
  lat_at <- seq(-20, 40, 20)
  axis(2, at = lat_at,
       labels = ifelse(lat_at == 0, "equator",
                       paste0(abs(lat_at), "°", ifelse(lat_at > 0, "N", "S"))),
       col = NA, col.axis = FAINT, cex.axis = .66, tck = 0, line = -1.4, las = 1,
       family = SANS)
  axis(1, at = month_at, labels = c("July", "Aug", "Sept", "Oct", "Nov", "Dec"),
       col = RULE, col.axis = FAINT, cex.axis = .66, tck = -.009, lwd = .7,
       line = -1.1, family = SANS)

  for (b in birds) {
    t    <- by_bird[[b]]
    past <- t[yday <= dd]
    if (nrow(past) < 2L) next
    lines(past$yday, past$lat, col = adjustcolor(COLS[[t$route[1L]]], .7), lwd = 1.3)
  }
  abline(v = dd, col = adjustcolor(INK, .35), lwd = .9)

  ly <- -11
  for (r in names(COLS)) {
    segments(days[1] + 4, ly, days[1] + 16, ly, col = COLS[[r]], lwd = 2.6)
    text(days[1] + 21, ly, sprintf("%s (%d)", LAB[[r]], n_route[route == r]$birds),
         adj = c(0, .5), cex = .72, col = SOFT, family = SANS)
    ly <- ly - 5.5
  }

  # ---- titles and legend ----------------------------------------------------
  par(fig = c(0, 1, 0, 1), mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  text(.015, .928, "Two ways out of Europe", adj = c(0, .5), cex = 1.5,
       col = INK, family = SERIF)
  text(.015, .893,
       "White storks on autumn migration. 28 birds, one autumn each between 2008 and 2014, aligned by date.",
       adj = c(0, .5), cex = .78, col = SOFT, family = SANS)
  text(.985, .928, format(as.Date(dd - 1L, origin = "2011-01-01"), "%d %B"),
       adj = c(1, .5), cex = 1.15, col = SOFT, family = SERIF)

  text(.015, .020, "MPI-AB white stork tracking, Movebank Data Repository, CC0",
       adj = c(0, .5), cex = .67, col = FAINT, family = SANS)

  invisible(dev.off())
}

message(sprintf("rendered %d frames", length(days)))
if (nzchar(Sys.getenv("STORK_TEST"))) { message("test frames in ", frames); quit(save = "no") }

dir.create(dirname(OUT), showWarnings = FALSE, recursive = TRUE)
status <- system2("/opt/homebrew/bin/ffmpeg",
  c("-v", "error", "-y", "-framerate", FPS,
    # The frames are numbered by day of year, so the sequence starts at 182, not
    # at 1; without this ffmpeg looks for f0000.png and finds nothing.
    "-start_number", min(days),
    "-i", shQuote(file.path(frames, "f%04d.png")),
    "-c:v", "libx264", "-preset", "veryslow", "-crf", "24",
    "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an",
    shQuote(OUT)))
stopifnot(status == 0L)
message(sprintf("wrote %s (%.0f kB, %.1f s)", OUT, file.size(OUT) / 1024,
                length(days) / FPS))

unlink(frames, recursive = TRUE)
sessionInfo()
