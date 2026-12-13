# Reduce the Movebank white-stork GPS file to one position per bird per day for
# the autumn migration, and label each bird by the route it took.
#
# Source: Data from: Study "MPIAB Argos white stork tracking (1991-2017)",
# Movebank Data Repository, https://datarepository.movebank.org/handle/10255/move.743,
# CC0 1.0. The files are not in this repository; design/data/README.md says how
# to fetch them. Usage, from the root of the repository:
#
#   Rscript design/tools/extract-movebank-storks.R <gps.csv> <reference-data.csv>

suppressPackageStartupMessages(library(data.table))

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("give the gps csv and the reference csv, in that order")
gps_file <- args[[1]]
ref_file <- args[[2]]
out <- "design/data/stork-flyway-positions.csv"

WINDOW <- c(182L, 365L)  # 1 July to 31 December, the autumn migration
MIN_DAYS <- 140L         # days inside the window a bird must have to be drawn

# --- positions ---------------------------------------------------------------
g <- fread(gps_file, showProgress = FALSE,
           select = c("location-long", "location-lat", "timestamp",
                      "individual-local-identifier", "manually-marked-outlier"))
setnames(g, c("lon", "lat", "ts", "bird", "outlier"))
g <- g[!(tolower(outlier) %in% "true") & is.finite(lon) & is.finite(lat)]
g[, date := as.IDate(substr(ts, 1L, 10L))]
stopifnot(!anyNA(g$date))
g[, `:=`(year = year(date), yday = yday(date))]
g <- g[yday %between% WINDOW]

daily <- g[, .(lon = mean(lon), lat = mean(lat), n = .N), by = .(bird, year, yday)]
setorder(daily, bird, year, yday)

# One annual cycle per individual: the one with most days inside the window, so
# that no bird is drawn twice and no line is a composite of two of its years.
best <- daily[, .(days = .N), by = .(bird, year)][days >= MIN_DAYS][
  order(bird, -days)][, .SD[1L], by = bird]
daily <- daily[best[, .(bird, year)], on = .(bird, year)]

# --- route -------------------------------------------------------------------
# Taken from each bird's own positions, not assigned: the longitude at which it
# is between 28 and 33 N, the strip just south of the Mediterranean. A bird west
# of the prime meridian there came through the Strait of Gibraltar; one east of
# 25 E came down the Levant.
band <- daily[lat %between% c(28, 33), .(lon_min = min(lon), lon_max = max(lon)), by = bird]
band[, route := fifelse(lon_min < 0, "west", fifelse(lon_max > 25, "east", NA_character_))]
if (anyNA(band$route)) {
  message("birds crossing between 0 and 25 E, dropped: ",
          paste(band[is.na(route)]$bird, collapse = ", "))
  band <- band[!is.na(route)]
}
daily <- band[, .(bird, route)][daily, on = "bird", nomatch = NULL]

# --- where the birds were ringed ---------------------------------------------
# Only two columns are read. The reference table also carries the name of the
# person who fitted each tag, and no personal name goes into this repository.
ref <- fread(ref_file, showProgress = FALSE, select = c("animal-id", "study-site"))
setnames(ref, c("bird", "site"))
ref[, site := sub(".*,\\s*", "", site)]
site <- ref[unique(daily[, .(bird)]), on = "bird"]

# --- checks ------------------------------------------------------------------
# As with the Dryad tracks, test the rate rather than the raw step: gaps make
# two consecutive rows legitimately distant, but no stork flies 700 km a day for
# weeks on end.
daily[, step := {
  r <- 6371
  dx <- c(NA, diff(lon)) * cos(lat * pi / 180) * pi / 180 * r
  dy <- c(NA, diff(lat)) * pi / 180 * r
  sqrt(dx^2 + dy^2) / c(NA, diff(yday))
}, by = bird]
message(sprintf("speed: median %.0f, 99th %.0f, max %.0f km/day",
                median(daily$step, na.rm = TRUE),
                quantile(daily$step, .99, na.rm = TRUE),
                max(daily$step, na.rm = TRUE)))
stopifnot(max(daily$step, na.rm = TRUE) < 700)
daily[, step := NULL]

cov <- daily[, .(birds = uniqueN(bird)), by = yday]
message(sprintf("%d birds (%s), years %s",
                uniqueN(daily$bird),
                paste(band[, .N, by = route][, sprintf("%s %d", route, N)], collapse = ", "),
                paste(sort(unique(daily$year)), collapse = ", ")))
message(sprintf("ringed in: %s",
                paste(site[, .N, by = site][order(-N)][, sprintf("%s %d", site, N)],
                      collapse = ", ")))
message(sprintf("birds on screen per day: min %d, median %d, max %d",
                min(cov$birds), as.integer(median(cov$birds)), max(cov$birds)))
message(sprintf("extent: lon %.1f to %.1f, lat %.1f to %.1f",
                min(daily$lon), max(daily$lon), min(daily$lat), max(daily$lat)))
stopifnot(nrow(cov) == diff(WINDOW) + 1L, min(cov$birds) >= 15L)

daily[, `:=`(lon = round(lon, 4), lat = round(lat, 4))]
setcolorder(daily, c("bird", "route", "year", "yday", "lon", "lat", "n"))
fwrite(daily, out)
message("wrote ", out, ": ", nrow(daily), " bird-days")

sessionInfo()
