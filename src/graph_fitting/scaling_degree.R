library(ggplot2)

# --------------------------------------------------------------------------- #
#                                   MODELS                                    #
# --------------------------------------------------------------------------- #

f_model_0 <- function(t, a) {
  a * t
}

f_model_1 <- function(t, a) {
  a * (t^(1/2))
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


# --------------------------------------------------------------------------- #
#                      NON-LINEAR FITS AND AKAIKE SCORES                      #
# --------------------------------------------------------------------------- #

fit_scaling <- function(time_series, folder, name, nodes) {

  best_model <<- rep(0, length(time_series))
  second_model <<- rep(0, length(time_series))
  best_parameters <<- array(dim = c(length(time_series), 6))

  for (i in 1:length(time_series)) {
  
    df <- data.frame(degree = unname(time_series[[i]]), 
                     time = as.numeric(names(time_series[[i]])))
    
    # Model 0: f(t) = a * t
    lm_0 <- lm(degree ~ 0 + time, df) # 0 intercept
    
    # Model 1: f(t) = a * t^(1/2)
    lm_1 <- lm(log(degree) ~ log(time^(1/2)), df)
    a_ini <- as.numeric(exp(coef(lm_1)[1]))
    nls_1 <- nls(degree ~ a * time^(1/2), data = df, start = list(a = a_ini))

    # Model 2: f(t) = a * t^b
    lm_2 <- lm(log(degree) ~ log(time), df)
    a_ini <- as.numeric(exp(coef(lm_2)[1]))
    b_ini <- as.numeric(coef(lm_2)[2])
    nls_2 <- nls(degree ~ a * time^b, data = df,
                 start = list(a = a_ini, b = b_ini))
    
    # Model 3: f(t) = a * e^(c*t)
    lm_3 <- lm(log(degree) ~ time, df)
    a_ini <- as.numeric(exp(coef(lm_3)[1]))
    c_ini <- as.numeric(coef(lm_3)[2])
    nls_3 <- nls(degree ~ a * exp(c * time), data = df,
                 start = list(a = a_ini, c = c_ini))
    
    # Model 4: f(t) = a * log(t + d)
    #lm_4 <- lm(degree ~ log(time) , df)
    #a_ini <- as.numeric(coef(lm_4)[1])
    #nls_4 <- nls(degree ~ a * log(time + d), data = df,
    #             start = list(a = a_ini, d = 0), trace = TRUE)
    
    
    best_parameters[i, 1:6] <<- c(
      as.numeric(coef(lm_0)[1]),
      coef(nls_1)["a"],
      coef(nls_2)["a"], coef(nls_2)["b"],
      coef(nls_3)["a"], coef(nls_3)["c"]
    )
    
    parameters_table <- paste0(results_folder, name, "_parameters_table.txt")
    cat(nodes[i], best_parameters[i, 1:6], sep = " & ",
        file = parameters_table, append = TRUE)
    cat(" \\\\ \n", file = parameters_table, append = TRUE)
    
    
    # Akaike differences ---------------------------------------------------- #
    
    AIC_vals <- c(AIC(lm_0), AIC(nls_1), AIC(nls_2), AIC(nls_3))
    
    AIC_sorted <- sort(AIC_vals, index.return = TRUE, na.last = TRUE)
    AIC_best <- AIC_sorted$x[1]
    best_model[i] <<- AIC_sorted$ix[1]
    second_model[i] <<- AIC_sorted$ix[2]
    
    AIC_dif <- sapply(AIC_vals, function(aic) aic - AIC_best)
    
    aic_table <- paste0(results_folder, name, "_aic_table.txt")
    cat(nodes[i], AIC_dif, sep = " & ", file = aic_table, append = TRUE)
    cat(" \\\\ \n", file = aic_table, append = TRUE)
    
  
    # Akaike weights -------------------------------------------------------- #
    
    sum_exp <- sum(sapply(AIC_dif, function(d) exp(-(1/2) * d)))
    AIC_w <- sapply(AIC_dif, function(d) (exp(-(1/2) * d)) / sum_exp)
    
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
  } else {
    sprintf("Model 3: a*exp(c*t) with a = %.3f, c = %.4f", params[5], params[6])
  } 
}

get_model_evaluation_scaling <- function(model, params, x) {
  if (model == 1) {
    sapply(x, function(t) f_model_0(t, params[1]))
  } else if (model == 2) {
    sapply(x, function(t) f_model_1(t, params[2]))
  } else if (model == 3) {
    sapply(x, function(t) f_model_2(t, params[3], params[4]))
  } else {
    sapply(x, function(t) f_model_3(t, params[5], params[6]))
  } 
}


plot_scaling <- function(time_series, nodes, folder, file_name, display_name,
                         variant, m0 = -1, n0 = -1) {
  
  for (i in 1:length(time_series)) {

    t <- as.numeric(names(time_series[[i]]))
    k <- unname(time_series[[i]])
    
    t_model <- round(seq(from = first(t), to = last(t), length.out = 30)) 
    # no need to compute ALL points
    
    model_str <- get_model_label_scaling(best_model[i], best_parameters[i,])
    k_model <- get_model_evaluation_scaling(best_model[i], 
                                            best_parameters[i,], t_model)
    
    model_str_2 <- get_model_label_scaling(second_model[i], 
                                           best_parameters[i,])
    k_model_2 <- get_model_evaluation_scaling(second_model[i], 
                                              best_parameters[i,], t_model)
    
    if (variant == 1) {
      k_theory <- m0 * (t_model^(1/2))
    } else if (variant == 2) {
      k_theory <- m0 * log(m0 + t_model - 1)
    } else {
      k_theory <- 2*m0 / n0 * t_model
    }

    p <- ggplot() +
      geom_point(aes(x=t, y=k), colour = "steelblue", size = 0.6) +
      geom_path(aes(x=t_model, y=k_model), colour = "coral2") +
      geom_path(aes(x=t_model, y=k_model_2), colour = "darkgoldenrod1") +
      
      geom_path(aes(x=t_model, y=k_theory), colour = "skyblue") +
      
      labs(title = sprintf("Comparison with the two best models, %s, ti=%i", 
                          display_name, nodes[i]),
           subtitle = sprintf("1st - %s\n2nd - %s", model_str, model_str_2), 
           x = "Timestep t", y = paste0("Degree of node ", nodes[i])) +
      theme_bw() 
    
    suppressMessages(ggsave(paste0(folder, file_name, nodes[i], 
                                   "_fitted_scaling.png"), plot = p))
  }
  
  df <- NULL
  for(i in 1:length(time_series)) {
    temp_df <- data.frame(x = as.numeric(names(time_series[[i]])), 
                          y = unname(time_series[[i]]),
                          ti = rep(nodes[i], length(time_series[[i]])))
    df <- rbind(df,temp_df)
  } 
  
  p <- ggplot(df, aes(x=x, y=y, group=ti, colour=factor(ti))) + 
    geom_line() +
    labs(title = ("Evolution of degree with respect to time"), 
         x = "Timestep t", y = "Scaled degree", colour = "Node") +
    theme_bw()
  
  suppressMessages(ggsave(paste0(folder, file_name, 
                                 "comparison_scaling.png"), plot = p))
}
