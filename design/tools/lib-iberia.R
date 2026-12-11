# Real Iberian geography with a made-up surface on it, shared by the diagrams
# that need a map which is not a result (design/BRIEF.md 12.1).
#
# Coast and borders are Natural Earth 1:50m (rnaturalearthdata, public
# domain); the shading is the Natural Earth shaded relief already in
# design/data/relief.rds. The surface is simulated from a fixed seed: a sum of
# Gaussian bumps at two scales on the logit scale, placed inside Spain and
# Portugal. Every figure that uses it says "simulated" on the map.
#
# Sourced by make-monitoring-cycle.R and make-rangestep-figure.R, from the
# repository root.

suppressPackageStartupMessages({
  library(sf)
  library(terra)
})

# The map grid and everything drawn from Natural Earth. bb: lon min, lon max,
# lat min, lat max. The projection is equirectangular, true at 40 N.
iberia_setup <- function(bb = c(-9.7, 4.5, 35.7, 44.0), res = 0.04) {
  sf_use_s2(FALSE)
  cosl <- cos(40 * pi / 180)
  ne  <- st_make_valid(st_as_sf(rnaturalearthdata::countries50)[, "adm0_a3"])
  box <- st_as_sfc(st_bbox(c(xmin = bb[1] - 1, xmax = bb[2] + 1,
                             ymin = bb[3] - 1, ymax = bb[4] + 1), crs = st_crs(ne)))
  land <- suppressWarnings(suppressMessages(st_intersection(ne, box)))
  iber <- land[land$adm0_a3 %in% c("ESP", "PRT"), ]
  stopifnot(nrow(iber) == 2)
  r <- rast(xmin = bb[1], xmax = bb[2], ymin = bb[3], ymax = bb[4],
            resolution = res, crs = "EPSG:4326")
  xy <- xyFromCell(r, seq_len(ncell(r)))
  # Shaded relief, 0.2 degree with row 1 at 90 N, resampled to the map grid.
  rel <- readRDS("design/data/relief.rds")
  R  <- rast(rel$relief, extent = ext(-180, 180, -90, 90), crs = "EPSG:4326")
  hs <- as.matrix(resample(R, r, method = "bilinear"), wide = TRUE)
  hs <- pmin(pmax((hs - 128) / (230 - 128), 0), 1)
  g <- list(
    bb = bb, cosl = cosl, aspect = (bb[4] - bb[3]) / ((bb[2] - bb[1]) * cosl),
    land = land, iber = iber, r = r,
    in_ib   = !is.na(as.matrix(rasterize(vect(iber), r), wide = TRUE)),
    on_land = !is.na(as.matrix(rasterize(vect(land), r), wide = TRUE)),
    lon = matrix(xy[, 1], nrow(r), ncol(r), byrow = TRUE),
    lat = matrix(xy[, 2], nrow(r), ncol(r), byrow = TRUE),
    hs = hs,
    rings = lapply(st_geometry(st_cast(land, "MULTIPOLYGON")), function(m)
      unlist(m, recursive = FALSE)))
  stopifnot(!anyNA(hs[g$on_land]))
  g
}

# A simulated surface on the probability scale, the same for the same seed.
iberia_sim <- function(g, seed, intercept = -.6) {
  set.seed(seed)
  eta <- matrix(intercept, nrow(g$r), ncol(g$r))
  bumps <- function(K, smin, smax, asd) {
    cl <- st_coordinates(suppressMessages(st_sample(st_union(g$iber), K)))
    for (k in seq_len(K)) {
      s <- runif(1, smin, smax); a <- rnorm(1, 0, asd)
      eta <<- eta + a * exp(-(((g$lon - cl[k, 1]) * g$cosl)^2 + (g$lat - cl[k, 2])^2) / (2 * s^2))
    }
  }
  bumps(12, .90, 2.0, 1.4)              # broad structure
  bumps(70, .15, .45, 1.1)              # local patches
  plogis(eta)
}

# An array for rasterImage(): sea in `sea` (NA leaves it transparent), other
# land in grey, Spain and Portugal coloured by `ib_rgb` (a cells x 3 matrix in
# 0-1, cells in column-major order, or one colour), all shaded by the relief.
iberia_image <- function(g, ib_rgb, sea, other = "#dde3e5", relief = .38) {
  n <- nrow(g$r); m <- ncol(g$r)
  if (is.character(ib_rgb)) ib_rgb <- matrix(col2rgb(ib_rgb) / 255, n * m, 3, byrow = TRUE)
  img <- array(0, c(n, m, if (is.na(sea)) 4 else 3))
  if (is.na(sea)) img[, , 4] <- g$on_land
  for (ch in 1:3) {
    z <- matrix(if (is.na(sea)) 1 else col2rgb(sea)[ch] / 255, n, m)
    z[g$on_land] <- col2rgb(other)[ch] / 255 * (.80 + .20 * g$hs[g$on_land])
    z[g$in_ib]   <- matrix(ib_rgb[, ch], n, m)[g$in_ib] * (1 - relief + relief * g$hs[g$in_ib])
    img[, , ch] <- z
  }
  img
}

# Draws the image with coast and borders over it, lower-left corner at x0, y0
# and w wide; returns the height used.
iberia_draw <- function(g, img, x0, y0, w, line = "#4a616c", frame = "#ccd6da") {
  h <- w * g$aspect; bb <- g$bb
  rasterImage(img, x0, y0, x0 + w, y0 + h, interpolate = TRUE)
  tx <- function(lo) x0 + (lo - bb[1]) / (bb[2] - bb[1]) * w
  ty <- function(la) y0 + (la - bb[3]) / (bb[4] - bb[3]) * h
  clip(x0, x0 + w, y0, y0 + h)
  for (cty in g$rings) for (p in cty) polygon(tx(p[, 1]), ty(p[, 2]), border = line, lwd = 1)
  do.call(clip, as.list(par("usr")))
  if (!is.na(frame)) rect(x0, y0, x0 + w, y0 + h, border = frame, lwd = 1)
  invisible(h)
}
