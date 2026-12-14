





# Function to analyze and plot Se/Sp priors
plot_Se_Sp_priors <- function(n_sims = 10000) {
  
      # DGMs 1-3 priors
      Se_probit_1 <- rnorm(n_sims, mean = 0.385, sd = 0.45)
      Sp_probit_1 <- rnorm(n_sims, mean = 2.33, sd = 0.50)
      
      # DGMs 4-5 priors  
      Se_probit_2 <- rnorm(n_sims, mean = 1.30, sd = 0.50)
      Sp_probit_2 <- rnorm(n_sims, mean = 1.30, sd = 0.50)
      
      # Transform to probability scale
      Se_prob_1 <- pnorm(Se_probit_1)
      Sp_prob_1 <- pnorm(Sp_probit_1)
      Se_prob_2 <- pnorm(Se_probit_2)
      Sp_prob_2 <- pnorm(Sp_probit_2)
      
      # Create data frame for plotting
      plot_data <- data.frame(
        value = c(Se_prob_1, Sp_prob_1, Se_prob_2, Sp_prob_2),
        parameter = rep(c("Se", "Sp", "Se", "Sp"), each = n_sims),
        prior_type = rep(c("beta^[2] ~ normal(0.385, 0.45)", 
                           "beta^[1] ~ normal(-2.33, 0.50)",
                           "beta^[2] ~ normal(1.30, 0.50)", 
                           "beta^[1] ~ normal(-1.30, 0.50)"), 
                         each = n_sims)
      )
      
      # Create the plot
      p <- ggplot(plot_data, aes(x = value, color = prior_type)) +
        geom_density(size = 1.5) +
        facet_wrap(~ parameter, scales = "free_y") +
        scale_x_continuous(limits = c(0.3, 1), breaks = seq(0.4, 1, 0.2)) +
        scale_color_manual(values = c("steelblue", "darkorange", "purple", "green")) +
        labs(x = "", y = "density") +
        theme_bw(base_size = 16) +
        theme(legend.position = "bottom",
              legend.title = element_blank(),
              strip.background = element_rect(fill = "grey90", color = NA)) + 
        ylim(c(0, 8.0))
      
      return(p)
  
}




plot_LKJ_priors <- function(n_sims = 100000) {
  
          require(LaplacesDemon)
          require(patchwork)
  
          # Generate samples for different LKJ parameters
          n_tests <- 5
          
          # Generate samples (same as before)
          draws_lkj_1.5 <- c()
          draws_lkj_4 <- c()
          draws_lkj_10 <- c()
          draws_lkj_24 <- c()
          
          draws_lkj_1.5_pos <- c()
          draws_lkj_4_pos <- c()
          draws_lkj_10_pos <- c()
          draws_lkj_24_pos <- c()
          
          for(i in 1:n_sims) {
            # Standard LKJ
            draws_lkj_1.5[i] <- 2 * rbeta(1, 1.5 - 1 + n_tests/2, 1.5 - 1 + n_tests/2) - 1
            draws_lkj_4[i] <- 2 * rbeta(1, 4 - 1 + n_tests/2, 4 - 1 + n_tests/2) - 1
            draws_lkj_10[i] <- 2 * rbeta(1, 10 - 1 + n_tests/2, 10 - 1 + n_tests/2) - 1
            draws_lkj_24[i] <- 2 * rbeta(1, 24 - 1 + n_tests/2, 24 - 1 + n_tests/2) - 1
            
            # Truncated (positive only)
            val <- 2 * rbeta(1, 1.5 - 1 + n_tests/2, 1.5 - 1 + n_tests/2) - 1
            if(val > 0) draws_lkj_1.5_pos[i] <- val else draws_lkj_1.5_pos[i] <- NA
            
            val <- 2 * rbeta(1, 4 - 1 + n_tests/2, 4 - 1 + n_tests/2) - 1
            if(val > 0) draws_lkj_4_pos[i] <- val else draws_lkj_4_pos[i] <- NA
            
            val <- 2 * rbeta(1, 10 - 1 + n_tests/2, 10 - 1 + n_tests/2) - 1
            if(val > 0) draws_lkj_10_pos[i] <- val else draws_lkj_10_pos[i] <- NA
            
            val <- 2 * rbeta(1, 24 - 1 + n_tests/2, 24 - 1 + n_tests/2) - 1
            if(val > 0) draws_lkj_24_pos[i] <- val else draws_lkj_24_pos[i] <- NA
          }
          
          # Create data frames with better column names
          df_d <- data.frame(
            draws = c(draws_lkj_1.5, draws_lkj_4, 
                      draws_lkj_1.5_pos, draws_lkj_4_pos),
            prior = rep(c("Omega ~ LKJ(1.5)", "Omega ~ LKJ(4)",
                          "Omega ~ LKJ(1.5)", "Omega ~ LKJ(4)"), each = n_sims),
            corr_positive = rep(c("0", "0", "1", "1"), each = n_sims)
          )
          
          df_nd <- data.frame(
            draws = c(draws_lkj_10, draws_lkj_24,
                      draws_lkj_10_pos, draws_lkj_24_pos),
            prior = rep(c("Omega ~ LKJ(10)", "Omega ~ LKJ(24)",
                          "Omega ~ LKJ(10)", "Omega ~ LKJ(24)"), each = n_sims),
            corr_positive = rep(c("0", "0", "1", "1"), each = n_sims)
          )
          
          # Plot non-diseased class
          p_nd <- ggplot(df_nd[!is.na(df_nd$draws),],
                         aes(x = draws, color = prior, linetype = corr_positive)) +
            geom_density(size = 1.2) +
            xlim(-1, 1) +
            theme_bw(base_size = 16) +
            theme(legend.position = "bottom") +
            labs(x = "draws", y = "density", title = "Non-diseased class") +
            scale_linetype_discrete(name = "corr > 0 (TruncLKJ)") +
            guides(color = guide_legend(order = 1),    # Force color legend first
                   linetype = guide_legend(order = 2))  # Force linetype legend second
          
          # Plot diseased class
          p_d <- ggplot(df_d[!is.na(df_d$draws),], 
                        aes(x = draws, color = prior, linetype = corr_positive)) +
            geom_density(size = 1.2) +
            xlim(-1, 1) +
            theme_bw(base_size = 16) +
            theme(legend.position = "bottom") +
            labs(x = "draws", y = "density", title = "Diseased class") +
            scale_linetype_discrete(name = "corr > 0 (TruncLKJ)") +
            guides(color = guide_legend(order = 1),    # Force same order
                   linetype = guide_legend(order = 2))
          
          # Combine plots with overall title if needed
          combined <- p_nd + p_d + 
            plot_layout(ncol = 2) +
            plot_annotation(
              title = 'LC-MVP correlation priors',
              theme = theme(plot.title = element_text(size = 18, hjust = 0.5))
            )
          
          return(combined)
          
}



