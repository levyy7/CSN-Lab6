library(data.table)

source("scaling_degree.R")
source("degree_distribution.R")

# --------------------------------------------------------------------------- #
#                              INPUT / OUTPUT                                 #
# --------------------------------------------------------------------------- #

data_folder <- "../../output/n-1000000_m-3"
file_list <- list.files(data_folder, ".csv")

results_folder <- "../../results/n-1000000_m-3_tables/"
dir.create(results_folder, recursive = TRUE, showWarnings = FALSE)

plots_folder <- "../../results/n-1000000_m-3_plots/"
dir.create(plots_folder, recursive = TRUE, showWarnings = FALSE)

file.create(paste0(results_folder, "distr_summary_table.txt"))

network_names <- c("distr", "growth_pref", "growth_rnd", "no_growth")
table_names <- c(
  "_parameters_table.txt", "_aic_table.txt",
  "_weights_table.txt"
)

for (i in 1:4) {
  for (j in 1:3) {
    file.create(paste0(results_folder, network_names[i], table_names[j]))
  }
}

# --------------------------------------------------------------------------- #

BA_arrival_files <- which(grepl("barabasi", file_list, fixed = TRUE) &
  grepl("arrival", file_list, fixed = TRUE))
BA_degree_file <- which(grepl("barabasi", file_list, fixed = TRUE) &
  grepl("degree", file_list, fixed = TRUE))

RND_arrival_files <- which(grepl("random", file_list, fixed = TRUE) &
  grepl("arrival", file_list, fixed = TRUE))
RND_degree_file <- which(grepl("random", file_list, fixed = TRUE) &
  grepl("degree", file_list, fixed = TRUE))

NG_arrival_files <- which(grepl("preferential", file_list, fixed = TRUE) &
  grepl("arrival", file_list, fixed = TRUE))

NG_degree_file <- which(grepl("preferential", file_list, fixed = TRUE) &
  grepl("degree", file_list, fixed = TRUE))

file_list <- file.path(data_folder, file_list)

# --------------------------------------------------------------------------- #
#                               DEGREE SCALING                                #
# --------------------------------------------------------------------------- #

nodes <- c(1, 10, 100, 1000)
m0 <- 3
n0 <- 4

# Growth and preferential attachment ---------------------------------------- #

time_series <- lapply(1:length(BA_arrival_files), function(i) {
  colMeans(fread(file_list[BA_arrival_files[i]], header = TRUE))
})

for (i in 1:length(nodes)) {
  time_series[[i]] <- time_series[[i]] * (nodes[i]^(1 / 2))
}

fit_scaling(time_series, results_folder, "growth_pref", nodes)
plot_scaling(
  time_series, nodes, plots_folder, "growth_pref_",
  "Growth + Pref.", 1, m0, n0
)


# Growth and random attachment ---------------------------------------------- #

time_series <- lapply(1:length(RND_arrival_files), function(i) {
  colMeans(fread(file_list[RND_arrival_files[i]], header = TRUE))
})

for (i in 1:length(nodes)) {
  time_series[[i]] <- time_series[[i]] + m0 * log(n0 + nodes[i] - 1) - m0
}

fit_scaling(time_series, results_folder, "growth_rnd", nodes)
plot_scaling(
  time_series, nodes, plots_folder, "growth_rnd_",
  "Growth + Rand.", 2, m0, n0
)


# No growth and preferential attachment ------------------------------------- #

m0 <- 2 # must match m_0 in the simulation config
n0 <- 10000 # must match n_0 in the simulation config (not 1e6)

time_series <- lapply(1:length(NG_arrival_files), function(i) {
  colMeans(fread(file_list[NG_arrival_files[i]], header = TRUE))
})

fit_scaling(time_series, results_folder, "no_growth", nodes)
plot_scaling(
  time_series, nodes, plots_folder, "no_growth_",
  "NoGrowth + Pref.", 3, m0, n0
)

# sanity check of Eq. 7: fitted slope of model 0 vs 2*m0/n0
cat("theory slope:", 2 * m0 / n0, "\n")
cat("fitted slopes:", best_parameters[, 1], "\n")
# --------------------------------------------------------------------------- #
#                             DEGREE DISTRIBUTION                             #
# --------------------------------------------------------------------------- #

df <- fread(file_list[BA_degree_file], header = TRUE)
deg_seq <- round(colMeans(df))

fit_distribution(deg_seq, results_folder, "growth_pref")
plot_distribution(deg_seq, plots_folder, "growth_pref", "Growth + Pref.")


df <- fread(file_list[RND_degree_file], header = TRUE)
deg_seq <- round(colMeans(df))

fit_distribution(deg_seq, results_folder, "growth_rnd")
plot_distribution(deg_seq, plots_folder, "growth_rnd", "Growth + Rand.")


df <- fread(file_list[NG_degree_file], header = TRUE)
deg_seq <- round(colMeans(df))

fit_distribution(deg_seq, results_folder, "no_growth")
plot_distribution(deg_seq, plots_folder, "no_growth", "NoGrowth + Pref.")
