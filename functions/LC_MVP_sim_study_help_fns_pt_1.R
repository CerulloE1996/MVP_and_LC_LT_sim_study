




# target_MCSE_RMSE = 0.25/100
# max_seed_to_check = 3000
# min_runs_needed = 30
# n_tests = 5





check_MCSE_status <- function( output_dir, 
                               file_name_string, 
                               max_seed_to_check = 5000,
                               min_runs_needed = 30,
                               target_MCSE_RMSE = 0.25/100,
                               n_tests = 5,
                               true_vals_list_for_each_DGM
) {
  
          ## Just load files directly by seed number
          complete_results_list <- list()
          
          for (seed in 1:max_seed_to_check) {
            file_path <- file.path(output_dir,
                                   paste0("seed_", seed, "_", 
                                          file_name_string, "_results_list.RDS"))
            try({ 
              if (file.exists(file_path)) {
                complete_results_list[[seed]] <- readRDS(file_path)
              } 
            })
          }
          
          ## Count how many we actually loaded
          n_loaded <- sum(!sapply(complete_results_list, is.null))
          
          if (n_loaded < min_runs_needed) {
            return(list(mcse_met = FALSE, 
                        n_sims = n_loaded, 
                        mcse_value = 1000))
          }
          
          ## Compute metrics
          metrics <- compute_simulation_metrics(  complete_results_list = complete_results_list,
                                                  n_tests = n_tests,
                                                  true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)
          ##
          metrics_tibble <- create_metrics_summary_table(metrics, n_tests)
          ##
          MCSE_RMSE_Se_Sp_prev <- c(mean(metrics_tibble$MCSE_RMSE_Se),
                                    mean(metrics_tibble$MCSE_RMSE_Sp),
                                    metrics_tibble$MCSE_RMSE_prev)
          max_RMSE <- max(MCSE_RMSE_Se_Sp_prev)
          max_RMSE
          
          ## Check if target met
          mcse_met <- (max_RMSE <= target_MCSE_RMSE)
          
          ## Calculate minimum sims needed
          min_sims_needed <- calc_min_sim_size_RMSE(  metrics = metrics, 
                                                      target_MCSE_RMSE = target_MCSE_RMSE, 
                                                      n_tests = n_tests)
          
          return(list(
            mcse_met = mcse_met,
            n_sims = metrics$n_sims,
            mcse_value = max_RMSE,
            min_sims_needed = min_sims_needed,
            metrics = metrics
          ))
  
}




# ============================================================================================================
# Function to extract efficiency statistics across simulations
# ============================================================================================================
extract_efficiency_stats <- function(complete_results_list, 
                                     stat_name = "total_time_to_1000_ESS_with_summaries") {
  
        # Extract the specified statistic from each valid simulation
        stats_vec <- sapply(complete_results_list, function(x) {
          if (!is.null(x) && !is.null(x$efficiency_info)) {
            return(x$efficiency_info[[stat_name]])
          } else {
            return(NA)
          }
        })
        
        # Remove NAs (missing simulations)
        stats_vec <- stats_vec[!is.na(stats_vec)]
        
        # Calculate summary statistics
        summary_stats <- list(
          mean = mean(stats_vec, na.rm = TRUE),
          median = median(stats_vec, na.rm = TRUE),
          sd = sd(stats_vec, na.rm = TRUE),
          min = min(stats_vec, na.rm = TRUE),
          max = max(stats_vec, na.rm = TRUE),
          n_valid = length(stats_vec),
          n_total = length(complete_results_list)
        )
        
        return(summary_stats)
  
}




# Function to get efficiency stats for all scenarios
get_all_efficiency_stats <- function(run_matrix, 
                                     N, 
                                     max_seed_to_check, 
                                     sim_study_dir) {
  
        # Initialize results list
        all_results <- list()
        
        # Get unique scenarios from run_matrix
        unique_scenarios <- run_matrix %>%
          select(DGM, model_type, prior_name, scenario_id) %>%
          distinct() %>%
          arrange(DGM, model_type, prior_name)
        
        # Loop through each unique scenario
        for (i in 1:nrow(unique_scenarios)) {
          
          DGM_value <- unique_scenarios$DGM[i]
          model_type <- unique_scenarios$model_type[i]
          prior_name <- unique_scenarios$prior_name[i]
          scenario_id <- unique_scenarios$scenario_id[i]
          
          cat(sprintf("\nProcessing: DGM=%d, Model=%s, Prior=%s\n", 
                      DGM_value, model_type, prior_name))
          
          # Set output directory
          output_dir <- file.path(sim_study_dir,
                                  "simulation_results_3",
                                  model_type)
          
          if (!dir.exists(output_dir)) {
            cat("  Directory doesn't exist, skipping...\n")
            next
          }
          
          output_dir <- normalizePath(output_dir, mustWork = TRUE)
          
          # Create file name string
          if (model_type == "LC_MVP") {
            file_name_string <- paste0(
              "_N_", N,
              "DGM_", DGM_value,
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
              "DGM_", DGM_value,
              "scenario_id_", scenario_id,
              "sim_id_", 1,
              "_", model_type,
              "_", gsub("\\.", "_", prior_name),
              "_forcePos_FALSE",
              "_fixZeros_FALSE"
            )
          }
          
          # Load all simulation results for this scenario
          complete_results_list <- list()
          for (seed in 1:max_seed_to_check) {
            file_path <- file.path(output_dir,
                                   paste0("seed_", seed, "_", 
                                          file_name_string, "_results_list.RDS"))
            try({ 
              if (file.exists(file_path)) {
                complete_results_list[[seed]] <- readRDS(file_path)
              } 
            }, silent = TRUE)
          }
          
          # Extract efficiency statistics
          efficiency_summary <- extract_efficiency_stats(complete_results_list, 
                                                         "total_time_to_1000_ESS_with_summaries")
          
          # Store results
          all_results[[length(all_results) + 1]] <- data.frame(
            N = N,
            DGM = DGM_value,
            model_type = model_type,
            prior_name = prior_name,
            scenario_id = scenario_id,
            mean_time_1000ESS = efficiency_summary$mean,
            median_time_1000ESS = efficiency_summary$median,
            sd_time_1000ESS = efficiency_summary$sd,
            min_time_1000ESS = efficiency_summary$min,
            max_time_1000ESS = efficiency_summary$max,
            n_valid_sims = efficiency_summary$n_valid,
            n_total_sims = efficiency_summary$n_total,
            stringsAsFactors = FALSE
          )
          
          cat(sprintf("  Mean: %.2f, Median: %.2f, SD: %.2f (n=%d/%d)\n",
                      efficiency_summary$mean,
                      efficiency_summary$median,
                      efficiency_summary$sd,
                      efficiency_summary$n_valid,
                      efficiency_summary$n_total))
        }
        
        # Combine all results into single dataframe
        results_df <- bind_rows(all_results)
        
        return(results_df)
  
}







# ============================================================================================================
# Process Single Scenario Function
# ============================================================================================================
process_single_scenario <- function(N, 
                                    output_dir,
                                    DGM_value,
                                    model_type_value,
                                    prior_name_value,
                                    scenario_id,
                                    target_MCSE,
                                    true_vals_list_for_each_DGM,
                                    max_seed_to_check = 3000) {

        if (model_type_value == "LC_MVP") {
              # Create file name string
              file_name_string <- paste0(
                "_N_", N,
                "DGM_", DGM_value,
                "scenario_id_", scenario_id,
                "sim_id_", 1,
                "_", model_type_value,
                "_", gsub("\\.", "_", prior_name_value),
                "_forcePos_", ifelse(grepl("Trunc", prior_name_value), "TRUE", "FALSE"),
                "_mixedLKJ_", ifelse(grepl("mixed", prior_name_value), "TRUE", "FALSE"),
                "_fixZeros_FALSE"
              )
        } else { 
          file_name_string <- paste0(
            "_N_", N,
            "DGM_", DGM_value,
            "scenario_id_", scenario_id,
            "sim_id_", 1,
            "_", model_type_value,
            "_", gsub("\\.", "_", prior_name_value),
            "_forcePos_FALSE",
            "_fixZeros_FALSE"
          )
        }
  
        # file_name_string <- paste0(
        #   "_N_", N,
        #   "DGM_", DGM_value,
        #   "scenario_id_", scenario_id,
        #   "sim_id_", 1,
        #   "_", model_type_value,
        #   "_", gsub("\\.", "_", prior_name_value),  # This converts dots to underscores
        #   "_forcePos_", ifelse(grepl("Trunc", prior_name_value), "TRUE", "FALSE"),
        #   "_fixZeros_", "FALSE"  # For regular LKJ/TruncLKJ, this should be FALSE
        # )
        
        # Load results
        complete_results_list <- list()
        for (seed in 1:max_seed_to_check) {
          file_path <- file.path(output_dir, 
                                 paste0("seed_", seed, "_", file_name_string, "_results_list.RDS"))
          if (file.exists(file_path)) {
            try({
              complete_results_list[[seed]] <- readRDS(file_path)
            }, silent = TRUE)
          }
        }
        
        # Remove NULL entries
        complete_results_list <- complete_results_list[!sapply(complete_results_list, is.null)]
        
        if (length(complete_results_list) == 0) {
          warning(sprintf("No results found for scenario %d", scenario_id))
          return(NULL)
        }
        
        # Compute metrics
        metrics <- compute_simulation_metrics(
          complete_results_list = complete_results_list,
          n_tests = 5,
          true_vals_list_for_each_DGM = true_vals_list_for_each_DGM
        )
        
        # Create summary table
        metrics_tibble <- create_metrics_summary_table(metrics, 
                                                       n_tests = 5)
        
        # Calculate MCSE status
        MCSE_RMSE_Se_Sp_prev <- c(mean(metrics_tibble$MCSE_RMSE_Se),
                                  mean(metrics_tibble$MCSE_RMSE_Sp),
                                  metrics_tibble$MCSE_RMSE_prev)
        ##
        max_MCSE <- max(MCSE_RMSE_Se_Sp_prev)
        ##
        mcse_met <- (max_MCSE <= target_MCSE)
        
        # Calculate minimum simulations needed
        min_sims_needed <- calc_min_sim_size_RMSE(
          metrics = metrics,
          target_MCSE_RMSE = target_MCSE,
          n_tests = 5
        )
        
        return(list(
          metrics = metrics,
          metrics_tibble = metrics_tibble,
          n_sims = metrics$n_sims,
          n_excluded = metrics$n_excluded,
          max_MCSE = max_MCSE,
          mcse_met = mcse_met,
          min_sims_needed = min_sims_needed,
          DGM = DGM_value,
          model_type = model_type_value,
          prior_name = prior_name_value
        ))
  
}






