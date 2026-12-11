# The autumn migration of white storks, drawn as light on a dark map.
#
# This is a second treatment of the same table that
# design/tools/make-stork-flyway-animation.R draws on a pale basemap. The point
# of the dark version is that luminance can carry a quantity: each bird is a
# soft bloom, blooms add where birds overlap, and the two corridors therefore
# brighten on their own as the season funnels the birds into them. On a pale
# basemap that addition is invisible, which is the whole reason the background
# is dark here. See design/BRIEF.md, fifth amendment.
#
# Data: Data from: Study "MPIAB Argos white stork tracking (1991-2017)",
# Movebank Data Repository, https://datarepository.movebank.org/handle/10255/move.743,
# CC0 1.0. Provenance in design/data/README.md.
#
# The birds are not contemporaries. Each one contributes the autumn it was best
# tracked, between 2008 and 2014, and the frames are aligned on the calendar.
# Nothing here is modelled: every line is a track that was flown, and the
# legend says so rather than borrowing the language of a fitted route.
#
# Typography: Georgia and Helvetica Neue are the fallbacks the site's own font
# stacks declare after Literata and Familjen Grotesk (styles/lattice.scss).
# The web fonts ship as woff2, which FreeType cannot read.
#
# Usage, from the root of the repository:
#   Rscript design/tools/make-stork-night-animation.R
#   STORK_TEST=/tmp/f Rscript design/tools/make-stork-night-animation.R   # 5 frames

suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(rnaturalearth)
  library(ragg)
})

invisible(Sys.setlocale("LC_TIME", "C"))
suppressMessages(sf_use_s2(FALSE))

IN   <- "design/data/stork-flyway-positions.csv"
OUT  <- "media/stork-flyways-night.mp4"
FPS  <- 20
TAIL <- 14L
W    <- 1180L
H    <- 900L

SERIF <- "Georgia"
SANS  <- "Helvetica Neue"

# A dark ground that is still blue rather than black, so the warm birds read as
# warm. Land sits darker than the sea, as it does when you look down at night.
SEA    <- "#0b1a21"
LAND   <- "#14262e"
DESERT <- "#1b2a2b"
COAST  <- "#2f4a55"
GRAT   <- "#152a33"
EDGE   <- "#243b45"

TXT    <- "#e8eef0"
DIM    <- "#8ea3ac"
FAINT  <- "#5d737e"

# Both corridors glow; the hue only separates them. Keeping them in one warm
# family is what makes the bright clouds read as one quantity.
COLS <- c(west = "#ffd089", east = "#ff8f5a")
LAB  <- c(west = "west, through the Strait of Gibraltar",
          east = "east, down the Levant and the Nile")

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

break_gaps <- function(dt, max_gap = 5L) {   # a hole in the tracking, not a flight
  if (nrow(dt) < 2L) return(dt)
  br <- which(c(0L, diff(dt$yday)) > max_gap)
  if (!length(br)) return(dt)
  ins <- dt[br][, `:=`(x = NA_real_, y = NA_real_)]
  rbindlist(list(dt, ins))[order(yday, !is.na(x))]
}
by_bird <- lapply(split(d, by = "bird"), break_gaps)
birds <- names(by_bird)

# --- map window --------------------------------------------------------------
# Padded more in x than in y, so the tall track bundle leaves a column free on
# the right for the dial and the legend instead of being cropped for them.
XR <- range(d$x); YR <- range(d$y)
XLIM <- XR + c(-1, 1) * diff(XR) * .10
YLIM <- YR + c(-1, 1) * diff(YR) * .05

MAPH <- c(.035, .975)
MAPW <- diff(MAPH) * H / diff(YLIM) * diff(XLIM) / W
MAPF <- c(.012, .012 + MAPW, MAPH)
LATF <- c(.012 + MAPW + .058, .978, .578, .822)   # where the dial used to be

month_at <- as.integer(format(as.Date(sprintf("2011-%02d-01", 7:12)), "%j"))

# --- basemap -----------------------------------------------------------------
win  <- c(xmin = -40, xmax = 75, ymin = -45, ymax = 72)
land <- st_transform(st_make_valid(suppressWarnings(st_crop(
  st_union(st_make_valid(ne_countries(scale = 110, returnclass = "sf"))), win))), PROJ)

gl <- c(
  lapply(seq(-30, 60, 15), function(L) st_linestring(cbind(rep(L, 116), seq(-45, 70, 1)))),
  lapply(seq(-30, 60, 15), function(L) st_linestring(cbind(seq(-40, 75, 1), rep(L, 116)))))
grat <- st_transform(st_sfc(gl, crs = 4326), PROJ)

# A rectangle in degrees standing for the Sahara, not a vegetation map; the
# caption does not claim otherwise.
sahara <- st_transform(st_sfc(st_polygon(list(rbind(
  c(-17, 18), c(37, 18), c(37, 31), c(-17, 31), c(-17, 18)))), crs = 4326), PROJ)
