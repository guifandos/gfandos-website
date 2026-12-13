# Four species on the same two flyways, drawn as thin translucent tracks on a
# dark map. Where many tracks run together the lines add up and the corridor
# brightens; that accumulation is the figure's only argument, and it is why the
# ground is dark. See design/BRIEF.md, fifth amendment.
#
# Every track is observed. Nothing is modelled, interpolated or smoothed beyond
# a 12 km simplification that drops redundant vertices on straight runs.
#
# Data: four CC0 1.0 packages of the Movebank Data Repository, reduced to
# design/data/flyway-tracks.csv by design/tools/extract-movebank-flyways.R.
# The raw files are not in this repository. Provenance in design/data/README.md.
#
# Typography: Georgia and Helvetica Neue are the fallbacks the site's own font
# stacks declare after Literata and Familjen Grotesk (styles/lattice.scss).
#
# Usage, from the root of the repository:
#   Rscript design/tools/make-flyway-map.R

suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(rnaturalearth)
  library(ragg)
})
suppressMessages(sf_use_s2(FALSE))
invisible(Sys.setlocale("LC_TIME", "C"))

IN  <- "design/data/flyway-tracks.csv"
OUT <- "images/derived/flyway-map-1020.png"
WEB <- "images/derived/flyway-map-1020.webp"
W   <- 1020L

SERIF <- "Georgia"
SANS  <- "Helvetica Neue"

SEA   <- "#0b1a21"
LAND  <- "#172b33"
COAST <- "#35525e"
GRAT  <- "#142730"
EDGE  <- "#22383f"
TXT   <- "#e8eef0"
DIM   <- "#8ea3ac"
FAINT <- "#5d737e"

# Colour separates the species and groups them by how they fly: warm for the
# two that soar (stork, vulture), cool for the two that flap (harrier, tern).
# Okabe-Ito hues, chosen so that each pair also differs in lightness and the
# four stay apart under deuteranopia and protanopia; the previous palette
# turned harrier, stork and vulture into one khaki. The legend has the two
# soaring species on its first row and the two flapping ones on its second.
SP <- data.table(
  species = c("Ciconia ciconia", "Neophron percnopterus", "Circus pygargus", "Hydroprogne caspia"),
  common  = c("White stork",     "Egyptian vulture",      "Montagu's harrier", "Caspian tern"),
  col     = c("#E69F00",         "#F0E442",               "#009E73",           "#56B4E9"),
  # Read from each package's dc.identifier.doi on the repository's API, not
  # from memory. Order follows the species column above.
  doi     = c("10.5441/001/1.k29d81dh", "10.5441/001/1.385gk270",
              "10.5441/001/1.tb272jc1", "10.5441/001/1.hg1v55ct"))

PROJ <- "+proj=laea +lon_0=15 +lat_0=12 +datum=WGS84 +units=m +no_defs"

d <- fread(IN)
stopifnot(nrow(d) > 0L, all(c("species", "id", "seg", "seq", "lon", "lat") %in% names(d)))
stopifnot(all(d$species %in% SP$species))
setorder(d, species, id, seg, seq)

xy <- st_coordinates(st_transform(
  st_as_sf(d[, .(lon, lat)], coords = c("lon", "lat"), crs = 4326), PROJ))
d[, `:=`(x = xy[, 1], y = xy[, 2])]

