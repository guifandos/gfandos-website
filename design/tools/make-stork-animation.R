# Animate one annual cycle of white-stork migration from the daily positions
# written by design/tools/extract-stork-tracks.R.
#
# Data: Fandos G, Rotics S, Sapir N, Fiedler W, Kaatz M, Wikelski M, Nathan R,
# Zurell D (2020), Proceedings of the Royal Society B 287:20201799
# (doi:10.1098/rspb.2020.1799), published on Dryad at
# doi:10.5061/dryad.x0k6djhgx. Provenance in design/data/README.md.
#
# 2014 is drawn because it is the year with most birds tracked (26 of the 35).
# The birds are coloured by how far south they go, which is the point the
# figure makes: the same species, the same year, three very different journeys.
#
# Usage, from the root of the repository:
#   Rscript design/tools/make-stork-animation.R

suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(rnaturalearth)
  library(ragg)
})

invisible(Sys.setlocale("LC_TIME", "C"))  # month names, not the machine locale

IN   <- "design/data/stork-daily-positions.csv"
OUT  <- "media/stork-migration.mp4"
YEAR <- 2014L
FPS  <- 30
TAIL <- 18L   # days drawn at full strength behind each bird

INK  <- "#16252d"
SOFT <- "#4a616c"
RULE <- "#ccd6da"
PAPER<- "#f7f8f8"
LAND <- "#e5e0d5"
SEA  <- "#e4ebed"
COAST<- "#cfc9bc"

COLS <- c("southern Africa" = "#0f5f58",
          "the Sahel"       = "#c0760a",
          "Iberia"          = "#6b7f8a")

d <- fread(IN)
d[, date := as.IDate(date)]
y <- d[year(date) == YEAR]
stopifnot(nrow(y) > 0L)
y[, doy := as.integer(date) - as.integer(as.IDate(sprintf("%d-01-01", YEAR))) + 1L]

# Where each bird spends the far end of its year, taken from its own
# southernmost daily position. Nothing here is assigned by hand.
grp <- y[, .SD[which.min(lat)], by = tag][
  , .(tag, winters = fifelse(lat < 0, "southern Africa",
                      fifelse(lat < 30, "the Sahel", "Iberia")))]
y <- grp[y, on = "tag"]
message(sprintf("%d birds in %d: %s", uniqueN(y$tag), YEAR,
                paste(sprintf("%s %d", names(table(grp$winters)), table(grp$winters)),
                      collapse = ", ")))

XLIM <- c(-13, 41)
YLIM <- c(-36, 57)

# Planar cropping: s2 rejects some of the Natural Earth loops outright, and the
# map is drawn in plain longitude-latitude anyway.
suppressMessages(sf_use_s2(FALSE))
world <- suppressWarnings(st_crop(
  st_make_valid(ne_countries(scale = 110, returnclass = "sf")),
  c(xmin = XLIM[1] - 6, xmax = XLIM[2] + 6,
    ymin = YLIM[1] - 6, ymax = YLIM[2] + 6)))

# asp = 1 fits the map into whichever of the two panel dimensions is the tighter
# and crops the other, so size the panel to the window instead of guessing.
PH   <- c(.035, .875)                      # panel top and bottom, as fractions
MAPW <- diff(PH) * 720 / diff(YLIM) * diff(XLIM) / 1280
MAPF <- c(.015, .015 + MAPW, PH)

tags <- sort(unique(y$tag))
by_tag <- split(y[order(date)], by = "tag")

# A gap of more than a few days is a hole in the tracking, not a flight. Break
# the line there instead of drawing a straight edge across it.
break_gaps <- function(dt, max_gap = 5L) {
  if (nrow(dt) < 2L) return(dt)
  g <- c(0L, diff(as.integer(dt$date)))
  br <- which(g > max_gap)
  if (!length(br)) return(dt)
  ins <- dt[br]
  ins[, `:=`(lon = NA_real_, lat = NA_real_)]
  rbindlist(list(dt, ins))[order(date, is.na(lon) == FALSE)]
}
by_tag <- lapply(by_tag, break_gaps)

# STORK_TEST=<dir> draws three frames into that directory and stops, so the
# layout can be checked without rendering the whole year.
test_dir <- Sys.getenv("STORK_TEST")
frames <- if (nzchar(test_dir)) test_dir else tempfile("storkframes")
dir.create(frames, showWarnings = FALSE, recursive = TRUE)
days <- if (nzchar(test_dir)) c(60L, 250L, 330L) else seq.int(1L, 365L)

month_at <- as.integer(format(as.Date(sprintf("%d-%02d-01", YEAR, 1:12)), "%j"))