sahara <- suppressWarnings(st_intersection(sahara, land))

place <- function(lon, lat) st_coordinates(
  st_transform(st_sfc(st_point(c(lon, lat)), crs = 4326), PROJ))

# --- helpers -----------------------------------------------------------------
text_spaced <- function(p, s, cex, col, gap = .45, family = SANS, font = 1) {
  ch  <- strsplit(s, "")[[1]]
  wd  <- vapply(ch, strwidth, numeric(1), cex = cex, family = family, font = font)
  adv <- wd + gap * strwidth("n", cex = cex, family = family, font = font)
  at  <- p[1] + cumsum(adv) - adv / 2 - sum(adv) / 2
  text(at, p[2], ch, cex = cex, col = col, family = family, font = font, adj = c(.5, .5))
}

# Bloom, faked with concentric translucent discs. Alpha accumulates where two
# birds overlap, which is the only reason this figure is dark.
GLOW_CEX <- c(7.0, 4.6, 3.0, 1.9, 1.15, .62)
GLOW_A   <- c(.030, .050, .085, .150, .330, 1)
glow <- function(x, y, col, s = 1) {
  for (i in seq_along(GLOW_CEX))
    points(x, y, pch = 19, cex = GLOW_CEX[i] * s, col = adjustcolor(col, GLOW_A[i]))
}

# A tail that fades towards its oldest end reads as direction without an arrow.
taper <- function(x, y, col, n = 9L) {
  k <- length(x)
  if (k < 2L) return(invisible(NULL))
  cut <- unique(round(seq(1, k, length.out = min(n, k - 1L) + 1L)))
  for (i in seq_len(length(cut) - 1L)) {
    seg <- cut[i]:cut[i + 1L]
    a <- i / (length(cut) - 1L)
    lines(x[seg], y[seg], col = adjustcolor(col, .22 * a), lwd = 5.5)
    lines(x[seg], y[seg], col = adjustcolor(col, .08 + .72 * a), lwd = .9 + 1.2 * a)
  }
}

frames <- Sys.getenv("STORK_TEST")
if (!nzchar(frames)) frames <- tempfile("nightframes")
dir.create(frames, showWarnings = FALSE, recursive = TRUE)
if (nzchar(Sys.getenv("STORK_TEST"))) days <- days[c(1L, 45L, 90L, 140L, length(days))]