plot_LT_priors <- function(n_sims = 100000) {
  
        # Generate TWO independent b values for each prior configuration
        # Diseased class
        b_gamma_d_1 <- rgamma(n_sims, shape = 1, scale = 1)
        b_gamma_d_2 <- rgamma(n_sims, shape = 1, scale = 1)
        
        b_weibull1_d_1 <- rweibull(n_sims, shape = 1.45, scale = 0.881)
        b_weibull1_d_2 <- rweibull(n_sims, shape = 1.45, scale = 0.881)
        
        b_weibull2_d_1 <- rweibull(n_sims, shape = 1.33, scale = 1.25)
        b_weibull2_d_2 <- rweibull(n_sims, shape = 1.33, scale = 1.25)
        
        b_uniform_d_1 <- runif(n_sims, 0, 5)
        b_uniform_d_2 <- runif(n_sims, 0, 5)
        
        # Non-diseased class
        b_gamma_nd_1 <- rgamma(n_sims, shape = 1, scale = 1)
        b_gamma_nd_2 <- rgamma(n_sims, shape = 1, scale = 1)
        
        b_weibull1_nd_1 <- rweibull(n_sims, shape = 1.59, scale = 0.468)
        b_weibull1_nd_2 <- rweibull(n_sims, shape = 1.59, scale = 0.468)
        
        b_weibull2_nd_1 <- rweibull(n_sims, shape = 1.52, scale = 0.633)
        b_weibull2_nd_2 <- rweibull(n_sims, shape = 1.52, scale = 0.633)
        
        b_uniform_nd_1 <- runif(n_sims, 0, 5)
        b_uniform_nd_2 <- runif(n_sims, 0, 5)
        
        # Convert to correlations using TWO independent b values
        corr_gamma_d <- (b_gamma_d_1 * b_gamma_d_2) / 
          sqrt((1 + b_gamma_d_1^2) * (1 + b_gamma_d_2^2))
        
        corr_weibull1_d <- (b_weibull1_d_1 * b_weibull1_d_2) / 
          sqrt((1 + b_weibull1_d_1^2) * (1 + b_weibull1_d_2^2))
        
        corr_weibull2_d <- (b_weibull2_d_1 * b_weibull2_d_2) / 
          sqrt((1 + b_weibull2_d_1^2) * (1 + b_weibull2_d_2^2))
        
        corr_uniform_d <- (b_uniform_d_1 * b_uniform_d_2) / 
          sqrt((1 + b_uniform_d_1^2) * (1 + b_uniform_d_2^2))
        
        corr_gamma_nd <- (b_gamma_nd_1 * b_gamma_nd_2) / 
          sqrt((1 + b_gamma_nd_1^2) * (1 + b_gamma_nd_2^2))
        
        corr_weibull1_nd <- (b_weibull1_nd_1 * b_weibull1_nd_2) / 
          sqrt((1 + b_weibull1_nd_1^2) * (1 + b_weibull1_nd_2^2))
        
        corr_weibull2_nd <- (b_weibull2_nd_1 * b_weibull2_nd_2) / 
          sqrt((1 + b_weibull2_nd_1^2) * (1 + b_weibull2_nd_2^2))
        
        corr_uniform_nd <- (b_uniform_nd_1 * b_uniform_nd_2) / 
          sqrt((1 + b_uniform_nd_1^2) * (1 + b_uniform_nd_2^2))
        
        # Create data frames (rest stays the same)
        df_d <- data.frame(
          draws = c(corr_gamma_d, corr_uniform_d, corr_weibull1_d, corr_weibull2_d),
          prior = factor(rep(c("b ~ Gamma(1,1)", "b ~ Uniform(0,5)", 
                               "b ~ Weibull(1.45,0.881)", "b ~ Weibull(1.33,1.25)"), 
                             each = n_sims),
                         levels = c("b ~ Gamma(1,1)", "b ~ Uniform(0,5)",
                                    "b ~ Weibull(1.45,0.881)", "b ~ Weibull(1.33,1.25)"))
        )
        
        df_nd <- data.frame(
          draws = c(corr_gamma_nd, corr_uniform_nd, corr_weibull1_nd, corr_weibull2_nd),
          prior = factor(rep(c("b ~ Gamma(1,1)", "b ~ Uniform(0,5)",
                               "b ~ Weibull(1.59,0.468)", "b ~ Weibull(1.52,0.633)"),
                             each = n_sims),
                         levels = c("b ~ Gamma(1,1)", "b ~ Uniform(0,5)",
                                    "b ~ Weibull(1.59,0.468)", "b ~ Weibull(1.52,0.633)"))
        )
        
        # Plot with the exact colors
        p_d <- ggplot(df_d, aes(x = draws, color = prior)) +
          geom_density(size = 1.5) +
          scale_color_manual(values = c("red", "green", "cyan", "purple")) +
          xlim(-0.1, 1) +
          ggtitle("Diseased class") +
          theme_bw(base_size = 16) +
          theme(legend.position = "bottom",
                legend.title = element_blank()) +
          labs(x = "draws", y = "density")
        
        p_nd <- ggplot(df_nd, aes(x = draws, color = prior)) +
          geom_density(size = 1.5) +
          scale_color_manual(values = c("red", "green", "cyan", "purple")) +
          xlim(-0.1, 1) +
          ggtitle("Non-diseased class") +
          theme_bw(base_size = 16) +
          theme(legend.position = "bottom",
                legend.title = element_blank()) +
          labs(x = "draws", y = "density")
        
        # Combine
        require(patchwork)
        combined <- p_nd + p_d + 
          plot_layout(ncol = 2) +
          plot_annotation(
            title = 'Latent trait model correlation priors',
            theme = theme(plot.title = element_text(size = 18, hjust = 0.5))
          )
        
        return(combined)
  
}
 