# ============================================================================================================
# Create Summary Row Function
# ============================================================================================================
create_summary_row <- function(result, 
                               scenario,
                               N
) {
  
        if (is.null(result)) {
          return(tibble())
        }
        
        metrics_tibble <- result$metrics_tibble
        
        tibble(
          # Scenario info
          scenario_id = scenario$global_id,
          DGM = scenario$DGM,
          model_type = scenario$model_type,
          prior_name = scenario$prior_name,
          N = N,
          
          # Sample size info
          n_sims = result$n_sims,
          n_excluded = result$n_excluded,
          min_sims_needed = result$min_sims_needed,
          max_MCSE = result$max_MCSE,
          mcse_met = result$mcse_met,
          
          # Average metrics across tests
          avg_RMSE_Se = mean(metrics_tibble$RMSE_Se),
          avg_RMSE_Sp = mean(metrics_tibble$RMSE_Sp),
          avg_RMSE_prev = mean(metrics_tibble$RMSE_prev),
          
          # MCSE for RMSE (THESE WERE MISSING!)
          avg_MCSE_RMSE_Se = mean(metrics_tibble$MCSE_RMSE_Se),
          avg_MCSE_RMSE_Sp = mean(metrics_tibble$MCSE_RMSE_Sp),
          avg_MCSE_RMSE_prev = mean(metrics_tibble$MCSE_RMSE_prev),
          
          max_RMSE_Se = max(metrics_tibble$RMSE_Se),
          max_RMSE_Sp = max(metrics_tibble$RMSE_Sp),
          max_RMSE_prev = max(metrics_tibble$RMSE_prev),
          
          avg_bias_Se = mean(metrics_tibble$Bias_Se),
          avg_bias_Sp = mean(metrics_tibble$Bias_Sp),
          avg_bias_prev = mean(metrics_tibble$Bias_prev),
          
          # Add after the existing avg_bias_* lines:
          avg_abs_bias_Se = mean(metrics_tibble$abs_Bias_Se),
          avg_abs_bias_Sp = mean(metrics_tibble$abs_Bias_Sp),
          avg_abs_bias_prev = mean(metrics_tibble$abs_Bias_prev),
          
          # You might also want max values:
          max_abs_bias_Se = max(metrics_tibble$abs_Bias_Se),
          max_abs_bias_Sp = max(metrics_tibble$abs_Bias_Sp),
          max_abs_bias_prev = max(metrics_tibble$abs_Bias_prev),
          
          # MCSE for Bias
          avg_MCSE_bias_Se = mean(metrics_tibble$MCSE_Bias_Se),
          avg_MCSE_bias_Sp = mean(metrics_tibble$MCSE_Bias_Sp),
          avg_MCSE_bias_prev = mean(metrics_tibble$MCSE_Bias_prev),
          
          avg_coverage_Se = mean(metrics_tibble$Coverage_Se),
          avg_coverage_Sp = mean(metrics_tibble$Coverage_Sp),
          avg_coverage_prev = mean(metrics_tibble$Coverage_prev),
          
          # CI Width (ADD THESE TOO!)
          avg_width_Se = mean(metrics_tibble$Width_Se),
          avg_width_Sp = mean(metrics_tibble$Width_Sp),
          avg_width_prev = mean(metrics_tibble$Width_prev),
          
          # Additional info
          min_ESS = result$metrics$min_ESS_gq,
          mean_ESS = mean(result$metrics$min_ESS_gq_vec, na.rm = TRUE)
        )
  
}



# ============================================================================================================
# Process All Results
# ============================================================================================================
process_all_scenarios <- function( scenario_df,
                                   output_dir,
                                   N_val,
                                   model_type_filter = NULL,
                                   target_MCSE = 0.25/100
) {
  
        # Filter scenarios if needed
        scenarios_to_process <- scenario_df
        if (!is.null(model_type_filter)) {
          scenarios_to_process <- scenarios_to_process %>% 
            filter(model_type == model_type_filter)
        }
        
        # Store all results
        all_results <- list()
        summary_table <- tibble()
        
        ## Get the true Se, Sp, prev and Corr values for each DGM (seed doesnt matter here!!)
        true_vals_list_for_each_DGM <- list()
        for (DGM_ii in 1:5) {
          true_vals_list_for_each_DGM[[DGM_ii]] <-  R_fn_simulate_binary_LC_MVP_data(seed = 123, 
                                                                                     DGM = DGM_ii)                                                     
        }
        

        for (i in 1:nrow(scenarios_to_process)) {
                
                scenario <- scenarios_to_process[i, ]
                
                cat("\n", paste(rep("=", 80), collapse = ""), "\n")
                cat(sprintf("Processing: DGM %d, %s, %s\n", 
                            scenario$DGM, scenario$model_type, scenario$prior_name))
                cat(paste(rep("=", 80), collapse = ""), "\n")
                
                # Process this scenario
                result <- process_single_scenario(
                  output_dir = output_dir,
                  N = N_val,
                  DGM_value = scenario$DGM,
                  model_type_value = scenario$model_type,
                  prior_name_value = scenario$prior_name,
                  scenario_id = scenario$global_id,
                  target_MCSE = target_MCSE,
                  true_vals_list_for_each_DGM = true_vals_list_for_each_DGM
                )
                
                # Store results
                result$scenario_info <- scenario
                all_results[[paste0("scenario_", scenario$global_id)]] <- result
                
                # Add to summary table
                summary_row <- create_summary_row(result, scenario, N_val)
                summary_table <- bind_rows(summary_table, summary_row)
          
        }
        
        return(list(
          all_results = all_results,
          summary_table = summary_table
        ))
  
}








# ============================================================================================================
R_fn_summarise_sims <- function(N, 
                                DGM_value,
                                output_dir, 
                                scenario_df,
                                n_tests = 5,
                                true_vals_list_for_each_DGM,
                                model_type_value, 
                                prior_name_value) { 
        
        scenario_df_filtered <- scenario_df %>% filter( prior_name == prior_name_value,
                                                        DGM == DGM_value,
                                                        model_type == model_type_value)
        ##
        scenario_id_val <- scenario_df_filtered$global_id ; scenario_id_val
        ##
        if (model_type_value == "LC_MVP") {
          # Create file name string
          file_name_string <- paste0(
            "_N_", N,
            "DGM_", DGM_value,
            "scenario_id_", scenario_id_val,
            "sim_id_", 1,
            "_", model_type_value,
            "_", gsub("\\.", "_", prior_name_value),
            "_forcePos_", ifelse(grepl("Trunc", prior_name_value), "TRUE", "FALSE"),
            "_mixedLKJ_", ifelse(grepl("mixed", prior_name_value), "TRUE", "FALSE"),
            "_fixZeros_FALSE"
          )
        } else { 
          file_name_string <- paste0(
            "_N_", N,
            "DGM_", DGM_value,
            "scenario_id_", scenario_id_val,
            "sim_id_", 1,
            "_", model_type_value,
            "_", gsub("\\.", "_", prior_name_value),
            "_forcePos_FALSE",
            "_fixZeros_FALSE"
          )
        }
        ##
        complete_results_list <- list()
        pct_divs <- c()
        ##
        for (i in 1:5000) {
          try({ 
            
             
                complete_results_list_i <-   readRDS(file.path(output_dir,
                                                                  model_type_value,
                                                                  paste0("seed_", i, "_", file_name_string, "_results_list.RDS")))
                print(complete_results_list_i$efficiency_info)
                pct_divs[i] <- print(complete_results_list_i$divergences$pct_divs)
                
                min_ESS_gq <- min(complete_results_list_i$tibble_gq$n_eff)
                
                if (min_ESS_gq > 200) { 
                  complete_results_list[[i]] <- complete_results_list_i
                }
                
            
          }, silent = TRUE)
        }
        ##
        metrics <- compute_simulation_metrics(complete_results_list = complete_results_list,
                                              n_tests = 5,
                                              true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)
        ##
        metrics$n_sims
        metrics$n_excluded
        ##
        metrics$min_ESS_gq
        min(metrics$min_ESS_gq_vec)
        #
        mean(metrics$min_ESS_gq_vec)
        metrics$min_ESS_gq_vec
        ##
        metrics_tibble <- create_metrics_summary_table( metrics = metrics, 
                                                        n_tests = n_tests)
        metrics_tibble %>% print(n = 100)
        ##
        MCSE_RMSE_Se_Sp_prev <- c(metrics_tibble$MCSE_RMSE_Se, 
                                  metrics_tibble$MCSE_RMSE_Sp, 
                                  metrics_tibble$MCSE_RMSE_prev)
        ##
        tables <- create_metrics_summary_table(metrics = metrics,
                                               n_tests = n_tests)
        
        
        min_sim_size_RMSE <- calc_min_sim_size_RMSE(metrics = metrics,
                                                    target_MCSE_RMSE = 0.25/100,
                                                    n_tests = 5)
        ##
        cat(BayesMVP:::colourise(text = paste("scenario_id_val = ", scenario_id_val, "\n"), fg = "red", bg = NULL))
        ##
        print(paste("min(metrics$min_ESS_gq_vec) = ", round(min(metrics$min_ESS_gq_vec))))
        print(paste("mean(metrics$min_ESS_gq_vec) = ", round(mean((metrics$min_ESS_gq_vec)))))
        ##
        max_RMSE <- max(MCSE_RMSE_Se_Sp_prev)
        cat(BayesMVP:::colourise(text = paste("max_RMSE = ", round(max_RMSE*100, 3), "\n"), fg = "red", bg = NULL))
        # print(paste("max_RMSE (for Se, Sp and prev) = ", round(max_RMSE*100, 3)))
        ##
        print(paste("n_sims = ", metrics$n_sims))
        print(paste("min_sim_size_RMSE = ", min_sim_size_RMSE))
        ##
        print(paste("# of additional sims needed = ", min_sim_size_RMSE -  metrics$n_sims))
        ##
        return(list(pct_divs = pct_divs))
  
}









 
# ============================================================================================================
make_sim_ids_chunk_list <- function(n_sims_total, 
                                    n_workers,
                                    offset
) {
        
        ## Calculate simulations per worker (handling uneven division)
        base_sims_per_worker <- floor(n_sims_total / n_workers)
        remainder <- n_sims_total %% n_workers
        
        cat(sprintf("Total sims: %d, Workers: %d\n", n_sims_total, n_workers))
        cat(sprintf("Base sims per worker: %d, Remainder: %d\n", base_sims_per_worker, remainder))
        
        ## Create chunks
        sim_ids_chunk_list <- list()
        current_start <- 1
        
        for (i in 1:n_workers) {
          
              # Give extra sim to first 'remainder' workers
              if (i <= remainder) {
                chunk_size <- base_sims_per_worker + 1
              } else {
                chunk_size <- base_sims_per_worker
              }
              
              # Create sequence for this worker
              sim_ids_chunk_list[[i]] <- (offset + current_start):(offset + current_start + chunk_size - 1)
              
              # Update start for next worker
              current_start <- current_start + chunk_size
          
        }
        
        ## Verify:
        for (i in 1:n_workers) {
              cat(sprintf("Worker %d: sims %d to %d (n=%d)\n", 
                          i, 
                          min(sim_ids_chunk_list[[i]]), 
                          max(sim_ids_chunk_list[[i]]),
                          length(sim_ids_chunk_list[[i]])))
        }
        
        ## Check we got all simulations
        total_assigned <- sum(sapply(sim_ids_chunk_list, length))
        cat(sprintf("\nTotal assigned: %d (should be %d)\n", total_assigned, n_sims_total))

        return(sim_ids_chunk_list)

}