# --- frames ------------------------------------------------------------------
for (dd in days) {
  agg_png(file.path(frames, sprintf("f%04d.png", dd)),
          width = W, height = H, res = 110, background = SEA)

  par(fig = MAPF, mar = c(0, 0, 0, 0), new = FALSE, family = SANS)
  plot(NA, xlim = XLIM, ylim = YLIM, asp = 1, axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  u <- par("usr")
  rect(u[1], u[3], u[2], u[4], col = SEA, border = NA)
  plot(grat, col = GRAT, lwd = .6, add = TRUE)
  plot(land, col = LAND, border = NA, add = TRUE)
  plot(sahara, col = DESERT, border = NA, add = TRUE)
  plot(st_boundary(land), col = COAST, lwd = .65, add = TRUE)

  text_spaced(place(11, 24.5), "SAHARA", cex = .62, col = "#4a6168", gap = .9)

  for (b in birds) {
    t    <- by_bird[[b]]
    col  <- COLS[[t$route[1L]]]
    past <- t[yday <= dd]
    if (nrow(past) < 2L) next
    lines(past$x, past$y, col = adjustcolor(col, .16), lwd = 1)
    tl <- past[yday > dd - TAIL]
    if (nrow(tl) >= 2L) taper(tl$x, tl$y, col)
  }
  for (b in birds) {                       # heads last, so no trail crosses a bloom
    t    <- by_bird[[b]]
    past <- t[yday <= dd][!is.na(x)]
    if (nrow(past) && past$yday[nrow(past)] > dd - 3L)
      glow(past$x[nrow(past)], past$y[nrow(past)], COLS[[t$route[1L]]])
  }
  rect(u[1], u[3], u[2], u[4], col = NA, border = EDGE, lwd = 1)

  # ---- latitude through the season -----------------------------------------
  # The same positions as the map, read as how far south each bird has got. It
  # is what the map cannot show: the two groups end four thousand kilometres
  # apart, and the gap opens in a few weeks rather than gradually.
  par(fig = LATF, mar = c(0, 0, 0, 0), new = TRUE, family = SANS)
  plot(NA, xlim = range(days), ylim = c(-30, 58), axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  rect(par("usr")[1], 18, par("usr")[2], 31, col = DESERT, border = NA)
  text(max(days) - 4, 24.5, "Sahara", adj = c(1, .5), cex = .52, col = "#4a6168",
       family = SANS)
  abline(h = 0, col = EDGE, lwd = .8, lty = 3)
  lat_at <- seq(-20, 40, 20)
  axis(2, at = lat_at,
       labels = ifelse(lat_at == 0, "eq.", paste0(abs(lat_at), ifelse(lat_at > 0, "N", "S"))),
       col = NA, col.axis = FAINT, cex.axis = .58, tck = 0, line = -1.5, las = 1,
       family = SANS)
  axis(1, at = month_at, labels = c("J", "A", "S", "O", "N", "D"),
       col = EDGE, col.axis = FAINT, cex.axis = .58, tck = -.02, lwd = .7,
       line = -1.2, family = SANS)
  for (b in birds) {
    t    <- by_bird[[b]]
    past <- t[yday <= dd]
    if (nrow(past) < 2L) next
    lines(past$yday, past$lat, col = adjustcolor(COLS[[t$route[1L]]], .65), lwd = 1)
  }
  abline(v = dd, col = adjustcolor(TXT, .30), lwd = .9)

  # ---- furniture ------------------------------------------------------------
  par(fig = c(0, 1, 0, 1), mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  L <- .012 + MAPW + .045                  # left edge of the right-hand column

  text(L, .945, "Two ways out of Europe", adj = c(0, .5), cex = 1.32,
       col = TXT, family = SERIF)
  text(L, .905, "Autumn migration, 28 birds,", adj = c(0, .5), cex = .72,
       col = DIM, family = SANS)
  text(L, .878, "one autumn each, 2008-2014.", adj = c(0, .5), cex = .72,
       col = DIM, family = SANS)

  text(.985, .848, toupper(format(as.Date(dd - 1L, origin = "2011-01-01"), "%d %b")),
       adj = c(1, .5), cex = .80, col = TXT, family = SANS, font = 2)

  # the species card, set rather than illustrated: no photograph is owned here
  segments(L, .545, .985, .545, col = EDGE, lwd = .9)
  text_spaced(c(L + .085, .508), "WHITE STORK", cex = .80, col = TXT, gap = .30,
              family = SANS, font = 2)
  text(L + .085, .473, "Ciconia ciconia", adj = c(.5, .5), cex = .76,
       col = DIM, family = SERIF, font = 3)
  segments(L, .440, .985, .440, col = EDGE, lwd = .9)

  ly <- .382
  glow(L + .022, ly, COLS[["west"]], s = .55)
  text(L + .055, ly, "Bright: where a bird is that day", adj = c(0, .5), cex = .68,
       col = DIM, family = SANS); ly <- ly - .042
  segments(L + .006, ly, L + .038, ly, col = adjustcolor(COLS[["west"]], .55), lwd = 1.4)
  text(L + .055, ly, "Lines: where it has flown", adj = c(0, .5), cex = .68,
       col = DIM, family = SANS); ly <- ly - .042
  text(L + .055, ly, "Nothing here is modelled.", adj = c(0, .5), cex = .68,
       col = FAINT, family = SANS)

  ly <- .245
  for (r in c("west", "east")) {
    glow(L + .022, ly, COLS[[r]], s = .5)
    text(L + .055, ly, sprintf("%s (%d)", LAB[[r]], n_route[route == r]$birds),
         adj = c(0, .5), cex = .66, col = DIM, family = SANS)
    ly <- ly - .042
  }

  last <- vapply(by_bird, function(t) {
    p <- t[yday <= dd][!is.na(x)]
    if (nrow(p)) p$lat[nrow(p)] else NA_real_
  }, numeric(1))
  crossed <- sum(last < 18, na.rm = TRUE)       # 18 N is the southern edge of the
  seen    <- sum(!is.na(last))                  # rectangle this figure calls Sahara
  segments(L, .170, .985, .170, col = EDGE, lwd = .9)
  text(L, .140, sprintf("%d of %d birds are south of the Sahara", crossed, seen),
       adj = c(0, .5), cex = .70, col = TXT, family = SANS)

  text(L, .105, "Berthold, Kaatz & Querner 2022, MPI-AB white stork tracking,", adj = c(0, .5),
       cex = .58, col = FAINT, family = SANS)
  text(L, .083, "Movebank Data Repository, doi 10.5441/001/1.k29d81dh, CC0.", adj = c(0, .5),
       cex = .58, col = FAINT, family = SANS)

  invisible(dev.off())
}

message(sprintf("rendered %d frames", length(days)))
if (nzchar(Sys.getenv("STORK_TEST"))) { message("test frames in ", frames); quit(save = "no") }

dir.create(dirname(OUT), showWarnings = FALSE, recursive = TRUE)
status <- system2("/opt/homebrew/bin/ffmpeg",
  c("-v", "error", "-y", "-framerate", FPS,
    "-start_number", min(days),                 # frames are numbered by day of year
    "-i", shQuote(file.path(frames, "f%04d.png")),
    "-c:v", "libx264", "-preset", "veryslow", "-crf", "23",
    "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an",
    shQuote(OUT)))
stopifnot(status == 0L)
message(sprintf("wrote %s (%.0f kB, %.1f s)", OUT, file.size(OUT) / 1024,
                length(days) / FPS))

unlink(frames, recursive = TRUE)
sessionInfo()