plot_LT_vs_MVP_equivalent_priors <- function(n_sims = 100000) {
          
          require(ggplot2)
          require(patchwork)
          
          # Generate samples for LC-MVP (LKJ)
          n_tests <- 5
          
          # LKJ samples for MVP
          draws_lkj_1.5_pos <- c()
          draws_lkj_4_pos <- c()
          draws_lkj_10_pos <- c()
          draws_lkj_24_pos <- c()
          
          for(i in 1:n_sims) {
            val <- 2 * rbeta(1, 1.5 - 1 + n_tests/2, 1.5 - 1 + n_tests/2) - 1
            if(val > 0) draws_lkj_1.5_pos[i] <- val else draws_lkj_1.5_pos[i] <- NA
            
            val <- 2 * rbeta(1, 4 - 1 + n_tests/2, 4 - 1 + n_tests/2) - 1
            if(val > 0) draws_lkj_4_pos[i] <- val else draws_lkj_4_pos[i] <- NA
            
            val <- 2 * rbeta(1, 10 - 1 + n_tests/2, 10 - 1 + n_tests/2) - 1
            if(val > 0) draws_lkj_10_pos[i] <- val else draws_lkj_10_pos[i] <- NA
            
            val <- 2 * rbeta(1, 24 - 1 + n_tests/2, 24 - 1 + n_tests/2) - 1
            if(val > 0) draws_lkj_24_pos[i] <- val else draws_lkj_24_pos[i] <- NA
          }
          
          # Remove NAs
          draws_lkj_1.5_pos <- draws_lkj_1.5_pos[!is.na(draws_lkj_1.5_pos)]
          draws_lkj_4_pos <- draws_lkj_4_pos[!is.na(draws_lkj_4_pos)]
          draws_lkj_10_pos <- draws_lkj_10_pos[!is.na(draws_lkj_10_pos)]
          draws_lkj_24_pos <- draws_lkj_24_pos[!is.na(draws_lkj_24_pos)]
          
          # Generate samples for LC-LT (Weibull)
          n_sims_lt <- min(n_sims, length(draws_lkj_1.5_pos))  # Match sample sizes
          
          # Diseased class - equivalent to LKJ(1.5)
          b_weibull_d_1_1 <- rweibull(n_sims_lt, shape = 1.33, scale = 1.25)
          b_weibull_d_1_2 <- rweibull(n_sims_lt, shape = 1.33, scale = 1.25)
          corr_weibull_d_1 <- (b_weibull_d_1_1 * b_weibull_d_1_2) / 
            sqrt((1 + b_weibull_d_1_1^2) * (1 + b_weibull_d_1_2^2))
          
          # Diseased class - equivalent to LKJ(4)
          b_weibull_d_2_1 <- rweibull(n_sims_lt, shape = 1.45, scale = 0.881)
          b_weibull_d_2_2 <- rweibull(n_sims_lt, shape = 1.45, scale = 0.881)
          corr_weibull_d_2 <- (b_weibull_d_2_1 * b_weibull_d_2_2) / 
            sqrt((1 + b_weibull_d_2_1^2) * (1 + b_weibull_d_2_2^2))
          
          # Non-diseased class - equivalent to LKJ(10)
          b_weibull_nd_1_1 <- rweibull(n_sims_lt, shape = 1.52, scale = 0.633)
          b_weibull_nd_1_2 <- rweibull(n_sims_lt, shape = 1.52, scale = 0.633)
          corr_weibull_nd_1 <- (b_weibull_nd_1_1 * b_weibull_nd_1_2) / 
            sqrt((1 + b_weibull_nd_1_1^2) * (1 + b_weibull_nd_1_2^2))
          
          # Non-diseased class - equivalent to LKJ(24)
          b_weibull_nd_2_1 <- rweibull(n_sims_lt, shape = 1.59, scale = 0.468)
          b_weibull_nd_2_2 <- rweibull(n_sims_lt, shape = 1.59, scale = 0.468)
          corr_weibull_nd_2 <- (b_weibull_nd_2_1 * b_weibull_nd_2_2) / 
            sqrt((1 + b_weibull_nd_2_1^2) * (1 + b_weibull_nd_2_2^2))
          
          # Create data frames for each comparison
          # Top left: Diseased, LKJ(1.5) vs Weibull(1.33,1.25)
          df_d_1 <- data.frame(
            draws = c(draws_lkj_1.5_pos[1:n_sims_lt], corr_weibull_d_1),
            model = rep(c("MVP", "LT"), each = n_sims_lt),
            prior = rep(c("Omega ~ LKJ(1.5)", "b ~ Weibull(1.33,1.25)"), each = n_sims_lt)
          )
          
          # Bottom left: Diseased, LKJ(4) vs Weibull(1.45,0.881)
          df_d_2 <- data.frame(
            draws = c(draws_lkj_4_pos[1:n_sims_lt], corr_weibull_d_2),
            model = rep(c("MVP", "LT"), each = n_sims_lt),
            prior = rep(c("Omega ~ LKJ(4)", "b ~ Weibull(1.45,0.881)"), each = n_sims_lt)
          )
          
          # Top right: Non-diseased, LKJ(10) vs Weibull(1.52,0.633)
          df_nd_1 <- data.frame(
            draws = c(draws_lkj_10_pos[1:n_sims_lt], corr_weibull_nd_1),
            model = rep(c("MVP", "LT"), each = n_sims_lt),
            prior = rep(c("Omega ~ LKJ(10)", "b ~ Weibull(1.52,0.633)"), each = n_sims_lt)
          )
          
          # Bottom right: Non-diseased, LKJ(24) vs Weibull(1.59,0.468)
          df_nd_2 <- data.frame(
            draws = c(draws_lkj_24_pos[1:n_sims_lt], corr_weibull_nd_2),
            model = rep(c("MVP", "LT"), each = n_sims_lt),
            prior = rep(c("Omega ~ LKJ(24)", "b ~ Weibull(1.59,0.468)"), each = n_sims_lt)
          )
          
          # Create plots
          p_d_1 <- ggplot(df_d_1, aes(x = draws, color = prior, linetype = model)) +
            geom_density(size = 1.2) +
            xlim(0, 1) +
            theme_bw(base_size = 14) +
            theme(legend.position = "right") +
            labs(x = "draws", y = "density") +
            scale_color_manual(values = c("coral", "cyan"))
          
          p_d_2 <- ggplot(df_d_2, aes(x = draws, color = prior, linetype = model)) +
            geom_density(size = 1.2) +
            xlim(0, 1) +
            theme_bw(base_size = 14) +
            theme(legend.position = "right") +
            labs(x = "draws", y = "density") +
            scale_color_manual(values = c("coral", "cyan"))
          
          p_nd_1 <- ggplot(df_nd_1, aes(x = draws, color = prior, linetype = model)) +
            geom_density(size = 1.2) +
            xlim(0, 1) +
            theme_bw(base_size = 14) +
            theme(legend.position = "right") +
            labs(x = "draws", y = "density") +
            scale_color_manual(values = c("coral", "cyan"))
          
          p_nd_2 <- ggplot(df_nd_2, aes(x = draws, color = prior, linetype = model)) +
            geom_density(size = 1.2) +
            xlim(0, 1) +
            theme_bw(base_size = 14) +
            theme(legend.position = "right") +
            labs(x = "draws", y = "density") +
            scale_color_manual(values = c("coral", "cyan"))
          
          # Combine all plots
          combined <- (p_d_1 + p_nd_1) / (p_d_2 + p_nd_2) +
            plot_annotation(
              title = 'LC-LT vs. LC-MVP "approximately equivalent" priors',
              subtitle = 'Diseased latent class (class 2) is on the left panel and the non-diseased class is on the right',
              theme = theme(
                plot.title = element_text(size = 18, hjust = 0.5, face = "bold"),
                plot.subtitle = element_text(size = 14, hjust = 0.5)
              )
            )
          
          return(combined)
  
}

 

# Compile and run the Stan model for LC-MVP priors
run_MVP_priors <- function(prior_lkj_d = 1.5, prior_lkj_nd = 10, 
                           corr_force_positive = 0,
                           n_iter = 10000, n_chains = 4) {
  
  require(cmdstanr)
  
  stan_data <- list(
    N = 1,  # dummy
    n_tests = 5,
    n_class = 2,
    prior_LKJ = c(prior_lkj_nd, prior_lkj_d),
    corr_force_positive = corr_force_positive,
    prior_only = 1,
    rough_approx = 0,
    n_covariates_max_nd = 1,
    n_covariates_max_d = 1,
    n_covariates_max = 1,
    y = matrix(1, nrow = 1, ncol = 5),  # dummy
    X_nd = array(1, dim = c(5, 1, 1)),  # dummy
    X_d = array(1, dim = c(5, 1, 1)),   # dummy
    n_covs_per_outcome = array(1, dim = c(2, 5)),
    prior_beta_mean = array(0, dim = c(2, 5, 1)),
    prior_beta_sd = array(1, dim = c(2, 5, 1)),
    boundary_for_rough_approx = 5,
    known_num = 0,
    handle_numerical_issues = 0,
    fully_vectorised = 1,
    overflow_threshold = 2000,
    underflow_threshold = -2000,
    Phi_type = 1
  )
  
  # Use the Stan file
  mod <- cmdstan_model("LC_MVP_bin_Sean_w_stab_v5_PO.stan")
  
  fit <- mod$sample(
    data = stan_data,
    chains = n_chains,
    iter_sampling = n_iter / n_chains,
    iter_warmup = 1000,
    refresh = 0
  )
  
  # Extract Omega samples
  omega_draws <- fit$draws("Omega", format = "array")
  
  return(omega_draws)
}