# ============================================================================================================
create_run_matrix_for_scenarios <- function(scenario_df,
                                            selected_scenario_ids = NULL,
                                            N_sims_per_scenario = 500) {
  
        ## If no specific scenarios selected, use all in scenario_df
        if (is.null(selected_scenario_ids)) {
          selected_scenario_ids <- scenario_df$global_id
        }
        
        run_matrix <- data.frame()
        run_ii <- 0
        
        for (scenario_id in selected_scenario_ids) {
          
          ## Find the row for this scenario_id
          scenario_row <- scenario_df[scenario_df$global_id == scenario_id, ]
          
          ## Check if scenario exists
          if (nrow(scenario_row) == 0) {
            warning(paste("Scenario ID", scenario_id, "not found in scenario_df"))
            next
          }
          
          for (sim_id in 1:N_sims_per_scenario) {
                
                # run_ii <- run_ii + 1
                
                run_matrix <- rbind(run_matrix, data.frame(
                  # run_ii = run_ii,
                  scenario_id = scenario_id,
                  sim_id = sim_id,
                  DGM = scenario_row$DGM[1],  # Get from the specific row
                  model_type = scenario_row$model_type[1],  # Get from the specific row
                  prior_name = scenario_row$prior_name[1],  # Might be useful to have
                  stringsAsFactors = FALSE
                ))
                
              }
          
        }
        
        return(tibble(run_matrix))
  
}







