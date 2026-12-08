library(ggplot2)
library(minpack.lm)

# --------------------------------------------------------------------------- #
#                                   MODELS                                    #
# --------------------------------------------------------------------------- #

f_model_0 <- function(t, a) {
  a * t
}

f_model_1 <- function(t, a) {
  a * (t^(1 / 2))
}

f_model_2 <- function(t, a, b) {
  a * (t^b)
}

f_model_3 <- function(t, a, c) {
  a * exp(c * t)
}

f_model_4 <- function(t, a, d) {
  a * log(t + d)
}

# -------------------------------------- #

f_model_0p <- function(t, a, d) {
  a * t + d
}

f_model_1p <- function(t, a, d) {
  a * (t^(1 / 2)) + d
}

f_model_2p <- function(t, a, b, d) {
  a * (t^b) + d
}

f_model_3p <- function(t, a, c, d) {
  a * exp(c * t) + d
}

f_model_4p <- function(t, a, d1, d2) {
  a * log(t + d1) + d2
}

# --------------------------------------------------------------------------- #
#                      NON-LINEAR FITS AND AKAIKE SCORES                      #
# --------------------------------------------------------------------------- #

fit_scaling <- function(time_series, folder, name, nodes) {
  best_model <<- rep(0, length(time_series))
  second_model <<- rep(0, length(time_series))
  best_parameters <<- array(dim = c(length(time_series), 21))

  for (i in 1:length(time_series)) {
    
    df <- data.frame(
      degree = unname(time_series[[i]]),
      time = as.numeric(names(time_series[[i]]))
    )

    # necessary for models that require lm(log(degree) ...)
    non_zero <- which(df$degree != 0)

    # Model 0: f(t) = a * t
    lm_0 <- lm(degree ~ 0 + time, df) # 0 intercept

    # Model 1: f(t) = a * t^(1/2)
    lm_1 <- lm(degree ~ 0 + sqrt(time), df)

    # Model 2: f(t) = a * t^b
    lm_2 <- lm(log(degree) ~ log(time), df[non_zero, ])
    a_ini_2 <- as.numeric(exp(coef(lm_2)[1]))
    b_ini_2 <- as.numeric(coef(lm_2)[2])
    nls_2 <- nls(degree ~ a * time^b,
      data = df,
      start = list(a = a_ini_2, b = b_ini_2)
    )

    # Model 3: f(t) = a * e^(c*t)
    lm_3 <- lm(log(degree) ~ time, df[non_zero, ])
    a_ini_3 <- as.numeric(exp(coef(lm_3)[1]))
    c_ini_3 <- as.numeric(coef(lm_3)[2])
    nls_3 <- nls(degree ~ a * exp(c * time),
      data = df,
      start = list(a = a_ini_3, c = c_ini_3)
    )

    # Model 4: f(t) = a * log(t + d)
    lm_4 <- lm(degree ~ log(time), df)
    a_ini_4 <- as.numeric(coef(lm_4)[1])
    suppressWarnings(nls_4 <- nlsLM(degree ~ a * log(time + d),
      data = df,
      start = list(a = a_ini_4, d = 0)
    ))
    
    # Model variants ----------------------------------------- #
    
    # Model 0+: f(t) = a * t + d
    lm_0p <- lm(degree ~ time, df)
    
    # Model 1+: f(t) = a * t^(1/2) + d
    lm_1p <- lm(degree ~ sqrt(time), df)
    
    # Model 2+: f(t) = a * t^b + d
    nls_2p <- nlsLM(degree ~ a * time^b + d,
                    data = df,
                    start = list(a = a_ini_2, b = b_ini_2, d = 0)
    )
    
    # Model 3+: f(t) = a * e^(c*t) + d
    nls_3p <- nlsLM(degree ~ a * exp(c * time) + d,
                    data = df,
                    start = list(a = a_ini_3, c = c_ini_3, d = 0)
    )
    
    # Model 4+: f(t) = a * log(t + d1) + d2
    nls_4p <- nlsLM(degree ~ a * log(time + d1) + d2,
                                    data = df,
                                    start = list(a = a_ini_4, d1 = 0, d2 = 0)
    )
    
    # -------------------------------------------------------- #
    
    best_parameters[i, 1:21] <<- c(
      as.numeric(coef(lm_0)[1]),
      as.numeric(coef(lm_1)[1]),
      coef(nls_2)["a"], coef(nls_2)["b"],
      coef(nls_3)["a"], coef(nls_3)["c"],
      coef(nls_4)["a"], coef(nls_4)["d"],
      
      as.numeric(coef(lm_0p)[2]), as.numeric(coef(lm_0p)[1]),
      as.numeric(coef(lm_1p)[2]), as.numeric(coef(lm_1p)[1]),
      coef(nls_2p)["a"], coef(nls_2p)["b"], coef(nls_2p)["d"],
      coef(nls_3p)["a"], coef(nls_3p)["c"], coef(nls_3p)["d"],
      coef(nls_4p)["a"], coef(nls_4p)["d1"], coef(nls_4p)["d2"]
    )

    parameters_table <- paste0(results_folder, name, "_parameters_table.txt")
    cat(nodes[i], best_parameters[i, 1:21],
      sep = " & ",
      file = parameters_table, append = TRUE
    )
    cat(" \\\\ \n", file = parameters_table, append = TRUE)
    

    # Akaike differences ---------------------------------------------------- #

    AIC_vals <- c(AIC(lm_0), AIC(lm_1), AIC(nls_2), AIC(nls_3), AIC(nls_4),
                AIC(lm_0p), AIC(lm_1p), AIC(nls_2p), AIC(nls_3p), AIC(nls_4p))

    AIC_sorted <- sort(AIC_vals, index.return = TRUE, na.last = TRUE)
    AIC_best <- AIC_sorted$x[1]
    best_model[i] <<- AIC_sorted$ix[1]
    second_model[i] <<- AIC_sorted$ix[2]

    AIC_dif <- sapply(AIC_vals, function(aic) aic - AIC_best)

    aic_table <- paste0(results_folder, name, "_aic_table.txt")
    cat(nodes[i], AIC_dif, sep = " & ", file = aic_table, append = TRUE)
    cat(" \\\\ \n", file = aic_table, append = TRUE)


    # Akaike weights -------------------------------------------------------- #

    sum_exp <- sum(sapply(AIC_dif, function(d) exp(-(1 / 2) * d)))
    AIC_w <- sapply(AIC_dif, function(d) (exp(-(1 / 2) * d)) / sum_exp)

    weights_table <- paste0(results_folder, name, "_weights_table.txt")
    cat(nodes[i], AIC_w, sep = " & ", file = weights_table, append = TRUE)
    cat(" \\\\ \n", file = weights_table, append = TRUE)
  }
}


