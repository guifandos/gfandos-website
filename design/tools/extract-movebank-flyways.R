# Reduce four CC0 Movebank Data Repository packages to one small table of
# migration tracks, so that the raw files never enter this repository.
#
# The raw packages are large (175 MB for the three downloaded here) and they
# carry columns this site has no business republishing. What comes out is
# geometry only: species, an anonymous individual number, and a simplified
# sequence of coordinates.
#
# Datasets, all CC0 1.0 Universal, checked on the repository's own API:
#   Montagu's harrier    move.354   Trierweiler et al. 2013, Proc R Soc B
#   Egyptian vulture     move.1006  Buechley & Sekercioglu 2019
#   Caspian tern         hg1v55ct   Akesson, Lotberg & Rueda-Uribe 2022
#   White stork          move.743   MPIAB Argos white stork tracking
#
# A lesser black-backed gull package (move.494) was used here until December
# 2026 and was dropped: it is a displacement experiment in which 82 of its 127
# birds had their olfactory nerves sectioned or were translocated, and the 45
# that were left stayed in the Baltic without showing a route. The Caspian tern
# replaces it in the same corner of the map with a bird that does migrate to
# Africa, and that flaps rather than soars.
#
# The stork is not read from a raw file: it comes from the table that
# design/tools/extract-movebank-storks.R already wrote for the animation, so
# this script needs three downloads rather than four.
#
# Usage, from the root of the repository:
#   Rscript design/tools/extract-movebank-flyways.R <directory-of-downloads>

suppressPackageStartupMessages({
  library(data.table)
  library(sf)
})
suppressMessages(sf_use_s2(FALSE))
set.seed(20261208)

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L || !dir.exists(args[1]))
  stop("give the directory holding the downloaded Movebank CSVs")
DIR <- args[1]
OUT <- "design/data/flyway-tracks.csv"

# Everything outside this window is a fix that cannot be on a European-African
# flyway. Dropping them is a coordinate check, not a biological one.
WIN <- list(lon = c(-32, 62), lat = c(-38, 75))

# Argos location classes 3, 2 and 1 are the ones with a stated error radius
# under about 1.5 km. A and B have none at all, and Z is a failed fix. Keeping
# only 3-1 is the usual choice and it is what stops the map claiming a
# precision the sensor does not have.
ARGOS_KEEP <- c("3", "2", "1")

PROJ <- "+proj=laea +lon_0=15 +lat_0=12 +datum=WGS84 +units=m +no_defs"
TOL  <- 10000   # metres: simplification tolerance, below one pixel at the size
                # the figure is drawn, so nothing visible is lost
# A segment ends wherever the next fix is too far away in time or in space for
# the straight line between them to be anything the bird was seen to do. Argos
# duty cycles leave holes of days, and a line across one is an invented route,
# which is what made the first version of this figure unusable.
GAP  <- 2       # days between consecutive fixes
HOP  <- 500     # kilometres between consecutive fixes

# Great-circle distance in kilometres between consecutive positions. Written
# out rather than taken from geosphere, which is not already a dependency here.
geosphere_hav <- function(lon, lat) {
  r <- 6371
  p1 <- head(lat, -1) * pi / 180; p2 <- tail(lat, -1) * pi / 180
  dl <- (tail(lon, -1) - head(lon, -1)) * pi / 180
  a  <- sin((p2 - p1) / 2)^2 + cos(p1) * cos(p2) * sin(dl / 2)^2
  2 * r * asin(pmin(1, sqrt(a)))
}

find_one <- function(pattern) {
  f <- list.files(DIR, pattern = pattern, full.names = TRUE, recursive = TRUE)
  if (length(f) != 1L) stop("expected one file matching ", pattern, ", found ", length(f))
  f
}