# Run for different prior settings and plot
plot_MVP_priors_stan <- function() {
  
  # Run Stan for different prior configurations
  # Standard LKJ
  omega_lkj_1.5 <- run_MVP_priors(1.5, 10, corr_force_positive = 0)
  omega_lkj_4 <- run_MVP_priors(4, 24, corr_force_positive = 0)
  omega_lkj_10 <- run_MVP_priors(10, 10, corr_force_positive = 0)
  omega_lkj_24 <- run_MVP_priors(24, 24, corr_force_positive = 0)
  
  # Truncated LKJ (positive only)
  omega_lkj_1.5_pos <- run_MVP_priors(1.5, 10, corr_force_positive = 1)
  omega_lkj_4_pos <- run_MVP_priors(4, 24, corr_force_positive = 1)
  omega_lkj_10_pos <- run_MVP_priors(10, 10, corr_force_positive = 1)
  omega_lkj_24_pos <- run_MVP_priors(24, 24, corr_force_positive = 1)
  
  # Extract correlations (e.g., element [1,2])
  extract_corr <- function(omega_array, class_idx, i = 1, j = 2) {
    n_iter <- dim(omega_array)[1]
    n_chains <- dim(omega_array)[2]
    corrs <- c()
    for(chain in 1:n_chains) {
      for(iter in 1:n_iter) {
        corrs <- c(corrs, omega_array[iter, chain, paste0("Omega[", class_idx, ",", i, ",", j, "]")])
      }
    }
    return(corrs)
  }
  
  # Continue with plotting using extracted correlations...
}




 
# plot_LT_priors <- function( stan_model,
#                             LT_b_shape,  # Matrix [n_class x n_tests]
#                             LT_b_scale,  # Matrix [n_class x n_tests]  
#                             n_iter = 1000,
#                             n_chains = 4,
#                             LT_known_bs_indicator = NULL,
#                             LT_known_bs_values = NULL
# ) {
#   
#       n_class <- nrow(LT_b_shape)
#       n_tests <- ncol(LT_b_shape)
#       
#       # Default: no fixed values
#       if (is.null(LT_known_bs_indicator)) {
#         LT_known_bs_indicator <- matrix(0, n_class, n_tests)
#       }
#       if (is.null(LT_known_bs_values)) {
#         LT_known_bs_values <- matrix(0, n_class, n_tests)
#       }
#       
#       # Prepare Stan data
#       stan_data <- list(
#         n_tests = n_tests,
#         n_class = n_class,
#         LT_b_shape = LT_b_shape,
#         LT_b_scale = LT_b_scale,
#         LT_known_bs_indicator = LT_known_bs_indicator,
#         LT_known_bs_values = LT_known_bs_values
#       )
#       
#       fit <- sampling(
#         stan_model,
#         data = stan_data,
#         iter = n_iter,
#         chains = n_chains,
#         algorithm = "Fixed_param"  # No parameters to sample!
#       )
#       
#       # Extract samples
#       samples <- extract(fit)
#       
#       # Plot correlations for each class
#       plots <- list()
#       
#       for (c in 1:n_class) {
#         # Extract all pairwise correlations for this class
#         corr_df <- data.frame()
#         
#         for (i in 1:(n_tests-1)) {
#           for (j in (i+1):n_tests) {
#             # Get all samples for this correlation
#             corr_samples <- samples$Omega[, c, i, j]
#             
#             temp_df <- data.frame(
#               class = paste0("Class ", c),
#               pair = paste0("Tests ", i, "-", j),
#               correlation = corr_samples
#             )
#             
#             corr_df <- rbind(corr_df, temp_df)
#           }
#         }
#         
#         # Density plot
#         p_density <- ggplot(corr_df, aes(x = correlation, fill = pair)) +
#           geom_density(alpha = 0.5) +
#           theme_minimal() +
#           labs(
#             title = paste0("Prior Correlations - Class ", c),
#             subtitle = sprintf("Weibull(%.2f, %.2f)", 
#                                mean(LT_b_shape[c,]), mean(LT_b_scale[c,])),
#             x = "Correlation",
#             y = "Density"
#           ) +
#           xlim(0, 1)
#         
#         plots[[paste0("density_class_", c)]] <- p_density
#         
#         # Summary statistics
#         cat("\n========================================\n")
#         cat(paste0("Class ", c, " Correlation Summary:\n"))
#         cat("========================================\n")
#         
#         summary_stats <- corr_df %>%
#           group_by(pair) %>%
#           summarise(
#             mean = mean(correlation),
#             median = median(correlation),
#             sd = sd(correlation),
#             q05 = quantile(correlation, 0.05),
#             q95 = quantile(correlation, 0.95)
#           )
#         
#         print(summary_stats)
#       }
#       
#       # Also plot the LT_b values themselves
#       for (c in 1:n_class) {
#         b_df <- data.frame()
#         
#         for (t in 1:n_tests) {
#           b_samples <- samples$LT_b[, c, t]
#           
#           temp_df <- data.frame(
#             class = paste0("Class ", c),
#             test = paste0("Test ", t),
#             LT_b = b_samples
#           )
#           
#           b_df <- rbind(b_df, temp_df)
#         }
#         
#         p_b <- ggplot(b_df, aes(x = LT_b, fill = test)) +
#           geom_density(alpha = 0.5) +
#           theme_minimal() +
#           labs(
#             title = paste0("LT_b Prior - Class ", c),
#             x = "LT_b value",
#             y = "Density"
#           )
#         
#         plots[[paste0("LT_b_class_", c)]] <- p_b
#       }
#       
#       return(list(
#         plots = plots,
#         samples = samples,
#         summary = summary(fit)
#       ))
#       
# }
# 
# 








analyze_Se_Sp_prior <- function(Se_mean,
                                Se_sd,
                                Sp_mean,
                                Sp_sd,
                                n_sims = 10000,
                                test_idx = 1,
                                make_plot = TRUE,
                                plot_title = NULL) {
  
        require(ggplot2)
        require(tidyverse)
        
        # ## Extract prior parameters
        # Se_mean <- prior_setup$prior_coeffs_mean_mat[[1]][test_idx, 1]  # Non-diseased
        # Se_sd <- prior_setup$prior_coeffs_sd_mat[[1]][test_idx, 1]
        # 
        # Sp_mean <- prior_setup$prior_coeffs_mean_mat[[2]][test_idx, 1]  # Diseased  
        # Sp_sd <- prior_setup$prior_coeffs_sd_mat[[2]][test_idx, 1]
        
        ## Simulate from priors (probit scale)
        Se_probit <- rnorm(n = n_sims, mean = Se_mean, sd = Se_sd)
        Sp_probit <- rnorm(n = n_sims, mean = Sp_mean, sd = Sp_sd)
        
        ## Transform to probability scale
        Se_prob <- pnorm(Se_probit)
        Sp_prob <- pnorm(Sp_probit)
        
        ## Calculate quantiles
        Se_quantiles <- quantile(Se_prob, c(0.025, 0.05, 0.25, 0.50, 0.75, 0.95, 0.975))
        Sp_quantiles <- quantile(Sp_prob, c(0.025, 0.05, 0.25, 0.50, 0.75, 0.95, 0.975))
        
        ## Create summary
        results <- list(
          Se = list(
            mean_probit = Se_mean,
            sd_probit = Se_sd,
            mean_prob = mean(Se_prob),
            sd_prob = sd(Se_prob),
            quantiles = Se_quantiles,
            samples = Se_prob
          ),
          Sp = list(
            mean_probit = Sp_mean,
            sd_probit = Sp_sd,
            mean_prob = mean(Sp_prob),
            sd_prob = sd(Sp_prob),
            quantiles = Sp_quantiles,
            samples = Sp_prob
          )
        )
        
        ## Make plots if requested
        if (make_plot) {
          
          ## Prepare data for plotting
          plot_data <- data.frame(
            value = c(Se_prob, Sp_prob),
            parameter = rep(c("Sensitivity", "Specificity"), each = n_sims)
          )
          
          ## Create density plot
          p_density <- ggplot(plot_data, aes(x = value, fill = parameter)) +
            geom_density(alpha = 0.6) +
            scale_x_continuous(limits = c(0, 1), breaks = seq(0, 1, 0.1)) +
            labs(
              title = ifelse(is.null(plot_title), 
                             paste0("Prior distributions for Test ", test_idx),
                             plot_title),
              x = "Probability",
              y = "Density",
              fill = "Parameter"
            ) +
            theme_minimal() +
            theme(legend.position = "top") +
            scale_fill_manual(values = c("Sensitivity" = "steelblue", 
                                         "Specificity" = "darkorange"))
          
          ## Add vertical lines for medians
          p_density <- p_density +
            geom_vline(aes(xintercept = Se_quantiles["50%"]), 
                       color = "steelblue", linetype = "dashed", size = 1) +
            geom_vline(aes(xintercept = Sp_quantiles["50%"]), 
                       color = "darkorange", linetype = "dashed", size = 1)
          
          ## Create combined plot with both scales
          plot_data_both <- data.frame(
            prob = c(Se_prob, Sp_prob),
            probit = c(Se_probit, Sp_probit),
            parameter = rep(c("Sensitivity", "Specificity"), each = n_sims)
          )
          
          p_both <- ggplot(plot_data_both, aes(x = probit, y = prob, color = parameter)) +
            geom_point(alpha = 0.1, size = 0.5) +
            geom_smooth(method = "loess", se = FALSE, size = 1.5) +
            labs(
              title = "Probit to Probability Transformation",
              x = "Probit Scale",
              y = "Probability Scale"
            ) +
            theme_minimal() +
            scale_color_manual(values = c("Sensitivity" = "steelblue", 
                                          "Specificity" = "darkorange")) +
            scale_y_continuous(limits = c(0, 1))
          
          results$plots <- list(
            density = p_density,
            transformation = p_both
          )
        }
        
        ## Print summary
        cat("\n========== PRIOR SUMMARY ==========\n")
        cat(sprintf("\nTest %d - SENSITIVITY:\n", test_idx))
        cat(sprintf("  Probit: N(%.3f, %.3f)\n", Se_mean, Se_sd))
        cat(sprintf("  Probability scale:\n"))
        cat(sprintf("    Mean: %.3f (SD: %.3f)\n", results$Se$mean_prob, results$Se$sd_prob))
        cat(sprintf("    2.5%%: %.3f\n", Se_quantiles["2.5%"]))
        cat(sprintf("    50%%:  %.3f\n", Se_quantiles["50%"]))
        cat(sprintf("    97.5%%: %.3f\n", Se_quantiles["97.5%"]))
        
        cat(sprintf("\nTest %d - SPECIFICITY:\n", test_idx))
        cat(sprintf("  Probit: N(%.3f, %.3f)\n", Sp_mean, Sp_sd))
        cat(sprintf("  Probability scale:\n"))
        cat(sprintf("    Mean: %.3f (SD: %.3f)\n", results$Sp$mean_prob, results$Sp$sd_prob))
        cat(sprintf("    2.5%%: %.3f\n", Sp_quantiles["2.5%"]))
        cat(sprintf("    50%%:  %.3f\n", Sp_quantiles["50%"]))
        cat(sprintf("    97.5%%: %.3f\n", Sp_quantiles["97.5%"]))
        
        return(results)
  
}



      
      
      
      
      
      