# --------------------------------------------------------------------------- #
#                                VISUALIZATION                                #
# --------------------------------------------------------------------------- #

get_model_label_scaling <- function(model, params) {
  if (model == 1) {
    sprintf("Model 0: a*t with a = %.3f", params[1])
  } else if (model == 2) {
    sprintf("Model 1: a*t^(1/2) with a = %.3f", params[2])
  } else if (model == 3) {
    sprintf("Model 2: a*t^b with a = %.3f, b = %.3f", params[3], params[4])
  } else if (model == 4) {
    sprintf("Model 3: a*exp(c*t) with a = %.3f, c = %.3f", params[5], params[6])
  } else if (model == 5){
    sprintf("Model 4: a*log(t+d) with a = %.3f, d = %.3f", params[7], params[8])
  } else if (model == 6) {
    sprintf("Model 0+: a*t + d with a = %.3f, d = %.3f", params[9], params[10])
  } else if (model == 7) {
    sprintf("Model 1+: a*t^(1/2) + d with a = %.3f, d = %.3f", 
            params[11], params[12])
  } else if (model == 8) {
    sprintf("Model 2+: a*t^b + d with a = %.3f, b = %.3f, d = %.3f", 
            params[13], params[14], params[15])
  } else if (model == 9) {
    sprintf("Model 3+: a*exp(c*t) + d with a = %.3f, c = %.3f, d = %.3f", 
            params[16], params[17], params[18])
  } else {
    sprintf("Model 4+: a*log(t+d) + d with a = %.3f, d1 = %.3f, d2 = %.3f", 
            params[19], params[20], params[21])
  }
}