# ============================================================================================================
compute_simulation_metrics <- function(complete_results_list,
                                       n_tests,
                                       true_vals_list_for_each_DGM

) {
  
  
  
  
        # min(complete_results_list[[1]]$tibble_gq$n_eff, na.rm = TRUE)
  
        # Filter out NULL results AND incomplete results (low ESS)
        valid_results <- complete_results_list[!sapply(complete_results_list, is.null)]
        
        # Only keep results that have credible intervals (i.e., successful runs)
        complete_results <- valid_results[sapply(valid_results, function(x) {
          !is.null(x$Se_lower_vec) && !is.null(x$Se_upper_vec) && 
            length(x$Se_lower_vec) > 0 && length(x$Se_upper_vec) > 0
        })]
  
        
        DGM <- complete_results[[1]]$DGM
  
        true_DGM_Se <-  true_vals_list_for_each_DGM[[DGM]]$DGM_info$true_Se
        true_DGM_Sp <-  true_vals_list_for_each_DGM[[DGM]]$DGM_info$true_Sp
        true_DGM_prev <-  true_vals_list_for_each_DGM[[DGM]]$DGM_info$true_prev
        ##
        true_Omega_nd <- cov2cor(true_vals_list_for_each_DGM[[DGM]]$DGM_info$Omega_nd)
        true_Omega_d  <- cov2cor(true_vals_list_for_each_DGM[[DGM]]$DGM_info$Omega_d)
        ##
        potentially_valid_results <- complete_results_list
        ##
        complete_results <- potentially_valid_results[sapply(potentially_valid_results, function(x) {
                                                            !is.null(x$tibble_gq)
        })]
        
        n_sims <- length(complete_results)
        n_sims
        ##
        n_excluded <- length(potentially_valid_results) - n_sims
        n_excluded
        
        
        # Add this debugging code to see if prevalence values are being populated:
        cat("Debugging prevalence data:\n")
        for (i in 1:min(3, n_sims)) {  # Check first 3 simulations
          result <- complete_results[[i]]
          cat(sprintf("Sim %d:\n", i))
          cat(sprintf("  prev_median_vec: %s\n", paste(result$prev_median_vec, collapse=", ")))
          cat(sprintf("  prev_lower_vec: %s\n", paste(result$prev_lower_vec, collapse=", ")))  
          cat(sprintf("  prev_upper_vec: %s\n", paste(result$prev_upper_vec, collapse=", ")))
        }
        cat(sprintf("true_DGM_prev: %s\n", paste(true_DGM_prev, collapse=", ")))
        
        
        
        # if(n_sims == 0) stop("No valid simulation results with adequate ESS found!")
        # 
        # cat(sprintf("Using %d complete results (excluded %d with low ESS)\n", 
        #             n_sims, n_excluded))
        
        
        # non_missing_index_list <- missing_index_list <- list()
        # 
        #   non_missing_index_list[[i]] <- which(count_non_missing_by_column(x[[1]]) >= 2)
        #   missing_index_list[[i]] <- which(count_non_missing_by_column(x[[1]]) < 2)
        #   
        # }
        
        # Initialize storage matrices
        coverage_Se <- coverage_Sp <- matrix(NA, n_sims, n_tests)
        interval_width_Se <- interval_width_Sp <-  matrix(NA, n_sims, n_tests)
        bias_Se <- bias_Sp <- matrix(NA, n_sims, n_tests)
        abs_bias_Se <- abs_bias_Sp <- matrix(NA, n_sims, n_tests)
        squared_error_Se <- squared_error_Sp <- matrix(NA, n_sims, n_tests)
        ##
        coverage_prev <- matrix(NA, n_sims, 1)
        interval_width_prev <-  matrix(NA, n_sims, 1)
        bias_prev <- matrix(NA, n_sims, 1)
        abs_bias_prev <- matrix(NA, n_sims, 1)
        squared_error_prev <- matrix(NA, n_sims, 1)
        ##
        Se_median_vec <- Sp_median_vec <- prev_median_vec <- c()
        Se_mean_vec   <- Sp_mean_vec   <- prev_mean_vec <- c()
        Se_lower_vec  <- Sp_lower_vec  <- prev_lower_vec <- c()
        Se_upper_vec  <- Sp_upper_vec  <- prev_upper_vec <- c()
        
        # Store point estimates for SD calculation
        point_est_Se <- point_est_Sp <- point_est_prev <- matrix(NA, n_sims, n_tests)
        
        min_ESS_gq_vec <- c()
        
        # Loop through simulations (only complete ones now)
        for (i in 1:n_sims) {
          
              result <- complete_results[[i]]
              # tibble_gq <- result$tibble_gq
              
              min_ESS_gq_vec[i] <- min(valid_results[[i]]$tibble_gq$n_eff, na.rm = TRUE)
              
              prev_median_vec <- result$prev_median_vec
              prev_mean_vec <- result$prev_mean_vec
              prev_lower_vec <- result$prev_lower_vec
              prev_upper_vec <- result$prev_upper_vec
              point_est_prev[i, 1] <- prev_median_vec
              ##
              coverage_prev[i, 1] <- (true_DGM_prev >= prev_lower_vec) & (true_DGM_prev <= prev_upper_vec)
              interval_width_prev[i, 1] <- prev_upper_vec - prev_lower_vec
              ##
              bias_prev[i, 1] <- prev_median_vec - true_DGM_prev
              abs_bias_prev[i, 1] <- abs(prev_median_vec - true_DGM_prev)
              squared_error_prev[i, 1] <- (prev_median_vec - true_DGM_prev)^2
               
              for (t in 1:n_tests) {
                
                    Se_median_vec[t] <- result$Se_median_vec[t]
                    Sp_median_vec[t] <- result$Sp_median_vec[t]
                    ##
                    Se_mean_vec[t] <- result$Se_mean_vec[t]
                    Sp_mean_vec[t] <- result$Sp_mean_vec[t]
                    ##
                    Se_lower_vec[t] <- result$Se_lower_vec[t]
                    Sp_lower_vec[t] <- result$Sp_lower_vec[t]
                    ##
                    Se_upper_vec[t] <- result$Se_upper_vec[t]
                    Sp_upper_vec[t] <- result$Sp_upper_vec[t]
                    ##
                    # Store point estimates
                    point_est_Se[i, t]   <- Se_median_vec[t]
                    point_est_Sp[i, t]   <- Sp_median_vec[t]
                    ##
                    # Check coverage (is true value in CI?)
                    coverage_Se[i, t]   <- (true_DGM_Se[t] >= Se_lower_vec[t]) & (true_DGM_Se[t] <= Se_upper_vec[t])
                    coverage_Sp[i, t]   <- (true_DGM_Sp[t] >= Sp_lower_vec[t]) & (true_DGM_Sp[t] <= Sp_upper_vec[t])
                    ##
                    # Calculate interval width
                    interval_width_Se[i, t] <- Se_upper_vec[t] - Se_lower_vec[t]
                    interval_width_Sp[i, t] <- Sp_upper_vec[t] - Sp_lower_vec[t]
                    ##
                    # Calculate bias (using median as point estimate)
                    bias_Se[i, t]   <- Se_median_vec[t] - true_DGM_Se[t]
                    bias_Sp[i, t]   <- Sp_median_vec[t] - true_DGM_Sp[t]
                    ##
                    # Calculate abs bias (using median as point estimate)
                    abs_bias_Se[i, t]   <- abs(Se_median_vec[t] - true_DGM_Se[t])
                    abs_bias_Sp[i, t]   <- abs(Sp_median_vec[t] - true_DGM_Sp[t])
                    ##
                    # Calculate squared error for RMSE
                    squared_error_Se[i, t]   <- (Se_median_vec[t] - true_DGM_Se[t])^2
                    squared_error_Sp[i, t]   <- (Sp_median_vec[t] - true_DGM_Sp[t])^2
                   
              }
          
        }
        
        min_ESS_gq <- min(min_ESS_gq_vec)
        
        # Compute summary metrics for each test
        results_by_test <- list()
        ##
        bias_Se_vec <- bias_Sp_vec <- bias_prev_vec <- c()
        abs_bias_Se_vec <- abs_bias_Sp_vec <- abs_bias_prev_vec <- c()
        MCSE_bias_Se_vec <- MCSE_bias_Sp_vec <- MCSE_bias_prev_vec <- c()
        ##
        SD_Se_vec <- SD_Sp_vec <- SD_prev_vec <- c()
        ##
        RMSE_Se_vec <- RMSE_Sp_vec <- RMSE_prev_vec <- c()
        MCSE_RMSE_Se_vec <- MCSE_RMSE_Sp_vec <- MCSE_RMSE_prev_vec <- c()
     
        for (t in 1:n_tests) {
          
                # Calculate bias metrics
                mean_bias_Se_k   <- mean(bias_Se[, t], na.rm = TRUE)
                mean_bias_Sp_k   <- mean(bias_Sp[, t], na.rm = TRUE)
                mean_bias_prev_k <- mean(bias_prev[, 1], na.rm = TRUE)
                ##
                mean_abs_bias_Se_k   <- mean(abs_bias_Se[, t], na.rm = TRUE)
                mean_abs_bias_Sp_k   <- mean(abs_bias_Sp[, t], na.rm = TRUE)
                mean_abs_bias_prev_k <- mean(abs_bias_prev[, 1], na.rm = TRUE)
                
                # Calculate SD of point estimates across simulations
                SD_Se_vec[t]   <- sd(point_est_Se[, t], na.rm = TRUE)
                SD_Sp_vec[t]   <- sd(point_est_Sp[, t], na.rm = TRUE)
                SD_prev_vec[1] <- sd(point_est_prev[, 1], na.rm = TRUE)
                
                # Store for overall calculations
                bias_Se_vec[t]   <- mean_bias_Se_k
                bias_Sp_vec[t]   <- mean_bias_Sp_k
                bias_prev_vec[1] <- mean_bias_prev_k
                ##
                abs_bias_Se_vec[t]   <- abs(mean_bias_Se_k)
                abs_bias_Sp_vec[t]   <- abs(mean_bias_Sp_k)
                abs_bias_prev_vec[1] <- abs(mean_bias_prev_k)
                
                # MCSE of bias
                MCSE_bias_Se_vec[t]   <- SD_Se_vec[t] / sqrt(n_sims)
                MCSE_bias_Sp_vec[t]   <- SD_Sp_vec[t] / sqrt(n_sims)
                MCSE_bias_prev_vec[1] <- SD_prev_vec[1] / sqrt(n_sims)
                
                # RMSE calculation
                RMSE_Se_k   <- sqrt(mean(squared_error_Se[, t], na.rm = TRUE))
                RMSE_Sp_k   <- sqrt(mean(squared_error_Sp[, t], na.rm = TRUE))
                RMSE_prev_k <- sqrt(mean(squared_error_prev[, 1], na.rm = TRUE))
                
                RMSE_Se_vec[t]   <- RMSE_Se_k
                RMSE_Sp_vec[t]   <- RMSE_Sp_k
                RMSE_prev_vec[1] <- RMSE_prev_k
                
                # MCSE of RMSE using Delta method
                var_squared_error_Se <- var(squared_error_Se[, t], na.rm = TRUE)
                var_squared_error_Sp <- var(squared_error_Sp[, t], na.rm = TRUE)
                var_squared_error_prev <- var(squared_error_prev[, 1], na.rm = TRUE)
                
                MCSE_RMSE_Se_k <- ifelse(RMSE_Se_k > 0, 
                                         sqrt(var_squared_error_Se) / (2 * sqrt(n_sims) * RMSE_Se_k),
                                         NA)
                MCSE_RMSE_Sp_k <- ifelse(RMSE_Sp_k > 0,
                                         sqrt(var_squared_error_Sp) / (2 * sqrt(n_sims) * RMSE_Sp_k),
                                         NA)
                MCSE_RMSE_prev_k <- ifelse(RMSE_prev_k > 0,
                                         sqrt(var_squared_error_prev) / (2 * sqrt(n_sims) * RMSE_prev_k),
                                         NA)
                
                MCSE_RMSE_Se_vec[t]   <- MCSE_RMSE_Se_k
                MCSE_RMSE_Sp_vec[t]   <- MCSE_RMSE_Sp_k
                MCSE_RMSE_prev_vec[1] <- MCSE_RMSE_prev_k
                
                results_by_test[[t]] <- list(
                  ## Coverage probability
                  coverage_prob_Se   = mean(coverage_Se[, t], na.rm = TRUE),
                  coverage_prob_Sp   = mean(coverage_Sp[, t], na.rm = TRUE),
                  coverage_prob_prev = mean(coverage_prev[, 1], na.rm = TRUE),
                  ##
                  ## Mean interval width
                  mean_interval_width_Se   = mean(interval_width_Se[, t], na.rm = TRUE),
                  mean_interval_width_Sp   = mean(interval_width_Sp[, t], na.rm = TRUE),
                  mean_interval_width_prev = mean(interval_width_prev[, 1], na.rm = TRUE),
                  ##
                  ## RMSE
                  RMSE_Se   = RMSE_Se_k,
                  RMSE_Sp   = RMSE_Sp_k,
                  RMSE_prev = RMSE_prev_k,
                  ##
                  ## MCSE of RMSE
                  MCSE_RMSE_Se   = MCSE_RMSE_Se_k,
                  MCSE_RMSE_Sp   = MCSE_RMSE_Sp_k,
                  MCSE_RMSE_prev = MCSE_RMSE_prev_k,
                  ##
                  ## Mean bias
                  mean_bias_Se   = mean_bias_Se_k,
                  mean_bias_Sp   = mean_bias_Sp_k,
                  mean_bias_prev = mean_bias_prev_k,
                  ##
                  ## Mean absolute bias
                  mean_abs_bias_Se   = abs(mean_bias_Se_k),
                  mean_abs_bias_Sp   = abs(mean_bias_Sp_k),
                  mean_abs_bias_prev = abs(mean_bias_prev_k),
                  ##
                  ## MCSE of bias
                  MCSE_bias_Se   = MCSE_bias_Se_vec[t],
                  MCSE_bias_Sp   = MCSE_bias_Sp_vec[t],
                  MCSE_bias_prev = MCSE_bias_prev_vec[1],
                  ##
                  ## SD
                  SD_Se   = SD_Se_vec[t],
                  SD_Sp   = SD_Sp_vec[t],
                  SD_prev = SD_prev_vec[1],
                  ##
                  Se_median   = Se_median_vec[t],
                  Sp_median   = Sp_median_vec[t],
                  prev_median = prev_median_vec[1],
                  ##
                  Se_mean   = Se_mean_vec[t],
                  Sp_mean   = Sp_mean_vec[t],
                  prev_mean = prev_mean_vec[1],
                  ##
                  Se_lower   = Se_lower_vec[t],
                  Sp_lower   = Sp_lower_vec[t],
                  prev_lower = prev_lower_vec[1],
                  ##
                  Se_upper   = Se_upper_vec[t],
                  Sp_upper   = Sp_upper_vec[t],
                  prev_upper = prev_upper_vec[1]
                )
          
        }
        
        return(list(
          by_test = results_by_test,
          ##
          min_ESS_gq = min_ESS_gq,
          min_ESS_gq_vec = min_ESS_gq_vec,
          ##
          n_sims = n_sims,
          n_excluded = n_excluded,
          ##
          bias_vectors = list(
            bias_Se_vec = bias_Se_vec,
            bias_Sp_vec = bias_Sp_vec,
            bias_prev_vec = bias_prev_vec,
            ##
            abs_bias_Se_vec = abs_bias_Se_vec,
            abs_bias_Sp_vec = abs_bias_Sp_vec,
            abs_bias_prev_vec = abs_bias_prev_vec,
            ##
            MCSE_bias_Se_vec = MCSE_bias_Se_vec,
            MCSE_bias_Sp_vec = MCSE_bias_Sp_vec,
            MCSE_bias_prev_vec = MCSE_bias_prev_vec,
            ##
            SD_Se_vec = SD_Se_vec,
            SD_Sp_vec = SD_Sp_vec,
            SD_prev_vec = SD_prev_vec,
            ##
            RMSE_Se_vec = RMSE_Se_vec,
            RMSE_Sp_vec = RMSE_Sp_vec,
            RMSE_prev_vec = RMSE_prev_vec,
            ##
            MCSE_RMSE_Se_vec = MCSE_RMSE_Se_vec,
            MCSE_RMSE_Sp_vec = MCSE_RMSE_Sp_vec,
            MCSE_RMSE_prev_vec = MCSE_RMSE_prev_vec
          )
        ))
  
}




# ============================================================================================================
calc_min_sim_size_RMSE <- function(metrics, 
                                   target_MCSE_RMSE,
                                   n_tests) {
        
        current_n_sims <- metrics$n_sims
        
        # For Se (averaged across tests)
        avg_RMSE_Se <- mean(sapply(1:n_tests, function(t) metrics$by_test[[t]]$RMSE_Se))
        avg_MCSE_Se <- mean(sapply(1:n_tests, function(t) metrics$by_test[[t]]$MCSE_RMSE_Se))
        SD_squared_errors_Se <- avg_MCSE_Se * 2 * sqrt(current_n_sims) * avg_RMSE_Se
        n_target_Se <- ceiling((SD_squared_errors_Se / (2 * target_MCSE_RMSE * avg_RMSE_Se))^2)
        
        # For Sp (averaged across tests)
        avg_RMSE_Sp <- mean(sapply(1:n_tests, function(t) metrics$by_test[[t]]$RMSE_Sp))
        avg_MCSE_Sp <- mean(sapply(1:n_tests, function(t) metrics$by_test[[t]]$MCSE_RMSE_Sp))
        SD_squared_errors_Sp <- avg_MCSE_Sp * 2 * sqrt(current_n_sims) * avg_RMSE_Sp
        n_target_Sp <- ceiling((SD_squared_errors_Sp / (2 * target_MCSE_RMSE * avg_RMSE_Sp))^2)
        
        # For prevalence (single value)
        RMSE_prev <- metrics$by_test[[1]]$RMSE_prev  # Same for all tests
        MCSE_prev <- metrics$by_test[[1]]$MCSE_RMSE_prev
        SD_squared_errors_prev <- MCSE_prev * 2 * sqrt(current_n_sims) * RMSE_prev
        n_target_prev <- ceiling((SD_squared_errors_prev / (2 * target_MCSE_RMSE * RMSE_prev))^2)
        
        # Return maximum needed across all three metrics
        return(max(c(n_target_Se, n_target_Sp, n_target_prev), na.rm = TRUE))
  
}









