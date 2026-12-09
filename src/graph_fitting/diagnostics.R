library(data.table)
library(ggplot2)

nodes <- c(1, 10, 100, 1000)
families <- list(growth_pref = "barabasi", growth_rnd = "random", no_growth = "preferential")
n_bins <- 20

load_runs <- function(files, prefix, ti) {
  matched <- files[grepl(prefix, basename(files), fixed = TRUE) &
    grepl(paste0("arrival_", ti, "."), basename(files), fixed = TRUE)]
  stopifnot(length(matched) == 1)
  fread(matched, header = TRUE)
}

# One row per frame: mean and SD of the degree across runs
frame_stats <- function(x, ti) {
  data.frame(
    node = ti,
    t = as.numeric(names(x)),
    avg = vapply(seq_along(x), function(j) mean(x[[j]]), numeric(1)),
    spread = vapply(seq_along(x), function(j) sd(x[[j]]), numeric(1))
  )
}

bin_spread <- function(s) {
  lt <- log10(s$t)
  bins <- cut(lt, breaks = seq(min(lt), max(lt), length.out = n_bins + 1), include.lowest = TRUE)
  data.frame(
    node = s$node[1],
    t = as.numeric(tapply(s$t, bins, median)),
    spread = sqrt(as.numeric(tapply(s$spread^2, bins, mean)))
  )
}

add_node_label <- function(d) {
  d$node_lab <- factor(paste0("ti = ", d$node), levels = paste0("ti = ", nodes))
  d
}

plot_spread_time <- function(stats, binned, file) {
  p <- ggplot(stats, aes(x = t, y = spread)) +
    geom_point(size = 0.2, alpha = 0.3, colour = "steelblue") +
    geom_line(data = binned, colour = "coral2") +
    geom_point(data = binned, colour = "coral2", size = 1.2) +
    scale_x_log10() +
    facet_wrap(~node_lab, scales = "free_y") +
    labs(x = "Timestep t (log scale)", y = "SD of degree across runs") +
    theme_bw()
  ggsave(file, plot = p, width = 9, height = 7)
}

plot_spread_mean <- function(stats, file) {
  p <- ggplot(stats, aes(x = avg, y = spread)) +
    geom_point(size = 0.2, alpha = 0.3, colour = "steelblue") +
    facet_wrap(~node_lab, scales = "free") +
    labs(x = "Mean degree across runs", y = "SD of degree across runs") +
    theme_bw()
  ggsave(file, plot = p, width = 9, height = 7)
}

run_diagnostics <- function(data_folder, out_folder) {
  dir.create(out_folder, recursive = TRUE, showWarnings = FALSE)
  file_list <- list.files(data_folder, pattern = "\\.csv$", full.names = TRUE)

  for (name in names(families)) {
    stats <- do.call(rbind, lapply(nodes, function(ti) {
      x <- load_runs(file_list, families[[name]], ti)
      cat(name, "ti =", ti, "runs =", nrow(x), "\n")
      s <- frame_stats(x, ti)
      rm(x)
      gc(verbose = FALSE)
      s
    }))
    stats <- add_node_label(stats)
    binned <- add_node_label(do.call(rbind, lapply(split(stats, stats$node), bin_spread)))

    plot_spread_time(stats, binned, file.path(out_folder, paste0(name, "_sd_vs_time.png")))
    plot_spread_mean(stats, file.path(out_folder, paste0(name, "_sd_vs_mean.png")))

    for (ti in nodes) {
      b <- binned[binned$node == ti, ]
      cat(sprintf("%s ti=%g: binned SD across runs from %.3f (t=%.0f) to %.3f (t=%.0f)\n",
                  name, ti, b$spread[1], b$t[1], b$spread[nrow(b)], b$t[nrow(b)]))
    }
  }
}

run_diagnostics("../../output/2026-12-05_00-19-51", "../../results/n100000_m2_diagnostics/")
run_diagnostics("../../output/2026-12-05_10-55-21", "../../results/n100000_m3_diagnostics/")