get_model_evaluation_scaling <- function(model, params, x) {
  if (model == 1) {
    sapply(x, function(t) f_model_0(t, params[1]))
  } else if (model == 2) {
    sapply(x, function(t) f_model_1(t, params[2]))
  } else if (model == 3) {
    sapply(x, function(t) f_model_2(t, params[3], params[4]))
  } else if (model == 4) {
    sapply(x, function(t) f_model_3(t, params[5], params[6]))
  } else if (model == 5) {
    sapply(x, function(t) f_model_4(t, params[7], params[8]))
  } else if (model == 6) {
    sapply(x, function(t) f_model_0p(t, params[9], params[10]))
  } else if (model == 7) {
    sapply(x, function(t) f_model_1p(t, params[11], params[12]))
  } else if (model == 8) {
    sapply(x, function(t) f_model_2p(t, params[13], params[14], params[15]))
  } else if (model == 9) {
    sapply(x, function(t) f_model_3p(t, params[16], params[17], params[18]))
  } else {
    sapply(x, function(t) f_model_4p(t, params[19], params[20], params[21]))
  }
}


plot_scaling <- function(time_series, nodes, folder, file_name, display_name,
                         variant, m0 = -1, n0 = -1) {
  
  # Compute the theoretical curve
  t <- as.numeric(names(time_series[[1]]))
  t_theory <- round(seq(from = first(t), to = last(t), length.out = 100))
  
  if (variant == 1) {
    k_theory <- m0 * (t_theory^(1 / 2))
  } else if (variant == 2) {
    k_theory <- m0 * log(m0 + t_theory - 1)
  } else if (variant == 3) {
    k_theory <- 2 * m0 * t_theory / n0
  } else {
    stop("unknown variant")
  }
  
  for (i in 1:length(time_series)) {
    t <- as.numeric(names(time_series[[i]]))
    k <- unname(time_series[[i]])

    t_model <- round(seq(from = first(t), to = last(t), length.out = 100))
    # no need to compute ALL points

    model_str <- get_model_label_scaling(best_model[i], best_parameters[i, ])
    k_model <- get_model_evaluation_scaling(
      best_model[i],
      best_parameters[i, ], t_model
    )

    model_str_2 <- get_model_label_scaling(
      second_model[i],
      best_parameters[i, ]
    )
    k_model_2 <- get_model_evaluation_scaling(
      second_model[i],
      best_parameters[i, ], t_model
    )

    p <- ggplot() +
      geom_point(aes(x = t, y = k), colour = "steelblue", size = 0.6) +
      geom_path(aes(x = t_model, y = k_model), colour = "coral2") +
      geom_path(aes(x = t_model, y = k_model_2), colour = "darkgoldenrod1") +
      geom_path(aes(x = t_theory, y = k_theory),
        colour = "skyblue",
        linetype = "dashed"
      ) +
      labs(
        title = sprintf(
          "%s ti=%i, 1st (red) and 2nd (yellow) best models",
          display_name, nodes[i]
        ),
        subtitle = sprintf("1st - %s\n2nd - %s", model_str, model_str_2),
        x = "Timestep t", y = paste0("Degree of node ", nodes[i])
      ) +
      theme_bw()

    suppressMessages(ggsave(paste0(
      folder, file_name, nodes[i],
      "_fitted_scaling.png"
    ), width = 6, height = 5, plot = p))
  }

  df <- NULL
  for (i in 1:length(time_series)) {
    temp_df <- data.frame(
      x = as.numeric(names(time_series[[i]])),
      y = unname(time_series[[i]]),
      ti = rep(nodes[i], length(time_series[[i]]))
    )
    df <- rbind(df, temp_df)
  }

  p <- ggplot() +
    geom_line(aes(x = df$x, y = df$y, group = df$ti, colour = factor(df$ti))) +
    geom_path(aes(x = t_theory, y = k_theory),
      colour = "darkgoldenrod1",
      linetype = "dashed"
    ) +
    labs(
      title = sprintf(
        "Evolution of degree with respect to time, %s",
        display_name
      ),
      x = "Timestep t", y = "Scaled degree", colour = "Node"
    ) +
    theme_bw()
  
  suppressMessages(ggsave(paste0(
    folder, file_name,
    "comparison_scaling.png"
  ), width = 6, height = 5, plot = p))
}
