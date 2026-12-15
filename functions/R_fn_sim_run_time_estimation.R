



n_cores = 96
n_chains = 4
N_sim_per_scenario_per_N = c(100, 100)
N_sample_sizes = c(500, 5000)  # Default to both
## Optional parameters with defaults
parallel_scaling_factor = 1.33 # Overhead for parallel processing
seconds_per_model_run = NULL    # If NULL, will use defaults based on N and chains
## Model specifications (from the LaTeX)
n_DGMs = 6
n_prior_combos_LKJ = 2         # {10,1.5} and {24,4}
n_prior_types = 2              # Standard LKJ and Truncated LKJ
include_known_zeros = TRUE    # Whether to include runs with known zeros fixed
## Time estimation parameters
burnin_iter = 500
sampling_iter = 1000
## Display options
verbose = TRUE
return_detailed = TRUE




## Function to estimate runtime for LC-MVP simulation study
estimate_LC_MVP_sim_study_runtime <- function(  ## Mandatory parameters
                                                n_cores,
                                                n_chains = 4,
                                                N_sim_per_scenario_per_N,
                                                N_sample_sizes = c(500, 5000),  # Default to both
                                                ## Optional parameters with defaults
                                                parallel_scaling_factor = 1.33,  # Overhead for parallel processing
                                                seconds_per_model_run = NULL,    # If NULL, will use defaults based on N and chains
                                                ## Model specifications (from the LaTeX)
                                                # n_DGMs = 6,
                                                n_prior_combos_LKJ = 2,          # {10,1.5} and {24,4}
                                                n_prior_types = 2,               # Standard LKJ and Truncated LKJ
                                                include_known_zeros = TRUE,      # Whether to include runs with known zeros fixed
                                                ##
                                                # burnin_iter = 500,
                                                # sampling_iter = 1000,
                                                ## Display options
                                                verbose = TRUE,
                                                return_detailed = TRUE
) {
  
          
          ## Calculate number of scenarios per DGM
          calculate_scenarios <- function() {
            
                scenarios <- list()
                
                ## Base scenarios
                base_scenarios_CI <- n_prior_types * n_prior_combos_LKJ
                base_scenarios_CD <- n_prior_types * n_prior_combos_LKJ
                
                ## If including known zeros (for DGMs 2,3,4 which have zero correlations)
                if (include_known_zeros) {
                  scenarios$DGM1 <- base_scenarios_CI ## (CI)
                  scenarios$DGM2 <- base_scenarios_CD * 2  # With and without fixing zeros
                  scenarios$DGM3 <- base_scenarios_CD
                  scenarios$DGM4 <- base_scenarios_CD
                  scenarios$DGM5 <- base_scenarios_CD * 2  # With and without fixing zeros
                  scenarios$DGM6 <- base_scenarios_CD
                } else {
                  scenarios$DGM1 <- base_scenarios_CI ## (CI)
                  scenarios$DGM2 <- base_scenarios_CD
                  scenarios$DGM3 <- base_scenarios_CD
                  scenarios$DGM4 <- base_scenarios_CD
                  scenarios$DGM5 <- base_scenarios_CD
                  scenarios$DGM6 <- base_scenarios_CD
                }
                
                
                return(scenarios)
            
          }
          
          total_models <- 2 ## LC-MVP + latent_trait
          
          ## Calculate scenarios
          scenarios <- calculate_scenarios()
          total_scenarios <- sum(unlist(scenarios))
          
          ## Initialize results
          results <- list()
          
          counter <- 0 
          
          for (N in N_sample_sizes) {
            
                counter <- counter + 1
                
                ## Get runtime per model
                if (is.null(seconds_per_model_run)) {
                  runtime_seconds <- get_runtime_estimate(N, n_chains)
                } else {
                  runtime_seconds <- seconds_per_model_run
                }
                
                ## Calculate total runtime
                total_runs <- total_scenarios * N_sim_per_scenario_per_N[counter] * total_models
                total_seconds <- total_runs * runtime_seconds
                
                ## Account for parallel processing
                parallel_chains <- floor(n_cores / n_chains)
                parallel_seconds <- (total_seconds / parallel_chains) * parallel_scaling_factor
                
                ## Convert to readable units
                serial_days <- total_seconds / (60 * 60 * 24)
                parallel_days <- parallel_seconds / (60 * 60 * 24)
                parallel_hours <- parallel_seconds / (60 * 60)
                
                ## Store results
                results[[paste0("N_", N)]] <- list(
                  N = N,
                  scenarios_per_DGM = scenarios,
                  total_scenarios = total_scenarios,
                  total_runs = total_runs,
                  seconds_per_run = runtime_seconds,
                  total_serial_days = round(serial_days, 2),
                  total_parallel_days = round(parallel_days, 2),
                  total_parallel_hours = round(parallel_hours, 1),
                  parallel_speedup = round(serial_days / parallel_days, 1)
                )
            
          }
          
          ## Print summary if verbose
          if (verbose) {
                
                cat("\n========== LC-MVP SIMULATION STUDY RUNTIME ESTIMATES ==========\n\n")
                
                cat("Study Configuration:\n")
                # cat(sprintf("- Number of DGMs: %d\n", n_DGMs))
                cat(sprintf("- Prior combinations: %d types × %d LKJ settings = %d\n", 
                            n_prior_types, n_prior_combos_LKJ, n_prior_types * n_prior_combos_LKJ))
                cat(sprintf("- Known zeros handling: %s\n", ifelse(include_known_zeros, "Yes", "No")))
                cat(sprintf("- Total scenarios: %d\n", total_scenarios))
                cat(sprintf("- Simulations per scenario per N: %d\n", N_sim_per_scenario_per_N))
                cat(sprintf("- Chains: %d, Cores: %d (%.1f parallel runs)\n", 
                            n_chains, n_cores, floor(n_cores/n_chains)))
                
                cat("\nScenarios by DGM:\n")
                for (dgm in names(scenarios)) {
                  cat(sprintf("  %s: %d scenarios\n", dgm, scenarios[[dgm]]))
                }
                
                cat("\n----- Runtime Estimates -----\n")
                
                for (N in names(results)) {
                  r <- results[[N]]
                  cat(sprintf("\nSample size N = %d:\n", r$N))
                  cat(sprintf("  Total runs: %d\n", r$total_runs))
                  cat(sprintf("  Time per run: %.1f seconds\n", r$seconds_per_run))
                  cat(sprintf("  Serial time: %.1f days\n", r$total_serial_days))
                  cat(sprintf("  Parallel time: %.1f days (%.1f hours)\n", 
                              r$total_parallel_days, r$total_parallel_hours))
                  cat(sprintf("  Speedup: %.1fx\n", r$parallel_speedup))
                }
                
                ## Total time across all N
                total_parallel_days <- sum(sapply(results, function(x) x$total_parallel_days))
                cat(sprintf("\nTOTAL TIME (all sample sizes): %.1f days\n", total_parallel_days))
                
                ## Recommendations
                cat("\n----- Recommendations -----\n")
                if (total_parallel_days > 7) {
                  cat("WARNING: Consider reducing N_sim_per_scenario_per_N or using fewer prior combinations\n")
                }
                if (any(N_sample_sizes > 2500) && any(N_sim_per_scenario_per_N > 300)) {
                  cat("WARNING: Large N with many simulations - consider starting with fewer sims\n")
                }
            
          }
          
          ## Return results
          if (return_detailed) {
                
                return(list(
                  summary = results,
                  scenarios = scenarios,
                  config = list(
                    n_cores = n_cores,
                    n_chains = n_chains,
                    N_sim_per_scenario_per_N = N_sim_per_scenario_per_N,
                    N_sample_sizes = N_sample_sizes,
                    parallel_scaling_factor = parallel_scaling_factor
                  )
                ))
            
          } else {
            
                return(results)
            
          }
          
}

 
        