for (dd in days) {
  agg_png(file.path(frames, sprintf("f%04d.png", dd)),
          width = 1280, height = 720, res = 110, background = PAPER)
  par(family = "sans")

  # ---- the map -----------------------------------------------------------
  par(fig = MAPF, mar = c(0, 0, 0, 0), new = FALSE)
  plot(NA, xlim = XLIM, ylim = YLIM, asp = 1, axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  u <- par("usr")
  rect(u[1], u[3], u[2], u[4], col = SEA, border = NA)
  plot(st_geometry(world), col = LAND, border = COAST, lwd = .35, add = TRUE)

  for (tg in tags) {
    t <- by_tag[[as.character(tg)]]
    col <- COLS[[t$winters[1L]]]
    past <- t[doy <= dd]
    if (nrow(past) < 2L) next
    lines(past$lon, past$lat, col = adjustcolor(col, .22), lwd = 1.5)
    tail_ <- past[doy > dd - TAIL]
    if (nrow(tail_) >= 2L) {
      # A wide translucent stroke under the line reads as a glow and keeps the
      # recent days legible where many birds follow the same corridor.
      lines(tail_$lon, tail_$lat, col = adjustcolor(col, .16), lwd = 5.5)
      lines(tail_$lon, tail_$lat, col = col, lwd = 1.9)
    }
    here <- past[!is.na(lon)]
    if (nrow(here) && here$doy[nrow(here)] > dd - 3L) {
      points(here$lon[nrow(here)], here$lat[nrow(here)], pch = 19,
             col = adjustcolor(col, .20), cex = 2.2)
      points(here$lon[nrow(here)], here$lat[nrow(here)], pch = 21,
             bg = col, col = PAPER, cex = .9, lwd = .8)
    }
  }
  box(col = RULE)

  # ---- latitude through the year -----------------------------------------
  par(fig = c(MAPF[2] + .05, .985, PH), mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(1, 365), ylim = YLIM, axes = FALSE, xlab = "", ylab = "",
       xaxs = "i", yaxs = "i")
  abline(h = 0, col = RULE, lwd = 1, lty = 3)
  text(3, 1.5, "equator", adj = c(0, 0), cex = .62, col = SOFT)
  lat_at <- seq(-30, 50, 20)
  axis(2, at = lat_at,
       labels = paste0(abs(lat_at), "°", ifelse(lat_at < 0, "S", "N")),
       col = RULE, col.axis = SOFT, cex.axis = .62, tck = -.012, lwd = .8,
       line = -1.1, las = 1)
  axis(1, at = month_at, labels = c("J","F","M","A","M","J","J","A","S","O","N","D"),
       col = RULE, col.axis = SOFT, cex.axis = .62, tck = -.012, lwd = .8, line = -1.1)

  for (tg in tags) {
    t <- by_tag[[as.character(tg)]]
    col <- COLS[[t$winters[1L]]]
    past <- t[doy <= dd]
    if (nrow(past) < 2L) next
    lines(past$doy, past$lat, col = adjustcolor(col, .75), lwd = 1.5)
  }
  abline(v = dd, col = adjustcolor(INK, .45), lwd = 1)

  # ---- titles and legend --------------------------------------------------
  par(fig = c(0, 1, 0, 1), mar = c(0, 0, 0, 0), new = TRUE)
  plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "")
  text(.015, .955, sprintf("White storks, %d", YEAR), adj = c(0, .5),
       cex = 1.25, font = 2, col = INK)
  text(.015, .915, "26 birds tracked by GPS through one annual cycle",
       adj = c(0, .5), cex = .78, col = SOFT)
  text(.985, .955,
       format(as.Date(dd - 1L, origin = sprintf("%d-01-01", YEAR)), "%d %B"),
       adj = c(1, .5), cex = 1.05, col = INK)

  lx <- .015
  for (i in seq_along(COLS)) {
    segments(lx, .012, lx + .022, .012, col = COLS[i], lwd = 3)
    txt <- sprintf("winters in %s (%d)", names(COLS)[i], sum(grp$winters == names(COLS)[i]))
    text(lx + .028, .012, txt, adj = c(0, .5), cex = .70, col = SOFT)
    lx <- lx + .030 + strwidth(txt, cex = .70) + .030
  }
  text(.985, .012, "Fandos et al. 2020, Proc. R. Soc. B", adj = c(1, .5),
       cex = .66, col = SOFT)

  invisible(dev.off())
}

message(sprintf("rendered %d frames", length(days)))
if (nzchar(test_dir)) { message("test frames in ", test_dir); quit(save = "no") }

dir.create(dirname(OUT), showWarnings = FALSE, recursive = TRUE)
status <- system2("/opt/homebrew/bin/ffmpeg",
  c("-v", "error", "-y", "-framerate", FPS,
    "-i", shQuote(file.path(frames, "f%04d.png")),
    "-c:v", "libx264", "-preset", "veryslow", "-crf", "24",
    "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an",
    shQuote(OUT)))
stopifnot(status == 0L)
message(sprintf("wrote %s (%.0f kB, %.1f s)", OUT, file.size(OUT) / 1024,
                length(days) / FPS))

unlink(frames, recursive = TRUE)
sessionInfo()
