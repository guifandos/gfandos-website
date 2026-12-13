# A shaded relief and a land mask for the globe, reduced to something small
# enough to live in the repository.
#
# Source: Natural Earth, SR_50M (shaded relief, 10800 x 5400, plate carree).
# Natural Earth is in the public domain and asks for no permission or credit,
# though the figure credits it anyway. The original is 58 MB, which has no
# business in a website repository, so this writes a reduced copy: one byte per
# cell of relief and one bit of land mask, on a grid chosen to be a little
# finer than the globe is ever drawn at.
#
# Usage, from the root of the repository:
#   Rscript design/tools/extract-relief.R [path-to-SR_50M.tif]
#   Rscript design/tools/extract-relief.R --mask-only
#
# Without an argument it downloads the raster to a temporary directory.
# --mask-only rebuilds the land mask inside the existing relief.rds and leaves
# the relief itself alone, so it needs no download.
#
# The land mask rasterizes each country polygon as it comes. It must not union
# them first: with s2 switched off, st_union treated Russia, which crosses the
# antimeridian, as a polygon going the long way round, and the mask written on
# that basis (until 9 December 2026) had the Norwegian Sea and the Denmark
# Strait as land and Scandinavia and Siberia as sea, a band from about 55 to 80
# degrees north. The checks at the end catch that if it ever comes back.

suppressPackageStartupMessages({
  library(terra)
  library(rnaturalearth)
  library(sf)
})

OUT <- "design/data/relief.rds"
NC  <- 1800L                       # columns; rows are half that
NR  <- NC %/% 2L
URL <- "https://naturalearth.s3.amazonaws.com/50m_raster/SR_50M.zip"

grid <- rast(nrows = NR, ncols = NC, xmin = -180, xmax = 180,
             ymin = -90, ymax = 90, crs = "EPSG:4326")
land_mask <- function() {
  land <- ne_countries(scale = 50, returnclass = "sf")
  m <- rasterize(vect(st_geometry(land)), grid, background = 0)
  mask <- matrix(values(m)[, 1] > 0 & !is.na(values(m)[, 1]), nrow = NR,
                 ncol = NC, byrow = TRUE)
  at <- function(lon, lat) mask[as.integer((90 - lat) / 180 * NR) + 1L,
                                as.integer((lon + 180) / 360 * NC) + 1L]
  stopifnot("land mask is wrong at known points" =
    at(20, 66) && at(100, 66) && at(178, 66) && at(-3, 40) && at(-40, 72) &&
    !at(-5, 66) && !at(-30, 66) && !at(-170, 66) && !at(-150, 40))
  mask
}

src <- commandArgs(trailingOnly = TRUE)[1]
if (identical(src, "--mask-only")) {
  old <- readRDS(OUT)
  stopifnot(old$nrow == NR, old$ncol == NC)
  mask <- land_mask()
  message(sprintf("mask cells changed: %d of %d", sum(old$land != mask), length(mask)))
  old$land <- mask
  saveRDS(old, OUT, compress = "xz")
  message(sprintf("%s: %.0f kB, %.1f%% land", OUT, file.size(OUT) / 1024, 100 * mean(mask)))
  quit(save = "no")
}
if (is.na(src)) {
  d <- file.path(tempdir(), "ne_sr")
  dir.create(d, showWarnings = FALSE)
  z <- file.path(d, "SR_50M.zip")
  message("downloading ", URL)
  if (download.file(URL, z, quiet = TRUE, mode = "wb") != 0) stop("download failed")
  unzip(z, exdir = d)
  src <- file.path(d, "SR_50M.tif")
}
stopifnot(file.exists(src))

r <- rast(src)
message(sprintf("source: %d x %d", ncol(r), nrow(r)))

# A plain resample would take one pixel in six and lose the small ranges the
# relief is there to show; aggregating by the mean keeps them as texture.
fact <- c(ncol(r) %/% NC, nrow(r) %/% NR)
r <- aggregate(r, fact = fact, fun = "mean", na.rm = TRUE)
r <- resample(r, rast(nrows = NR, ncols = NC, xmin = -180, xmax = 180,
                      ymin = -90, ymax = 90, crs = "EPSG:4326"), method = "bilinear")

relief <- matrix(as.integer(round(values(r)[, 1])), nrow = NR, ncol = NC, byrow = TRUE)
relief[is.na(relief)] <- 255L
storage.mode(relief) <- "integer"
stopifnot(min(relief) >= 0, max(relief) <= 255)

mask <- land_mask()

dir.create("design/data", showWarnings = FALSE, recursive = TRUE)
saveRDS(list(relief = relief, land = mask, nrow = NR, ncol = NC,
             source = "Natural Earth SR_50M, public domain"),
        OUT, compress = "xz")
message(sprintf("%s: %d x %d, %.0f kB, %.1f%% land",
                OUT, NR, NC, file.size(OUT) / 1024, 100 * mean(mask)))
sessionInfo()
