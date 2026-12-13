# Where people have looked, year by year, from GBIF. Every record, no taxonomic
# split: the figure is about spatial and temporal bias in recording effort, and
# a breakdown by group was getting in the way of saying it.
#
# Two different things are asked of GBIF here, and they must not be confused.
#
#   The pattern comes from the map API's density tiles, which are hexagonal
#   bins built from a pre-aggregated cube. Their totals run about twice the
#   exact count and must never be quoted, but the overcount does not trend with
#   latitude, so the pattern they give is comparable across the map.
#
#   They must be asked for in EPSG:3857. In EPSG:4326 the same endpoint returns
#   totals that are not merely approximate but wrong, and wrong in both
#   directions: measured on 9 December 2026, a hexagon in the Chukchi Sea came
#   back as 187,456,528 records where the occurrence API counts 3,371, and one
#   off the Aleutians as 6,666 where the true figure is 138,600. The error does
#   not sit only at the poles. Every version of this figure before that date
#   used 4326 and its map was fiction. The check at the bottom of this script
#   exists so that cannot happen again quietly. Mercator is cut at about 85
#   degrees, so the highest latitudes are simply not in the data; that is worth
#   saying in the caption and is better than inventing them.
#
#   The numbers come from the occurrence search API with limit=0, which returns
#   the exact count for the filter. That is what the counter on screen shows.
#
# Filters: hasCoordinate=true and hasGeospatialIssue=false. Records without
# coordinates cannot be mapped and records without a year cannot be placed in
# time, so both are out of the figure and out of the counter. The caption gives
# the measured share rather than an adjective.
#
# Land only, since 9 December 2026. The figure is about where people have
# looked on land; records at sea (seabirds, marine mammals, fish surveys) are
# real but they are not what the globe is drawn to show, and drawn as dots on a
# dark ocean they read as noise. Two halves, kept as close as the API allows:
#
#   The counter and the bars count the records GBIF places inside a country's
#   land boundary in GADM, summed over the GADM_LEVEL_0_GID facet. That is
#   still an exact count from the occurrence API, decided record by record.
#
#   The map cannot be split record by record: a hexagon's total mixes land and
#   sea. So the cut is made on the hexagon. A hexagon is KEPT IF ANY OF IT IS
#   LAND in the mask that colours the globe (design/data/relief.rds, Natural
#   Earth 1:50m countries on a 0.2 degree grid), and its dot is drawn at the
#   centre of its land part. A hexagon wholly at sea goes. A threshold on the
#   land fraction was tried and rejected: at 5 per cent it already drops Hawaii,
#   the Azores, the Canaries and the Galapagos, whose hexagons are 1 to 4 per
#   cent land and whose records are mostly on that land. The cost of keeping a
#   coastal hexagon whole is that its dot also carries the near-shore records
#   the counter leaves out; on a logarithmic brightness scale that difference
#   does not show, and the caption says what the counter counts.
#
#   Hexagons that come back from the tile spanning the whole map (they straddle
#   the antimeridian and protolite unwraps them into a band round the world) are
#   dropped too. Their centroid lands near longitude 0, which is wrong, and they
#   hold a few hundredths of a per cent of the total.
#
# Usage, from the root of the repository:
#   Rscript design/tools/extract-gbif-effort.R

suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(protolite)
  library(jsonlite)
  library(terra)
})
suppressMessages(sf_use_s2(FALSE))

OUT_CELLS  <- "design/data/gbif-effort-cells.csv"
OUT_COUNTS <- "design/data/gbif-effort-counts.csv"
OUT_HEXES  <- "design/data/gbif-effort-hexes.csv"
RELIEF     <- "design/data/relief.rds"
TMP <- file.path(tempdir(), "gbiftiles")

HEX   <- 70L                      # hexagons across the one EPSG:4326 tile at z=0
YEAR0 <- 1900L
ENDS  <- seq(1905L, 2025L, by = 5L)
FILT  <- "&hasCoordinate=true&hasGeospatialIssue=false"

ua <- "gfandos-website figure script"

# --- the exact counts, which are the only numbers the figure may show --------
count_of <- function(y1, y2) {
  u <- sprintf("https://api.gbif.org/v1/occurrence/search?year=%d,%d%s&limit=0",
               y1, y2, FILT)
  as.numeric(fromJSON(u)$count)
}

