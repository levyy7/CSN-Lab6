library(stats4)
library(pracma) # used for logseq, includes zeta
library(ggplot2)

# --------------------------------------------------------------------------- #
#                                   MODELS                                    #
# --------------------------------------------------------------------------- #

minus_log_likelihood_poisson <- function(lambda) {
  C_const - M * log(lambda) + N * (lambda + log(1 - exp(-lambda)))
}

minus_log_likelihood_geometric <- function(q) {
  -(M - N) * log(1 - q) - N * log(q)
}

minus_log_likelihood_zeta <- function(gamma) {
  gamma * M_l + N * log(zeta(gamma))
}

minus_log_likelihood_zeta_right <- function(gamma) {
  gamma * M_l + N * log(sum((1:kmax)^(-gamma)))
}

minus_log_likelihood_altmann <- function(gamma, delta) {
  c <- 1 / (sum(sapply(1:N, function(k) k^(-gamma) * exp(-delta*k))))
  gamma * M_l + delta * M - N * log(c)
}


# Model functions to generate the degree distributions (visualization)

f_poisson <- function(k, lambda) {
  (lambda^k * exp(-lambda)) / (factorial(k) * (1 - exp(-lambda)))
}

f_geometric <- function(k, q) {
  (1 - q)^(k - 1) * q
}

f_zeta <- function(k, gamma) {
  k^(-gamma) / zeta(gamma)
}

f_zeta_trunc <- function(k, gamma, kmax) {
  k^(-gamma) / sum(sapply(1:kmax, function(i) i^(-gamma)))
}

f_altmann <- function(k, gamma, delta) {
  c <- 1 / (sum(sapply(1:N, function(k) k^(-gamma) * exp(-delta*k))))
  c * k^(-gamma) * exp(-delta * k)
}


# --------------------------------------------------------------------------- #
#                      LOG_LIKELIHOOD AND AKAIKE SCORES                       #
# --------------------------------------------------------------------------- #

# Helper function for Akaike
get_AIC <- function(m2logL, K, N) {
  m2logL + 2*K*N/(N-K-1)
}


fit_distribution <- function(deg_seq, folder, name) {
  
  best_model <<- 0 # save best model to do the plots later
  second_model <<- 0
  best_parameters <<- array(dim = 7)

  deg_seq <- which(deg_seq != 0) # should not be necessary !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
  
  N <<- length(deg_seq)
  M <<- sum(deg_seq)
  M_l <<- sum(log(deg_seq))
  C_const <<- sum(sapply(1:N, function(i) sum(sapply(2:deg_seq[i], log))))
  kmax <<- max(deg_seq)
  
  # Write summary of properties
  summary_table <- paste0(results_folder, "/distr_summary_table.txt")
  cat(name, N, max(deg_seq), M/N, N/M, 
      sep = " & ", file = summary_table, append = TRUE)
  cat(" \\\\ \n", file = summary_table, append = TRUE)
  
  # Parameter estimations with MLE ------------------------------------------ #
  
  mle_poisson <- mle(minus_log_likelihood_poisson,
                     start = list(lambda = M/N),
                     method = "L-BFGS-B",
                     lower = c(0.0000001))
  
  mle_geometric <- mle(minus_log_likelihood_geometric,
                       start = list(q = N/M),
                       method = "L-BFGS-B",
                       lower = c(0.0000001),
                       upper = c(0.9999999))
  
  mle_zeta <- mle(minus_log_likelihood_zeta,
                  start = list(gamma = 2),
                  method = "L-BFGS-B",
                  lower = c(1.0000001))
  
  mle_zeta_right <- mle(minus_log_likelihood_zeta_right,
                        start = list(gamma = 2),
                        method = "L-BFGS-B",
                        lower = c(1.0000001))
  
  mle_altmann <- mle(minus_log_likelihood_altmann,
                     start = list(gamma = 1, delta = 1),
                     method = "L-BFGS-B",
                     lower = c(0.0000001, 0.0000001),
                     upper = c(100, 100))
  
  best_parameters <<- c(attributes(summary(mle_poisson))$coef[1], 
                        attributes(summary(mle_geometric))$coef[1], 
                        attributes(summary(mle_zeta))$coef[1], 
                        attributes(summary(mle_zeta_right))$coef[1], 
                        kmax,
                        attributes(summary(mle_altmann))$coef[1], 
                        attributes(summary(mle_altmann))$coef[2])
  
  # Write estimated parameters
  parameters_table <- paste0(results_folder, "/distr_parameters_table.txt")
  cat(name, best_parameters, sep = " & ", 
      file = parameters_table, append = TRUE)
  cat(" \\\\ \n", file = parameters_table, append = TRUE)
  
  
  # Akaike difference and weight -------------------------------------------- #
  
  AIC <- c(get_AIC(attributes(summary(mle_poisson))$m2logL, 1, N),
           get_AIC(attributes(summary(mle_geometric))$m2logL, 1, N),
           2*minus_log_likelihood_zeta(3),
           get_AIC(attributes(summary(mle_zeta))$m2logL, 1, N),
           get_AIC(attributes(summary(mle_zeta_right))$m2logL, 2, N),
           get_AIC(attributes(summary(mle_altmann))$m2logL, 2, N))
  
  AIC_sorted <- sort(AIC, index.return = TRUE)
  AIC_best <- AIC_sorted$x[1]
  best_model <<- AIC_sorted$ix[1]
  second_model <<- AIC_sorted$ix[2]
  
  # Differences
  AIC_dif <- sapply(AIC, function(aic) aic - AIC_best)
  
  aic_table <- paste0(results_folder, "/distr_aic_table.txt")
  cat(name, AIC_dif, sep = " & ", file = aic_table, append = TRUE)
  cat(" \\\\ \n", file = aic_table, append = TRUE)
  
  # Weights
  sum_exp <- sum(sapply(AIC_dif, function(d) exp(-(1/2)*d)))
  AIC_w <- sapply(AIC_dif, function(d) (exp(-(1/2)*d)) / sum_exp)
  
  weights_table <- paste0(results_folder, "/distr_weights_table.txt")
  cat(name, AIC_w, sep = " & ", file = weights_table, append = TRUE)
  cat(" \\\\ \n", file = weights_table, append = TRUE)
}


