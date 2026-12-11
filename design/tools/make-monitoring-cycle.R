# One season of passive monitoring, drawn as the cycle it is.
#
# Cameras and recorders go out, their cards come back, software finds the
# animals, a person checks the labels, the detections become histories, an
# occupancy model turns them into a map, and the map says where to put the
# cameras and recorders next season. The figure shows that flow and nothing
# else: it is a diagram under design/BRIEF.md 12.1, not a figure of results,
# and the caption says it is illustrative.
#
# Steps done by people (field deployment, collecting the cards, checking the
# labels) are drawn in ochre outline; steps done by software are filled in
# teal. BRIEF 12 asks that where a model's output is checked by a person, the
# figure show that step; here it sits between the classifier and the model.
# The only tools named are the ones the project runs: MegaDetector and
# SpeciesNet on the images, BirdNET on the recordings.
#
# The map is real geography with a made-up surface. Coast and borders are
# Natural Earth 1:50m (rnaturalearthdata, public domain), the shading is the
# Natural Earth shaded relief already in design/data/relief.rds, and the
# occupancy painted over Spain and Portugal is simulated from a fixed seed: a
# sum of Gaussian bumps at two scales through a logit link. It is labelled
# "occupancy, simulated" inside the figure. No species data, real or
# unpublished, goes into it.
#
# Two layouts: a wide one, the cycle as a loop, for the desktop column, and a
# tall one, a single column with the return arrow up the side, for a phone.
# The page picks between them with <picture>.
#
# Fonts: Georgia, Helvetica Neue and Menlo, the fallbacks lattice.scss already
# declares after Literata, Familjen Grotesk and DM Mono, which the site serves
# as woff2 and FreeType cannot read (see design/PENDIENTE.md 3septies).
#
# Usage: Rscript design/tools/make-monitoring-cycle.R

suppressPackageStartupMessages(library(ragg))

OUT_WIDE   <- "images/derived/monitoring-cycle-1848.webp"
OUT_NARROW <- "images/derived/monitoring-cycle-780.webp"
SEED <- 20261209

# The site's own palette (styles/lattice.scss).
INK   <- "#16252d"; SOFT <- "#4a616c"; RULE <- "#ccd6da"; PAPER <- "#f7f8f8"
ACC   <- "#0f5f58"   # deep teal: done by software
ACC_SOFT <- "#d5e5e2"
MARK  <- "#b87309"   # ochre: done by people
SERIF <- "Georgia"; SANS <- "Helvetica Neue"

# --- the cycle ---------------------------------------------------------------
STEPS <- data.frame(
  id    = c("field", "cards", "ai", "review", "hist", "model", "maps", "next"),
  title = c("Field deployment", "SD cards", "AI detection", "Expert review",
            "Detection histories", "Occupancy model", "Maps", "Where to sample next"),
  sub   = c("cameras and recorders", "collected and copied",
            "images: MegaDetector, SpeciesNet\naudio: BirdNET",
            "labels checked by hand", "site by visit", "with imperfect detection",
            "occupancy, simulated", "new sites, from the maps"),
  glyph = c("field", "files", "detections", "reviewed", "occasions", "fit", "maps", "sites"),
  who   = c("people", "people", "software", "people", "software", "software",
            "software", "software"),
  stringsAsFactors = FALSE)
rownames(STEPS) <- STEPS$id

# --- simulated occupancy on real Iberian geography -----------------------------
source("design/tools/lib-iberia.R")
geo <- iberia_setup()
ASPECT <- geo$aspect                    # map height / width
psi <- iberia_sim(geo, SEED)
ramp <- colorRamp(c("#eef4f2", "#a9cfc6", "#4d998d", "#0f5f58", "#073b36"))
img  <- iberia_image(geo, ramp(psi) / 255, sea = PAPER)
draw_map <- function(x0, y0, w) iberia_draw(geo, img, x0, y0, w, line = SOFT, frame = RULE)