read_track <- function(file, species, argos) {
  # Only the columns the figure needs. The tern package alone is 1.2 GB and
  # 4.4 million rows, and reading it whole is neither necessary nor quick.
  need <- c("timestamp", "location-long", "location-lat", "individual-local-identifier")
  d <- fread(file, showProgress = FALSE,
             select = if (argos) c(need, "argos:lc") else need)
  stopifnot(all(need %in% names(d)))
  if (argos) d <- d[as.character(`argos:lc`) %in% ARGOS_KEEP]
  d <- d[!is.na(`location-long`) & !is.na(`location-lat`)]
  d <- d[`location-long` %between% WIN$lon & `location-lat` %between% WIN$lat]
  d <- d[, .(id = as.character(`individual-local-identifier`),
             t = as.POSIXct(timestamp, tz = "UTC"),
             lon = `location-long`, lat = `location-lat`)]
  d <- d[!is.na(id) & id != ""]
  # One fix an hour is far finer than a 12 km simplification can use, and it
  # keeps the sort and the projection cheap on the larger packages.
  d[, hr := as.integer(as.numeric(t) %/% 3600)]
  d <- d[, .SD[1L], by = .(id, hr)]
  setorder(d, id, t)
  # A hole longer than GAP days starts a new segment, so no line is ever drawn
  # across a stretch the bird was not followed over.
  d[, seg := {
    dt <- c(0, diff(as.numeric(t))) / 86400
    dk <- c(0, geosphere_hav(lon, lat))
    cumsum(as.integer(dt > GAP | dk > HOP))
  }, by = id]
  d[, `:=`(species = species, hr = NULL)]
  d[]
}

simplify_tracks <- function(d) {
  # A segment is drawn as a line, so what the figure needs is its shape.
  # Casting each one to a LINESTRING and simplifying in metres drops the points
  # that sit on a straight run without moving the route anywhere.
  keep <- d[, .N, by = .(species, id, seg)][N >= 5L]
  d <- d[keep, on = .(species, id, seg)]
  if (!nrow(d)) return(d[0])
  parts <- lapply(split(d, by = c("species", "id", "seg"), drop = TRUE), function(k) {
    g <- st_sfc(st_linestring(as.matrix(k[, .(lon, lat)])), crs = 4326)
    g <- st_transform(st_simplify(st_transform(g, PROJ), dTolerance = TOL), 4326)
    xy <- st_coordinates(g)
    if (nrow(xy) < 2L) return(NULL)
    data.table(species = k$species[1L], id = k$id[1L], seg = k$seg[1L],
               seq = seq_len(nrow(xy)), lon = round(xy[, 1], 4), lat = round(xy[, 2], 4))
  })
  rbindlist(parts)
}

sets <- list(
  list(sp = "Circus pygargus",       argos = TRUE,
       pat = "^move\\.354__.*Proc_R_Soc_Lond_B\\.csv$"),
  list(sp = "Neophron percnopterus", argos = FALSE,
       pat = "^move\\.1006__.*-gps\\.csv$"),
  list(sp = "Hydroprogne caspia",    argos = FALSE,
       pat = "Caspian Terns.*2017-2020\\.csv$"))

raw <- rbindlist(lapply(sets, function(s) {
  d <- read_track(find_one(s$pat), s$sp, s$argos)
  message(sprintf("%-24s %7d fixes, %3d individuals", s$sp, nrow(d), uniqueN(d$id)))
  d
}))

out <- simplify_tracks(raw)

# The stork comes from the table the animation already uses, so no fourth
# download. It is autumn only and one position per bird per day, which is
# coarser than the rest; design/data/README.md says so and so does the figure.
st <- fread("design/data/stork-flyway-positions.csv")
setorder(st, bird, yday)
# The stork table is already one position per bird per day, so only the time
# rule can apply to it; three days is the gap its own animation uses.
st[, seg := cumsum(c(0L, as.integer(diff(yday) > 5L))), by = bird]
st <- st[, .(species = "Ciconia ciconia", id = as.character(bird),
             seg = seg, lon = round(lon, 4), lat = round(lat, 4))]
st[, seq := seq_len(.N), by = .(id, seg)]
st <- st[, .(species, id, seg, seq, lon, lat)]
out <- rbindlist(list(out, st), use.names = TRUE)

# The individual identifiers in these packages are the field codes of the
# original studies. Nothing here needs them, so they become numbers.
out[, id := sprintf("%s-%03d", substr(species, 1, 2), .GRP), by = .(species, id)]
setorder(out, species, id, seg, seq)

dir.create(dirname(OUT), showWarnings = FALSE, recursive = TRUE)
fwrite(out, OUT)
message(sprintf("\n%s: %d rows, %d individuals, %.0f kB",
                OUT, nrow(out), uniqueN(out$id), file.size(OUT) / 1024))
print(out[, .(individuals = uniqueN(id), vertices = .N), by = species])
sessionInfo()