create_base_prior <- function(DGM,
                              n_tests,
                              prev_prior_params
) {
  
  
        
        prior_setup <- list(
          DGM = DGM,
          n_tests = n_tests,
          prev_prior_a = prev_prior_params[1],
          prev_prior_b = prev_prior_params[2],
          prior_coeffs_mean_mat = matrix(0, nrow = 2, ncol = n_tests),
          prior_coeffs_sd_mat = matrix(1, nrow = 2, ncol = n_tests)
        )
        
        # ## Set Se/Sp priors based on accuracy set
        # if (DGM %in% c(1:5)) {
        #   
        #         ## TB-like priors (DGM's 1-5)
        #         prior_setup$prior_coeffs_mean_mat = rep(list(matrix(0.0, nrow = 1, ncol = n_tests)), 2)
        #         prior_setup$prior_coeffs_sd_mat   = rep(list(matrix(1.0, nrow = 1, ncol = n_tests)), 2)
        #         
        #         prior_setup$prior_coeffs_mean_mat[[2]][1, 1] <- 0.385   # Se test 1
        #         prior_setup$prior_coeffs_sd_mat[[2]][1, 1] <- 0.45
        #         
        #         prior_setup$prior_coeffs_mean_mat[[1]][1, 1] <- -2.33   # Fp test 1
        #         prior_setup$prior_coeffs_sd_mat[[1]][1, 1] <- 0.5
        #   
        # } else if (DGM == 6) {
        #         
        #         ## Depression-like priors
        #         prior_setup$prior_coeffs_mean_mat = rep(list(matrix(0.0, nrow = 1, ncol = n_tests)), 2)
        #         prior_setup$prior_coeffs_sd_mat   = rep(list(matrix(1.0, nrow = 1, ncol = n_tests)), 2)
        #         
        #         prior_setup$prior_coeffs_mean_mat[[2]][1, 1] <- 1.28   # Se test 1
        #         prior_setup$prior_coeffs_sd_mat[[2]][1, 1] <- 0.6
        #         
        #         prior_setup$prior_coeffs_mean_mat[[1]][1, 1] <- -1.28   # Fp test 1
        #         prior_setup$prior_coeffs_sd_mat[[1]][1, 1] <- 0.6
        #   
        # }
        # 
        
        ## Set Se/Sp priors based on accuracy set
        if (DGM %in% c(1:3)) {
          
              ## Define Se/Sp sets as per the LaTeX
              Se_set_1 <- c(0.65, 0.55, 0.60, 0.65, 0.70)
              Sp_set_1 <- c(0.99, 0.95, 0.90, 0.90, 0.85)
              
              ## TB-like priors (DGM's 1-5)
              prior_setup$prior_coeffs_mean_mat = rep(list(matrix(0.0, nrow = 1, ncol = n_tests)), 2)
              prior_setup$prior_coeffs_sd_mat   = rep(list(matrix(1.0, nrow = 1, ncol = n_tests)), 2)
              ##
              ## ---- Se test 1 (gives interval of (0.43, 0.90)
              ##
              prior_setup$prior_coeffs_mean_mat[[2]][1, 1] <- 0.385   
              prior_setup$prior_coeffs_sd_mat[[2]][1, 1]   <- 0.45
              # ##
              # ## ---- Se tests 2-5:
              # ##
              # prior_setup$prior_coeffs_mean_mat[[2]][1, 2:5] <- 0.50   
              # prior_setup$prior_coeffs_sd_mat[[2]][1,  2:5]  <- 0.55
              ##
              ## ---- Fp test 1 (gives interval of (0.91, 1.00), w/ median of 0.99)
              ##
              prior_setup$prior_coeffs_mean_mat[[1]][1, 1] <- -2.33                                                                      
              prior_setup$prior_coeffs_sd_mat[[1]][1, 1]   <- 0.5
               # ##
              # ## ---- Fp tests 2-5:
              # ##
              # prior_setup$prior_coeffs_mean_mat[[1]][1, 2:5] <- -1.25   
              # prior_setup$prior_coeffs_sd_mat[[1]][1, 2:5]   <- 0.5
          
        } else if (DGM %in% c(4, 5)) {
          
              Se_set_2 <- c(0.925, 0.86, 0.87, 0.91, 0.86)
              Sp_set_2 <- c(0.95, 0.81, 0.70, 0.67, 0.85)
              
              ## Depression-like priors
              prior_setup$prior_coeffs_mean_mat = rep(list(matrix(0.0, nrow = 1, ncol = n_tests)), 2)
              prior_setup$prior_coeffs_sd_mat   = rep(list(matrix(1.0, nrow = 1, ncol = n_tests)), 2)
              ##
              ## ---- Se test 1 (gives interval of (0.63, 0.99) w/ median of 0.90)
              ##
              prior_setup$prior_coeffs_mean_mat[[2]][1, 1] <- 1.30   
              prior_setup$prior_coeffs_sd_mat[[2]][1, 1]   <- 0.5
              # ##
              # ## ---- Se tests 2-5 (gives interval of (0.53, 0.99), w/ median of 0.89)
              # ##
              # prior_setup$prior_coeffs_mean_mat[[2]][1, 2:5] <- 1.25   
              # prior_setup$prior_coeffs_sd_mat[[2]][1,  2:5]  <- 0.6
              ##
              ## ---- Fp test 1 (gives interval of (0.62, 0.99) w/ median of 0.90)
              ##
              prior_setup$prior_coeffs_mean_mat[[1]][1, 1] <- -1.30   
              prior_setup$prior_coeffs_sd_mat[[1]][1, 1]   <-  0.5
              # ##
              # ## ---- Fp tests 2-5 (gives interval of (0.43, 0.99), w/ median of 0.84)
              # ##
              # prior_setup$prior_coeffs_mean_mat[[1]][1, 2:5] <- -1.0   
              # prior_setup$prior_coeffs_sd_mat[[1]][1, 2:5]   <- 0.6
          
        }
        
        return(prior_setup)
  
}