# --- glyphs ------------------------------------------------------------------
# What each step handles, drawn in a unit square: a camera trap and a recorder
# on the ground, a stack of frames, a frame with a detection box, a list being
# ticked, a detection history, a fitted curve, an outline with a patch, an
# outline with proposed sites. Schematic; none of them encodes a value.
glyph <- function(type, x, y, s, col, fill, lwd) {
  X <- function(u) x + u * s; Y <- function(v) y + v * s
  outline <- function() polygon(X(c(.04, .40, .62, .96, .86, .52, .18)),
                                Y(c(.30, .08, .22, .14, .70, .90, .74)),
                                border = col, lwd = lwd, col = fill)
  switch(type,
    field = {
      segments(X(.00), Y(.06), X(1.0), Y(.06), col = col, lwd = lwd)
      segments(X(.30), Y(.06), X(.30), Y(.30), col = col, lwd = lwd)
      rect(X(.06), Y(.30), X(.54), Y(.86), col = fill, border = col, lwd = lwd)
      symbols(X(.30), Y(.54), circles = s * .12, inches = FALSE, add = TRUE, fg = col, lwd = lwd)
      rect(X(.12), Y(.72), X(.24), Y(.80), col = col, border = NA)
      segments(X(.80), Y(.06), X(.80), Y(.22), col = col, lwd = lwd)
      rect(X(.66), Y(.22), X(.94), Y(.70), col = fill, border = col, lwd = lwd)
      for (k in 0:2) segments(X(.72), Y(.34 + k * .11), X(.88), Y(.34 + k * .11), col = col, lwd = lwd * .7)
    },
    files = {
      for (k in 2:0) rect(X(.06 + k * .11), Y(.08 + k * .11), X(.60 + k * .11),
                          Y(.54 + k * .11), col = fill, border = col, lwd = lwd)
      lines(X(c(.12, .25, .34, .46, .56)), Y(c(.14, .34, .25, .40, .14)), col = col, lwd = lwd)
    },
    detections = {
      rect(X(.04), Y(.10), X(.96), Y(.84), border = col, lwd = lwd)
      rect(X(.30), Y(.26), X(.70), Y(.64), border = col, lwd = lwd, lty = 2)
      rect(X(.30), Y(.64), X(.56), Y(.75), col = col, border = NA)
    },
    reviewed = {
      for (k in 0:3) segments(X(.06), Y(.16 + k * .17), X(.60), Y(.16 + k * .17), col = col, lwd = lwd)
      lines(X(c(.60, .73, .97)), Y(c(.50, .33, .82)), col = col, lwd = lwd * 1.7)
    },
    occasions = {
      on <- c(1, 0, 0, 1, 0, 1, 1, 0, 0, 0, 1, 0)
      k <- 0
      for (j in 2:0) for (i in 0:3) {
        k <- k + 1
        rect(X(.04 + i * .24), Y(.12 + j * .25), X(.22 + i * .24), Y(.30 + j * .25),
             col = if (on[k] == 1) col else NA, border = col, lwd = lwd * .6)
      }
    },
    fit = {
      segments(X(.06), Y(.08), X(.06), Y(.88), col = col, lwd = lwd * .7)
      segments(X(.06), Y(.08), X(.96), Y(.08), col = col, lwd = lwd * .7)
      u <- seq(0, 1, length.out = 40)
      lines(X(.06 + .88 * u), Y(.14 + .68 / (1 + exp(-9 * (u - .5)))), col = col, lwd = lwd * 1.4)
    },
    maps = {
      outline()
      polygon(X(c(.30, .50, .66, .58, .38)), Y(c(.40, .32, .46, .66, .62)), border = NA, col = col)
    },
    sites = {
      outline()
      for (p in list(c(.30, .50), c(.64, .62), c(.58, .32))) {
        symbols(X(p[1]), Y(p[2]), circles = s * .08, inches = FALSE, add = TRUE, fg = col, lwd = lwd)
        segments(X(p[1] - .14), Y(p[2]), X(p[1] + .14), Y(p[2]), col = col, lwd = lwd * .8)
        segments(X(p[1]), Y(p[2] - .14), X(p[1]), Y(p[2] + .14), col = col, lwd = lwd * .8)
      }
    })
}