# Records on land: the same filter, broken down by the GADM country it falls
# in. A record outside every GADM country is at sea, or on ground GADM does not
# cover, and is not in the facet. The facet must come back whole, so the limit
# is far above the number of countries and the script stops if it is reached.
land_of <- function(y1, y2) {
  u <- sprintf(paste0("https://api.gbif.org/v1/occurrence/search?year=%d,%d%s",
                      "&limit=0&facet=gadmLevel0Gid&facetLimit=1000"), y1, y2, FILT)
  f <- fromJSON(u)$facets
  stopifnot(nrow(f) == 1L, f$field == "GADM_LEVEL_0_GID",
            nrow(f$counts[[1]]) < 1000L)
  sum(as.numeric(f$counts[[1]]$count))
}

counts <- rbindlist(lapply(ENDS, function(e) {
  r <- data.table(year_end = e, records = count_of(YEAR0, e),
                  land = land_of(YEAR0, e))
  message(sprintf("  counts to %d: %s, on land %s", e,
                  format(r$records, big.mark = ","), format(r$land, big.mark = ",")))
  r
}))
stopifnot(all(counts$land <= counts$records), all(counts$land > 0))

# --- the pattern -------------------------------------------------------------
dir.create(file.path(TMP, "0", "0"), recursive = TRUE, showWarnings = FALSE)
tile_of <- function(y1, y2) {
  f <- file.path(TMP, "0", "0", "0.mvt")
  u <- sprintf(paste0("https://api.gbif.org/v2/map/occurrence/density/0/0/0.mvt",
                      "?bin=hex&hexPerTile=%d&srs=EPSG%%3A3857&year=%d,%d"),
               HEX, y1, y2)
  unlink(f)
  if (download.file(u, f, quiet = TRUE, headers = c("User-Agent" = ua)) != 0)
    stop("tile request failed for ", y1, "-", y2)
  if (!file.exists(f) || file.size(f) == 0) return(NULL)
  g <- read_mvt_sf(f)[["occurrence"]]
  if (is.null(g) || !nrow(g)) return(NULL)
  # protolite hands the tile back georeferenced to lon/lat whichever srs was
  # asked for, so the centroids are degrees and need no conversion.
  xy <- suppressWarnings(st_coordinates(st_centroid(st_geometry(g))))
  list(cells = data.table(lon = round(xy[, 1], 3), lat = round(xy[, 2], 3),
                          total = as.numeric(g$total)),
       geom = st_geometry(g))
}

last_geom <- NULL; last_cells <- NULL
cells <- rbindlist(lapply(ENDS, function(e) {
  r <- tile_of(YEAR0, e)
  if (is.null(r)) stop("no tile for ", e)
  if (e == max(ENDS)) {
    last_geom  <<- r$geom
    last_cells <<- copy(r$cells)[, gi := .I]
  }
  message(sprintf("  tiles to %d: %d cells", e, nrow(r$cells)))
  r$cells[, year_end := e][, .(year_end, lon, lat, total)]
}))
cells[, total := as.integer(total)]
setorder(cells, year_end, lon, lat)

# --- which hexagons are land ------------------------------------------------
# The grid is the same in every tile and the last one is cumulative, so its
# hexagons are all of them. Each is measured against the land mask: the share
# of mask cells inside it that are land, and the centre of those land cells.
REL <- readRDS(RELIEF)
mask <- rast(nrows = REL$nrow, ncols = REL$ncol, xmin = -180, xmax = 180,
             ymin = -90, ymax = 90, crs = "EPSG:4326")
values(mask) <- as.integer(t(REL$land))
on_land <- function(lon, lat) REL$land[cbind(
  pmin(REL$nrow, as.integer((90 - lat) / 180 * REL$nrow) + 1L),
  pmin(REL$ncol, as.integer((lon + 180) / 360 * REL$ncol) + 1L))]

wide <- vapply(seq_along(last_geom), function(i) {
  b <- st_bbox(last_geom[i]); unname(b["xmax"] - b["xmin"]) > 90
}, logical(1))
ex <- as.data.table(terra::extract(mask, vect(last_geom), xy = TRUE, ID = TRUE))
setnames(ex, 2L, "land")
hexes <- ex[, {
  l <- land == 1L
  if (!any(l)) list(land_frac = 0, land_lon = NA_real_, land_lat = NA_real_) else {
    cx <- mean(x[l]); cy <- mean(y[l])
    # A land part shaped like a bay or an archipelago can have its centre in
    # the sea; then the dot goes to the land cell nearest that centre.
    if (!on_land(cx, cy)) {
      k <- which(l)[which.min((x[l] - cx)^2 + (y[l] - cy)^2)]
      cx <- x[k]; cy <- y[k]
    }
    list(land_frac = mean(l), land_lon = cx, land_lat = cy)
  }
}, by = ID]
hexes <- merge(last_cells[, .(gi, lon, lat)], hexes, by.x = "gi", by.y = "ID")
hexes[, wraps := wide[gi]]
hexes[, keep := land_frac > 0 & !wraps]
hexes[, `:=`(land_frac = round(land_frac, 4), land_lon = round(land_lon, 3),
             land_lat = round(land_lat, 3))]