## For different simulation sizes per N:
estimate_runtime_varying_sims <- function(n_cores = 96,
                                          n_chains = 4) {
              
              cat("\n========== ADAPTIVE SIMULATION SIZES ==========\n")
              
              ## N=500: more simulations (faster per run)
              cat("\nN=500 scenario:\n")
              runtime_500 <- estimate_LC_MVP_sim_study_runtime(
                n_cores = n_cores,
                n_chains = n_chains,
                N_sim_per_scenario = 500,
                N_sample_sizes = c(500),
                verbose = FALSE,
                return_detailed = TRUE
              )
              
              ## N=5000: fewer simulations (slower per run)  
              cat("\nN=5000 scenario:\n")
              runtime_5000 <- estimate_LC_MVP_sim_study_runtime(
                n_cores = n_cores,
                n_chains = n_chains,
                N_sim_per_scenario = 200,  # Reduced due to longer runtime
                N_sample_sizes = c(5000),
                verbose = FALSE,
                return_detailed = TRUE
              )
              
              total_days <- runtime_500$summary$N_500$total_parallel_days + 
                runtime_5000$summary$N_5000$total_parallel_days
              
              cat(sprintf("\nN=500 with %d sims: %.1f days\n", 500, runtime_500$summary$N_500$total_parallel_days))
              cat(sprintf("N=5000 with %d sims: %.1f days\n", 200, runtime_5000$summary$N_5000$total_parallel_days))
              cat(sprintf("TOTAL: %.1f days\n", total_days))
              
              return(list(N_500 = runtime_500, 
                          N_5000 = runtime_5000, 
                          total_days = total_days))
          
}





# 
# 
#            {
           ##
           ## ---- Time estimate for LC-MVP model, for N =  500:
           ##
           n_cores <- 96
           n_chains <- 4
           scaling_factor_for_parallel <- 1.3333333333333
           N_sim <- 1000
          # N_scenarios_per_sim <-  ( 3*4 + 3*(3)) + ( 3*4 + 3*(3)) + ( 6*4 + 6*(3))
           N_prior_param_combos <- 6
           N_toggle_known_zeros <- 2
           N_Se_Sp_combos <- 2
           N_toggle_CD_in_both_classes_or_only_diseased <- 2
           N_toggle_CD_mat_type <- 2
           N_CD_struct_combos <-  N_toggle_CD_in_both_classes_or_only_diseased * N_toggle_CD_mat_type ; N_CD_struct_combos
           N_DGMs_except_CI <- N_Se_Sp_combos * N_CD_struct_combos ; N_DGMs_except_CI
           N_DGMs_CI <- N_Se_Sp_combos
           N_DGMs <- N_DGMs_except_CI + N_DGMs_CI ; N_DGMs
           N_scenarios_per_sim <- (N_DGMs_CI) + (N_DGMs_except_CI * N_toggle_known_zeros * N_prior_param_combos)    ; N_scenarios_per_sim
           if (n_chains == 4) seconds_per_sim <-   60 * 0.30 # need to check
           if (n_chains == 8) seconds_per_sim <-   60 * 0.20
           seconds_per_sim * N_sim
           mins_per_sim <- seconds_per_sim / 60 ; mins_per_sim * N_sim
           hours_per_sim <- mins_per_sim / 60 ; hours_per_sim * N_sim
           hours_for_all_N_sims <- hours_per_sim * N_sim; hours_for_all_N_sims
           hours_for_all_N_sims_and_all_scenarios <- hours_for_all_N_sims * N_scenarios_per_sim ; hours_for_all_N_sims_and_all_scenarios
           total_days_for_given_N_serial <- hours_for_all_N_sims_and_all_scenarios / 24 ; total_days_for_given_N_serial
           total_days_for_given_N_parallel_unadjusted <- total_days_for_given_N_serial / (n_cores/n_chains) ; total_days_for_given_N_parallel_unadjusted
           total_days_for_given_N_parallel_adjusted_1 <- total_days_for_given_N_parallel_unadjusted * scaling_factor_for_parallel ; total_days_for_given_N_parallel_adjusted_1

           ##
           ## ---- Time estimate for latent trait model, for N =  500:
           ##
           n_cores <-  96
           n_chains <- 4
           scaling_factor_for_parallel <- 1.3333333333333
           N_sim <- 500
           # N_scenarios_per_sim <-  ( 3*4 + 3*(3)) + ( 3*4 + 3*(3)) + ( 6*4 + 6*(3))
           N_prior_param_combos <- 3
           N_toggle_known_zeros <- 2
           N_Se_Sp_combos <- 2
           N_toggle_CD_in_both_classes_or_only_diseased <- 2
           N_toggle_CD_mat_type <- 2
           N_CD_struct_combos <-  N_toggle_CD_in_both_classes_or_only_diseased * N_toggle_CD_mat_type ; N_CD_struct_combos
           N_DGMs_except_CI <- N_Se_Sp_combos * N_CD_struct_combos ; N_DGMs_except_CI
           N_DGMs_CI <- N_Se_Sp_combos
           N_DGMs <- N_DGMs_except_CI + N_DGMs_CI ; N_DGMs
           N_scenarios_per_sim <- (N_DGMs_CI) + (N_DGMs_except_CI * N_toggle_known_zeros * N_prior_param_combos)    ; N_scenarios_per_sim
           # N_scenarios_per_sim <-  49 ; N_scenarios_per_sim
           #    N_scenarios_per_sim <- 49
           if (n_chains == 4) seconds_per_sim <-   60 * 0.30 # need to check
           if (n_chains == 8) seconds_per_sim <-   60 * 0.20
           seconds_per_sim * N_sim
           mins_per_sim <- seconds_per_sim / 60 ; mins_per_sim * N_sim
           hours_per_sim <- mins_per_sim / 60 ; hours_per_sim * N_sim
           hours_for_all_N_sims <- hours_per_sim * N_sim; hours_for_all_N_sims
           hours_for_all_N_sims_and_all_scenarios <- hours_for_all_N_sims * N_scenarios_per_sim ; hours_for_all_N_sims_and_all_scenarios
           total_days_for_given_N_serial <- hours_for_all_N_sims_and_all_scenarios / 24 ; total_days_for_given_N_serial
           total_days_for_given_N_parallel_unadjusted <- total_days_for_given_N_serial / (n_cores/n_chains) ; total_days_for_given_N_parallel_unadjusted
           total_days_for_given_N_parallel_adjusted_2 <- total_days_for_given_N_parallel_unadjusted * scaling_factor_for_parallel ; total_days_for_given_N_parallel_adjusted_2