# --------------------------------------------------------------------------- #
#                                 VISUALIZATION                               #
# --------------------------------------------------------------------------- #

get_model_label <- function(model, params) {
  if (model == 1) {
    sprintf("Model: Poisson distribution with lambda = %.3f", params[1])
  } else if (model == 2) {
    sprintf("Model: Geometric distribution with q = %.3f", params[2])
  } else if (model == 3) {
    sprintf("Model: Zeta distribution with gamma = 3")
  } else if (model == 4) {
    sprintf("Model: Zeta distribution with gamma = %.3f", params[3])
  } else if (model == 5) {
    sprintf("Model: Right-trunc. zeta distr. with gamma = %.3f, kmax = %i", 
            params[4], params[5])
  } else {
    sprintf("Model: Altmann distribution with gamma = %.3f, delta = %.3f", 
            params[6], params[7])
  }
}

get_model_evaluation <- function(model, params, x_dist) {
  if (model == 1) {
    sapply(x_dist, function(k) f_poisson(k, params[1]))
  } else if (model == 2) {
    sapply(x_dist, function(k) f_geometric(k, params[2]))
  } else if (model == 3) {
    sapply(x_dist, function(k) f_zeta(k, 3))
  } else if (model == 4) {
    sapply(x_dist, function(k) f_zeta(k, params[3]))
  } else if (model == 5) {
    sapply(x_dist, function(k) f_zeta_trunc(k, params[4], params[5]))
  } else {
    sapply(x_dist, function(k) f_altmann(k, params[6], params[7]))
  }
}


plot_distribution <- function(deg_seq, folder, file_name, display_name) {

  N <- length(deg_seq)
  
  # Number of nodes that have each degree
  x <- 1:max(deg_seq)
  y <- table(factor(deg_seq, levels = x))
  y <- y/N   # normalized
  
  nonzero <- which(y != 0)
  x <- x[nonzero]
  y <- y[nonzero]
  
  
  # Comparison with two best models ----------------------------------------- #
  
  x_dist <- round(logseq(1, max(deg_seq), n=30)) 
  # no need to compute ALL points
  
  model_str <- get_model_label(best_model, best_parameters)
  y_dist <- get_model_evaluation(best_model, best_parameters, x_dist)
  
  model_str_2 <- get_model_label(second_model, best_parameters)
  y_dist_2 <- get_model_evaluation(second_model, best_parameters, x_dist)
  
  p <- ggplot() +
    geom_path(aes(x=x, y=y), colour = "skyblue", linewidth = 0.5) +
    geom_point(aes(x=x, y=y), colour = "steelblue", size = 1) +
    geom_path(aes(x=x_dist, y=y_dist), colour = "coral2", linewidth = 0.8) +
    geom_path(aes(x=x_dist, y=y_dist_2), colour = "darkgoldenrod1", 
              linewidth = 0.8) +
    
    labs(title = sprintf("Comparison with the two best models, %s", 
                         display_name),
         subtitle = sprintf("1st - %s\n2nd - %s", model_str, model_str_2), 
         x = "degree (k)", y = "n(k)/N") +
    scale_x_log10() +
    scale_y_log10(limits = c(1/N, 1)) +
    theme_bw()
  
  suppressMessages(ggsave(paste0(folder, file_name, 
                                 "_fitted_distribution.png"), plot = p,
                                  width = 6, height = 6))
}