get_correlation_prior_sets <- function() {
          
          
        corr_prior_sets <- list("LC_MVP" = list(), 
                                "latent_trait" = list())
        for (ii in 1:n_DGMs) {
          corr_prior_sets$LC_MVP[[paste0("DGM_", ii)]] <- list()
          corr_prior_sets$latent_trait[[paste0("DGM_", ii)]] <- list()
        }
        ##
        corr_prior_sets_for_DGMs_1_2_4  <- list("LC_MVP" = list(), 
                                                  "latent_trait" = list())
        ##
        indecies_known_corrs_index_1 <- c(2, 3, 4, 5)
        indecies_known_corrs_index_2 <- c(1, 1, 1, 1)
        n_pairs <- length(indecies_known_corrs_index_1)
        ##
        known_values_list <- rep(list(matrix(0.0, nrow = n_tests, ncol = n_tests)), 2)
        known_values_indicator_list <- rep(list(matrix(0, nrow = n_tests, ncol = n_tests)), 2)
        ##
        lb_corr <- rep(list(matrix(-1.0, nrow = n_tests, ncol = n_tests)), 2)
        lb_corr_trunc <- rep(list(matrix(0.0, nrow = n_tests, ncol = n_tests)), 2)
        ub_corr <- rep(list(matrix(+1.0, nrow = n_tests, ncol = n_tests)), 2)
        ##
        lb_corr_CI <- rep(list(matrix(-0.05, nrow = n_tests, ncol = n_tests)), 2)
        ub_corr_CI <- rep(list(matrix(+0.05, nrow = n_tests, ncol = n_tests)), 2)
        ##
        for (c in 1:n_class) {
          for (k in 1:n_pairs) {  # Loop through pairs, not n_tests
            
            i <- indecies_known_corrs_index_1[k]
            j <- indecies_known_corrs_index_2[k]
            
            lb_corr[[c]][i, j] <- -1.0
            lb_corr_trunc[[c]][i, j] <- -1.0
            ub_corr[[c]][i, j] <- +1.0
            
            # Also set the symmetric entry (correlations are symmetric)
            lb_corr[[c]][j, i] <- -1.0
            lb_corr_trunc[[c]][j, i] <- -1.0
            ub_corr[[c]][j, i] <- +1.0
            
          }
        }
        ##
        corr_prior_sets_for_DGMs_1_2_4[["LC_MVP"]] <- list(     CI = list(eta_nd = 100, 
                                                                          eta_d = 100, 
                                                                          corr_force_positive = FALSE,
                                                                          lb_corr = lb_corr_CI,
                                                                          ub_corr = ub_corr_CI),
                                                                ##
                                                                LKJ_10_1.5 = list(eta_nd = 10, 
                                                                                  eta_d = 1.5, 
                                                                                  corr_force_positive = FALSE),
                                                                ##
                                                                LKJ_24_4 = list(eta_nd = 24,
                                                                                eta_d = 4, 
                                                                                corr_force_positive = FALSE),
                                                                ##
                                                                TruncLKJ_10_1.5 = list(eta_nd = 10,
                                                                                       eta_d = 1.5, 
                                                                                       corr_force_positive = TRUE),
                                                                ##
                                                                TruncLKJ_24_4 = list(eta_nd = 24, 
                                                                                     eta_d = 4, 
                                                                                     corr_force_positive = TRUE),
                                                                ##
                                                                mixedLKJ_10_1.5 = list(       eta_nd = 10, 
                                                                                              eta_d = 1.5, 
                                                                                              corr_force_positive = FALSE,
                                                                                              lb_corr = lb_corr_trunc,
                                                                                              ub_corr = ub_corr),
                                                                ##
                                                                mixedLKJ_24_4 = list(       eta_nd = 24,
                                                                                            eta_d = 4, 
                                                                                            corr_force_positive = FALSE,
                                                                                            lb_corr = lb_corr_trunc,
                                                                                            ub_corr = ub_corr))
        corr_prior_sets$LC_MVP[[paste0("DGM_", 1)]] <- corr_prior_sets_for_DGMs_1_2_4[["LC_MVP"]]
        corr_prior_sets$LC_MVP[[paste0("DGM_", 2)]] <- corr_prior_sets_for_DGMs_1_2_4[["LC_MVP"]]
        corr_prior_sets$LC_MVP[[paste0("DGM_", 4)]] <- corr_prior_sets_for_DGMs_1_2_4[["LC_MVP"]]
        ##
        corr_prior_sets_for_DGMs_1_2_4[["latent_trait"]] <- list(   gamma_1_1 = list(LT_prior_corr_bs = "gamma", 
                                                                                       gamma_nd = c(1.0, 1.0), 
                                                                                       gamma_d = c(1.0, 1.0)),
                                                                      ##
                                                                      ## equiv. to ## LKJ(24, 4):
                                                                      ##
                                                                      Weibull_1.45_0.881_and_1.59_0.468 = list( LT_prior_corr_bs = "Weibull", 
                                                                                                                Weibull_nd = c(1.59, 0.468),
                                                                                                                Weibull_d = c(1.45, 0.881)),
                                                                      ##
                                                                      ## equiv. to ## LKJ(10, 1.5):
                                                                      ##
                                                                      Weibull_1.33_1.25_and_1.52_0.633 = list( LT_prior_corr_bs = "Weibull", 
                                                                                                               Weibull_nd = c(1.52, 0.633),
                                                                                                               Weibull_d = c(1.33, 1.25)))
        corr_prior_sets$latent_trait[[paste0("DGM_", 1)]] <- corr_prior_sets_for_DGMs_1_2_4[["latent_trait"]]
        corr_prior_sets$latent_trait[[paste0("DGM_", 2)]] <- corr_prior_sets_for_DGMs_1_2_4[["latent_trait"]]
        corr_prior_sets$latent_trait[[paste0("DGM_", 4)]] <- corr_prior_sets_for_DGMs_1_2_4[["latent_trait"]]
        ##
        corr_prior_sets_for_DGMs_3_5  <- list( "LC_MVP" = list(), 
                                               "latent_trait" = list())
        ##
        ## list(c(2, 1), c(3, 1), c(4, 1), c(5, 1), c(5, 2))
        ##
        ##
        # for (c in 1:n_class) {
        #   for (k in 1:n_pairs) {  # Loop through pairs, not n_tests
        #     
        #     i <- indecies_known_corrs_index_1[k]
        #     j <- indecies_known_corrs_index_2[k]
        #     
        #     known_values_indicator_list[[c]][i, j] <- 1
        #     known_values_list[[c]][i, j] <- 0.0
        #     
        #     # Also set the symmetric entry (correlations are symmetric)
        #     known_values_indicator_list[[c]][j, i] <- 1
        #     known_values_list[[c]][j, i] <- 0.0
        #     
        #   }
        # }
        ##
        known_values_indicator_list
        known_values_list
        ##
        ## ---- For LT, fix b_1 = 0.0:
        ##
        LT_known_bs_values <- matrix(0.0, nrow = n_class, ncol = n_tests)
        LT_known_bs_indicator <- matrix(0, nrow = n_class, ncol = n_tests)
        ##
        for (c in 1:n_class) { 
          LT_known_bs_values[c, 1] <- 0.01
          LT_known_bs_indicator[c, 1] <- 1
        }
        LT_known_bs_indicator
        LT_known_bs_values
        ##
        corr_prior_sets_for_DGMs_3_5[["LC_MVP"]] <- list(       CI = list(eta_nd = 100, 
                                                                          eta_d = 100, 
                                                                          corr_force_positive = FALSE,
                                                                          lb_corr = lb_corr_CI,
                                                                          ub_corr = ub_corr_CI),
                                                                ##
                                                                LKJ_10_1.5 = list(eta_nd = 10, 
                                                                                  eta_d = 1.5, 
                                                                                  corr_force_positive = FALSE,
                                                                                  lb_corr = NULL,
                                                                                  ub_corr = NULL),
                                                                ##
                                                                LKJ_24_4 = list(eta_nd = 24,
                                                                                eta_d = 4, 
                                                                                corr_force_positive = FALSE,
                                                                                lb_corr = NULL,
                                                                                ub_corr = NULL),
                                                                ##
                                                                TruncLKJ_10_1.5 = list(eta_nd = 10,
                                                                                       eta_d = 1.5, 
                                                                                       corr_force_positive = TRUE,
                                                                                       lb_corr = NULL,
                                                                                       ub_corr = NULL),
                                                                ##
                                                                TruncLKJ_24_4 = list(eta_nd = 24, 
                                                                                     eta_d = 4, 
                                                                                     corr_force_positive = TRUE,
                                                                                     lb_corr = NULL,
                                                                                     ub_corr = NULL),
                                                                ##
                                                                mixedLKJ_10_1.5 = list(       eta_nd = 10, 
                                                                                              eta_d = 1.5, 
                                                                                              corr_force_positive = FALSE,
                                                                                              lb_corr = lb_corr_trunc,
                                                                                              ub_corr = ub_corr),
                                                                ##
                                                                mixedLKJ_24_4 = list(       eta_nd = 24,
                                                                                            eta_d = 4, 
                                                                                            corr_force_positive = FALSE,
                                                                                            lb_corr = lb_corr_trunc,
                                                                                            ub_corr = ub_corr))
        ##
        corr_prior_sets$LC_MVP[[paste0("DGM_", 3)]] <- corr_prior_sets_for_DGMs_3_5[["LC_MVP"]]
        corr_prior_sets$LC_MVP[[paste0("DGM_", 5)]] <- corr_prior_sets_for_DGMs_3_5[["LC_MVP"]]
        ##
        corr_prior_sets_for_DGMs_3_5[["latent_trait"]] <- list(       gamma_1_1 = list(LT_prior_corr_bs = "gamma", 
                                                                                       gamma_nd = c(1.0, 1.0), 
                                                                                       gamma_d = c(1.0, 1.0),
                                                                                       LT_known_bs_values = NULL,
                                                                                       LT_known_bs_indicator = NULL),
                                                                      ##
                                                                      Weibull_1.45_0.881_and_1.59_0.468 = list( LT_prior_corr_bs = "Weibull", 
                                                                                                                Weibull_nd = c(1.45, 0.881),
                                                                                                                Weibull_d = c(1.59, 0.468),
                                                                                                                LT_known_bs_values = NULL,
                                                                                                                LT_known_bs_indicator = NULL),
                                                                      ##
                                                                      Weibull_1.33_1.25_and_1.52_0.633 = list( LT_prior_corr_bs = "Weibull", 
                                                                                                               Weibull_nd = c(1.33, 1.25),
                                                                                                               Weibull_d = c(1.52, 0.633),
                                                                                                               LT_known_bs_values = NULL,
                                                                                                               LT_known_bs_indicator = NULL))
        ##
        corr_prior_sets$latent_trait[[paste0("DGM_", 3)]] <- corr_prior_sets_for_DGMs_3_5[["latent_trait"]]
        corr_prior_sets$latent_trait[[paste0("DGM_", 5)]] <- corr_prior_sets_for_DGMs_3_5[["latent_trait"]]
        
        
        return(corr_prior_sets)
        
}