# ============================================================================================================
count_non_missing_by_column <- function(data, 
                                        missing_value = -1, 
                                        skip_first_col = TRUE,
                                        return_df = FALSE) {
        
        # Handle column selection
        if (skip_first_col) {
          if (ncol(data) < 2) {
            stop("Data must have at least 2 columns if skipping first column")
          }
          data_subset <- data[, -1, drop = FALSE]
          col_offset <- 1
        } else {
          data_subset <- data
          col_offset <- 0
        }
        
        # Count non-missing values
        counts <- colSums(data_subset != missing_value, na.rm = TRUE)
        
        # Return based on preference
        if (return_df) {
          result <- data.frame(
            original_col = (1:length(counts)) + col_offset,
            threshold = 1:length(counts),
            n_non_missing = as.numeric(counts),
            n_missing = nrow(data) - as.numeric(counts),
            pct_non_missing = round(100 * as.numeric(counts) / nrow(data), 1)
          )
          return(result)
        } else {
          return(as.numeric(counts))
        }
  
}
  
  
 






# ============================================================================================================
create_metrics_summary_table <- function(metrics, 
                                         n_tests
) {
          
          test_df <- do.call(rbind, lapply(1:n_tests, function(t) {
            data.frame(
              RMSE_Se = metrics$by_test[[t]]$RMSE_Se,
              RMSE_Sp = metrics$by_test[[t]]$RMSE_Sp,
              RMSE_prev = metrics$by_test[[t]]$RMSE_prev,
              ##
              MCSE_RMSE_Se =  metrics$by_test[[t]]$MCSE_RMSE_Se,
              MCSE_RMSE_Sp =  metrics$by_test[[t]]$MCSE_RMSE_Sp,
              MCSE_RMSE_prev = metrics$by_test[[t]]$MCSE_RMSE_prev,
              ##
              Bias_Se = metrics$by_test[[t]]$mean_bias_Se,
              Bias_Sp = metrics$by_test[[t]]$mean_bias_Sp,
              Bias_prev = metrics$by_test[[t]]$mean_bias_prev,
              ##
              abs_Bias_Se = metrics$by_test[[t]]$mean_abs_bias_Se,
              abs_Bias_Sp = metrics$by_test[[t]]$mean_abs_bias_Sp,
              abs_Bias_prev = metrics$by_test[[t]]$mean_abs_bias_prev,
              ##
              MCSE_Bias_Se =  metrics$by_test[[t]]$MCSE_bias_Se,
              MCSE_Bias_Sp =  metrics$by_test[[t]]$MCSE_bias_Sp,
              MCSE_Bias_prev = metrics$by_test[[t]]$MCSE_bias_prev,
              ##
              Coverage_Se =  metrics$by_test[[t]]$coverage_prob_Se * 100,
              Coverage_Sp =   metrics$by_test[[t]]$coverage_prob_Sp * 100,
              Coverage_prev = metrics$by_test[[t]]$coverage_prob_prev * 100,
              ##
              Width_Se =   metrics$by_test[[t]]$mean_interval_width_Se,
              Width_Sp =   metrics$by_test[[t]]$mean_interval_width_Sp,
              Width_prev = metrics$by_test[[t]]$mean_interval_width_prev
            )
          }))
          
          return(tibble(test_df))
  
}


 