stopifnot(!anyDuplicated(hexes[, .(lon, lat)]),
          all(cells[, paste(lon, lat)] %in% hexes[, paste(lon, lat)]),
          hexes[keep == TRUE, all(on_land(land_lon, land_lat))])
w <- cells[year_end == max(ENDS)][hexes, on = .(lon, lat)]
message(sprintf(paste0("\nhexagons kept: %d of %d (%d at sea, %d wrapping); ",
                       "share of the last tile's total kept: %.4f"),
                hexes[keep == TRUE, .N], nrow(hexes),
                hexes[land_frac == 0 & !wraps, .N], hexes[wraps == TRUE, .N],
                w[keep == TRUE, sum(as.numeric(total))] / w[, sum(as.numeric(total))]))

dir.create("design/data", showWarnings = FALSE, recursive = TRUE)
fwrite(counts, OUT_COUNTS)
fwrite(cells,  OUT_CELLS)
fwrite(hexes[, .(lon, lat, land_frac, land_lon, land_lat, wraps, keep)], OUT_HEXES)
message(sprintf("\n%s: %d rows, %.0f kB", OUT_COUNTS, nrow(counts), file.size(OUT_COUNTS)/1024))
message(sprintf("%s: %d rows, %.0f kB", OUT_CELLS, nrow(cells), file.size(OUT_CELLS)/1024))
message(sprintf("%s: %d rows, %.0f kB", OUT_HEXES, nrow(hexes), file.size(OUT_HEXES)/1024))
print(cells[, .(cells = .N), by = year_end][c(1, .N)])

# --- does the tile still tell the truth? -------------------------------------
# A handful of hexagons, spread over latitude, counted exactly by sending their
# own polygon to the occurrence API. The ratio should sit near two and show no
# trend with latitude. If it does not, the map is wrong and must not be drawn.
# Only hexagons the figure keeps are sampled, since those are the ones drawn.
exact_in <- function(poly) {
  p <- st_coordinates(poly)[, 1:2]
  if (!identical(p[1, ], p[nrow(p), ])) p <- rbind(p, p[1, ])
  if (sum((p[-1, 1] - p[-nrow(p), 1]) * (p[-1, 2] + p[-nrow(p), 2])) > 0)
    p <- p[rev(seq_len(nrow(p))), ]                     # GBIF wants it widdershins
  w <- sprintf("POLYGON((%s))", paste(sprintf("%.4f %.4f", p[, 1], p[, 2]),
                                      collapse = ","))
  u <- paste0("https://api.gbif.org/v1/occurrence/search?limit=0&year=",
              YEAR0, ",", max(ENDS), FILT, "&geometry=",
              URLencode(w, reserved = TRUE))
  tryCatch(as.numeric(fromJSON(u)$count), error = function(e) NA_real_)
}
set.seed(1)
last <- last_cells[hexes[keep == TRUE, .(gi)], on = "gi"][total > 1000]
last[, band := cut(abs(lat), c(0, 30, 50, 65, 90))]
chk <- last[, .SD[sample(.N, 1L)], by = band]
message("\ncheck of tile totals against exact counts:")
rat <- numeric(0)
for (k in seq_len(nrow(chk))) {
  Sys.sleep(1.5)                                   # the API answers 429 if rushed
  r <- exact_in(last_geom[chk$gi[k]])
  if (!is.na(r) && r > 0) rat <- c(rat, chk$total[k] / r)
  message(sprintf("  lat %6.1f  tile %12s  exact %12s  %s", chk$lat[k],
                  format(round(chk$total[k]), big.mark = ","),
                  format(round(r), big.mark = ","),
                  if (is.na(r) || r == 0) "-" else sprintf("%.1fx", chk$total[k] / r)))
}
if (length(rat) >= 3 && (min(rat) < .5 || max(rat) > 6))
  warning("tile totals no longer track the exact counts; do not draw this map")
sessionInfo()