create_scenarios <- function( corr_prior_sets, 
                              n_tests = 5,
                              include_CI = TRUE  # Add parameter to control CI inclusion
) {
        
        require(dplyr)
        
        n_DGMs <- 5
        
        ## Separate lists for each model type
        scenarios <- list(
          LC_MVP = list(),
          latent_trait = list()
        )
        
        ## Also create a data frame for easy filtering
        scenario_df <- data.frame()
        global_id <- 0
        
        ## First, count how many non-CI scenarios we'll have (to preserve numbering)
        total_non_CI_scenarios <- 0
        for (DGM_ii in 1:n_DGMs) {
          mvp_priors <- names(corr_prior_sets$LC_MVP[[paste0("DGM_", DGM_ii)]])
          lt_priors <- names(corr_prior_sets$latent_trait[[paste0("DGM_", DGM_ii)]])
          # Count non-CI scenarios
          total_non_CI_scenarios <- total_non_CI_scenarios + 
            sum(mvp_priors != "CI") + length(lt_priors)
        }
        
        ## Reserve CI IDs at the end (after all existing scenarios)
        CI_start_id <- total_non_CI_scenarios
        
        DGM_ii <- 1
        
        for (DGM_ii in 1:n_DGMs) {
          
          base_prior <- create_base_prior(DGM = DGM_ii, 
                                          n_tests = n_tests, 
                                          prev_prior_params = c(5, 10))
          
          ## ---- LC_MVP scenarios ----
          corr_priors_MVP <- corr_prior_sets$LC_MVP[[paste0("DGM_", DGM_ii)]]
          mvp_id <- 0
          
          for (prior_name in names(corr_priors_MVP)) {
            
            ## Skip CI in main loop, handle separately
            if (prior_name == "CI") next
            
            global_id <- global_id + 1
            mvp_id <- mvp_id + 1
            
            ## Check characteristics
            LC_MVP_is_mixedLKJ <- grepl("mixed", prior_name)
            LC_MVP_is_truncLKJ <- grepl("Trunc", prior_name)
            
            scenario <- list(
              global_id = global_id,
              model_id = mvp_id,
              scenario_name = paste0("DGM", DGM_ii, "_MVP_", prior_name),
              DGM = DGM_ii,
              model_type = "LC_MVP",
              base_prior = base_prior,
              corr_prior_name = prior_name,
              corr_prior_settings = corr_priors_MVP[[prior_name]],
              ##
              LC_MVP_is_mixedLKJ = LC_MVP_is_mixedLKJ,
              LC_MVP_is_truncLKJ = LC_MVP_is_truncLKJ
            )
            
            scenarios$LC_MVP[[length(scenarios$LC_MVP) + 1]] <- scenario
            
            ## Add to dataframe
            scenario_df <- rbind(scenario_df, data.frame(
              global_id = global_id,
              model_id = mvp_id,
              DGM = DGM_ii,
              model_type = "LC_MVP",
              prior_name = prior_name,
              LC_MVP_is_mixedLKJ = LC_MVP_is_mixedLKJ,
              LC_MVP_is_truncLKJ = LC_MVP_is_truncLKJ,
              LT_has_fixed_b1 = NA,
              LT_prior_dist = NA,
              stringsAsFactors = FALSE
            ))
          }
          
          ## ---- Latent trait scenarios (unchanged) ----
          corr_priors_LT <- corr_prior_sets$latent_trait[[paste0("DGM_", DGM_ii)]]
          lt_id <- 0
          
          for (prior_name in names(corr_priors_LT)) {
            
            global_id <- global_id + 1
            lt_id <- lt_id + 1
            
            ## Check characteristics
            LT_has_fixed_b1 <- grepl("with_zeros", prior_name)
            LT_prior_dist <- strsplit(prior_name, "_")[[1]][1]
            
            scenario <- list(
              global_id = global_id,
              model_id = lt_id,
              scenario_name = paste0("DGM", DGM_ii, "_LT_", prior_name),
              DGM = DGM_ii,
              model_type = "latent_trait",
              base_prior = base_prior,
              corr_prior_name = prior_name,
              corr_prior_settings = corr_priors_LT[[prior_name]],
              LT_has_fixed_b1 = LT_has_fixed_b1,
              LT_prior_dist = LT_prior_dist
            )
            
            scenarios$latent_trait[[length(scenarios$latent_trait) + 1]] <- scenario
            
            scenario_df <- rbind(scenario_df, data.frame(
              global_id = global_id,
              model_id = lt_id,
              DGM = DGM_ii,
              model_type = "latent_trait",
              prior_name = prior_name,
              LC_MVP_is_mixedLKJ = NA,
              LC_MVP_is_truncLKJ = NA,
              LT_has_fixed_b1 = LT_has_fixed_b1,
              LT_prior_dist = LT_prior_dist,
              stringsAsFactors = FALSE
            ))
          }
        }
        
        ## ---- Now add CI scenarios at the end (if requested) ----
        if (include_CI) {
          ci_id <- 0
          for (DGM_ii in 1:n_DGMs) {
            
            base_prior <- create_base_prior(DGM = DGM_ii, 
                                            n_tests = n_tests, 
                                            prev_prior_params = c(5, 10))
            
            corr_priors_MVP <- corr_prior_sets$LC_MVP[[paste0("DGM_", DGM_ii)]]
            
            if ("CI" %in% names(corr_priors_MVP)) {
              CI_start_id <- CI_start_id + 1
              ci_id <- ci_id + 1
              
              scenario <- list(
                global_id = CI_start_id,  # Use reserved IDs
                model_id = 999 + ci_id,   # Special CI model IDs
                scenario_name = paste0("DGM", DGM_ii, "_CI"),
                DGM = DGM_ii,
                model_type = "LC_MVP",
                base_prior = base_prior,
                corr_prior_name = "CI",
                corr_prior_settings = corr_priors_MVP[["CI"]],
                LC_MVP_is_mixedLKJ = FALSE,
                LC_MVP_is_truncLKJ = FALSE
              )
              
              scenarios$LC_MVP[[length(scenarios$LC_MVP) + 1]] <- scenario
              
              scenario_df <- rbind(scenario_df, data.frame(
                global_id = CI_start_id,
                model_id = 999 + ci_id,
                DGM = DGM_ii,
                model_type = "LC_MVP",
                prior_name = "CI",
                LC_MVP_is_mixedLKJ = FALSE,
                LC_MVP_is_truncLKJ = FALSE,
                LT_has_fixed_b1 = NA,
                LT_prior_dist = NA,
                stringsAsFactors = FALSE
              ))
            }
          }
        }
        
        return(list(
          scenarios = scenarios,
          scenario_df = tibble(scenario_df)
        ))
  
}