# Out-and-back spikes. A single Argos fix that lands far from the bird and is
# followed by one back where it was draws a straight spoke out of a wintering
# area, which the eye reads as a flight. A vertex is dropped when both legs to
# it are longer than FAR metres and the two fixes either side of it lie closer
# together than BACK times the shorter leg; this repeats until none is left.
# Only vertices are dropped, so every line still drawn joins two real fixes.
FAR  <- 4e4
BACK <- .5
despike <- function(x, y) {
  keep <- rep(TRUE, length(x))
  repeat {
    i <- which(keep)
    if (length(i) < 3L) break
    a <- head(i, -2); b <- i[-c(1L, length(i))]; c <- tail(i, -2)
    ab <- sqrt((x[b] - x[a])^2 + (y[b] - y[a])^2)
    bc <- sqrt((x[c] - x[b])^2 + (y[c] - y[b])^2)
    ac <- sqrt((x[c] - x[a])^2 + (y[c] - y[a])^2)
    spike <- ab > FAR & bc > FAR & ac < BACK * pmin(ab, bc)
    if (!any(spike)) break
    keep[b[which(spike)[1L]]] <- FALSE
  }
  keep
}
# Both rules apply to the harrier only, the one species tracked by Argos: its
# fixes are sparse and coarse, so its duty-cycle gaps leave fragments of two
# or three fixes that draw as straight spokes across the Sahel. A fragment of
# fewer than MIN_FIX fixes is too short to show a route and is not drawn. The
# GPS species keep every vertex, since a short out-and-back there can be a
# real foraging trip.
MIN_FIX <- 4L
ARGOS   <- "Circus pygargus"
n0 <- nrow(d)
d <- d[d[, .I[if (species[1L] %in% ARGOS) despike(x, y) else rep(TRUE, .N)],
         by = .(species, id, seg)]$V1]
n1 <- nrow(d)
d <- d[!(species %in% ARGOS & d[, .N, by = .(species, id, seg)][d, on = .(species, id, seg)]$N < MIN_FIX)]
message(sprintf("harrier: dropped %d spike vertices and %d vertices in fragments under %d fixes",
                n0 - n1, n1 - nrow(d), MIN_FIX))
print(d[, .N, by = species])

counts <- d[, .(birds = uniqueN(id)), by = species]
message(paste(sprintf("%s: %d", counts$species, counts$birds), collapse = ", "))

# --- window ------------------------------------------------------------------
# From the bulk of the positions rather than their extremes, so that one bird
# in South Africa does not stretch the window and empty the middle. The few
# that fall outside simply run off the edge.
XR <- quantile(d$x, c(.004, .996)); YR <- quantile(d$y, c(.004, .996))
XLIM <- XR + c(-1, 1) * diff(XR) * .06
YLIM <- YR + c(-1, 1) * diff(YR) * .04

# The map fills the whole canvas, so the land runs to the edge with the tracks
# instead of stopping at a panel border. The canvas takes the window's shape.
H <- as.integer(round(W * diff(YLIM) / diff(XLIM)))
MAPF <- c(0, 1, 0, 1)

gl <- c(
  lapply(seq(-30, 60, 15), function(L) st_linestring(cbind(rep(L, 125), seq(-45, 79, 1)))),
  lapply(seq(-30, 60, 15), function(L) st_linestring(cbind(seq(-45, 80, 1), rep(L, 126)))))
grat <- st_transform(st_sfc(gl, crs = 4326), PROJ)

text_spaced <- function(p, s, cex, col, gap = .45, family = SANS, font = 1) {
  ch  <- strsplit(s, "")[[1]]
  wd  <- vapply(ch, strwidth, numeric(1), cex = cex, family = family, font = font)
  adv <- wd + gap * strwidth("n", cex = cex, family = family, font = font)
  at  <- p[1] + cumsum(adv) - adv / 2 - sum(adv) / 2
  text(at, p[2], ch, cex = cex, col = col, family = family, font = font, adj = c(.5, .5))
}

# --- draw --------------------------------------------------------------------
agg_png(OUT, width = W, height = H, res = 130, background = SEA)

par(fig = MAPF, mar = c(0, 0, 0, 0), family = SANS)
plot(NA, xlim = XLIM, ylim = YLIM, asp = 1, axes = FALSE, xlab = "", ylab = "",
     xaxs = "i", yaxs = "i")
u <- par("usr")
rect(u[1], u[3], u[2], u[4], col = SEA, border = NA)