# --- arrows ------------------------------------------------------------------
# A cubic from p0 leaving in direction d0 to p1 arriving in direction d1, with
# the line stopped short of the tip so the head is a clean point.
arrow <- function(p0, d0, p1, d1, col = INK, lwd = 3, head = 18, k = NULL) {
  if (is.null(k)) k <- sqrt(sum((p1 - p0)^2)) * .45
  t <- seq(0, 1, length.out = 100)
  b <- cbind((1 - t)^3, 3 * (1 - t)^2 * t, 3 * (1 - t) * t^2, t^3)
  x <- drop(b %*% c(p0[1], p0[1] + d0[1] * k, p1[1] - d1[1] * k, p1[1]))
  y <- drop(b %*% c(p0[2], p0[2] + d0[2] * k, p1[2] - d1[2] * k, p1[2]))
  j <- max(which(sqrt((x - p1[1])^2 + (y - p1[2])^2) > head * .7))
  lines(x[1:j], y[1:j], col = col, lwd = lwd, lend = 1)
  a <- atan2(d1[2], d1[1])
  polygon(p1[1] + head * c(0, cos(a + pi - .4), cos(a + pi + .4)),
          p1[2] + head * c(0, sin(a + pi - .4), sin(a + pi + .4)), col = col, border = NA)
}

# --- one step ------------------------------------------------------------------
# A box with its glyph, a title and one line under it. People: ochre outline on
# paper. Software: filled teal. The maps step is drawn separately, larger.
style <- function(id) {
  if (STEPS[id, "who"] == "people")
    list(fill = PAPER, border = MARK, lwd = 4, glyph = MARK, title = INK, sub = SOFT)
  else list(fill = ACC, border = ACC, lwd = 1.6, glyph = "#ffffff", title = "#ffffff", sub = ACC_SOFT)
}
step_box <- function(id, x, y, bw, bh, cex_t, cex_s, pad = 18) {
  st <- style(id)
  rect(x, y, x + bw, y + bh, col = st$fill, border = st$border, lwd = st$lwd)
  # Glyph sized as for a one-line box, so the text column lines up throughout.
  gs <- (bh - (length(sub_lines(id)) - 1) * lead(cex_s)) * .44
  glyph(STEPS[id, "glyph"], x + pad, y + (bh - gs) / 2, gs, st$glyph, st$fill, 2.2)
  tx <- x + pad * 2 + gs
  room <- x + bw - pad - tx
  sub <- sub_lines(id)
  stopifnot(strwidth(STEPS[id, "title"], cex = cex_t, family = SANS, font = 2) <= room,
            strwidth(sub, cex = cex_s, family = SERIF) <= room)
  # Title and lines under it, as a block centred in the box.
  ys <- y + bh / 2 - (seq_len(1 + length(sub)) - 1 - length(sub) / 2) * lead(cex_s)
  text(tx, ys[1], STEPS[id, "title"], adj = c(0, .5), cex = cex_t, col = st$title,
       family = SANS, font = 2)
  text(tx, ys[-1], sub, adj = c(0, .5), cex = cex_s, col = st$sub, family = SERIF)
}
sub_lines <- function(id) strsplit(STEPS[id, "sub"], "\n", fixed = TRUE)[[1]]
lead <- function(cex) cex * 12 * 1.45     # line spacing in px at res = 72
# The maps step: a teal header like the other software steps, the map under
# it, and the word "simulated" under the map.
maps_box <- function(x, ytop, bw, head, mw, cex_t, cex_s, pad = 18) {
  foot <- cex_s * 24
  mh <- mw * ASPECT
  bh <- head + 14 + mh + foot
  y <- ytop - bh
  rect(x, y, x + bw, ytop, col = PAPER, border = ACC, lwd = 1.6)
  rect(x, ytop - head, x + bw, ytop, col = ACC, border = ACC, lwd = 1.6)
  gs <- head * .50
  glyph("maps", x + pad, ytop - head + (head - gs) / 2, gs, "#ffffff", ACC, 2.2)
  text(x + pad * 2 + gs, ytop - head / 2, STEPS["maps", "title"], adj = c(0, .5), cex = cex_t,
       col = "#ffffff", family = SANS, font = 2)
  draw_map(x + (bw - mw) / 2, y + foot, mw)
  text(x + (bw - mw) / 2, y + foot / 2, STEPS["maps", "sub"], adj = c(0, .5), cex = cex_s,
       col = SOFT, family = SERIF, font = 3)
  invisible(y)
}

