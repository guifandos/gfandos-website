# Reduce the white-stork tracking data of Fandos et al. (2020) to one position
# per bird per day, which is all the migration animation needs.
#
# Source: the author's own published dataset,
#   Fandos G, Rotics S, Sapir N, Fiedler W, Kaatz M, Wikelski M, Nathan R,
#   Zurell D (2020). Seasonal niche tracking of climate emerges at the
#   population level in a migratory bird.
#   Proceedings of the Royal Society B 287:20201799. doi:10.1098/rspb.2020.1799
#   Data: Dryad, doi:10.5061/dryad.x0k6djhgx
#
# The published file holds 100 GPS locations drawn at random for each bird and
# each day, with climate and weather variables annotated through Movebank's
# Env-DATA tool. This script keeps only the coordinates and collapses them to a
# daily mean position per bird. At the scale of a European-African migration
# that is the right unit: a stork can cover a few hundred kilometres in a day,
# so the daily mean smooths within-day movement, and nothing below that scale
# is drawn.
#
# Usage, from the root of the website repository:
#   Rscript design/tools/extract-stork-tracks.R <path to the Dryad csv>
#
# It writes design/data/stork-daily-positions.csv. The three million raw
# locations are not copied into this repository.

suppressPackageStartupMessages(library(data.table))

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("give the path to the published csv as the only argument")
src <- args[[1]]
out <- "design/data/stork-daily-positions.csv"

d <- fread(src, select = c("location.long", "location.lat",
                           "day_format", "tag.local.identifier"),
           showProgress = FALSE)
setnames(d, c("lon", "lat", "stamp", "tag"))
message(sprintf("read %s rows, %d birds", format(nrow(d), big.mark = ","),
                uniqueN(d$tag)))

d <- d[is.finite(lon) & is.finite(lat)]
d[, date := as.IDate(substr(stamp, 1L, 10L))]
stopifnot(!anyNA(d$date))

daily <- d[, .(lon = mean(lon), lat = mean(lat), n = .N), by = .(tag, date)]
setorder(daily, tag, date)

# Sanity check on speed, not on raw displacement: the tracks have gaps, some of
# them months long, and two rows that are far apart in time may legitimately be
# far apart in space. What cannot happen is a stork covering hundreds of
# kilometres a day for weeks, so test the rate.
daily[, `:=`(dkm = {
  r <- 6371
  dx <- (c(NA, diff(lon)) * cos(lat * pi / 180)) * pi / 180 * r
  dy <- c(NA, diff(lat)) * pi / 180 * r
  sqrt(dx^2 + dy^2)
}, gap = c(NA, diff(as.integer(date)))), by = tag]
daily[, kmday := dkm / gap]
message(sprintf("gaps between fixes: median %d d, 99th percentile %d d, longest %d d",
                median(daily$gap, na.rm = TRUE),
                as.integer(quantile(daily$gap, .99, na.rm = TRUE)),
                max(daily$gap, na.rm = TRUE)))
message(sprintf("speed: median %.0f km/d, 99th percentile %.0f km/d, max %.0f km/d",
                median(daily$kmday, na.rm = TRUE),
                quantile(daily$kmday, .99, na.rm = TRUE),
                max(daily$kmday, na.rm = TRUE)))
# White storks on migration reach roughly 300 km a day; allow a wide margin and
# stop if anything exceeds it.
stopifnot(max(daily$kmday, na.rm = TRUE) < 700)

message(sprintf("birds per year: %s",
                paste(sprintf("%s=%d", names(table(year(daily$date))),
                              daily[, uniqueN(tag), by = .(y = year(date))][order(y)]$V1),
                      collapse = " ")))

daily[, c("dkm", "gap", "kmday") := NULL]
daily[, `:=`(lon = round(lon, 4), lat = round(lat, 4))]

dir.create(dirname(out), showWarnings = FALSE, recursive = TRUE)
fwrite(daily, out)
message(sprintf("wrote %s: %s bird-days, %d birds, %s to %s",
                out, format(nrow(daily), big.mark = ","), uniqueN(daily$tag),
                min(daily$date), max(daily$date)))

sessionInfo()