# asp = 1 widens the window past XLIM and YLIM to fill the panel, so the area
# actually drawn is only known once the panel exists. Reading it back and
# unprojecting its border gives the degrees the basemap has to cover. Guessing
# instead left a straight crop edge running down Asia through several
# attempts at this figure.
edge <- rbind(cbind(seq(u[1], u[2], length.out = 90), u[3]),
              cbind(seq(u[1], u[2], length.out = 90), u[4]),
              cbind(u[1], seq(u[3], u[4], length.out = 90)),
              cbind(u[2], seq(u[3], u[4], length.out = 90)))
ll  <- st_coordinates(st_transform(
  st_as_sf(data.frame(x = edge[, 1], y = edge[, 2]), coords = c("x", "y"), crs = PROJ), 4326))
win <- c(xmin = max(-179, min(ll[, 1]) - 5), xmax = min(179, max(ll[, 1]) + 5),
         ymin = max(-89,  min(ll[, 2]) - 5), ymax = min(89,  max(ll[, 2]) + 5))
message(sprintf("basemap covers lon %.0f..%.0f, lat %.0f..%.0f",
                win[1], win[2], win[3], win[4]))

# Four of the 177 country polygons stay invalid after st_make_valid, and one of
# those, projected, becomes a filled block. Whatever is still invalid after the
# crop is dropped rather than drawn.
clean <- function(x) {
  x <- st_make_valid(suppressWarnings(st_crop(st_make_valid(x), win)))
  x <- x[!st_is_empty(x) & !is.na(st_is_valid(x)) & st_is_valid(x), ]
  st_transform(x, PROJ)
}
land  <- clean(ne_countries(scale = 110, returnclass = "sf"))
coast <- clean(ne_coastline(scale = 110, returnclass = "sf"))

plot(grat, col = GRAT, lwd = .5, add = TRUE)
plot(st_geometry(land), col = LAND, border = NA, add = TRUE)
plot(st_geometry(coast), col = COAST, lwd = .55, add = TRUE)

# Species in order of how many tracks each has, most first, so the sparse ones
# are not buried under the dense ones.
ord <- counts[order(-birds)]$species
for (sp in ord) {
  col <- SP[species == sp]$col
  for (t in split(d[species == sp], by = c("id", "seg"), drop = TRUE)) {
    if (nrow(t) < 2L) next
    lines(t$x, t$y, col = adjustcolor(col, .14), lwd = 1.8)   # the halo
    lines(t$x, t$y, col = adjustcolor(col, .38), lwd = .5)    # the line itself
  }
}

# --- furniture ---------------------------------------------------------------
par(fig = c(0, 1, 0, 1), mar = c(0, 0, 0, 0), new = TRUE)
plot(NA, xlim = c(0, 1), ylim = c(0, 1), axes = FALSE, xlab = "", ylab = "",
     xaxs = "i", yaxs = "i")

# No title and no source lines: the caption on the page carries both. What
# stays is the key, large enough to read on a phone, over the open Atlantic in
# the top left corner, which no track reaches.
step <- .034 * W / H * 1.3
ly <- 1 - .035
rect(.018, ly - (nrow(SP) - .4) * step, .40, ly + .6 * step,
     col = adjustcolor(SEA, .82), border = NA)
for (i in seq_len(nrow(SP))) {
  r <- SP[i]
  n <- counts[species == r$species]$birds
  segments(.032, ly, .072, ly, col = r$col, lwd = 4)
  text(.086, ly, sprintf("%s (%d)", r$common, n), adj = c(0, .5),
       cex = 1.05, col = TXT, family = SANS)
  ly <- ly - step
}

invisible(dev.off())

if (nzchar(Sys.which("cwebp"))) {
  system2("cwebp", c("-q", "90", shQuote(OUT), "-o", shQuote(WEB)), stdout = NULL, stderr = NULL)
  unlink(OUT)
  message(sprintf("wrote %s (%.0f kB)", WEB, file.size(WEB) / 1024))
} else {
  message(sprintf("cwebp not found; left %s (%.0f kB)", OUT, file.size(OUT) / 1024))
}
sessionInfo()