canvas <- function(file, W, H) {
  agg_png(file, width = W, height = H, res = 72, background = PAPER)
  par(mar = rep(0, 4))
  plot(NA, xlim = c(0, W), ylim = c(0, H), xaxs = "i", yaxs = "i",
       axes = FALSE, xlab = "", ylab = "")
}
key <- function(x, y, cex, dy) {
  rect(x, y - 12, x + 44, y + 12, col = PAPER, border = MARK, lwd = 4)
  text(x + 60, y, "done by people", adj = c(0, .5), cex = cex, col = SOFT, family = SERIF)
  rect(x, y - dy - 12, x + 44, y - dy + 12, col = ACC, border = ACC, lwd = 1.6)
  text(x + 60, y - dy, "done by software", adj = c(0, .5), cex = cex, col = SOFT, family = SERIF)
}
webp <- function(png, out) {
  ok <- system2("cwebp", c("-q", "92", "-quiet", shQuote(png), "-o", shQuote(out)))
  if (ok != 0) stop("cwebp failed for ", out)
  cat(sprintf("%s, %.0f kB\n", out, file.info(out)$size / 1024))
}
MESSAGE <- c("Each season\u2019s maps decide where", "the cameras and recorders go next.")

# --- wide: a loop, clockwise -------------------------------------------------
W <- 1848L; H <- 960L
BW <- 370; BH <- 120
col_x <- 110 + (0:3) * 420             # four columns
# The top row shares its width unevenly: the detection step names three tools
# and gets the room the two field steps do not need.
bw_of <- c(field = 330, cards = 330, ai = 450)
bw <- function(id) if (id %in% names(bw_of)) bw_of[[id]] else BW
top_x <- c(field = 110, cards = 490, ai = 870)
TOP <- 720                              # lower edge of the top row
MID <- 404                              # centre line of the bottom row
pos <- list(field = c(top_x[["field"]], TOP), cards = c(top_x[["cards"]], TOP),
            ai = c(top_x[["ai"]], TOP),
            review = c(col_x[4], TOP), hist = c(col_x[4], MID - BH / 2),
            model = c(col_x[3], MID - BH / 2), `next` = c(col_x[1], MID - BH / 2))
side <- function(id, s) {
  p <- pos[[id]]
  w <- bw(id)
  switch(s, l = c(p[1], p[2] + BH / 2), r = c(p[1] + w, p[2] + BH / 2),
            t = c(p[1] + w / 2, p[2] + BH), b = c(p[1] + w / 2, p[2]))
}
G <- 8
png_w <- tempfile(fileext = ".png")
canvas(png_w, W, H)
key(1420, H - 44, 1.95, 40)
for (pr in list(c("field", "cards"), c("cards", "ai"), c("ai", "review")))
  arrow(side(pr[1], "r") + c(G, 0), c(1, 0), side(pr[2], "l") - c(G, 0), c(1, 0))
