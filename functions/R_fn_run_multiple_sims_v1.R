

## R_fn_run_multiple_sims_v1.R


# target_MCSE_RMSE = 0.25/100
# max_seed_to_check = 3000
# min_runs_needed = 30
# n_tests = 5
# # 
# # 
# # 
# try({
#   {
#         root_MCMC_seed <- 123
#         ##
#         force_autodiff_for_metric = TRUE
#         force_PartialLog_for_metric = TRUE
#         force_multi_attempts_for_metric = TRUE
#         ##
#         ii <- 1
#         max_seed_to_check = 1500
#         min_runs_needed = 30
#         target_MCSE_RMSE = 0.25/100
#         check_MCSE_interval = 1
#         stop_early_if_target_met = TRUE
#         ##
#         sim_ids_chunk = sim_ids_chunk_list[[ii]]
#         MCMC_seed = root_MCMC_seed + ii
#         scenario_row <- run_matrix_filtered[1, ]
#   }
# })
# # 



run_multiple_sims <- function( MCMC_seed,
                               ##
                               sim_ids_chunk,
                               n_chains,
                               N,
                               scenario_row,
                               sim_study_dir,
                               output_dir,
                               ##
                               max_seed_to_check,
                               min_runs_needed = 30,
                               target_MCSE_RMSE,
                               check_MCSE_interval = 1,
                               stop_early_if_target_met = TRUE
) {

      {
            require(BayesMVPsim)
            ##
            require(tidyverse)
            require(bridgestan)
            require(cmdstanr)
            
            n_sims <- length(sim_ids_chunk)
            start_sim_index <- sim_ids_chunk[1]
      
            ## Extract scenario info (FIXED for all sims in this chunk)
            scenario_id <- scenario_row$scenario_id
            DGM <- scenario_row$DGM
            model_type <- scenario_row$model_type
            prior_name <- scenario_row$prior_name
            sim_id <- scenario_row$sim_id
            ##
            cat(sprintf("\nProcessing chunk: start_sim=%d, n_sims=%d\n", start_sim_index, n_sims))
            cat(sprintf("Scenario: DGM %d, %s, %s\n", DGM, model_type, prior_name))
            
            ## Source helper functions
            source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_help_fns_pt_1.R"))
            source(file.path(sim_study_dir, "functions", "R_fn_load_data_binary_LC_MVP_sim.R"))
            source(file.path(sim_study_dir, "functions", "R_fn_prep_LC_MVP_prior_scenarios.R"))
            
            # ## Create output directory
            # output_dir <- file.path(sim_study_dir,
            #                         "simulation_results_3",
            #                         model_type)
            ##
            if (!dir.exists(output_dir)) {
              dir.create(output_dir, recursive = TRUE)
            }
            output_dir <- normalizePath(output_dir, mustWork = TRUE)
            
            {
                    # # Extract all needed variables
                    # list2env(sim_config, environment())
                    # list2env(model_config, environment())
                
                    # # Create output directory with absolute path
                    # output_dir <- file.path(sim_study_dir, "simulation_results_2")
                    # if (!dir.exists(output_dir)) {
                    #   dir.create(output_dir, recursive = TRUE)
                    # }
                    # output_dir <- normalizePath(output_dir, mustWork = TRUE)
                  
                    cat(sprintf("Worker: Using output directory: %s\n", output_dir))
                    
                    # file_name_string <- paste0(
                    #   "_N_", N,
                    #   "DGM_", DGM,
                    #   "scenario_id_", scenario_id,
                    #   "sim_id_", 1,
                    #   "_", model_type,
                    #   "_", gsub("\\.", "_", prior_name),
                    #   "_forcePos_", ifelse(grepl("Trunc", prior_name), "TRUE", "FALSE"),
                    #   "_mixedLKJ_", ifelse(grepl("mixed", prior_name), "TRUE", "FALSE"),
                    #   "_fixZeros_FALSE"
                    # )
                    if (model_type == "LC_MVP") {
                      # Create file name string
                      file_name_string <- paste0(
                        "_N_", N,
                        "DGM_", DGM,
                        "scenario_id_", scenario_id,
                        "sim_id_", 1,
                        "_", model_type,
                        "_", gsub("\\.", "_", prior_name),
                        "_forcePos_", ifelse(grepl("Trunc", prior_name), "TRUE", "FALSE"),
                        "_mixedLKJ_", ifelse(grepl("mixed", prior_name), "TRUE", "FALSE"),
                        "_fixZeros_FALSE"
                      )
                    } else { 
                      file_name_string <- paste0(
                        "_N_", N,
                        "DGM_", DGM,
                        "scenario_id_", scenario_id,
                        "sim_id_", 1,
                        "_", model_type,
                        "_", gsub("\\.", "_", prior_name),
                        "_forcePos_FALSE",
                        "_fixZeros_FALSE"
                      )
                    }
                    
                    results_list_file_name <- paste0(file_name_string, "_results_list.RDS")
                    results_list_path      <- file.path(output_dir, results_list_file_name)
                    
                    # Store the total target before we modify n_sims
                    total_target_sims <- n_sims
                    
                    # Calculate how many more sims to run
                    ###    n_sims_to_run <- total_target_sims - start_sim_index + 1
                
                  
                    iii <- 1
            }
            
            ## Get correlation prior sets ONCE
            corr_prior_sets <- get_correlation_prior_sets()
            
            n_sims_to_run <- length(sim_ids_chunk)
            
            results_list <- vector("list", n_sims_to_run)

            ## Get the true Se, Sp, prev and Corr values for each DGM:
            true_vals_list_for_each_DGM <- list()
            for (DGM_ii in 1:5) {
              true_vals_list_for_each_DGM[[DGM_ii]] <-  R_fn_simulate_binary_LC_MVP_data(seed = 123, 
                                                                                         DGM = DGM_ii)                                                     
            }
            
      }
        
  
   #  
   # stan_mod <- cmdstanr::cmdstan_model("/home/enzocerullo/R/R-4.3.3/lib/R/library/BayesMVPsim/stan_models/latent_trait_bin_cpp_skeleton_4.stan")
   # stan_mod$sample(data = Stan_data_list)
   # 
   # 
   # Stan_model_file_path <- "/home/enzocerullo/R/R-4.3.3/lib/R/library/BayesMVPsim/stan_models/latent_trait_bin_cpp_skeleton_4.stan"
   # 
   # str(Stan_data_list)
   # 
   # options(warning.length = 8000)
  
  ##      
  ## ---- Run simulations with different seeds:
  ##
  for (iii in 1:n_sims_to_run) {
        
        ## sim_index <- start_sim_index + iii - 1
        
        sim_index <- sim_ids_chunk[iii]
        seed <- sim_index
        ##
        ## set.seed(seed)  # no need to set seed as its set in "R_fn_simulate_binary_LC_MVP_data"!!!!
        ##
        cat(sprintf("\n--- Running simulation %d/%d with seed = %d ---\n", 
                     iii, n_sims_to_run, seed))
        ##
        ## ---- SIMULATE DATA ----
        ##
        sim_data <- R_fn_simulate_binary_LC_MVP_data(
          study_type = "sim_study",
          seed = seed,
          DGM = DGM
        )
        ##
        N_vec <- sim_data$N_vec
        dataset_index <- which(N_vec == N)
        ##
        y <- sim_data$y_binary_list[[dataset_index]]
        model_args_list <- list(y = y)
        ##
        ## ---- INITIALIZE MODEL ----
        ##
        ## source("/home/enzocerullo/Documents/Work/PhD_work/R_packages/BayesMVPsim/inst/BayesMVPsim/R/R_fn_initialise_model.R")
        ##
        init_object <- BayesMVPsim:::initialise_model( Model_type =  scenario_row$model_type,  # Use model type from run_matrix
                                         ##
                                         stream = MCMC_seed,
                                         ##
                                         sample_nuisance = TRUE,
                                         n_nuisance_override = NULL,
                                         ##
                                         model_args_list = model_args_list,
                                         ##
                                         compile = TRUE,
                                         force_recompile = FALSE,
                                         ##
                                         cmdstanr_model_fit_obj = NULL,
                                         ##
                                         Stan_data_list = NULL,
                                         Stan_model_file_path = NULL,
                                         Stan_cpp_user_header = NULL,
                                         Stan_cpp_flags = NULL,
                                         stanc_args = NULL)
        
        model_args_list <- init_object$model_args_list
        
        n_tests <-  init_object$model_args_list$n_tests
        ##
        ## ---- SET PRIORS BASED ON SCENARIO ----
        ##
        base_prior <- create_base_prior(DGM = DGM, 
                                        n_tests = 5, 
                                        prev_prior_params = c(5, 10))
        
        model_args_list$prev_prior_a <- base_prior$prev_prior_a
        model_args_list$prev_prior_b <- base_prior$prev_prior_b
        model_args_list$prior_coeffs_mean_mat <- base_prior$prior_coeffs_mean_mat
        model_args_list$prior_coeffs_sd_mat <- base_prior$prior_coeffs_sd_mat
        
        ## Correlation priors from prior_name
        corr_prior_sets <- get_correlation_prior_sets()  # Define this function
        
        if (model_type == "LC_MVP") {
          
                corr_prior_settings <- corr_prior_sets$LC_MVP[[paste0("DGM_", DGM)]][[prior_name]]
            
                ## LC_MVP correlation priors
                model_args_list$prior_LKJ <- matrix(c(corr_prior_settings$eta_nd, corr_prior_settings$eta_d), ncol = 1)
                model_args_list$prior_LKJ
                model_args_list$lkj_cholesky_eta <- model_args_list$prior_LKJ
                ##
                model_args_list$corr_force_positive <- corr_prior_settings$corr_force_positive
                model_args_list$corr_force_positive
                
                if (model_args_list$corr_force_positive == TRUE) { 
                  for (c in 1:n_class) {
                    model_args_list$lb_corr[[c]][,] <- 0.0
                  }
                }
                
                ## Handle "approx zero" correlations if present (DGM's 2 and 5 only)
                if (!is.null(corr_prior_settings$lb_corr)) {
                    # model_args_list$known_values_list <- corr_prior_settings$known_values_list
                    # model_args_list$known_values_indicator_list <- corr_prior_settings$known_values_indicator_list
                    model_args_list$lb_corr <- corr_prior_settings$lb_corr
                    model_args_list$ub_corr <- corr_prior_settings$ub_corr
                }
                # model_args_list$known_values_list
                # model_args_list$known_values_indicator_list
                model_args_list$lb_corr 
                model_args_list$ub_corr 
                
                # corr_prior_sets$latent_trait$DGM_2$Weibull_1.45_0.881_and_1.59_0.468$Weibull_d
          
        } else if (model_type == "latent_trait") {
          
                corr_prior_settings <- corr_prior_sets$latent_trait[[paste0("DGM_", DGM)]][[prior_name]]
                
                if (prior_name %in% c("gamma_1_1")) { 
                  
                       corr_prior_settings$LT_prior_corr_bs <- "gamma"
                     
                } else if (prior_name %in% c("unif_0_5")) { 
                  
                       corr_prior_settings$LT_prior_corr_bs <- "uniform"
                     
                } else if (prior_name %in% c("Weibull_1.45_0.881_and_1.59_0.468")) { 
                  
                       corr_prior_settings$LT_prior_corr_bs <- "Weibull"
                     
                } else if (prior_name %in% c("Weibull_1.33_1.25_and_1.52_0.633")) {
                  
                       corr_prior_settings$LT_prior_corr_bs <- "Weibull"
                     
                }
                
                corr_prior_settings
                
                ## Latent trait correlation priors
                model_args_list$LT_prior_corr_bs <- corr_prior_settings$LT_prior_corr_bs
                
                if (corr_prior_settings$LT_prior_corr_bs == "gamma") {
                  
                      model_args_list$LT_b_priors_1[1, ] <- corr_prior_settings$gamma_nd[1]
                      model_args_list$LT_b_priors_2[1, ] <- corr_prior_settings$gamma_nd[2]
                      ##
                      model_args_list$LT_b_priors_1[2, ] <- corr_prior_settings$gamma_d[1]
                      model_args_list$LT_b_priors_2[2, ] <- corr_prior_settings$gamma_d[2]
                  
                  
                } else if (corr_prior_settings$LT_prior_corr_bs == "uniform") {
                  
                      model_args_list$LT_b_priors_1[1, ] <- corr_prior_settings$uniform_nd[1]
                      model_args_list$LT_b_priors_2[1, ] <- corr_prior_settings$uniform_nd[2]
                      ##
                      model_args_list$LT_b_priors_1[2, ] <- corr_prior_settings$uniform_d[1]
                      model_args_list$LT_b_priors_2[2, ] <- corr_prior_settings$uniform_d[2]
                  
                } else if (corr_prior_settings$LT_prior_corr_bs == "Weibull") {
                  
                      model_args_list$LT_b_priors_1[1, ] <- corr_prior_settings$Weibull_nd[1]
                      model_args_list$LT_b_priors_2[1, ] <- corr_prior_settings$Weibull_nd[2]
                      ##
                      model_args_list$LT_b_priors_1[2, ] <- corr_prior_settings$Weibull_d[1]
                      model_args_list$LT_b_priors_2[2, ] <- corr_prior_settings$Weibull_d[2]
                  
                }
                
                ## Handle fixed b_1 if present (DGM's 2 and 5 only)
                if (!is.null(corr_prior_settings$LT_known_bs_values)) {
                  model_args_list$LT_known_bs_values <- corr_prior_settings$LT_known_bs_values
                  model_args_list$LT_known_bs_indicator <- corr_prior_settings$LT_known_bs_indicator
                }
 
        }
        # model_args_list$LT_b_priors_1
        # model_args_list$LT_b_priors_2
        ##
        ## ---- SET INITS ----
        ##
        n_chains_burnin <- min(8, n_chains)
        ##
        n_chains_sampling <- n_chains
        ##
        n_tests <- model_args_list$n_tests
        # N <- model_args_list$N
        ##
        if (model_type == "LC_MVP") {

                init_lists_per_chain <- list()
                Omega_unconstrained_vec <- list(rep(0.001, 10), rep(0.001, 10))
                beta_nd <- matrix(-1.0, nrow = 1, ncol = n_tests)
                beta_d  <- matrix(+1.0, nrow = 1, ncol = n_tests)
                inits_prev_unc <- atanh(2*0.20 - 1)
                ##
                for (kk in 1:n_chains_burnin) {
                  init_lists_per_chain[[kk]] <- list(
                    u_raw = matrix(0.001, ncol = n_tests, nrow = N),
                    Omega_unconstrained_vec = Omega_unconstrained_vec,
                    beta = list(beta_nd, beta_d),
                    p_raw = array(inits_prev_unc)
                  )
                }
                ##
                init_lists_per_chain <- resize_init_list( init_lists_per_chain,
                                                          n_chains_burnin)

        } else {

                init_lists_per_chain <- list()
                LT_a_nd <- rep(-1.5, n_tests)
                LT_a_d <-  rep(+1.5, n_tests)
                LT_a_vec <- c(LT_a_nd, LT_a_d)
                inits_prev_unc <- atanh(2*0.20 - 1)
                LT_b_raw_init <- atanh(2*0.50 - 1)
                ##
                for (kk in 1:n_chains_burnin) {
                  init_lists_per_chain[[kk]] <- list(
                    u_raw = matrix(0.001, ncol = n_tests, nrow = N),
                    LT_a_vec = LT_a_vec,
                    LT_b_raw_vec = rep(LT_b_raw_init, n_class*n_tests),
                    p_raw = array(inits_prev_unc)
                  )
                }
                ##
                init_lists_per_chain <- resize_init_list( init_lists_per_chain,
                                                          n_chains_burnin)

        }
        ##
        ## ---- SAMPLE MODEL ----
        ##
         ## n_burnin <- 500 ; learning_rate <- 0.05 ##  0.0375
         n_burnin <- 350 ; learning_rate <- 0.05 ## this seems to work v well w/ N = 5000
         ##  n_burnin <- 250   ; learning_rate <- 0.075
        ##
        n_iter <- round(3000*(4/n_chains_sampling))
        ##
        if (model_type == "LC_MVP") {
              if (model_args_list$corr_force_positive == FALSE) {

                    if (model_args_list$prior_LKJ[2, 1] < 4) {
                      n_iter <- round(3000*(4/n_chains_sampling))
                    } else {
                      n_iter <- round(1500*(4/n_chains_sampling))
                    }

              } else {

                    if (model_args_list$prior_LKJ[2, 1] < 4) {
                      n_iter <- round(3000*(4/n_chains_sampling))
                    } else {
                      n_iter <- round(1500*(4/n_chains_sampling))
                    }

              }
        } else if (model_type == "latent_trait") {
              n_iter <- round(6000*(4/n_chains_sampling))
        }
        ##
        # # n_iter <- round(n_iter*1.00)
        # ## n_iter <- round(n_iter*0.75) ## lower iterations
        # ## n_iter <- round(n_iter*0.50) ## lower iterations
        ##
        ## n_iter <- round(n_iter*0.125*0.75) ## lower iterations
        ## n_iter <- round(n_iter*0.25*0.75) ## lower iterations
        # n_iter <- round(n_iter*0.50*0.75) ## lower iterations
        ##
        # n_iter <- round(n_iter*0.25*0.75) ## scenario 51 (and 52)
        # n_iter <- round(n_iter*0.50*0.75) ## scenario 49
        ## n_iter <- round(n_iter*0.75*0.75) ## scenario 37
        ##
        if (model_type == "latent_trait") {
            if (N == 300) {
                if (stringr::str_detect(prior_name, "gamma") == TRUE) {
                    n_iter <- round(n_iter*1.10*0.75)
                } else if (prior_name == "Weibull_1.33_1.25_and_1.52_0.633") {
                    n_iter <- round(n_iter*1.00*0.75)
                } else { 
                  n_iter <- round(n_iter*0.75*0.75)
                }
            } else { 
              if (stringr::str_detect(prior_name, "gamma") == TRUE) {
                n_iter <- round(n_iter*0.70*0.75)
              }  else if (prior_name == "Weibull_1.33_1.25_and_1.52_0.633") {
                n_iter <- round(n_iter*0.35*0.75)
              } else { 
                n_iter <- round(n_iter*0.30*0.75)
              }
              
            }
        }
        n_iter
        ##
        #  model_args_list$J_grad_option <- "autodiff"
        model_args_list$J_grad_option <- "num_diff"
        ##
        if (N > 2500) {
            model_args_list$num_chunks <- 6
            ## model_args_list$num_chunks <- 4 ## for N=5000, this is 1.546341-fold faster than  1 chunk (w/ 64 threads).
            ## model_args_list$num_chunks <- 10 ## for N=5000, this is (35400/20800) = 1.70-fold faster than 1 chunk !!! (w/ 64 threads)
            ## model_args_list$num_chunks <- 20 ## 20 chunks actually slower than 10 for N=5000 (BUT this is w/ 64 threads.... may be different w/ more !!!!)
        } else {
            model_args_list$num_chunks <- 1
        }
        ##
        # source("/home/enzocerullo/Documents/Work/PhD_work/R_packages/BayesMVPsim/inst/BayesMVPsim/R/R_fns_post_burnin_prep_inits.R")
        # source("/home/enzocerullo/Documents/Work/PhD_work/R_packages/BayesMVPsim/inst/BayesMVPsim/R/R_fn_init_and_run_burnin_CHESS.R")
        # source("/home/enzocerullo/Documents/Work/PhD_work/R_packages/BayesMVPsim/inst/BayesMVPsim/R/R_fn_sample.R")
        ##
        # model_args_list$lb_corr
        # model_args_list$ub_corr
        # #
        # model_args_list$LT_b_priors_1
        # model_args_list$LT_b_priors_2
        #
        # init_object$Model_args_as_Rcpp_List$Model_args_bools
        # init_object$Model_args_as_Rcpp_List$Model_args_ints
        # init_object$Model_args_as_Rcpp_List$Model_args_doubles
        # init_object$Model_args_as_Rcpp_List$Model_args_strings
        # ##
        # init_object$Model_args_as_Rcpp_List$Model_args_mats_int
        # ##
        # init_object$Model_args_as_Rcpp_List$Model_args_mats_double
        # ##
        # init_object$Model_args_as_Rcpp_List$Model_args_vecs_of_mats_double
        # ##
        # theta_main_vec <- theta_main_vec
        # ##
        # outs <- BayesMVPsim:::Rcpp_wrapper_fn_lp_grad( Model_type = "latent_trait",
        #                                        force_autodiff = FALSE,
        #                                        force_PartialLog = FALSE,
        #                                        multi_attempts = FALSE,
        #                                        theta_main_vec = rep(0.01, 21),
        #                                        theta_us_vec =  rep(0.01, N*n_tests),
        #                                        y = y,
        #                                        grad_option = "all",
        #                                        Model_args_as_Rcpp_List = init_object$Model_args_as_Rcpp_List)
        # outs
        ##
        # model_args_list$LT_b_priors_1[,] <- 0.0
        # model_args_list$LT_b_priors_2[,] <- 5.0
        ##
        # corr_prior_settings$LT_prior_corr_bs
        ##
        try({
          if (stringr::str_detect(prior_name, "zeros") == TRUE) {
            model_args_list$LT_known_bs_values[] <- 0.01
          } else {
            ## keep as is
          }
        })
        # model_args_list$LT_known_bs_indicator
        # model_args_list$LT_known_bs_values
        # ##
        # a <- 1.0
        # b <- 0.01
        # sqrt(a/sqrt(1 + b^2))
        ##
        # model_args_list$LT_prior_corr_bs
        # ##
        # model_args_list$prior_coeffs_mean_mat
        # model_args_list$prior_coeffs_sd_mat
        # ##
        # model_args_list$prev_prior_a
        # model_args_list$prev_prior_b
        # ##
        # model_args_list$prior_LKJ
        # ##
        # model_args_list$lb_corr
        # model_args_list$ub_corr
        ##
        # 
        # model_args_list$y
        # model_args_list
        # 
        # model_args_list$LT_b_priors_1 <- matrix(nrow = n_class, ncol = n_tests, 1.0)
        # model_args_list$LT_b_priors_1[1, ] <- 1.59
        # model_args_list$LT_b_priors_1[2, ] <- 1.45
        # ##
        # model_args_list$LT_b_priors_2 <- matrix(nrow = n_class, ncol = n_tests, 1.0)
        # model_args_list$LT_b_priors_2[1, ] <- 0.468
        # model_args_list$LT_b_priors_2[2, ] <- 0.881
        # ##
        # init_object$model_args_list <- model_args_list
        #   

        # model_args_list$y == Stan_data_list$y
        # ##
        # model_args_list$LT_b_priors_1 == Stan_data_list$LT_b_priors_shape
        # model_args_list$LT_b_priors_2 == Stan_data_list$LT_b_priors_scale
        # ##
        # model_args_list$prior_coeffs_mean_mat[[1]] == Stan_data_list$prior_beta_mean[[1]]
        # model_args_list$prior_coeffs_mean_mat[[2]] == Stan_data_list$prior_beta_mean[[2]]
        # model_args_list$prior_coeffs_sd_mat[[1]] == Stan_data_list$prior_beta_sd[[1]]
        # model_args_list$prior_coeffs_sd_mat[[2]] == Stan_data_list$prior_beta_sd[[2]]
        # ##
        # model_args_list$LT_prior_corr_bs <- "Weibull"
        # model_args_list$prev_prior_a
        # Stan_data_list$prior_p_alpha
        # ##
        # model_args_list$prev_prior_b
        # Stan_data_list$prior_p_beta
        # 
        ##
        model_results <- BayesMVPsim:::R_fn_sample_model( debug = TRUE,
                                            ##
                                            stream = MCMC_seed,
                                            ##
                                            init_object = init_object,
                                            ##
                                            n_chains_burnin = n_chains_burnin,
                                            init_lists_per_chain = init_lists_per_chain,
                                            ##
                                            parallel_method = "RcppParallel",
                                            ## parallel_method = "OpenMP",
                                            ##
                                            Stan_data_list = NULL,
                                            model_args_list = model_args_list,
                                            ##
                                            sample_nuisance = TRUE,
                                            n_nuisance_override = NULL,
                                            ##
                                            seed = MCMC_seed, ## fixed MCMC seed
                                            ##
                                            n_burnin = n_burnin,
                                            n_adapt = NULL,
                                            gap = NULL,
                                            ##
                                            n_chains_sampling = n_chains_sampling,
                                            n_superchains = n_chains_sampling,
                                            ##
                                            n_iter = n_iter,
                                            ##
                                            adapt_delta = 0.80,
                                            ##
                                            learning_rate = learning_rate,
                                            ##s
                                            tau_mult = 1.60,
                                            tau_initial = 1.00*6.283185,
                                            ##
                                            manual_tau = F,
                                            tau_if_manual = 4.5,
                                            ##
                                            burnin_algorithm = "ChESSR",
                                            ##
                                            diffusion_HMC = FALSE,
                                            partitioned_HMC = FALSE,
                                            ##
                                            clip_iter = 50,
                                            clip_iter_tau = 50,
                                            # clip_iter = 100,
                                            # clip_iter_tau = 100,
                                            ##
                                            n_refresh = 100,
                                            use_proposed = TRUE,
                                            ##
                                            beta1_adam = 0.00,
                                            beta2_adam = 0.95,
                                            eps_adam = 1e-8,
                                            ##
                                            force_autodiff = FALSE,
                                            force_PartialLog = FALSE,
                                            multi_attempts = FALSE,
                                            ##
                                            force_autodiff_for_metric = TRUE,
                                            force_PartialLog_for_metric = FALSE,
                                            force_multi_attempts_for_metric = FALSE,
                                            ##
                                            vect_type = "AVX512",
                                            ##
                                            Phi_type = "Phi",
                                            inv_Phi_type = "inv_Phi",
                                            ##
                                            metric_type_main = "Hessian",
                                            metric_shape_main = "diag",
                                            ratio_M_main = 0.50,
                                            interval_width_main = round(n_burnin/10),
                                            ##
                                            # metric_type_main = "Empirical",
                                            # metric_shape_main = "diag",
                                            # ratio_M_main = 0.25,
                                            # # ratio_M_main = 0.50,
                                            # interval_width_main = round(n_burnin/10),
                                            # ##
                                            metric_type_nuisance = "Empirical",
                                            metric_shape_nuisance = "diag",
                                            ratio_M_nuisance = 0.25,
                                            interval_width_nuisance = round(n_burnin/10),
                                            ##
                                            max_tau_main = 15,
                                            max_tau_nuisance = 15,
                                            ##
                                            max_eps_main = 0.75,
                                            max_eps_nuisance = 0.75,
                                            ##
                                            max_L = 256,
                                            n_nuisance_to_track = NULL)
        
        
       
        # 
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_bools
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_ints
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_doubles
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_strings
        # ##
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_mats_int
        # ##
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_mats_double
        # ##
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_vecs_of_mats_double
        
        
        # 
        # ## model_results$burnin_object$Model_args_as_Rcpp_List$Model_args_ints[4, 1] <- 4
        # 
        # model_results$burnin_object$Model_args_as_Rcpp_List$Model_args_ints
        # 
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_ints
        # 
        # 
        # 
        # head(model_results$burnin_object$EHMC_Metric_as_Rcpp_List$M_main_vec, 10)
        # head(model_results$burnin_object$EHMC_Metric_as_Rcpp_List$M_inv_main_vec, 10)
        # 
        # head(model_results$burnin_object$EHMC_Metric_as_Rcpp_List$M_us_vec, 10)
        # head(model_results$burnin_object$EHMC_Metric_as_Rcpp_List$M_inv_us_vec, 10)
        # 
        # median(model_results$burnin_object$EHMC_Metric_as_Rcpp_List$M_inv_us_vec^4)
        # ##
        # head(model_results$burnin_object$EHMC_burnin_as_Rcpp_List$sqrt_M_us_vec, 10)
        #
        # DGM
        ## str(model_results$sampling_object)
        ##
        n_nuisance <- model_results$init_object$n_nuisance
        n_params_main <- model_results$init_object$n_params_main
        ##
        ## ---- CREATE SUMMARIES ----
        ##
        ###  source("/home/enzocerullo/Documents/Work/PhD_work/R_packages/BayesMVPsim/inst/BayesMVPsim/R/R_fn_create_summary_and_traces.R")
        ##
        model_fit_object <- BayesMVPsim:::create_summary_and_traces(  model_results = model_results,
                                                        ##
                                                        compute_main_params = TRUE,
                                                        compute_transformed_parameters = TRUE,
                                                        compute_generated_quantities = TRUE,
                                                        ##
                                                        save_log_lik_trace = FALSE,
                                                        save_nuisance_trace = FALSE,
                                                        ##
                                                        compute_nested_rhat = FALSE,
                                                        n_superchains = NULL,
                                                        ##
                                                        save_trace_tibbles = FALSE)
        
        # 
        # A tibble: 16 × 9
        # parameter    mean      sd   `2.5%`   `50%` `97.5%` n_eff  Rhat n_Rhat
        # <chr>       <dbl>   <dbl>    <dbl>   <dbl>   <dbl> <dbl> <dbl> <lgl> 
        #   1 Se_bin[1] 0.636   0.104   0.424    0.641    0.821   3454  1.00 NA    
        # 2 Se_bin[2] 0.636   0.0939  0.442    0.641    0.806   3855  1.00 NA    
        # 3 Se_bin[3] 0.687   0.0983  0.483    0.691    0.860   3355  1.00 NA    
        # 4 Se_bin[4] 0.694   0.0899  0.504    0.700    0.854   3776  1.00 NA    
        # 5 Se_bin[5] 0.824   0.0761  0.647    0.834    0.944   3913  1.00 NA    
        # 6 Sp_bin[1] 0.994   0.00543 0.979    0.996    1.00    4365  1.00 NA    
        # 7 Sp_bin[2] 0.941   0.0206  0.898    0.941    0.982   4187  1.00 NA    
        # 8 Sp_bin[3] 0.915   0.0214  0.871    0.916    0.954   5217  1.00 NA    
        # 9 Sp_bin[4] 0.869   0.0271  0.815    0.869    0.920   5469  1.00 NA    
        # 10 Sp_bin[5] 0.828   0.0325  0.766    0.827    0.894   4393  1.00 NA    
        # 11 Fp_bin[1] 0.00558 0.00543 0.000266 0.00391  0.0205  4365  1.00 NA    
        # 12 Fp_bin[2] 0.0594  0.0206  0.0179   0.0589   0.101   4187  1.00 NA    
        # 13 Fp_bin[3] 0.0846  0.0214  0.0456   0.0835   0.129   5217  1.00 NA    
        # 14 Fp_bin[4] 0.131   0.0271  0.0797   0.131    0.185   5469  1.00 NA    
        # 15 Fp_bin[5] 0.172   0.0325  0.106    0.173    0.234   4393  1.00 NA    
        # 16 p[1]      0.210   0.0411  0.142    0.205    0.301   3386  1.00 NA   
        # 
        
        # sim_data_list[[ii]] $Se_true_observed_list[[dataset_index]]
        # [1] 0.598 0.588 0.505 0.577 0.557
        # >    sim_data_list[[ii]] $Sp_true_observed_list[[dataset_index]]
        # # [1] 0.985 0.960 0.891 0.908 0.829
        # # sim_data_list[[ii]] $prev_true_observed_list[[dataset_index]]
        # # [1] 0.194
        # 
        # 
        # parameter   mean     sd  `2.5%`  `50%` `97.5%` n_eff  Rhat n_Rhat
        # <chr>      <dbl>  <dbl>   <dbl>  <dbl>   <dbl> <dbl> <dbl> <lgl> 
        #   1 Se_bin[1] 0.699  0.0834 0.528   0.705   0.846   4068  1.00 NA    
        # 2 Se_bin[2] 0.722  0.0944 0.531   0.724   0.892   2797  1.00 NA    
        # 3 Se_bin[3] 0.617  0.101  0.432   0.613   0.818   1541  1.00 NA    
        # 4 Se_bin[4] 0.612  0.104  0.421   0.607   0.829   1571  1.00 NA    
        # 5 Se_bin[5] 0.717  0.0932 0.537   0.717   0.895   1855  1.00 NA    
        # 6 Sp_bin[1] 0.968  0.0181 0.931   0.969   0.998   1408  1.00 NA    
        # 7 Sp_bin[2] 0.946  0.0171 0.910   0.947   0.978   1717  1.00 NA    
        # 8 Sp_bin[3] 0.882  0.0170 0.847   0.882   0.914   4720  1.00 NA    
        # 9 Sp_bin[4] 0.881  0.0165 0.847   0.882   0.912   4871  1.00 NA    
        # 10 Sp_bin[5] 0.831  0.0206 0.790   0.831   0.871   4207  1.00 NA    
        # 11 Fp_bin[1] 0.0319 0.0181 0.00214 0.0311  0.0690  1408  1.00 NA    
        # 12 Fp_bin[2] 0.0538 0.0171 0.0221  0.0528  0.0896  1717  1.00 NA    
        # 13 Fp_bin[3] 0.118  0.0170 0.0858  0.118   0.152   4720  1.00 NA    
        # 14 Fp_bin[4] 0.119  0.0165 0.0879  0.118   0.153   4871  1.00 NA    
        # 15 Fp_bin[5] 0.169  0.0206 0.129   0.169   0.210   4207  1.00 NA    
        # 16 p[1]      0.148  0.0319 0.0939  0.145   0.216   1784  1.00 NA    
        # 
        # 
        # 
        # 
        # A tibble: 11 × 10
        # variable   mean median     sd    mad    q5   q95  rhat ess_bulk ess_tail
        # <chr>     <dbl>  <dbl>  <dbl>  <dbl> <dbl> <dbl> <dbl>    <dbl>    <dbl>
        #   1 Se_bin[1] 0.698  0.705 0.0855 0.0860 0.549 0.830  1.00    2644.    2326.
        # 2 Se_bin[2] 0.719  0.724 0.0946 0.101  0.560 0.866  1.00    1631.    2597.
        # 3 Se_bin[3] 0.611  0.605 0.0997 0.100  0.452 0.781  1.01    1043.    1722.
        # 4 Se_bin[4] 0.604  0.599 0.100  0.101  0.445 0.775  1.01     992.    1789.
        # 5 Se_bin[5] 0.710  0.707 0.0947 0.0970 0.555 0.870  1.00    1087.    1733.
        # 6 Sp_bin[1] 0.969  0.970 0.0176 0.0184 0.939 0.996  1.01     931.    2385.
        # 7 Sp_bin[2] 0.947  0.948 0.0173 0.0170 0.917 0.974  1.01    1146.    1810.
        # 8 Sp_bin[3] 0.881  0.882 0.0173 0.0172 0.852 0.909  1.00    4136.    3135.
        # 9 Sp_bin[4] 0.880  0.881 0.0166 0.0164 0.852 0.907  1.00    5782.    2962.
        # 10 Sp_bin[5] 0.831  0.831 0.0203 0.0198 0.798 0.864  1.00    4221.    2940.
        # 11 p[1]      0.150  0.148 0.0325 0.0314 0.101 0.206  1.01    1054.    1843.
        # # > 
        # 
        # # model_results$burnin_object$Model_args_as_Rcpp_List$Model_args_col_vecs_double
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_col_vecs_double
        # ##
        # model_results$burnin_object$Model_args_as_Rcpp_List$Model_args_vecs_of_mats_double[[1]]
        # model_results$init_object$Model_args_as_Rcpp_List$Model_args_vecs_of_mats_double[[1]]
        
        ## 128 threads + 20 chunks: 
        # Grad evals / sec [samp.] (parameters block, main only) =  39100
        
        ## 128 threads + 10 chunks:
        # Grad evals / sec [samp.] (parameters block, main only) =  40300
        
        # tibble: 16 × 9
        # parameter   mean      sd `2.5%`  `50%` `97.5%` n_eff  Rhat n_Rhat
        # <chr>      <dbl>   <dbl>  <dbl>  <dbl>   <dbl> <dbl> <dbl> <lgl> 
        #   1 Se_bin[1] 0.721  0.0392  0.642  0.723   0.786    958  1.06 NA    
        # 2 Se_bin[2] 0.628  0.0477  0.534  0.630   0.708    310  1.15 NA    
        # 3 Se_bin[3] 0.717  0.0407  0.634  0.719   0.783    373  1.12 NA    
        # 4 Se_bin[4] 0.734  0.0529  0.630  0.736   0.821    317  1.15 NA    
        # 5 Se_bin[5] 0.761  0.0430  0.675  0.763   0.832    364  1.13 NA    
        # 6 Sp_bin[1] 0.970  0.0101  0.952  0.969   0.988    269  1.18 NA    
        # 7 Sp_bin[2] 0.940  0.00567 0.929  0.940   0.950   1051  1.05 NA    
        # 8 Sp_bin[3] 0.897  0.00807 0.882  0.896   0.911    574  1.08 NA    
        # 9 Sp_bin[4] 0.890  0.00669 0.878  0.890   0.903   2212  1.02 NA    
        # 10 Sp_bin[5] 0.832  0.00766 0.818  0.832   0.847    782  1.05 NA    
        # 11 Fp_bin[1] 0.0301 0.0101  0.0104 0.0305  0.0465   269  1.18 NA    
        # 12 Fp_bin[2] 0.0599 0.00567 0.0494 0.0597  0.0700  1051  1.05 NA    
        # 13 Fp_bin[3] 0.103  0.00807 0.0878 0.104   0.117    574  1.08 NA    
        # 14 Fp_bin[4] 0.110  0.00669 0.0965 0.109   0.121   2212  1.02 NA    
        # 15 Fp_bin[5] 0.168  0.00766 0.152  0.168   0.181    782  1.05 NA    
        # 16 p[1]      0.166  0.0168  0.139  0.164   0.199    324  1.15 NA  
        
        # ## w/ single chunk:
        # Max R-hat (parameters block, main only) =  1.1936
        # Min ESS (parameters block, main only) =  250
        # Min ESS / sec [samp.] (parameters block, main only) =  25.6
        # Min ESS / sec [overall] (parameters block, main only) =  6.56
        # Min ESS / grad [samp., weighted] (parameters block, main only) =  1.23
        # Grad evals / sec [samp.] (parameters block, main only) =  20800
        
        
        ## w/ 10 chunks... WHAT THE FUCK !??!?!?!
        # Max R-hat (parameters block, main only) =  1.1936
        # Min ESS (parameters block, main only) =  250
        # Min ESS / sec [samp.] (parameters block, main only) =  25.3
        # Min ESS / sec [overall] (parameters block, main only) =  6.5
        # Min ESS / grad [samp., weighted] (parameters block, main only) =  1.23
        # Grad evals / sec [samp.] (parameters block, main only) =  20500
        # No divergences detected!
        
        ## w/ single worker (i.e. NOT using foreach at all), but w/ 4 chains + 4 chunks:
        #   eps =  0.269 
        #   tau =  5.08
        #   L =  19
        #   time_sampling =  55.998"
        # [1] "time_burnin =  30.199"
        # [1] "time_total =  86.197"
        
        ## w/:
        ## n_chains_per_worker <- 4,  n_threads_to_use <- 32 -> 8 workers total:
        ## Also: 4 chunks.
        ## stack_per_worker <- 1024*1
        ##
        # burnin: "57.825 sec elapsed"
        ## same as above but w/  stack_per_worker <- 1024*8:
        ## SAME!! doesnt make burnin any faster 
        ## 
        ## w/ n_chains_per_worker <- 4,  n_threads_to_use <- 64 -> 8 workers total:
        ## "100.939 sec elapsed" !!!!!!!!! WAY SLOWER WTF!!?!??!
        ## post-burnin timer: 408.763 sec elapsed  - WHAT THE ACTUAL FUCK !?>!?!?!?! THATS 100% FUCKED!!! SOMETHING IS WRONG !!!!!!!!!1
        
        
        # format(object.size(model_results$init_object), units = "MB")
        # format(object.size(model_results$burnin_object), units = "MB")
        # format(object.size(model_results$sampling_object), units = "MB")
        # ##
        # format(object.size(model_results$sampling_object[[1]]), units = "MB")
        # format(object.size(model_results$sampling_object[[2]]), units = "MB")
        # format(object.size(model_results$sampling_object[[3]]), units = "MB")
        # format(object.size(model_results$sampling_object[[6]]), units = "MB")
        ##
        # format(object.size(model_fit_object$traces$traces_as_arrays$trace_params_main), units = "MB")
        
        str(model_fit_object$traces$traces_as_arrays$trace_params_main)
        
        
        tibble_main = model_fit_object$summaries$summary_tibbles$summary_tibble_main_params
        tibble_tp = model_fit_object$summaries$summary_tibbles$summary_tibble_transformed_parameters
        tibble_gq = model_fit_object$summaries$summary_tibbles$summary_tibble_generated_quantities
        
        tibble_tp %>% print(n = 1000)
        
        
        
      #   tibble_main %>% print(n=100)
      #   
      #   
      # extract_params_from_tibble_batch(tibble = tibble_tp, param_strings_vec = c("LT_b"))
      #   
      # extract_params_from_tibble_batch(tibble = tibble_tp, param_strings_vec = c("Omega")) %>% print(n=100)
        
        
        model_fit_object$summaries$efficiency_info$time_total
        ##
        min_ESS_gq <- min(tibble_gq$n_eff, na.rm = TRUE) ; min_ESS_gq
        ##
        tibble_Se <- BayesMVPsim::extract_params_from_tibble_batch(tibble = tibble_gq, param_strings_vec = "Se_bin")
        tibble_Sp <- BayesMVPsim::extract_params_from_tibble_batch(tibble = tibble_gq, param_strings_vec = "Sp_bin")
        tibble_prev <- BayesMVPsim::extract_params_from_tibble_batch(tibble = tibble_gq, param_strings_vec = "p")
        ##
        Se_median_vec   <- tibble_Se$`50%`
        Sp_median_vec   <- tibble_Sp$`50%`
        prev_median_vec <- tibble_prev$`50%`
        ##
        Se_mean_vec   <- tibble_Se$mean
        Sp_mean_vec   <- tibble_Sp$mean
        prev_mean_vec <- tibble_prev$mean
        ##
        Se_lower_vec   <- tibble_Se$`2.5%`
        Sp_lower_vec   <- tibble_Sp$`2.5%`
        prev_lower_vec <- tibble_prev$`2.5%`
        ##
        Se_upper_vec   <- tibble_Se$`97.5%`
        Sp_upper_vec   <- tibble_Sp$`97.5%`
        prev_upper_vec <- tibble_prev$`97.5%`
        ##
        gc(verbose = FALSE, reset = TRUE, full = TRUE)
        ##
        ## ---- SAVE RESULTS ----
        ##
        if (N < 2000) { 
          min_ESS_threshold <- 500
        } else {
          min_ESS_threshold <- 200
        }
        ##
        if (min_ESS_gq > min_ESS_threshold) {
          
                results_list[[sim_index]] <-  list(
                  ##
                  run_id = sim_index,
                  ##
                  seed = seed,
                  sim_id = sim_id,
                  ##
                  DGM = DGM,
                  model_type = model_type,
                  ##
                  prior_name = prior_name,
                  scenario_id = scenario_id,
                  ##
                  scenario_name = paste0("DGM", DGM, "_",
                                         model_type, "_", 
                                         prior_name),
                  ##
                  ##
                  Se_median_vec = Se_median_vec,  
                  Sp_median_vec = Sp_median_vec, 
                  prev_median_vec = prev_median_vec,
                  ##
                  Se_mean_vec = Se_mean_vec, 
                  Sp_mean_vec = Sp_mean_vec, 
                  prev_mean_vec = prev_mean_vec,
                  ##
                  Se_lower_vec = Se_lower_vec, 
                  Sp_lower_vec = Sp_lower_vec, 
                  prev_lower_vec = prev_lower_vec,
                  ##
                  Se_upper_vec = Se_upper_vec, 
                  Sp_upper_vec = Sp_upper_vec,  
                  prev_upper_vec = prev_upper_vec,
                  ##
                  tibble_main = model_fit_object$summaries$summary_tibbles$summary_tibble_main_params,
                  tibble_tp = model_fit_object$summaries$summary_tibbles$summary_tibble_transformed_parameters,
                  tibble_gq = model_fit_object$summaries$summary_tibbles$summary_tibble_generated_quantities,
                  ##
                  min_ESS_gq = min_ESS_gq,
                  efficiency_info = model_fit_object$summaries$efficiency_info,
                  divergences = model_fit_object$summaries$divergences,
                  HMC_info = model_fit_object$summaries$HMC_info,
                  ##
                  OBSERVED_true_values = list(
                    Se = sim_data$Se_true_observed_list[[dataset_index]],
                    Sp = sim_data$Sp_true_observed_list[[dataset_index]],
                    prev = sim_data$prev_true_observed_list[[dataset_index]])
                  )
                
                  # Save with overwrite check
                  results_list_file <- file.path(output_dir, 
                                                 paste0("seed_", seed, "_", 
                                                        file_name_string, "_results_list.RDS"))
                  
                  ## Remove if exists
                  try({
                    if (file.exists(results_list_file)) {
                      cat(sprintf("Removing existing file: %s\n", results_list_file))
                      file.remove(results_list_file)
                    }
                  })
                  # Save:
                  try({
                    results_list_file <- file.path(output_dir, 
                                                   paste0("seed_", seed, "_",
                                                          file_name_string, "_results_list.RDS"))
                    saveRDS(results_list[[sim_index]], results_list_file)
                  })
                  
                  ## Verify
                  try({
                    if (!file.exists(results_list_file)) {
                      stop(sprintf("Failed to save file: %s", results_list_file))
                    } else {
                      cat(sprintf("File saved successfully (size: %d bytes)\n",
                                  file.info(results_list_file)$size))
                    }
                  })
                  
                  cat(sprintf("\n--- Simulation %d/%d completed ---\n", seed, n_sims_to_run))
                  
                  
                  ## After saving the file, check MCSE periodically
                  if (iii %% check_MCSE_interval == 0 || iii == n_sims_to_run) {
                    
                          cat("\n=== Checking MCSE status ===\n")
                      
                          mcse_status <- check_MCSE_status(output_dir = output_dir,
                                                           file_name_string = file_name_string, 
                                                           max_seed_to_check = max_seed_to_check,
                                                           min_runs_needed = min_runs_needed,
                                                           target_MCSE_RMSE = target_MCSE_RMSE,
                                                           n_tests = n_tests, 
                                                           true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)
                          
                          if (!is.na(mcse_status$mcse_value)) {
                            
                                cat(sprintf("Completed sims across all chunks: %d\n", mcse_status$n_sims))
                                cat(sprintf("Current worst MCSE: %.4f%%\n", mcse_status$mcse_value * 100))
                                cat(sprintf("Target MCSE: %.4f%%\n", target_MCSE_RMSE * 100))
                                cat(sprintf("Min sims needed: %d\n", mcse_status$min_sims_needed))
                                
                                if (mcse_status$mcse_met) {
                                  
                                      cat("\n✓ TARGET MCSE ACHIEVED!\n")
                                      
                                      if (stop_early_if_target_met) {
                                        cat("Stopping early as target met.\n")
                                        
                                        ## Save final metrics
                                        saveRDS(mcse_status$metrics, 
                                                file.path(output_dir, 
                                                          paste0(file_name_string, "_FINAL_metrics.RDS")))
                                        
                                        # break
                                        
                                        ## Return what we've done so far
                                        return(list(
                                          results = results_list[1:iii],
                                          stopped_early = TRUE,
                                          final_n_sims = mcse_status$n_sims,
                                          final_mcse = mcse_status$mcse_value
                                        ))
                                      }
                                  
                                } else {
                                  
                                      sims_remaining <- mcse_status$min_sims_needed - mcse_status$n_sims
                                      cat(sprintf("Need approximately %d more simulations\n", max(0, sims_remaining)))
                                      
                                }
                            
                          }
                          
                          cat("==============================\n\n")
                    
                  }
                  
        }
    
} ##  -----------------------  end of N_{sims} loop  --------------------------------------------------------------------------------------



# 
# Also rebuild the complete results_list from individual seed files
complete_results_list <- vector("list", total_target_sims)
##
for (seed_idx in 1:total_target_sims) {
  # Use the same filename pattern as when you save individual seeds
  seed_file <- file.path(output_dir,
                         paste0("seed_", seed_idx, "_", file_name_string, "_results_list.RDS"))
  if (file.exists(seed_file)) {
    complete_results_list[[seed_idx]] <- readRDS(seed_file)
  } else {
    cat(sprintf("Warning: seed file not found: %s\n", seed_file))
  }
}



# Save the complete results list
try({
  results_list_file <- file.path(output_dir, 
                                 paste0(file_name_string, "_complete_results_list.RDS"))
  saveRDS(complete_results_list, results_list_file)
  cat(sprintf("Saved complete results list with %d non-NULL entries to: %s\n",
              sum(!sapply(complete_results_list, is.null)), results_list_file))
})




    
     


# Usage example:
metrics <- compute_simulation_metrics(complete_results_list = complete_results_list,
                                      n_tests = n_tests,
                                      true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)

metrics$by_test

# Create nice tables
tables <- create_metrics_summary_table(metrics = metrics,
                                       n_tests = n_tests)



# require(beepr)
# beepr::beep(sound = 2)

# Print results
cat("\n========== SIMULATION METRICS SUMMARY ==========\n")
cat(sprintf("Number of simulations: %d\n", metrics$n_sims))
## cat(sprintf("Thresholds analyzed: %d to %d\n\n", vec_index_inner[1], tail(vec_index_inner, 1)))

# cat("--- Overall Performance (averaged across thresholds) ---\n")
# print(tables$overall, row.names = FALSE)

cat("\n--- Performance by test ---\n")
print(tables$by_test, row.names = FALSE)

# Save results
saveRDS(metrics, file.path(output_dir, paste0(file_name_string, "_metrics.RDS")))
##
write.csv(tables$by_test,
          file.path(output_dir, paste0(file_name_string, "_metrics_by_test.csv")),
          row.names = FALSE)
##
# write.csv(tables$overall,
#           file.path(output_dir, paste0(file_name_string, "_metrics_overall.csv")),
#           row.names = FALSE)
# 
# 
##
gc(reset = TRUE)





} ##  -----------------------  end of sim study  --------------------------------------------------------------------------------------


















