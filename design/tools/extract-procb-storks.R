# One position per bird and day for the white storks of Fandos et al. (2020),
# Proc. R. Soc. B 287:20201799, https://doi.org/10.1098/rspb.2020.1799, from
# the data published with the paper on Dryad,
# https://doi.org/10.5061/dryad.x0k6djhgx (CC0): 35 adults tagged with GPS-ACC
# loggers in Saxony-Anhalt, Germany, 2012-2017, with up to 100 positions drawn
# at random per bird and day.
#
# The published file is read, never written. The output keeps the daily mean
# of those positions, which is enough for a map drawn at continental scale, and
# the route of each bird:
#   west  the bird is ever south of 45 N and west of 0 E (it winters in Iberia);
#   east  the bird is ever south of 42 N and east of 25 E (it goes round the
#         eastern Mediterranean).
# Every bird must fall in exactly one of the two, or the script stops.
#
# Usage, from the root of the repository (the file sits on an external drive;
# pass another path as the first argument):
#   Rscript design/tools/extract-procb-storks.R [path/to/ws_data_weather_RSPB_2020_1799.csv]

suppressPackageStartupMessages(library(data.table))

args <- commandArgs(trailingOnly = TRUE)
IN  <- if (length(args)) args[1] else
  "/Volumes/Seagate/my_drive/Fandos_et_al_ProcB_2020/data/ws_data_weather_RSPB_2020_1799.csv"
OUT <- "design/data/stork-procb-daily.csv"
stopifnot(file.exists(IN))

d <- fread(IN, select = c("location.long", "location.lat", "day_format", "tag.local.identifier"))
setnames(d, c("lon", "lat", "date", "bird"))
stopifnot(!anyNA(d$lon), !anyNA(d$lat), !anyNA(d$date))
d[, date := as.IDate(date)]

daily <- d[, .(lon = mean(lon), lat = mean(lat), fixes = .N), by = .(bird, date)]
setorder(daily, bird, date)

west <- daily[lat < 45 & lon < 0, unique(bird)]
east <- daily[lat < 42 & lon > 25, unique(bird)]
stopifnot(length(intersect(west, east)) == 0L,
          setequal(union(west, east), unique(daily$bird)))
daily[, route := fifelse(bird %in% west, "west", "east")]

message(sprintf("%d fixes, %d birds (%d west, %d east), %d bird-days, %s to %s, months %s",
                nrow(d), uniqueN(daily$bird), length(west), length(east), nrow(daily),
                min(daily$date), max(daily$date),
                paste(sort(unique(month(daily$date))), collapse = " ")))

daily[, `:=`(lon = round(lon, 4), lat = round(lat, 4))]
fwrite(daily[, .(bird, route, date, lon, lat, fixes)], OUT)
message("wrote ", OUT)
sessionInfo()