arrow(side("review", "b") - c(0, G), c(0, -1), side("hist", "t") + c(0, G), c(0, -1))
arrow(side("hist", "l") - c(G, 0), c(-1, 0), side("model", "r") + c(G, 0), c(-1, 0))
MAPS_X <- col_x[2]
arrow(side("model", "l") - c(G, 0), c(-1, 0), c(MAPS_X + BW + G, MID), c(-1, 0))
arrow(c(MAPS_X - G, MID), c(-1, 0), side("next", "r") + c(G, 0), c(-1, 0))
# Back to the field: the arrow that makes it a cycle, out round the left side.
arrow(side("next", "l") - c(G, 0), c(-1, 0), side("field", "l") - c(G, 0), c(1, 0), k = 100)
text(62, 562, "next season", srt = 90, adj = c(.5, .5), cex = 2.0, col = SOFT, family = SERIF, font = 3)
stopifnot(top_x[["cards"]] - top_x[["field"]] - bw("field") >= 50,
          top_x[["ai"]] - top_x[["cards"]] - bw("cards") >= 50,
          col_x[4] - top_x[["ai"]] - bw("ai") >= 50)
for (id in names(pos)) step_box(id, pos[[id]][1], pos[[id]][2], bw(id), BH, 2.05, 1.85)
# The header is as tall as the other boxes and starts where they do, so the
# bottom row reads as one row; the map hangs below it.
HEAD <- BH
maps_box(MAPS_X, MID + BH / 2, BW, HEAD, 300, 2.05, 1.85)
text(1120, 622, MESSAGE[1], adj = c(.5, .5), cex = 2.35, col = INK, family = SERIF)
text(1120, 580, MESSAGE[2], adj = c(.5, .5), cex = 2.35, col = INK, family = SERIF)
invisible(dev.off())
webp(png_w, OUT_WIDE)

# --- narrow: one column, the return arrow up the right side -------------------
WN <- 780L
BWN <- 560; BHN <- 116; GAP <- 58; XN <- 52
HEADN <- 84; MWN <- 420
order <- c("field", "cards", "ai", "review", "hist", "model", "maps", "next")
maps_h <- HEADN + 14 + MWN * ASPECT + 2.1 * 24
bh_n <- function(id) BHN + (length(sub_lines(id)) - 1) * lead(2.1)
HN <- ceiling(250 + sum(sapply(setdiff(order, "maps"), bh_n)) + maps_h + 7 * GAP + 120)
png_n <- tempfile(fileext = ".png")
canvas(png_n, WN, HN)
key(XN, HN - 116, 2.1, 42)
ytop <- HN - 200
tops <- bottoms <- setNames(numeric(length(order)), order)
for (id in order) {
  tops[id] <- ytop
  if (id == "maps") {
    bottoms[id] <- maps_box(XN, ytop, BWN, HEADN, MWN, 2.35, 2.1, pad = 20)
  } else {
    step_box(id, XN, ytop - bh_n(id), BWN, bh_n(id), 2.35, 2.1, pad = 20)
    bottoms[id] <- ytop - bh_n(id)
  }
  ytop <- bottoms[id] - GAP
}
cxn <- XN + BWN / 2
for (i in seq_len(length(order) - 1))
  arrow(c(cxn, bottoms[order[i]] - 8), c(0, -1), c(cxn, tops[order[i + 1]] + 8), c(0, -1))
yb <- (bottoms["next"] + tops["next"]) / 2
yt <- tops["field"] - bh_n("field") / 2
arrow(c(XN + BWN + 8, yb), c(1, 0), c(XN + BWN + 8, yt), c(-1, 0), k = 150)
text(WN - 30, (yb + yt) / 2, "next season", srt = 90, adj = c(.5, .5), cex = 2.1,
     col = SOFT, family = SERIF, font = 3)
text(XN, 92, MESSAGE[1], adj = c(0, .5), cex = 2.2, col = INK, family = SERIF)
text(XN, 54, MESSAGE[2], adj = c(0, .5), cex = 2.2, col = INK, family = SERIF)
stopifnot(min(bottoms) > 130)
invisible(dev.off())
webp(png_n, OUT_NARROW)
cat("narrow height:", HN, "\n")

sessionInfo()
