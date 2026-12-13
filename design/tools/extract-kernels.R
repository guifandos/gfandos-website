# Reduce the published dispersal-kernel estimates to the table the figure uses.
#
# Input: supplementary Table S13 of doi:10.5281/zenodo.7191344 (CC BY 4.0)
#   Table_S13_species_dispersal_parameters_v1_0_2.csv
# Pass the directory holding it as the first argument:
#   Rscript design/tools/extract-kernels.R ~/Downloads/zenodo_7191344
#
# Output: design/data/dispersal-kernels-jae2023.csv
#
# PARAMETERISATION. The deposit does not document it. The second Gamma
# parameter is a RATE, not a scale. That is not an assumption: the four
# candidate functions were fitted to the same records per species, so their
# implied medians must agree, and reading it as a scale makes them disagree by
# a median of 3.1 orders of magnitude (Gamma/Weibull ratio 0.003, correlation
# 0.12 on the log scale) while reading it as a rate brings that to 0.36 orders
# (ratio 1.14, correlation 0.82). Confirmed by the author.

set.seed(20261208)
args <- commandArgs(trailingOnly = TRUE)
if (!length(args)) stop("give the directory holding Zenodo Table S13")
Z <- args[1]
OUT <- "design/data/dispersal-kernels-jae2023.csv"

par <- read.csv(file.path(Z, "Table_S13_species_dispersal_parameters_v1_0_2.csv"), check.names = FALSE)

# Quantile function of each fitted kernel.
qk <- function(q, f, p1, p2) switch(f,
  Exponential = qexp(q, rate = p1),
  Gamma       = qgamma(q, shape = p1, rate = p2),
  Weibull     = qweibull(q, shape = p1, scale = p2),
  Hcauchy     = p1 * tan(pi * q / 2),
  stop("unknown function: ", f))

p <- par[par$sex_code == "Unknown" & par$type == "average", ]
stopifnot(nrow(p) == 936, length(unique(p$species)) == 234)

# The median and the 95th percentile (the long-distance figure) of each kernel.
p$median_km <- mapply(function(f, a, b) qk(.50, f, a, b), p$function_id, p$mean_parameter1, p$mean_parameter2)
p$p95_km    <- mapply(function(f, a, b) qk(.95, f, a, b), p$function_id, p$mean_parameter1, p$mean_parameter2)

# One kernel per species: the best-supported function (bridge sampling).
best <- do.call(rbind, lapply(split(p, p$species),
                              function(d) d[which.max(d$function_comparison), ]))
message(nrow(best), " species; Rhat max ", round(max(best$Rhat_parameter1, na.rm = TRUE), 4))

out <- data.frame(
  species                = best$species,
  n_recoveries           = best$n,
  fitted_function        = best$function_id,
  posterior_model_prob   = round(best$function_comparison, 6),
  parameter1             = best$mean_parameter1,
  parameter2             = best$mean_parameter2,
  median_km              = round(best$median_km, 6),
  long_distance_km       = round(best$p95_km, 6),
  rhat1                  = round(best$Rhat_parameter1, 5)
)
write.csv(out[order(out$species), ], OUT, row.names = FALSE)
message("wrote ", OUT)
message("median dispersal across species: ", round(median(out$median_km), 2), " km")

sessionInfo()