# 
#            ##
#            ## ---- Time estimate for LC-MVP model, for N =  2500:
#            ##
#            n_cores <-  96
#            n_chains <- 4
#            scaling_factor_for_parallel <- 1.3333333333333
#            N_sim <- 300
#            # N_scenarios_per_sim <-  ( 3*4 + 3*(3)) + ( 3*4 + 3*(3)) + ( 6*4 + 6*(3))
#            N_prior_param_combos <- 6
#            N_toggle_known_zeros <- 2
#            N_Se_Sp_combos <- 2
#            N_toggle_CD_in_both_classes_or_only_diseased <- 2
#            N_toggle_CD_mat_type <- 2
#            N_CD_struct_combos <-  N_toggle_CD_in_both_classes_or_only_diseased * N_toggle_CD_mat_type ; N_CD_struct_combos
#            N_DGMs_except_CI <- N_Se_Sp_combos * N_CD_struct_combos ; N_DGMs_except_CI
#            N_DGMs_CI <- N_Se_Sp_combos
#            N_DGMs <- N_DGMs_except_CI + N_DGMs_CI ; N_DGMs
#            N_scenarios_per_sim <- (N_DGMs_CI) + (N_DGMs_except_CI * N_toggle_known_zeros * N_prior_param_combos)    ; N_scenarios_per_sim
#            if (n_chains == 4) seconds_per_sim <-   60 * 3.00 # need to check
#            if (n_chains == 8) seconds_per_sim <-   60 * 1.80
#            mins_per_sim <- seconds_per_sim / 60 ; mins_per_sim * N_sim
#            hours_per_sim <- mins_per_sim / 60 ; hours_per_sim * N_sim
#            hours_for_all_N_sims <- hours_per_sim * N_sim; hours_for_all_N_sims
#            hours_for_all_N_sims_and_all_scenarios <- hours_for_all_N_sims * N_scenarios_per_sim ; hours_for_all_N_sims_and_all_scenarios
#            total_days_for_given_N_serial <- hours_for_all_N_sims_and_all_scenarios / 24 ; total_days_for_given_N_serial
#            total_days_for_given_N_parallel_unadjusted <- total_days_for_given_N_serial / (n_cores/n_chains) ; total_days_for_given_N_parallel_unadjusted
#            total_days_for_given_N_parallel_adjusted_3 <- total_days_for_given_N_parallel_unadjusted * scaling_factor_for_parallel ; total_days_for_given_N_parallel_adjusted_3
# 
# 
#            ##
#            ## ---- Time estimate for latent trait model, for N =  2500:
#            ##
#            n_cores <-  96
#            n_chains <-  4
#            scaling_factor_for_parallel <- 1.3333333333333
#            N_sim <- 300
#            # N_scenarios_per_sim <-  ( 3*4 + 3*(3)) + ( 3*4 + 3*(3)) + ( 6*4 + 6*(3))
#            N_prior_param_combos <-  4
#            N_toggle_known_zeros <- 2
#            N_Se_Sp_combos <- 2
#            N_toggle_CD_in_both_classes_or_only_diseased <- 2
#            N_toggle_CD_mat_type <- 2
#            N_CD_struct_combos <-  N_toggle_CD_in_both_classes_or_only_diseased * N_toggle_CD_mat_type ; N_CD_struct_combos
#            N_DGMs_except_CI <- N_Se_Sp_combos * N_CD_struct_combos ; N_DGMs_except_CI
#            N_DGMs_CI <- N_Se_Sp_combos
#            N_DGMs <- N_DGMs_except_CI + N_DGMs_CI ; N_DGMs
#            N_scenarios_per_sim <- (N_DGMs_CI) + (N_DGMs_except_CI * N_toggle_known_zeros * N_prior_param_combos)    ; N_scenarios_per_sim
#            if (n_chains == 4) seconds_per_sim <-   60 * 3.00 # need to check
#            if (n_chains == 8) seconds_per_sim <-   60 * 1.80
#            mins_per_sim <- seconds_per_sim / 60 ; mins_per_sim * N_sim
#            hours_per_sim <- mins_per_sim / 60 ; hours_per_sim * N_sim
#            hours_for_all_N_sims <- hours_per_sim * N_sim; hours_for_all_N_sims
#            hours_for_all_N_sims_and_all_scenarios <- hours_for_all_N_sims * N_scenarios_per_sim ; hours_for_all_N_sims_and_all_scenarios
#            total_days_for_given_N_serial <- hours_for_all_N_sims_and_all_scenarios / 24 ; total_days_for_given_N_serial
#            total_days_for_given_N_parallel_unadjusted <- total_days_for_given_N_serial / (n_cores/n_chains) ; total_days_for_given_N_parallel_unadjusted
#            total_days_for_given_N_parallel_adjusted_4 <- total_days_for_given_N_parallel_unadjusted * scaling_factor_for_parallel ; total_days_for_given_N_parallel_adjusted_4
# 
#            }
#            #
# 
#            total_days_for_given_N_parallel_adjusted_1 + total_days_for_given_N_parallel_adjusted_2 + total_days_for_given_N_parallel_adjusted_3 + total_days_for_given_N_parallel_adjusted_4
# 
# 
# 
# 
# 
#            b_vec <- c(0.55,  1.15, 0.75, 0.90, 1.20)
# 
#            Sigma_from_bs <- diag(5) + t(t(b_vec)) %*% (t(b_vec))
# 
#            Omega_from_bs <- round(cov2cor(Sigma_from_bs), 2) ; Omega_from_bs
# 
#            min(Omega_from_bs)
#            
           
           
           
           
           
           
           
           
           
