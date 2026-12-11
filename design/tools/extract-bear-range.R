# Reduce the brown-bear range-expansion simulation of Pratzer et al. (2023) to
# the one small table the website figure needs.
#
# Source: the project repository of the paper, which is not part of this site:
#   Pratzer M, Nill L, Kuemmerle T, Zurell D, Fandos G (2023)
#   Large carnivore range expansion in Iberia in relation to different
#   scenarios of permeability of human-dominated landscapes.
#   Diversity and Distributions 29:75-88. doi:10.1111/ddi.13645
#   Open access, CC BY.
#
# The paper fits ensemble species distribution models for Ursus arctos on the
# Iberian Peninsula at 10 km resolution, converts the prediction to suitable
# habitat, and feeds that into a MigClim dispersal simulation run for ten
# dispersal steps under several assumptions about how permeable
# human-dominated land is. This script keeps two of those runs: the most
# restrictive (cells passable only up to 2.5% anthropogenic cover) and the
# most permissive (up to 25%).
#
# MigClim writes one integer per cell. The codes are not documented in the
# raster itself; they are read off the simulation's own stats file, where the
# per-step colonised counts match the counts of each code exactly:
#   0      not suitable, or suitable but outside the simulation
#   1      occupied at the start
#   101..110  newly colonised at dispersal step 1..10; the paper disperses
#             once a year, so the ten steps are ten years
#   30000  suitable habitat never reached by the simulation
#
# Usage, from the root of the website repository:
#   Rscript design/tools/extract-bear-range.R <path to the paper's repository>
#
# It writes design/data/bear-range-iberia.csv. The rasters themselves are not
# copied into this repository: only the derived table, which is what the figure
# reads.

suppressPackageStartupMessages(library(terra))

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) {
  stop("give the path to the paper's project repository as the only argument")
}
root <- args[[1]]
out  <- "design/data/bear-range-iberia.csv"

scen <- c(restrictive = "0.025", permissive = "0.25")

mask_path <- file.path(root, "Data/Mask/IBERIA_MASK_10km.tif")
if (!file.exists(mask_path)) stop("no Iberia mask at ", mask_path)
mask <- rast(mask_path)

read_run <- function(th) {
  f <- file.path(root, sprintf("Data/Dispersal/ursusarctos_th%s/ursusarctos_th%s_raster.asc", th, th))
  if (!file.exists(f)) stop("no dispersal raster at ", f)
  r <- rast(f)
  # The ascii grid carries no CRS. It is written on the same grid as the mask,
  # which is ETRS89-LAEA (EPSG:3035); assert that rather than assume it.
  stopifnot(identical(as.vector(ext(r)), as.vector(ext(mask))),
            identical(dim(r), dim(mask)))
  crs(r) <- crs(mask)
  r
}

runs <- lapply(scen, read_run)

# Check each run against its own summary file, so a silently truncated or
# re-run raster cannot pass unnoticed.
for (nm in names(scen)) {
  s <- read.delim(file.path(root, sprintf("Data/Dispersal/ursusarctos_th%s/ursusarctos_th%s_summary.txt",
                                          scen[[nm]], scen[[nm]])))
  v <- values(runs[[nm]])[, 1]
  stopifnot(sum(v == 1, na.rm = TRUE) == s$iniCount,
            sum(v >= 101 & v <= 110, na.rm = TRUE) == s$totColonized)
  message(sprintf("%s: %d initial, %d colonised, %d suitable but not reached",
                  nm, s$iniCount, s$totColonized, sum(v == 30000, na.rm = TRUE)))
}

land <- which(values(mask)[, 1] == 1)
xy   <- xyFromCell(mask, land)

d <- data.frame(
  x_km        = as.integer(round(xy[, 1] / 1000)),
  y_km        = as.integer(round(xy[, 2] / 1000)),
  restrictive = as.integer(values(runs$restrictive)[land, 1]),
  permissive  = as.integer(values(runs$permissive)[land, 1])
)

# Every code must be one we know how to draw.
ok <- c(0L, 1L, 101:110, 30000L)
stopifnot(all(d$restrictive %in% ok), all(d$permissive %in% ok))

dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
write.csv(d, out, row.names = FALSE)
message(sprintf("wrote %s: %d land cells of 10 km", out, nrow(d)))

sessionInfo()