# create_scenarios <- function( corr_prior_sets, 
#                               n_tests = 5
# ) {
#   
#   
#         require(dplyr)
#   
#         n_DGMs <- 5
#         
#         ## Separate lists for each model type
#         scenarios <- list(
#           LC_MVP = list(),
#           latent_trait = list()
#         )
#         
#         ## Also create a data frame for easy filtering
#         scenario_df <- data.frame()
#         global_id <- 0
#         
#         DGM_ii <- 1
#         
#         for (DGM_ii in 1:n_DGMs) {
#           
#           base_prior <- create_base_prior(DGM = DGM_ii, 
#                                           n_tests = n_tests, 
#                                           prev_prior_params = c(5, 10))
#           
#           ## ---- LC_MVP scenarios ----
#           corr_priors_MVP <- corr_prior_sets$LC_MVP[[paste0("DGM_", DGM_ii)]]
#           mvp_id <- 0
#           
#           names(corr_priors_MVP)
#           
#           for (prior_name in names(corr_priors_MVP)) {
#             
#                   global_id <- global_id + 1
#                   mvp_id <- mvp_id + 1
#                   
#                   ## Check characteristics
#                   LC_MVP_is_mixedLKJ <- grepl("mixed", prior_name)
#                   LC_MVP_is_truncLKJ <- grepl("Trunc", prior_name)
#                   
#                   scenario <- list(
#                     global_id = global_id,
#                     model_id = mvp_id,  # ID within model type
#                     scenario_name = paste0("DGM", DGM_ii, "_MVP_", prior_name),
#                     DGM = DGM_ii,
#                     model_type = "LC_MVP",
#                     base_prior = base_prior,
#                     corr_prior_name = prior_name,
#                     corr_prior_settings = corr_priors_MVP[[prior_name]],
#                     ##
#                     LC_MVP_is_mixedLKJ = LC_MVP_is_mixedLKJ,
#                     LC_MVP_is_truncLKJ = LC_MVP_is_truncLKJ
#                   )
#                   
#                   scenarios$LC_MVP[[length(scenarios$LC_MVP) + 1]] <- scenario
#                   
#                   ## Add to dataframe for filtering
#                   scenario_df <- rbind(scenario_df, data.frame(
#                     global_id = global_id,
#                     model_id = mvp_id,
#                     DGM = DGM_ii,
#                     model_type = "LC_MVP",
#                     prior_name = prior_name,
#                     ##
#                     LC_MVP_is_mixedLKJ = LC_MVP_is_mixedLKJ,
#                     LC_MVP_is_truncLKJ = LC_MVP_is_truncLKJ,
#                     ##
#                     LT_has_fixed_b1 = NA,  # NA for MVP
#                     LT_prior_dist = NA,     # NA for MVP
#                     ##
#                     stringsAsFactors = FALSE
#                   ))
#             
#           }
#           
#           ## ---- Latent trait scenarios ----
#           corr_priors_LT <- corr_prior_sets$latent_trait[[paste0("DGM_", DGM_ii)]]
#           lt_id <- 0
#           
#           names(corr_priors_LT)
#           
#           for (prior_name in names(corr_priors_LT)) {
#             
#                   global_id <- global_id + 1
#                   lt_id <- lt_id + 1
#                   
#                   ## Check characteristics
#                   LT_has_fixed_b1 <- grepl("with_zeros", prior_name)
#                   LT_prior_dist <- strsplit(prior_name, "_")[[1]][1]  # gamma, unif, or Weibull
#                   
#                   scenario <- list(
#                     global_id = global_id,
#                     model_id = lt_id,
#                     scenario_name = paste0("DGM", DGM_ii, "_LT_", prior_name),
#                     DGM = DGM_ii,
#                     model_type = "latent_trait",
#                     base_prior = base_prior,
#                     corr_prior_name = prior_name,
#                     corr_prior_settings = corr_priors_LT[[prior_name]],
#                     ##
#                     LT_has_fixed_b1 = LT_has_fixed_b1,
#                     LT_prior_dist = LT_prior_dist
#                   )
#                   
#                   scenarios$latent_trait[[length(scenarios$latent_trait) + 1]] <- scenario
#                   
#                   scenario_df <- rbind(scenario_df, data.frame(
#                     global_id = global_id,
#                     model_id = lt_id,
#                     DGM = DGM_ii,
#                     model_type = "latent_trait",
#                     prior_name = prior_name,
#                     ##
#                     LC_MVP_is_mixedLKJ = NA,  # NA for latent_trait
#                     LC_MVP_is_truncLKJ = NA,  # NA for latent_trait
#                     ##
#                     LT_has_fixed_b1 = LT_has_fixed_b1,
#                     LT_prior_dist = LT_prior_dist,
#                     ##
#                     stringsAsFactors = FALSE
#                   ))
#                   
#           }
#           
#         }
#         
#         return(list(
#           scenarios = scenarios,
#           scenario_df = tibble(scenario_df)
#         ))
#   
# }
# 













