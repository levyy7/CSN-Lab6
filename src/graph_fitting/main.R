library(data.table)

source("scaling_degree.R")
source("degree_distribution.R")

# --------------------------------------------------------------------------- #
#                              INPUT / OUTPUT                                 #
# --------------------------------------------------------------------------- #

file_list = read.table("../../output/2026-11-27_21-17-03.txt", header = TRUE,
                       as.is = c("name", "type", "file", "ti"))

results_folder <- "../../results/2026-11-27_tables/"
dir.create(results_folder, recursive=TRUE, showWarnings = FALSE)

plots_folder <- "../../results/2026-11-27_plots/"
dir.create(plots_folder, recursive=TRUE, showWarnings = FALSE)

file.create(paste0(results_folder, "distr_summary_table.txt"))

network_names <- c("distr", "growth_pref", "growth_rnd", "no_growth_pref")
table_names <- c("_parameters_table.txt", "_aic_table.txt", 
                 "_weights_table.txt")

for (i in 1:4) {
  for (j in 1:3) {
    file.create(paste0(results_folder, network_names[i], table_names[j]))
  }
}

# --------------------------------------------------------------------------- #

BA_arrival_files = which(file_list$name=="Barabasi-Albert" & 
                         file_list$type=="arrival")
BA_degree_file = which(file_list$name=="Barabasi-Albert" & 
                         file_list$type=="degree")

RND_arrival_files = which(file_list$name=="Growth Rnd. Att." & 
                          file_list$type=="arrival")
RND_degree_file = which(file_list$name=="Growth Rnd. Att." & 
                        file_list$type=="degree")

NG_arrival_file = which(file_list$name=="No-growth Pref. Att." & 
                         file_list$type=="arrival")

NG_degree_file = which(file_list$name=="No-growth Pref. Att." & 
                       file_list$type=="degree")


# --------------------------------------------------------------------------- #
#                               DEGREE SCALING                                #
# --------------------------------------------------------------------------- #

# Growth and preferential attachment ---------------------------------------- #

nodes <- file_list$ti[BA_arrival_files]
m0 <- 2   # TODO: obtain from file
n0 <- 1000

time_series <- lapply(1:length(BA_arrival_files), function(i) 
    colMeans(fread(file_list$file[BA_arrival_files[i]], header=TRUE)))

for (i in 1:length(nodes)) {
  time_series[[i]] <- time_series[[i]] * (nodes[i]^(1/2))
}

fit_scaling(time_series, results_folder, "growth_pref", nodes)
plot_scaling(time_series, nodes, plots_folder, "growth_pref_", 
             "Growth + Pref.", 1, m0, n0)


# Growth and random attachment ---------------------------------------------- #

nodes <- file_list$ti[RND_arrival_files]
m0 <- 2
n0 <- 1000

time_series <- lapply(1:length(RND_arrival_files), function(i) 
  colMeans(fread(file_list$file[RND_arrival_files[i]], header=TRUE)))

for (i in 1:length(nodes)) {
  time_series[[i]] <- time_series[[i]] + m0 * log(n0 + nodes[i] - 1) - m0
}

fit_scaling(time_series, results_folder, "growth_rnd", nodes)
plot_scaling(time_series, nodes, plots_folder, "growth_rnd_", 
             "Growth + Rand.", 2, m0, n0)


# No growth and preferential attachment ------------------------------------- #

nodes <- file_list$ti[NG_arrival_files]
m0 <- 2
n0 <- 1000

time_series <- lapply(1:length(NG_arrival_files), function(i) 
  colMeans(fread(file_list$file[NG_arrival_files[i]], header=TRUE)))

fit_scaling(time_series, results_folder, "no_growth", nodes)
plot_scaling(time_series, nodes, plots_folder, "no_growth_", 
             "NoGrowth + Pref.", 2, m0, n0)



# --------------------------------------------------------------------------- #
#                             DEGREE DISTRIBUTION                             #
# --------------------------------------------------------------------------- #

df <- fread(file_list$file[BA_degree_file], header=TRUE)
deg_seq <- colMeans(df)

fit_distribution(deg_seq, results_folder, "growth_pref")
plot_distribution(deg_seq, plots_folder, "growth_pref", "Growth + Pref.")


df <- fread(file_list$file[RND_degree_file], header=TRUE)
deg_seq <- colMeans(df)

fit_distribution(deg_seq, results_folder, "growth_rnd")
plot_distribution(deg_seq, plots_folder, "growth_rnd", "Growth + Rand.")


df <- fread(file_list$file[NG_degree_file], header=TRUE)
deg_seq <- colMeans(df)

fit_distribution(deg_seq, results_folder, "no_growth")
plot_distribution(deg_seq, plots_folder, "no_growth", "NoGrowth + Pref.")