# ============================================================================================================
# Generate Summary Report
# ============================================================================================================
generate_summary_report <- function(summary_table, 
                                    output_file = "simulation_summary_report.txt") {
  
        # sink(output_file)
        
        cat(paste(rep("=", 80), collapse = ""), "\n")
        cat("SIMULATION STUDY SUMMARY REPORT\n")
        cat("Generated:", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n")
        cat(paste(rep("=", 80), collapse = ""), "\n\n")
        
        # Overall summary
        cat("OVERALL SUMMARY\n")
        cat(paste(rep("-", 40), collapse = ""), "\n")
        cat("Total scenarios:", nrow(summary_table), "\n")
        cat("Scenarios meeting MCSE target:", sum(summary_table$mcse_met), "\n")
        cat("Average simulations per scenario:", round(mean(summary_table$n_sims)), "\n")
        cat("Total simulations run:", sum(summary_table$n_sims), "\n\n")
        
        # By model type
        for (model in unique(summary_table$model_type)) {
          cat("\n", model, "MODEL RESULTS\n")
          cat(paste(rep("-", 40), collapse = ""), "\n")
          
          model_data <- summary_table %>% filter(model_type == model)
          
          cat("Number of scenarios:", nrow(model_data), "\n")
          cat("Average RMSE (Se):", round(mean(model_data$avg_RMSE_Se), 4), "\n")
          cat("Average RMSE (Sp):", round(mean(model_data$avg_RMSE_Sp), 4), "\n")
          cat("Average Coverage (Se):", round(mean(model_data$avg_coverage_Se), 2), "%\n")
          cat("Average Coverage (Sp):", round(mean(model_data$avg_coverage_Sp), 2), "%\n")
          
          # Best performing prior for each DGM
          cat("\nBest performing priors by DGM (based on RMSE):\n")
          best_priors <- model_data %>%
            group_by(DGM) %>%
            slice_min(avg_RMSE_Se + avg_RMSE_Sp, n = 1) %>%
            select(DGM, prior_name, avg_RMSE_Se, avg_RMSE_Sp)
          
          print(as.data.frame(best_priors), row.names = FALSE)
        }
        
        # Scenarios needing more simulations
        cat("\n\nSCENARIOS REQUIRING ADDITIONAL SIMULATIONS\n")
        cat(paste(rep("-", 40), collapse = ""), "\n")
        
        needs_more <- summary_table %>%
          filter(!mcse_met) %>%
          arrange(desc(min_sims_needed - n_sims)) %>%
          select(scenario_id, DGM, model_type, prior_name, n_sims, min_sims_needed)
        
        # if (nrow(needs_more) > 0) {
          print(as.data.frame(needs_more), row.names = FALSE)
        # } else {
        #   cat("All scenarios meet MCSE target!\n")
        # }
        
        # sink()
        cat("\nReport saved to:", output_file, "\n")
  
}




# 
# # ============================================================================================================
# compute_average_bias <- function(summary_df,
#                                  true_DGM_Se,
#                                  true_DGM_Sp,
#                                  min_k,
#                                  max_k
# ) {
# 
#         # Initialize sums
#         total_bias_Se <- 0
#         total_bias_Sp <- 0
#         total_SD_Se <- 0
#         total_SD_Sp <- 0
#         count <- 0
#         ##
#         # length_vec <- max_k - min_k + 1
#         ##
#         bias_Se_vec <- c()
#         bias_Sp_vec <- c()
#         SD_Se_vec <- c()
#         SD_Sp_vec <- c()
#         MCSE_bias_Se <- c()
#         MCSE_bias_Sp <- c()
# 
#         N_sims <- nrow(summary_df)
# 
#         # summary_df[, paste0("Se_mean_", k)]
#         # Compute bias for each k and add to total
#         for (k in min_k:max_k) {
# 
#               ##
#               ## ---- Se:
#               ##
#               bias_Se_vec[t] <- abs( mean(summary_df[, paste0("Se_mean_", k)], na.rm = TRUE) - true_DGM_Se[t])
#               SD_Se_vec[t] <- sd(summary_df[, paste0("Se_mean_", k)], na.rm = TRUE)
#               MCSE_bias_Se[t] <- sqrt(SD_Se_vec[t]^2/N_sims)
#               ##
#               ## ---- Sp
#               ##
#               bias_Sp_vec[t] <- abs( mean(summary_df[, paste0("Sp_mean_", k)], na.rm = TRUE) - true_DGM_Sp[t])
#               SD_Sp_vec[t] <- sd(summary_df[, paste0("Sp_mean_", k)], na.rm = TRUE)
#               MCSE_bias_Sp[t] <- sqrt(SD_Sp_vec[t]^2/N_sims)
#               ##
# 
#         }
# 
#         # Calculate average biases
#         mean_bias_Se <- mean(bias_Se_vec, na.rm = TRUE)
#         max_bias_Se <- max(bias_Se_vec, na.rm = TRUE)
#         mean_SD_Se   <- mean(SD_Se_vec, na.rm = TRUE)
#         max_SD_Se   <- max(SD_Se_vec, na.rm = TRUE)
#         mean_MCSE_bias_Se   <- mean(MCSE_bias_Se, na.rm = TRUE)
#         max_MCSE_bias_Se   <- max(MCSE_bias_Se, na.rm = TRUE)
#         ##
#         mean_bias_Sp <- mean(bias_Sp_vec, na.rm = TRUE)
#         max_bias_Sp <- max(bias_Sp_vec, na.rm = TRUE)
#         mean_SD_Sp   <- mean(SD_Sp_vec, na.rm = TRUE)
#         max_SD_Sp   <- max(SD_Sp_vec, na.rm = TRUE)
#         mean_MCSE_bias_Sp   <- mean(MCSE_bias_Sp, na.rm = TRUE)
#         max_MCSE_bias_Sp   <- max(MCSE_bias_Sp, na.rm = TRUE)
# 
#         # Return results
#         return(list(
#           bias_Se_vec = bias_Se_vec,
#           SD_Se_vec = SD_Se_vec,
#           ##
#           bias_Sp_vec = bias_Sp_vec,
#           SD_Sp_vec = SD_Sp_vec,
#           ##
#           mean_bias_Se = mean_bias_Se,
#           max_bias_Se = max_bias_Se,
#           mean_SD_Se = mean_SD_Se,
#           max_SD_Se = max_SD_Se,
#           mean_MCSE_bias_Se = mean_MCSE_bias_Se,
#           max_MCSE_bias_Se = max_MCSE_bias_Se,
#           ##
#           mean_bias_Sp = mean_bias_Sp,
#           max_bias_Sp = max_bias_Sp,
#           mean_SD_Sp = mean_SD_Sp,
#           max_SD_Sp = max_SD_Sp,
#           mean_MCSE_bias_Sp = mean_MCSE_bias_Sp,
#           max_MCSE_bias_Sp = max_MCSE_bias_Sp,
#           ##
#           summary_df = summary_df  # Return updated summary_df with Bias values
#         ))
# 
# }
# 
# 
# 


# ============================================================================================================
# Extract Correlation Estimates from Results
# ============================================================================================================
extract_correlation_estimates <- function(run_matrix_all,
                                          N,
                                          output_dir,
                                          DGM_value,
                                          prior_name_value,
                                          max_seed_to_check = 5000,
                                          n_tests = 5
) {
  
  
  
        {
          run_matrix_filtered <- filter(run_matrix_all, 
                                        DGM == DGM_value, 
                                        prior_name == prior_name_value) %>% print(n=150)
        }
        
        ## Get the true Se, Sp, prev and Corr values for each DGM:
        true_vals_list_for_each_DGM <- list()
        for (DGM_ii in 1:5) {
          true_vals_list_for_each_DGM[[DGM_ii]] <-  R_fn_simulate_binary_LC_MVP_data(seed = 123, 
                                                                                     DGM = DGM_ii)                                                     
        }
        ##
        scenario_row <- run_matrix_filtered[1, ]  # always select the first row
        scenario_row
        ##
        scenario_id <- scenario_row$scenario_id
        DGM <- scenario_row$DGM
        model_type <- scenario_row$model_type
        prior_name <- scenario_row$prior_name
        sim_id <- scenario_row$sim_id
        ##
        output_dir <- file.path(sim_study_dir,
                                "simulation_results_3",
                                model_type)
        ##
        if (!dir.exists(output_dir)) {
          dir.create(output_dir, recursive = TRUE)
        }
        output_dir <- normalizePath(output_dir, mustWork = TRUE)
        ##
        if (model_type == "LC_MVP") {
          # Create file name string
          file_name_string <- paste0(
            "_N_", N,
            "DGM_", DGM_value,
            "scenario_id_", scenario_id,
            "sim_id_", 1,
            "_", model_type,
            "_", gsub("\\.", "_", prior_name_value),
            "_forcePos_", ifelse(grepl("Trunc", prior_name_value), "TRUE", "FALSE"),
            "_mixedLKJ_", ifelse(grepl("mixed", prior_name_value), "TRUE", "FALSE"),
            "_fixZeros_FALSE"
          )
        } else { 
          file_name_string <- paste0(
            "_N_", N,
            "DGM_", DGM_value,
            "scenario_id_", scenario_id,
            "sim_id_", 1,
            "_", model_type,
            "_", gsub("\\.", "_", prior_name_value),
            "_forcePos_FALSE",
            "_fixZeros_FALSE"
          )
        }
        ##
        ## Just load files directly by seed number
        complete_results_list <- list()
        
        for (seed in 1:max_seed_to_check) {
          file_path <- file.path(output_dir,
                                 paste0("seed_", seed, "_", 
                                        file_name_string, "_results_list.RDS"))
          try({ 
            if (file.exists(file_path)) {
              complete_results_list[[seed]] <- readRDS(file_path)
            } 
          })
        }
  
        n_sims <- length(complete_results_list)
        n_corr_pairs <- choose(n_tests, 2)  # 10 pairs for 5 tests
        
        # Initialize storage for correlations
        # Dimensions: [n_sims, n_corr_pairs, 2 groups]
        Omega_estimates <- array(NA, dim = c(n_sims, n_corr_pairs, 2))
        
        # Create index mapping for correlation pairs
        pair_indices <- t(combn(n_tests, 2))
        
        i <- 1
        
        for (i in 1:n_sims) {
          
              result <- complete_results_list[[i]]
              tibble_gq <- result$tibble_tp
              
              if (!is.null(tibble_gq)) {
                # Extract Omega values for each group and pair
                for (p in 1:n_corr_pairs) {
                  test_i <- pair_indices[p, 1]
                  test_j <- pair_indices[p, 2]
                  
                  # Group 1 (non-diseased)
                  param_name_g1 <- paste0("Omega[1,", test_i, ",", test_j, "]")
                  if (param_name_g1 %in% tibble_gq$parameter) {
                    Omega_estimates[i, p, 1] <- tibble_gq$`50%`[tibble_gq$parameter == param_name_g1]
                  }
                  
                  # Group 2 (diseased)
                  param_name_g2 <- paste0("Omega[2,", test_i, ",", test_j, "]")
                  if (param_name_g2 %in% tibble_gq$parameter) {
                    Omega_estimates[i, p, 2] <- tibble_gq$`50%`[tibble_gq$parameter == param_name_g2]
                  }
                }
              }
          
        }
        
        return(list(
          estimates = Omega_estimates,
          pair_indices = pair_indices,
          n_sims = n_sims
        ))
  
}





# ============================================================================================================
# Compute Correlation Metrics (RMSE and Bias)
# ============================================================================================================
compute_correlation_metrics <- function(Omega_estimates, 
                                        true_Omega_nd, 
                                        true_Omega_d,
                                        pair_indices) {
  
        n_sims <- dim(Omega_estimates)[1]
        n_pairs <- dim(Omega_estimates)[2]
        
        # Initialize storage
        bias_nd <- bias_d <- numeric(n_pairs)
        abs_bias_nd <- abs_bias_d <- numeric(n_pairs)
        RMSE_nd <- RMSE_d <- numeric(n_pairs)
        MCSE_bias_nd <- MCSE_bias_d <- numeric(n_pairs)
        MCSE_RMSE_nd <- MCSE_RMSE_d <- numeric(n_pairs)
        
        for (p in 1:n_pairs) {
          i <- pair_indices[p, 1]
          j <- pair_indices[p, 2]
          
          # True values
          true_val_nd <- true_Omega_nd[i, j]
          true_val_d <- true_Omega_d[i, j]
          
          # Point estimates (using median)
          est_nd <- Omega_estimates[, p, 1]
          est_d <- Omega_estimates[, p, 2]
          
          # Remove NAs
          est_nd <- est_nd[!is.na(est_nd)]
          est_d <- est_d[!is.na(est_d)]
          
          # Bias
          bias_nd[p] <- mean(est_nd) - true_val_nd
          bias_d[p] <- mean(est_d) - true_val_d
          abs_bias_nd[p] <- abs(bias_nd[p])
          abs_bias_d[p] <- abs(bias_d[p])
          
          # RMSE
          RMSE_nd[p] <- sqrt(mean((est_nd - true_val_nd)^2))
          RMSE_d[p] <- sqrt(mean((est_d - true_val_d)^2))
          
          # MCSE for bias
          SD_nd <- sd(est_nd)
          SD_d <- sd(est_d)
          MCSE_bias_nd[p] <- SD_nd / sqrt(length(est_nd))
          MCSE_bias_d[p] <- SD_d / sqrt(length(est_d))
          
          # MCSE for RMSE (Delta method)
          var_sq_error_nd <- var((est_nd - true_val_nd)^2)
          var_sq_error_d <- var((est_d - true_val_d)^2)
          
          MCSE_RMSE_nd[p] <- ifelse(RMSE_nd[p] > 0,
                                    sqrt(var_sq_error_nd) / (2 * sqrt(length(est_nd)) * RMSE_nd[p]),
                                    NA)
          MCSE_RMSE_d[p] <- ifelse(RMSE_d[p] > 0,
                                   sqrt(var_sq_error_d) / (2 * sqrt(length(est_d)) * RMSE_d[p]),
                                   NA)
        }
        
        # Create results dataframe
        results_df <- data.frame(
          test_i = pair_indices[, 1],
          test_j = pair_indices[, 2],
          pair_label = paste0("(", pair_indices[, 1], ",", pair_indices[, 2], ")"),
          # Non-diseased
          true_nd = sapply(1:n_pairs, function(p) true_Omega_nd[pair_indices[p,1], pair_indices[p,2]]),
          bias_nd = bias_nd,
          abs_bias_nd = abs_bias_nd,
          RMSE_nd = RMSE_nd,
          MCSE_bias_nd = MCSE_bias_nd,
          MCSE_RMSE_nd = MCSE_RMSE_nd,
          # Diseased
          true_d = sapply(1:n_pairs, function(p) true_Omega_d[pair_indices[p,1], pair_indices[p,2]]),
          bias_d = bias_d,
          abs_bias_d = abs_bias_d,
          RMSE_d = RMSE_d,
          MCSE_bias_d = MCSE_bias_d,
          MCSE_RMSE_d = MCSE_RMSE_d
        )
        
        return(results_df)
  
}





# ============================================================================================================
# Create Correlation Analysis Plots
# ============================================================================================================
create_correlation_plots <- function(metrics_df, 
                                     DGM_name, 
                                     model_type,
                                     prior_name,
                                     base_size = 12) {
        
        require(ggplot2)
        require(tidyr)
        require(dplyr)
        require(patchwork)
        
        # Reshape data for plotting
        plot_data <- metrics_df %>%
          pivot_longer(cols = c(bias_nd, bias_d, RMSE_nd, RMSE_d),
                       names_to = c("metric", "group"),
                       names_sep = "_",
                       values_to = "value") %>%
          mutate(group = ifelse(group == "nd", "Non-diseased", "Diseased"),
                 metric = toupper(metric))
        
        # Add true values for reference
        plot_data <- plot_data %>%
          mutate(true_value = ifelse(group == "Non-diseased", true_nd, true_d))
        
        # 1. Heatmap showing bias for all correlations
        bias_heatmap <- ggplot(plot_data %>% filter(metric == "BIAS"), 
                               aes(x = test_j, y = test_i, fill = value)) +
          geom_tile() +
          scale_fill_gradient2(low = "blue", mid = "white", high = "red", 
                               midpoint = 0, limits = c(-0.5, 0.5),
                               name = "Bias") +
          facet_wrap(~ group, ncol = 2) +
          geom_text(aes(label = sprintf("%.2f", value)), size = 3) +
          scale_x_continuous(breaks = 1:5) +
          scale_y_continuous(breaks = 1:5) +
          labs(title = paste0("Correlation Bias: ", model_type, " - ", prior_name, " (DGM ", DGM_name, ")"),
               x = "Test j", y = "Test i") +
          theme_minimal(base_size = base_size) +
          theme(axis.text = element_text(size = 10))
        
        # 2. Bar plot comparing estimated vs true correlations
        corr_comparison <- metrics_df %>%
          mutate(estimated_nd = true_nd + bias_nd,
                 estimated_d = true_d + bias_d) %>%
          select(pair_label, true_nd, estimated_nd, true_d, estimated_d) %>%
          pivot_longer(cols = -pair_label,
                       names_to = c("type", "group"),
                       names_sep = "_",
                       values_to = "correlation") %>%
          mutate(group = ifelse(group == "nd", "Non-diseased", "Diseased"),
                 type = factor(type, levels = c("true", "estimated")))
        
        comparison_plot <- ggplot(corr_comparison, 
                                  aes(x = pair_label, y = correlation, fill = type)) +
          geom_bar(stat = "identity", position = "dodge", alpha = 0.8) +
          facet_wrap(~ group, ncol = 1, scales = "free_y") +
          scale_fill_manual(values = c("true" = "gray50", "estimated" = "steelblue"),
                            name = "Type") +
          labs(title = "True vs Estimated Correlations",
               x = "Test Pair", y = "Correlation") +
          theme_minimal(base_size = base_size) +
          theme(axis.text.x = element_text(angle = 45, hjust = 1))
        
        # 3. RMSE plot
        rmse_plot <- ggplot(plot_data %>% filter(metric == "RMSE"),
                            aes(x = pair_label, y = value, color = group)) +
          geom_point(size = 3) +
          geom_line(aes(group = group), alpha = 0.5) +
          scale_color_manual(values = c("Non-diseased" = "blue", "Diseased" = "red"),
                             name = "Group") +
          labs(title = "RMSE by Correlation Pair",
               x = "Test Pair", y = "RMSE") +
          theme_minimal(base_size = base_size) +
          theme(axis.text.x = element_text(angle = 45, hjust = 1))
        
        # 4. Scatter plot: True vs Estimated with diagonal line
        scatter_data <- metrics_df %>%
          mutate(estimated_nd = true_nd + bias_nd,
                 estimated_d = true_d + bias_d) %>%
          select(pair_label, true_nd, estimated_nd, true_d, estimated_d) %>%
          pivot_longer(cols = c(true_nd, estimated_nd, true_d, estimated_d),
                       names_to = c("measure", "group"),
                       names_sep = "_",
                       values_to = "value") %>%
          pivot_wider(names_from = measure, values_from = value) %>%
          mutate(group = ifelse(group == "nd", "Non-diseased", "Diseased"))
        
        scatter_plot <- ggplot(scatter_data, aes(x = true, y = estimated)) +
          geom_abline(intercept = 0, slope = 1, linetype = "dashed", color = "gray50") +
          geom_point(aes(color = group), size = 3, alpha = 0.7) +
          scale_color_manual(values = c("Non-diseased" = "blue", "Diseased" = "red")) +
          facet_wrap(~ group) +
          labs(title = "True vs Estimated Correlations",
               x = "True Correlation", y = "Estimated Correlation") +
          theme_minimal(base_size = base_size) +
          coord_fixed()
        
        # Combine plots
        combined_plot <- (bias_heatmap | comparison_plot) / (rmse_plot | scatter_plot) +
          plot_annotation(
            title = paste0("Correlation Analysis: DGM ", DGM_name, " - ", model_type, " (", prior_name, ")"),
            theme = theme(plot.title = element_text(size = base_size * 1.2, face = "bold"))
          )
        
        return(list(
          combined = combined_plot,
          bias_heatmap = bias_heatmap,
          comparison = comparison_plot,
          rmse = rmse_plot,
          scatter = scatter_plot
        ))
  
}




# ============================================================================================================
# Wrapper function to process correlations for a scenario
# ============================================================================================================
process_correlation_analysis <- function(run_matrix_all,
                                         N,
                                         output_dir,
                                         max_seed_to_check,
                                         DGM,
                                         model_type,
                                         prior_name,
                                         n_tests
) {
  
        ## Get the true Se, Sp, prev and Corr values for each DGM:
        true_vals_list_for_each_DGM <- list()
        for (DGM_ii in 1:7) {
          true_vals_list_for_each_DGM[[DGM_ii]] <-  R_fn_simulate_binary_LC_MVP_data(seed = 123, 
                                                                                     DGM = DGM_ii)                                                     
        }
        
        # Extract true correlation matrices
        true_Omega_nd <- cov2cor(true_vals_list_for_each_DGM[[DGM]]$DGM_info$Omega_nd)
        true_Omega_d  <- cov2cor(true_vals_list_for_each_DGM[[DGM]]$DGM_info$Omega_d)
        
        print(true_Omega_d)
        
        # Extract estimates
        corr_data <- extract_correlation_estimates( run_matrix_all = run_matrix_all,
                                                    N = N,
                                                    output_dir = output_dir,
                                                    DGM_value = DGM,
                                                    prior_name_value = prior_name,
                                                    n_tests = n_tests,
                                                    max_seed_to_check = max_seed_to_check)
                                                   
                                                   
        
        # Compute metrics
        metrics <- compute_correlation_metrics(
          Omega_estimates = corr_data$estimates,
          true_Omega_nd = true_Omega_nd,
          true_Omega_d = true_Omega_d,
          pair_indices = corr_data$pair_indices
        )
        
        # Create plots
        plots <- create_correlation_plots(
          metrics_df = metrics,
          DGM_name = DGM,
          model_type = model_type,
          prior_name = prior_name
        )
        
        return(list(
          metrics = metrics,
          plots = plots,
          raw_estimates = corr_data
        ))
  
}

 



# ============================================================================================================
# Create Correlation Analysis Plots - Comparing N=300 vs N=3000
# ============================================================================================================
create_correlation_plots_by_sample_size <- function(metrics_df_300, 
                                                    metrics_df_3000,
                                                    DGM_name, 
                                                    model_type,
                                                    prior_name,
                                                    group = "diseased", # "diseased" or "non_diseased"
                                                    base_size = 12) {
  
        require(ggplot2)
        require(tidyr)
        require(dplyr)
        require(patchwork)
        
        # Select which columns to use based on group
        bias_col <- ifelse(group == "diseased", "bias_d", "bias_nd")
        rmse_col <- ifelse(group == "diseased", "RMSE_d", "RMSE_nd")
        true_col <- ifelse(group == "diseased", "true_d", "true_nd")
        group_label <- ifelse(group == "diseased", "Diseased", "Non-diseased")
        
        # Prepare data for both sample sizes
        metrics_df_300$sample_size <- "N=300"
        metrics_df_3000$sample_size <- "N=3000"
        
        # Extract bias values for heatmap
        bias_300 <- metrics_df_300[[bias_col]]
        bias_3000 <- metrics_df_3000[[bias_col]]
        
        # Create matrix format for heatmap
        create_bias_matrix <- function(bias_vec, n_tests = 5) {
          mat <- matrix(NA, n_tests, n_tests)
          idx <- 1
          for(i in 1:(n_tests-1)) {
            for(j in (i+1):n_tests) {
              mat[i,j] <- bias_vec[idx]
              mat[j,i] <- bias_vec[idx]
              idx <- idx + 1
            }
          }
          diag(mat) <- 0
          return(mat)
        }
        
        bias_mat_300 <- create_bias_matrix(bias_300)
        bias_mat_3000 <- create_bias_matrix(bias_3000)
        
        # Convert to long format for plotting
        mat_to_df <- function(mat, sample_size) {
          df <- expand.grid(test_i = 1:5, test_j = 1:5)
          df$bias <- as.vector(mat)
          df$sample_size <- sample_size
          df <- df[df$test_i < df$test_j,]  # Keep only upper triangle
          return(df)
        }
        
        plot_data <- rbind(
          mat_to_df(bias_mat_300, "N=300"),
          mat_to_df(bias_mat_3000, "N=3000")
        )
        
        # 1. Side-by-side heatmap
        bias_heatmap <- ggplot(plot_data, 
                               aes(x = test_j, y = test_i, fill = bias)) +
          geom_tile() +
          scale_fill_gradient2(low = "blue", mid = "white", high = "red", 
                               midpoint = 0, limits = c(-0.5, 0.5),
                               name = "Bias") +
          facet_wrap(~ sample_size, ncol = 2) +
          geom_text(aes(label = sprintf("%.2f", bias)), size = 3) +
          scale_x_continuous(breaks = 1:5) +
          scale_y_continuous(breaks = 1:5) +
          labs(title = paste0("Correlation Bias (", group_label, "): ", 
                              model_type, " - ", prior_name, " (DGM ", DGM_name, ")"),
               x = "Test j", y = "Test i") +
          theme_minimal(base_size = base_size) +
          theme(axis.text = element_text(size = 10))
        
        # 2. Bias comparison plot
        comparison_data <- data.frame(
          pair_label = metrics_df_300$pair_label,
          bias_300 = metrics_df_300[[bias_col]],
          bias_3000 = metrics_df_3000[[bias_col]],
          bias_change = abs(metrics_df_300[[bias_col]]) - abs(metrics_df_3000[[bias_col]])
        )
        
        comparison_plot <- comparison_data %>%
          pivot_longer(cols = c(bias_300, bias_3000), 
                       names_to = "sample_size", 
                       values_to = "bias") %>%
          mutate(sample_size = ifelse(sample_size == "bias_300", "N=300", "N=3000")) %>%
          ggplot(aes(x = pair_label, y = bias, fill = sample_size)) +
          geom_bar(stat = "identity", position = "dodge", alpha = 0.8) +
          geom_hline(yintercept = 0, linetype = "dashed", color = "gray50") +
          scale_fill_manual(values = c("N=300" = "coral", "N=3000" = "steelblue"),
                            name = "Sample Size") +
          labs(title = paste0("Bias Comparison (", group_label, ")"),
               x = "Test Pair", y = "Bias") +
          theme_minimal(base_size = base_size) +
          theme(axis.text.x = element_text(angle = 45, hjust = 1))
        
        # 3. RMSE comparison
        rmse_data <- data.frame(
          pair_label = metrics_df_300$pair_label,
          rmse_300 = metrics_df_300[[rmse_col]],
          rmse_3000 = metrics_df_3000[[rmse_col]]
        )
        
        rmse_plot <- rmse_data %>%
          pivot_longer(cols = c(rmse_300, rmse_3000), 
                       names_to = "sample_size", 
                       values_to = "rmse") %>%
          mutate(sample_size = ifelse(sample_size == "rmse_300", "N=300", "N=3000")) %>%
          ggplot(aes(x = pair_label, y = rmse, color = sample_size)) +
          geom_point(size = 3) +
          geom_line(aes(group = pair_label), alpha = 0.3, color = "gray50") +
          scale_color_manual(values = c("N=300" = "coral", "N=3000" = "steelblue"),
                             name = "Sample Size") +
          labs(title = paste0("RMSE by Sample Size (", group_label, ")"),
               x = "Test Pair", y = "RMSE") +
          theme_minimal(base_size = base_size) +
          theme(axis.text.x = element_text(angle = 45, hjust = 1))
        
        # Combine plots
        combined_plot <- bias_heatmap / (comparison_plot | rmse_plot) +
          plot_annotation(
            title = paste0("Correlation Analysis: DGM ", DGM_name, " - ", model_type, 
                           " (", prior_name, ") - ", group_label),
            theme = theme(plot.title = element_text(size = base_size * 1.2, face = "bold"))
          )
        
        return(list(
          combined = combined_plot,
          bias_heatmap = bias_heatmap,
          comparison = comparison_plot,
          rmse = rmse_plot
        ))
  
}




# ============================================================================================================
# Wrapper to process correlations for both sample sizes
# ============================================================================================================
process_correlation_analysis_both_N <- function(run_matrix_all,
                                                output_dir,
                                                max_seed_to_check,
                                                DGM,
                                                model_type,
                                                prior_name,
                                                group = "diseased",
                                                n_tests = 5) {
  
        # Get true values
        true_vals_list_for_each_DGM <- list()
        for (DGM_ii in 1:5) {
          true_vals_list_for_each_DGM[[DGM_ii]] <- R_fn_simulate_binary_LC_MVP_data(seed = 123, 
                                                                                    DGM = DGM_ii)
        }
        
        true_Omega_nd <- cov2cor(true_vals_list_for_each_DGM[[DGM]]$DGM_info$Omega_nd)
        true_Omega_d <- cov2cor(true_vals_list_for_each_DGM[[DGM]]$DGM_info$Omega_d)
        
        # Process N=300
        corr_data_300 <- extract_correlation_estimates(
          run_matrix_all = run_matrix_all,
          N = 300,
          output_dir = output_dir,
          DGM_value = DGM,
          prior_name_value = prior_name,
          max_seed_to_check = max_seed_to_check,
          n_tests = n_tests
        )
        
        metrics_300 <- compute_correlation_metrics(
          Omega_estimates = corr_data_300$estimates,
          true_Omega_nd = true_Omega_nd,
          true_Omega_d = true_Omega_d,
          pair_indices = corr_data_300$pair_indices
        )
        
        # Process N=3000
        corr_data_3000 <- extract_correlation_estimates(
          run_matrix_all = run_matrix_all,
          N = 3000,
          output_dir = output_dir,
          DGM_value = DGM,
          prior_name_value = prior_name,
          max_seed_to_check = max_seed_to_check,
          n_tests = n_tests
        )
        
        metrics_3000 <- compute_correlation_metrics(
          Omega_estimates = corr_data_3000$estimates,
          true_Omega_nd = true_Omega_nd,
          true_Omega_d = true_Omega_d,
          pair_indices = corr_data_3000$pair_indices
        )
        
        # Create plots
        plots <- create_correlation_plots_by_sample_size(
          metrics_df_300 = metrics_300,
          metrics_df_3000 = metrics_3000,
          DGM_name = DGM,
          model_type = model_type,
          prior_name = prior_name,
          group = group
        )
        
        return(list(
          metrics_300 = metrics_300,
          metrics_3000 = metrics_3000,
          plots = plots
        ))
  
}





# ============================================================================================================
# Create correlation summary table for manuscript (with MCSE)
# ============================================================================================================
# ============================================================================================================
# Create correlation summary table for manuscript (with MCSE)
# ============================================================================================================
create_correlation_summary_table <- function(corr_analysis_list, 
                                             DGM,
                                             N,
                                             group = "diseased") {
  
  # Determine which metrics to use based on N
  if(N == 300) {
    metrics_name <- "metrics_300"
  } else {
    metrics_name <- "metrics_3000"
  }
  
  # Determine which columns based on group
  if(group == "diseased") {
    bias_col <- "bias_d"
    rmse_col <- "RMSE_d"
    mcse_rmse_col <- "MCSE_RMSE_d"
    mcse_bias_col <- "MCSE_bias_d"
  } else {
    bias_col <- "bias_nd"
    rmse_col <- "RMSE_nd"
    mcse_rmse_col <- "MCSE_RMSE_nd"
    mcse_bias_col <- "MCSE_bias_nd"
  }
  
  # Extract data for this DGM
  dgm_data <- corr_analysis_list[[paste0("DGM_", DGM)]]
  
  # Initialize results
  summary_list <- list()
  
  for(prior_name in names(dgm_data)) {
    prior_clean <- gsub("prior_", "", prior_name)
    metrics <- dgm_data[[prior_name]][[metrics_name]]
    
    # Test-1 pairs (correlations involving test 1)
    test1_pairs <- which(metrics$test_i == 1 | metrics$test_j == 1)
    test1_abs_bias <- sum(abs(metrics[[bias_col]][test1_pairs]))
    test1_bias_sum <- sum(metrics[[bias_col]][test1_pairs])
    test1_rmse <- sum(metrics[[rmse_col]][test1_pairs])
    test1_mean_rmse <- mean(metrics[[rmse_col]][test1_pairs])
    test1_mean_mcse_rmse <- mean(metrics[[mcse_rmse_col]][test1_pairs])
    test1_range <- range(metrics[[bias_col]][test1_pairs])
    
    # Tests 2-5 pairs (correlations not involving test 1)
    test25_pairs <- which(metrics$test_i != 1 & metrics$test_j != 1)
    test25_abs_bias <- sum(abs(metrics[[bias_col]][test25_pairs]))
    test25_bias_sum <- sum(metrics[[bias_col]][test25_pairs])
    test25_rmse <- sum(metrics[[rmse_col]][test25_pairs])
    test25_mean_rmse <- mean(metrics[[rmse_col]][test25_pairs])
    test25_mean_mcse_rmse <- mean(metrics[[mcse_rmse_col]][test25_pairs])
    test25_range <- range(metrics[[bias_col]][test25_pairs])
    
    # Total metrics
    total_abs_bias <- sum(abs(metrics[[bias_col]]))
    total_bias_sum <- sum(metrics[[bias_col]])
    bias_range <- range(metrics[[bias_col]])
    total_rmse <- sum(metrics[[rmse_col]])
    mean_rmse <- mean(metrics[[rmse_col]])
    mean_mcse_rmse <- mean(metrics[[mcse_rmse_col]])
    max_mcse_rmse <- max(metrics[[mcse_rmse_col]])
    
    summary_list[[prior_clean]] <- tibble(
      DGM = DGM,
      N = N,
      prior_name = prior_clean,
      # Total metrics
      total_abs_bias = round(total_abs_bias, 3),
      total_bias_sum = sprintf("%.2f", total_bias_sum),
      bias_range = sprintf("(%.2f, %.2f)", bias_range[1], bias_range[2]),
      total_rmse = round(total_rmse, 3),
      mean_rmse = round(mean_rmse, 3),
      mean_mcse_rmse = round(mean_mcse_rmse, 4),
      max_mcse_rmse = round(max_mcse_rmse, 4),
      # Test-1 pairs
      test1_abs_bias = round(test1_abs_bias, 3),
      test1_bias_sum = sprintf("%.2f", test1_bias_sum),
      test1_range = sprintf("(%.2f, %.2f)", test1_range[1], test1_range[2]),
      test1_rmse = round(test1_rmse, 3),
      test1_mean_rmse = round(test1_mean_rmse, 3),
      test1_mean_mcse_rmse = round(test1_mean_mcse_rmse, 4),
      # Tests 2-5 pairs
      test25_abs_bias = round(test25_abs_bias, 3),
      test25_bias_sum = sprintf("%.2f", test25_bias_sum),
      test25_range = sprintf("(%.2f, %.2f)", test25_range[1], test25_range[2]),
      test25_rmse = round(test25_rmse, 3),
      test25_mean_rmse = round(test25_mean_rmse, 3),
      test25_mean_mcse_rmse = round(test25_mean_mcse_rmse, 4)
    )
  }
  
  # Combine into tibble
  bind_rows(summary_list)
  
}


# Function to create LaTeX table entries for correlation RMSE
create_corr_rmse_table_entries <- function(corr_analysis_list, 
                                           DGM_vec, 
                                           N_vec) {
  
  results <- list()
  
  for(DGM in DGM_vec) {
    for(N in N_vec) {
      
      # Determine which metrics to use
      metrics_name <- paste0("metrics_", N)
      
      dgm_data <- corr_analysis_list[[paste0("DGM_", DGM)]]
      
      for(prior_name in names(dgm_data)) {
        prior_clean <- gsub("prior_", "", prior_name)
        metrics <- dgm_data[[prior_name]][[metrics_name]]
        
        # Test-1 pairs
        test1_pairs <- which(metrics$test_i == 1 | metrics$test_j == 1)
        test1_rmse_sum <- sum(metrics$RMSE_d[test1_pairs])
        test1_rmse_range <- range(metrics$RMSE_d[test1_pairs])
        
        # Tests 2-5 pairs  
        test25_pairs <- which(metrics$test_i != 1 & metrics$test_j != 1)
        test25_rmse_sum <- sum(metrics$RMSE_d[test25_pairs])
        test25_rmse_range <- range(metrics$RMSE_d[test25_pairs])
        
        # Total
        total_rmse_sum <- sum(metrics$RMSE_d)
        total_rmse_range <- range(metrics$RMSE_d)
        
        # Format for LaTeX - CHANGED %.3f to %.2f
        cat(sprintf("%d & %d & %s & \\makecell[l]{%.2f/ \\\\ (%.2f, %.2f)} & \n",
                    DGM, N, prior_clean, 
                    total_rmse_sum, total_rmse_range[1], total_rmse_range[2]))
        cat(sprintf("                              \\makecell[l]{%.2f/ \\\\ (%.2f, %.2f)} & \n",
                    test1_rmse_sum, test1_rmse_range[1], test1_rmse_range[2]))
        cat(sprintf("                              \\makecell[l]{%.2f/ \\\\ (%.2f, %.2f)} \\\\\n",
                    test25_rmse_sum, test25_rmse_range[1], test25_rmse_range[2]))
      }
      if(N == 300) cat("%%%%\n\\midrule\n%%%%\n")
    }
    if(DGM != tail(DGM_vec, 1)) cat("%%%%\n\\midrule\n\\midrule\n%%%%\n")
  }
  
}