#            max(Omega_from_bs[Omega_from_bs != 1])
#            
           
           
           
           
           
#                 
#                 
#                 {
#                   
#                   # first work out the model-predicted / expected correlations and table probabilities, then deviance and loo-IC to add to DF. 
#                   
#                   
#                   N_sims_for_model_fit_estimates <- 1000
#                   predicted_table_probs_vec_cumul <- 0
#                   predicted_correlations_vec_cumul <- 0
#                   
#                   predicted_table_probs_array <- array(dim = c(N_sims_for_model_fit_estimates, 2^n_tests))
#                   predicted_correlations_vec_array <- array(dim = c(N_sims_for_model_fit_estimates,  choose(n_tests, 2)))
#                   
#                   for (ii in 1:N_sims_for_model_fit_estimates) {
#                     
#                     d_ind <- sort(rbinom(n= N, size = 1, prob = prev))
#                     n_pos <- sum(d_ind)
#                     
#                     
#                     n_neg <- N - sum(d_ind)
#                     latent_results_neg <- LaplacesDemon::rmvn(n = n_neg, mu = qnorm(1 - Sp), Sigma = as.matrix(Matrix::forceSymmetric(as.matrix(posterior_Omega_nd))))
#                     latent_results_pos <- LaplacesDemon::rmvn(n = n_pos, mu = qnorm(Se), Sigma = as.matrix(Matrix::forceSymmetric(as.matrix(posterior_Omega_d))))
#                     latent_results <- rbind(latent_results_neg, latent_results_pos)
#                     results_neg <- ifelse(latent_results_neg > 0, 1, 0)
#                     results_pos <- ifelse(latent_results_pos > 0, 1, 0)
#                     results <- rbind(results_neg, results_pos)
#                     y_predicted <- results
#                     
#                     df_predicted <- tibble(results,latent_results,d_ind)
#                     df_predicted_pos <- filter(df_predicted, d_ind == 1)
#                     df_predicted_neg <- filter(df_predicted, d_ind == 0)
#                     
#                     
#                     predicted_correlations <- array(dim = c(n_tests, n_tests))
#                     
#                     for (i in 2:n_tests) {
#                       for (j in 1:(i-1)) {
#                         predicted_correlations[i, j] <- cor(y_predicted[, i], y_predicted[, j])
#                         predicted_correlations[j, i] <-  predicted_correlations[i, j]
#                       }
#                     }
#                     
#                     
#                     predicted_correlations_vec <- predicted_correlations[upper.tri(predicted_correlations )]
#                     
#                     predicted_table <- table(y_predicted[, 1], y_predicted[, 2], y_predicted[, 3], y_predicted[, 4], y_predicted[, 5])
#                     predicted_table_probs_vec <- c(unlist(round(prop.table(predicted_table), 4)))
#                     
#                     predicted_table_probs_array[ii, ] <-  predicted_table_probs_vec
#                     predicted_correlations_vec_array[ii, ]  <-   predicted_correlations_vec  # - true_correlations_observed_vec
#                     
#                     
#                     
#                   }
#                   
#                   
#                   predicted_table_probs_stats <- apply(predicted_table_probs_array, 2 , quantile, probs = c(0.025, 0.50, 0.975)) 
#                   predicted_correlations_stats <- apply(predicted_correlations_vec_array, 2 , quantile, probs = c(0.025, 0.50, 0.975)) 
#                   
#                   
#                   predicted_table_probs_vec_median  <- predicted_table_probs_stats[2,]
#                   predicted_correlations_vec_median <-  predicted_correlations_stats[2,]
#                   
#                   predicted_table_probs_vec_lower  <- predicted_table_probs_stats[1,]
#                   predicted_correlations_vec_lower <-  predicted_correlations_stats[1,]
#                   
#                   predicted_table_probs_vec_upper  <- predicted_table_probs_stats[3,]
#                   predicted_correlations_vec_upper <-  predicted_correlations_stats[3,]
#                   
#                   
#                   predicted_expected_cell_counts_median <- predicted_table_probs_vec_median * N
#                   predicted_expected_cell_counts_lower <- predicted_table_probs_vec_lower * N
#                   predicted_expected_cell_counts_upper <- predicted_table_probs_vec_upper * N
#                   
#                   deviance_per_cell_median <- 2 * observed_cell_counts_list[[df_i]]  * log( observed_cell_counts_list[[df_i]] / predicted_expected_cell_counts_median )
#                   deviance_per_cell_lower <- 2 * observed_cell_counts_list[[df_i]]  * log( observed_cell_counts_list[[df_i]] / predicted_expected_cell_counts_lower )
#                   deviance_per_cell_upper <- 2 * observed_cell_counts_list[[df_i]]  * log( observed_cell_counts_list[[df_i]] / predicted_expected_cell_counts_upper )
#                   
#                   deviance_median <- sum(deviance_per_cell_median[!(is.infinite(deviance_per_cell_median))], na.rm = TRUE)
#                   deviance_lower <- sum(deviance_per_cell_lower[!(is.infinite(deviance_per_cell_lower))], na.rm = TRUE)
#                   deviance_upper <- sum(deviance_per_cell_upper[!(is.infinite(deviance_per_cell_upper))], na.rm = TRUE)
#                   
#                   loo_ic_mean <- loo_ic_est_lower <- loo_ic_est_upper <- NA
#                   
#                   estimates_medians <- c(posterior_medians, 
#                                          predicted_correlations_vec_median, predicted_table_probs_vec_median, deviance_median, loo_ic_mean)
#                   
#                   estimates_lower  <- c(posterior_lower,
#                                         predicted_correlations_vec_lower, predicted_table_probs_vec_lower, deviance_lower, loo_ic_est_lower)
#                   
#                   estimates_upper <- c(posterior_upper,
#                                        predicted_correlations_vec_upper, predicted_table_probs_vec_upper, deviance_upper, loo_ic_est_upper)
#                   
#                   param_type <- c(rep("Corr_nd", n_corrs/2), rep("Corr_d", n_corrs/2),  rep("Sp", n_tests), rep("Se", n_tests), rep("prev", n_pops), 
#                                   rep("y_corrs", choose(n_tests, 2)), rep("table_probs", 2^n_tests), "Deviance_est", "loo_ic")
#                   param_seq <- c(seq(from = 1, by = 1, length =  n_corrs/2), seq(from = 1, by = 1, length =  n_corrs/2) , seq(from = 1, by = 1, length =  n_tests)  , seq(from = 1, by = 1, length =  n_tests)  , seq(from = 1, by = 1, length =  n_pops) ,
#                                  seq(from = 1, by = 1, length =  choose(n_tests, 2)) ,  seq(from = 1, by = 1, length =  2^n_tests), 1, 1)
#                   n_params_main <- length(estimates_medians)
#                   
#                   
#                   # append results to DF
#                   df_segment_1 <- tibble(N = N, 
#                                          DGM = DGP, 
#                                          df_sim_seed = df_i,
#                                          algorithm = "custom_HMC", 
#                                          model_type = model_type,
#                                          corr_force_positive = corr_force_positive,
#                                          prior_lkj_skewed_diseased_a = prior_lkj_skewed_diseased[1],
#                                          prior_lkj_skewed_diseased_b = prior_lkj_skewed_diseased[2],
#                                          prior_lkj_skewed_non_diseased_a = prior_lkj_skewed_non_diseased[1],
#                                          prior_lkj_skewed_non_diseased_b = prior_lkj_skewed_non_diseased[2],
#                                          tailored_corr_priors = tailored_corr_priors,
#                                          prior_a_mean_nd_test_1 = prior_a_mean[1,1,1],
#                                          prior_a_mean_nd_test_2 = prior_a_mean[1,2,1],
#                                          prior_a_mean_nd_test_3 = prior_a_mean[1,3,1],
#                                          prior_a_mean_nd_test_4 = prior_a_mean[1,4,1],
#                                          prior_a_mean_nd_test_5 = prior_a_mean[1,5,1],
#                                          prior_a_mean_d_test_1 = prior_a_mean[2,1,1],
#                                          prior_a_mean_d_test_2 = prior_a_mean[2,2,1],
#                                          prior_a_mean_d_test_3 = prior_a_mean[2,3,1],
#                                          prior_a_mean_d_test_4 = prior_a_mean[2,4,1],
#                                          prior_a_mean_d_test_5 = prior_a_mean[2,5,1],
#                                          prior_a_sd_nd_test_1 = prior_a_sd[1,1,1],
#                                          prior_a_sd_nd_test_2 = prior_a_sd[1,2,1],
#                                          prior_a_sd_nd_test_3 = prior_a_sd[1,3,1],
#                                          prior_a_sd_nd_test_4 = prior_a_sd[1,4,1],
#                                          prior_a_sd_nd_test_5 = prior_a_sd[1,5,1],
#                                          prior_a_sd_d_test_1 = prior_a_sd[2,1,1],
#                                          prior_a_sd_d_test_2 = prior_a_sd[2,2,1],
#                                          prior_a_sd_d_test_3 = prior_a_sd[2,3,1],
#                                          prior_a_sd_d_test_4 = prior_a_sd[2,4,1],
#                                          prior_a_sd_d_test_5 = prior_a_sd[2,5,1])
#                   
#                   
#                   df_segment_2 <-  df_segment_1 %>% 
#                     slice(rep(1:n(), each = n_params_main)) %>%
#                     mutate(estimates_medians = estimates_medians, 
#                            estimates_lower = estimates_lower, 
#                            estimates_upper = estimates_upper, 
#                            true_estimates_observed = true_estimates_observed_list[[df_i]],
#                            true_estimates  = true_estimates,
#                            param_type = param_type,
#                            param_seq = param_seq,
#                            diff_observed_median = true_estimates_observed_list[[df_i]] - estimates_medians,
#                            diff_observed_lower = true_estimates_observed_list[[df_i]] - estimates_lower,
#                            diff_observed_upper = true_estimates_observed_list[[df_i]] - estimates_upper,
#                            abs_diff_observed_median = abs(true_estimates_observed_list[[df_i]] - estimates_medians),
#                            abs_diff_observed_lower = abs(true_estimates_observed_list[[df_i]] - estimates_lower),
#                            abs_diff_observed_upper = abs(true_estimates_observed_list[[df_i]] - estimates_upper),
#                            corr_force_positive = ifelse(model_type == "LT", 1, corr_force_positive))
#                   
#                #    View(df_segment_2)
#                   
#                   
#                   
#                   file_name <- paste("df_sim", 
#                                      "N", N/1000, 
#                                      "DGP", DGP,
#                                      "df_seed", df_i,
#                                      "custom_HMC", 
#                                      model_type, 
#                                      "pos_corr", corr_force_positive,
#                                      "pi_lkj_d_a", prior_lkj_skewed_diseased[1],
#                                      "pi_lkj_d_b", prior_lkj_skewed_diseased[2],
#                                      "pi_lkj_nd_a", prior_lkj_skewed_non_diseased[1],
#                                      "pi_lkj_nd_b", prior_lkj_skewed_non_diseased[2],
#                                      "tailored_pi", tailored_corr_priors,
#                                      "pi_a_mu_nd", prior_a_mean[1,1,1], prior_a_mean[1,2,1],  prior_a_mean[1,3,1], prior_a_mean[1,4,1], prior_a_mean[1,5,1],
#                                      "pi_a_mu_d",  prior_a_mean[2,1,1], prior_a_mean[2,2,1],  prior_a_mean[2,3,1], prior_a_mean[2,4,1], prior_a_mean[2,5,1],
#                                      "pi_a_sds_nd",  prior_a_sd[1,1,1], prior_a_sd[1,2,1],  prior_a_sd[1,3,1], prior_a_sd[1,4,1], prior_a_sd[1,5,1],
#                                      "pi_a_sds_d",   prior_a_sd[2,1,1], prior_a_sd[2,2,1],  prior_a_sd[2,3,1], prior_a_sd[2,4,1], prior_a_sd[2,5,1], sep = "_")
#                   
#                   
#                   file_name
#                   
#                   
#                   
#                   saveRDS(df_segment_2, file = file_name)
#                   
#                   
#                   
#                   
#                   
#                   
#                 }
# 
# 
# }
# 
# 
# 
# 
# 
# 
# 
# View(df_segment_2)
# df_sim_results_avg_by_model_and_priors_etc <- df_segment_2 %>%
#   group_by(N, 
#            DGM,
#     #       df_sim_seed,
#            algorithm, 
#            model_type,
#            corr_force_positive,
#            prior_lkj_skewed_diseased_a,
#            prior_lkj_skewed_diseased_b,
#            prior_lkj_skewed_non_diseased_a,
#            prior_lkj_skewed_non_diseased_b,
#            tailored_corr_priors,
#            prior_a_mean_nd_test_1,
#            prior_a_mean_nd_test_2,
#            prior_a_mean_nd_test_3,
#            prior_a_mean_nd_test_4,
#            prior_a_mean_nd_test_5,
#            prior_a_mean_d_test_1,
#            prior_a_mean_d_test_2,
#            prior_a_mean_d_test_3,
#            prior_a_mean_d_test_4,
#            prior_a_mean_d_test_5,
#            prior_a_sd_nd_test_1,
#            prior_a_sd_nd_test_2,
#            prior_a_sd_nd_test_3,
#            prior_a_sd_nd_test_4,
#            prior_a_sd_nd_test_5,
#            prior_a_sd_d_test_1,
#            prior_a_sd_d_test_2,
#            prior_a_sd_d_test_3,
#            prior_a_sd_d_test_4,
#            prior_a_sd_d_test_5, 
#            param_type)  %>%
#   dplyr::summarise(mean_abs_diff_observed_median = mean(abs_diff_observed_median, na.rm=TRUE))
# 
#  View(df_sim_results_avg_by_model_and_priors_etc)
# 
# 
# df_sim_results_avg_by_model_and_priors_etc <-  df_sim_results_avg_by_model_and_priors_etc  %>%
#   arrange(param_type)
# 
# df_sim_results_avg_by_model_and_priors_etc <- df_sim_results_avg_by_model_and_priors_etc %>%
#   ungroup()  %>%
#   mutate(num = rep(1, length(df_sim_results_avg_by_model_and_priors_etc$N)))
# 
#  
# 
# ### df_segment_3 <-  df_segment_2 %>%  slice(rep(1:n(), each = 1000)) 
# 
# 
# # View(df_segment_2)
# 
# 
# 
# # 
# # ggplot(data = filter(df_segment_2, param_type %in% c("Se", "Sp", "prev", "Corr_d", "Corr_nd"), df_sim_seed == 123), 
# #        aes(x = param_seq, y = diff_observed_median, shape = model_type , 
# #                                 colour = interaction(corr_force_positive,
# #                                                      prior_lkj_skewed_diseased_a,
# #                                                      prior_lkj_skewed_diseased_b, 
# #                                                      prior_lkj_skewed_non_diseased_a, 
# #                                                      prior_lkj_skewed_non_diseased_b, 
# #                                                      tailored_corr_priors, 
# #                                                      sep = ":") ))  + 
# #   #  geom_line(size = 1.0) + 
# #   geom_point(size = 3.5) + 
# #   geom_point(data =  filter(df_sim_results_avg_by_model_and_priors_etc, param_type %in% c("Se", "Sp", "prev", "Corr_d", "Corr_nd"), df_sim_seed == 123), 
# #              aes(x =   num, y = mean_abs_diff_observed_median,   shape = model_type, colour = interaction(corr_force_positive,
# #                                                                                                                                                prior_lkj_skewed_diseased_a,
# #                                                                                                                                                prior_lkj_skewed_diseased_b,
# #                                                                                                                                                prior_lkj_skewed_non_diseased_a,
# #                                                                                                                                                prior_lkj_skewed_non_diseased_b,
# #                                                                                                                                                tailored_corr_priors,
# #                                                                                                                                                sep = ":")),
# #              size = 10,   stroke = 3)   +
# #   facet_wrap(~ param_type + DGM , scales = "free", ncol = 5)  + 
# #   geom_hline(yintercept = 0) +
# #   theme_bw() + 
# #   ylab(" Diff (true - estimate) or mean abs. diff for average points") + 
# #   xlab("Parameter") + 
# #   theme_bw(base_size = 20) + 
# #   guides(color=guide_legend(title="Model properties"))   
# # 
# # 
# 
# 
# 
# 
# 
# ggplot(data = filter(df_sim_results_avg_by_model_and_priors_etc, param_type %in% c("Se", "Sp", "prev", "Corr_d", "Corr_nd")), 
#        aes(x = num, y = mean_abs_diff_observed_median, shape = model_type , 
#            colour = interaction(corr_force_positive,
#                                 prior_lkj_skewed_diseased_a,
#                                 prior_lkj_skewed_diseased_b, 
#                                 prior_lkj_skewed_non_diseased_a, 
#                                 prior_lkj_skewed_non_diseased_b, 
#                                 tailored_corr_priors, 
#                                 sep = ":") ))  + 
#   geom_point(size = 3.5) + 
#   facet_wrap(~ param_type + DGM , scales = "free", ncol = 5)  + 
#   geom_hline(yintercept = 0) +
#   theme_bw() + 
#   ylab(" Diff (true - estimate) or mean abs. diff for average points") + 
#   xlab("Parameter") + 
#   theme_bw(base_size = 20) + 
#   guides(color=guide_legend(title="Model properties"))   
# 
# 
# 
# 
# 
# 
# # ---------------------------------------------  correlation residual plot
# 
# 
# df_segment_for_table_prob_resid <- df_segment_2 %>%
#   dplyr::filter(param_type == "table_probs" ) 
# 
# 
# ggplot(data = df_segment_for_table_prob_resid, aes(x = param_seq, y = diff_observed_median, linetype = model_type , 
#                                                    colour = interaction(corr_force_positive,
#                                                                         prior_lkj_skewed_diseased_a,
#                                                                         prior_lkj_skewed_diseased_b, 
#                                                                         prior_lkj_skewed_non_diseased_a, 
#                                                                         prior_lkj_skewed_non_diseased_b, 
#                                                                         tailored_corr_priors, 
#                                                                         sep = ":") ))  + 
#   #  geom_line(size = 1.0) + 
#   geom_point(size = 3.5) + 
#   geom_errorbar(aes(ymin=diff_observed_lower, ymax=diff_observed_upper, width=0.2,    colour = interaction(corr_force_positive,
#                                                                                                            prior_lkj_skewed_diseased_a,
#                                                                                                            prior_lkj_skewed_diseased_b, 
#                                                                                                            prior_lkj_skewed_non_diseased_a, 
#                                                                                                            prior_lkj_skewed_non_diseased_b, 
#                                                                                                            tailored_corr_priors, 
#                                                                                                            sep = ":")  )) + 
#   facet_wrap(~ param_type, scales = "free")  + 
#   geom_hline(yintercept = 0) +
#   theme_bw() + 
#   ylab(" Diff (true - estimate) or mean abs. diff for average points") + 
#   xlab("Parameter") + 
#   theme_bw(base_size = 20) + 
#   guides(color=guide_legend(title="Model properties"))   
# 
# 
# 
# 
# 
# 
# 
# 
# 
# 
# 
# # 
# # ## --------------------------- Wang et al (2017) - mini simulation study (fitted to data generated from Wang et al TLCM 5-test "FEM2" model - see paper)
# # y_for_jags_hw <- tibble(y) %>% 
# #   mutate(Population = rep(1, N)) %>%
# #   mutate(t_1 = y[,1],
# #          t_2 = y[,2],
# #          t_3 = y[,3],
# #          t_4 = y[,4],
# #          t_5 = y[,5]) %>%
# #   select(- y)
# # 
# # sp[1] ~  dbeta(113.25, 0.42) # Wang et al Sp prios for tests 1-3
# # 
# # 
# # # jags_hw_outs <- template_huiwalter( y_for_jags_hw,
# # #                                     covariance = T,
# # #                                         cov_as_cor = TRUE,
# # #                                     # cov_as_cor = FALSE,
# # #                                     outfile = "jags_HW_model_Wang_et_al_data_1.txt")
# # 
# #  
# #  
# # 
# # 
# # {
# #   jags_hw_result_N_Wang <- run.jags(
# #     #"jags_HW_model_N_1000.txt", 
# #     "jags_HW_model_Wang_et_al_data_1.txt", 
# #     monitor = c("se", "sp"), 
# #     n.chains = 48, 
# #     method = "parallel", 
# #     burnin = 5000, 
# #     sample = 10000)
# #   
# #   jags_hw_result_N_Wang
# # }
# #  
# #  
# # 
# # 
# # 
# # 
# # 
# # Se_true_Wang <-       c(0.60, 0.70, 0.80, 0.65, 0.68) 
# # Sp_true_Wang <-       c(0.99, 0.99, 0.99, 0.75, 0.65)
# # 
# # 
# # Se_LC_MVP_Wang  <-  (c(0.62, 0.70, 0.86, 0.66, 0.67)) # custom alg or Stan
# # Sp_LC_MVP_Wang  <-  (c(0.98, 0.96, 1.00, 0.74, 0.64)) # custom alg or Stan
# # 
# # Se_LC_MVP_force_positive_corr_Wang  <-  (c(0.59, 0.68, 0.79, 0.65, 0.66)) # custom alg or Stan
# # Sp_LC_MVP_force_positive_corr_Wang  <-  (c(1.00, 1.00, 1.00, 0.75, 0.64)) # custom alg or Stan
# # 
# # 
# # Se_LC_LT_Wang <- c(0.58, 0.69, 0.80, 0.65, 0.67) # Stan
# # Sp_LC_LT_Wang <- c(0.98, 1, 1, 0.75, 0.65) # Stan
# # 
# # Se_FEM2_Wang  <-  round((c(0.55, 0.635, 0.72, 0.614, 0.666)), 2)
# # Sp_FEM2_Wang  <-  round((c(0.998, 0.998, 0.998, 0.756, 0.67)), 2)
# # 
# # Se_Denwood_TLCM_Wang <- jags_hw_result_N_Wang$summaries[1:n_tests,2] 
# # Sp_Denwood_TLCM_Wang <- jags_hw_result_N_Wang$summaries[(n_tests + 1):(2 * n_tests),2] 
# # 
# # par(mfrow = c(2, 1))
# # plot(round( (Se_LC_MVP_Wang/Se_true_Wang) - 1, 2)*100, ylim = c(-50, 50), col = "green", main = "% diff between true and model-estimated value, Se , \nWang et al data simulated under TLCM ", cex = 2, pch = 19 ) ; 
# # points(round(Se_LC_MVP_force_positive_corr_Wang/Se_true_Wang - 1 , 2)*100, col = "green", cex = 2, pch = 21)  ; 
# # points(round(Se_LC_LT_Wang/Se_true_Wang - 1 , 2)*100, col = "blue", cex = 2, pch = 19)  ; 
# # points(round(Se_FEM2_Wang/Se_true_Wang - 1 , 2)*100, col = "red", cex = 2, pch = 19)  ; 
# # points(round(Se_Denwood_TLCM_Wang/Se_true_Wang - 1 , 2)*100, col = "orange", cex = 2, pch = 19)  ; 
# # abline(a=0, b=0)
# # 
# # plot(round( Sp_LC_MVP_Wang/Sp_true_Wang - 1  , 2)*100, ylim = c(-50, 50), col = "green", main = "% diff between true and model-estimated value, Sp , \nWang et al data simulated under TLCM ", cex = 2, pch = 19) ; sum(abs(Sp_LC_MVP_Wang - Sp_true_Wang))
# # points(round(Sp_LC_MVP_force_positive_corr_Wang/Se_true_Wang - 1 , 2)*100, col = "green", cex = 2, pch = 21)  ; 
# # points(round(Sp_LC_LT_Wang/Sp_true_Wang - 1 , 2)*100, col = "blue", cex = 2, pch = 19)  ; 
# # points(round(  Sp_FEM2_Wang/Sp_true_Wang - 1, 2)*100, col = "red", cex = 2, pch = 19) ; sum(abs(Sp_FEM2_Wang - Sp_true_Wang))
# # points(round(  Sp_Denwood_TLCM_Wang/Sp_true_Wang - 1, 2)*100, col = "orange", cex = 2, pch = 19) ; sum(abs(Sp_Denwood_TLCM_Wang - Sp_true_Wang))
# # abline(a=0, b=0)
# # 
# # 
# # 
# # 
# # Se_abs_diff_LC_MVP_Wang <- sum(abs(Se_LC_MVP_Wang / Se_true_Wang - 1)*100)  ; Se_abs_diff_LC_MVP_Wang
# # Se_abs_diff_LC_MVP_force_positive_corr_Wang <- sum(abs(Se_LC_MVP_force_positive_corr_Wang / Se_true_Wang - 1)*100)  ; Se_abs_diff_LC_MVP_force_positive_corr_Wang
# # Se_abs_diff_LC_LT_Wang <- sum(abs(Se_LC_LT_Wang / Se_true_Wang - 1)*100)  ; Se_abs_diff_LC_LT_Wang
# # Se_abs_diff_FEM2_Wang <- sum(abs(Se_FEM2_Wang/Se_true_Wang - 1)*100) ; Se_abs_diff_FEM2_Wang
# # Se_abs_diff_Denwood_TLCM_Wang <- sum(abs(Se_Denwood_TLCM_Wang/Se_true_Wang - 1)*100) ; Se_abs_diff_Denwood_TLCM_Wang
# # 
# # Sp_abs_diff_LC_MVP_Wang <- sum(abs(Sp_LC_MVP_Wang / Sp_true_Wang - 1 )*100) ; Sp_abs_diff_LC_MVP_Wang
# # Sp_abs_diff_LC_MVP_force_positive_corr_Wang <- sum(abs(Sp_LC_MVP_force_positive_corr_Wang / Sp_true_Wang - 1 )*100) ; Sp_abs_diff_LC_MVP_force_positive_corr_Wang
# # Sp_abs_diff_LC_LT_Wang <- sum(abs(Sp_LC_LT_Wang / Sp_true_Wang - 1 )*100) ; Sp_abs_diff_LC_LT_Wang
# # Sp_abs_diff_FEM2_Wang <- sum(abs(Sp_FEM2_Wang / Sp_true_Wang - 1)*100) ; Sp_abs_diff_FEM2_Wang
# # Sp_abs_diff_Denwood_TLCM_Wang <- sum(abs(Sp_Denwood_TLCM_Wang / Sp_true_Wang - 1)*100) ; Sp_abs_diff_Denwood_TLCM_Wang
# # 
# # round(Se_abs_diff_LC_MVP_Wang, 2)   ;  round(Se_abs_diff_LC_LT_Wang, 2) ;  round(Se_abs_diff_LC_LT_Wang, 2) ;  round(Se_abs_diff_FEM2_Wang, 2) ;  round(Se_abs_diff_Denwood_TLCM_Wang, 2)   # Se diffs  - LOWER = BETTER
# # round(Sp_abs_diff_LC_MVP_Wang, 2)  ;  round(Se_abs_diff_LC_LT_Wang, 2)  ; round(Sp_abs_diff_LC_LT_Wang, 2) ;  round(Sp_abs_diff_FEM2_Wang, 2) ;  round(Sp_abs_diff_Denwood_TLCM_Wang, 2)  # Sp diffs - LOWER = BETTER
# # 
# # Se_abs_diff_LC_MVP_Wang + Sp_abs_diff_LC_MVP_Wang # overall (Se + Sp)  - LOWER = BETTER
# # Se_abs_diff_LC_MVP_force_positive_corr_Wang + Sp_abs_diff_LC_MVP_force_positive_corr_Wang # overall (Se + Sp)  - LOWER = BETTER
# # Se_abs_diff_LC_LT_Wang + Sp_abs_diff_LC_LT_Wang # overall (Se + Sp)  - LOWER = BETTER
# # Se_abs_diff_FEM2_Wang + Sp_abs_diff_FEM2_Wang  # overall (Se + Sp)  - LOWER = BETTER
# # Se_abs_diff_Denwood_TLCM_Wang + Sp_abs_diff_Denwood_TLCM_Wang 
# # 
# # 
# # 
# # 
# 
# 
# 
# 
# 
           
           
           
           
           
   
           
           
           
           
           
