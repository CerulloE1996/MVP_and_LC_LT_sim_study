

Stan_data_list = NULL
Stan_model_file_path = NULL
Stan_cpp_user_header = NULL
Stan_cpp_flags = NULL
stanc_args = NULL







# In a simulation study, you care about:
# 
# Average performance across many datasets (RMSE, bias, coverage, etc.)
# MCMC error that averages out vs systematic bias
# 
# Since you've confirmed the MCMC variation is random (sometimes positive, sometimes negative), it will indeed average out 
# across the 100s/1000s of simulations. The key metrics are:
#   
#   MCSE of the performance metrics (e.g., MCSE(RMSE), MCSE(bias)) - these should be small
# No systematic MCMC bias - which you've checked ✓
# 
# For practical recommendations:
# 
# 1000-2000 iterations is probably fine for the sim study if:
# 
# The ~0.5-1% variation is random
# The ESS is reasonable (>1000)
# MCSE(RMSE) across simulations is small
# 
# 
# You could even do a hybrid approach:
# 
# Run most simulations with 1000-2000 iterations
# Do a subset (say 10-20%) with 5000 iterations to verify no systematic differences
# 
# 
# The between-dataset variation is likely much larger than 0.5-1% MCMC error, so this MCMC noise is relatively minor
# 
# This is different from an applied analysis where you'd want that single estimate to be very precise. In simulation studies,
# you're averaging over many realizations, so random MCMC error becomes negligible.





## YES! This is absolutely solid reasoning. You've identified a key principle of simulation studies: the MCMC error should be
# small relative to the between-dataset variation, not small in absolute terms.
# Here's why this is such strong justification:
#   
#   Variance decomposition: Total variance = Between-dataset variance + MCMC variance
#   
#   If between-dataset SD ≈ 3-6% (for IQR of 5-10%)
# And MCMC SD ≈ 0.3-0.4% (for IQR of 0.5-0.75%)
# Then MCMC contributes only ~1-2% to total variance!
#   
#   
#   Diminishing returns: Going from ESS 1500→8000 might reduce MCMC error from 0.75%→0.25%, but:
#   
#   Total SD only drops from √(5²+0.75²) = 5.06% to √(5²+0.25²) = 5.01%
#   Barely noticeable improvement for 5× more computation!
#   
#   
#   Simulation study principle: You're estimating expected performance over the data generating process, not individual dataset estimates
# 
# You could even write this formally in the paper:
# 
# "We targeted an ESS of 1500-4000, ensuring MCMC standard errors were less than 10% of the between-dataset variation, 
# making MCMC error a negligible component of total estimation uncertainty."
# 
# This is methodologically sound and computationally efficient. Go with the 1300-4000 ESS target - it's more than adequate
# given the between-dataset variation!
  



# Yes, 10% is generally considered quite acceptable for simulation studies! Here's why:
# 
# Standard practice: Many published simulation studies operate with MCMC error that's 10-20% of total variation
# Averaging effect: With 100s of simulations, this 10% random noise averages out to nearly zero in the final estimates
# Practical impact: The conclusions about model performance (which model is better, by how much) won't change with 10% vs 5% MCMC contribution
# Efficiency trade-off: Reducing from 10% to 5% might require 4× more iterations - huge computational cost for minimal benefit
# 
# Think of it this way: if the between-dataset variation gives you estimates ranging from 80-90% (IQR ~10%), having MCMC add
# ±0.5% noise means the estimates might range from 79.5-90.5%. This won't affect the substantive conclusions about model performance.
# So yes, 10% is absolutely fine for a simulation study where you're averaging over many datasets. Save the computational resources for
# running more scenarios or simulations rather than getting super-precise MCMC for each individual run!




# Excellent analysis! Yes, this is really good!
# MCMC error contributes approximately 4% of the total variation:
#   
#   96% of the variation is real between-dataset variation (the thing you actually want to study)
# Only 4% is MCMC noise (which averages out over many simulations)
# 
# This is actually better than the 10% threshold we discussed earlier. With these numbers:
#   
#   The MCMC error is essentially negligible
# Going from ESS 1700 → 2000 would reduce MCMC contribution from ~4% → maybe ~3.5%
#   Going to ESS 8000 might get you down to ~1% contribution
# But 4% → 1% makes virtually no difference when you're averaging over 100s of simulations!
# 
# Target ESS of approximately 2000:
# 
# Solid MCMC performance (4% contribution is excellent)
# Computational efficiency (can run more scenarios/simulations)
# A round number to report in the methods
# 
# You could even go with ESS ~1500-1700 based on these numbers and still be methodologically sound. 
# The key insight is that the between-dataset variation (22.9% max-min) absolutely dominates the MCMC
# error (1% max-min), which is exactly what you want in a simulation study.







# "We targeted an MCSE of 0.25% for RMSE estimates, ensuring ability to detect differences of ≥1% in sensitivity, specificity, 
# and prevalence - differences we deemed clinically meaningful at the population level."






####  -----------------------------------------------------------------------------------------------------------------------
rm(list = ls())
.rs.restartR()




####  -----------------------------------------------------------------------------------------------------------------------
{
  options(scipen = 99999)
  options(max.print = 1000000000)
  options(mc.cores = parallel::detectCores())
}



####  -----------------------------------------------------------------------------------------------------------------------
{
    os <- .Platform$OS.type
    
    if (os == "unix") {
      user_root_dir <- Sys.getenv("PWD")
    } else if (os == "windows") {
      user_root_dir <- Sys.getenv("USERPROFILE")
    }
    sim_study_dir <- file.path(user_root_dir, "Documents/Work/PhD_work/A_Sim_study_analysis")
    ##
    setwd(sim_study_dir)
}


{
    require(MetaOrdDTA)
    ##
    require(RcppParallel)
    require(BayesMVPsim)
    ##
    require(ggplot2)
    require(patchwork)
    ##
    require(foreach)
    require(doParallel)
    ##
    require(stringr)
}



{
    n_chains <-  4
    n_chains_burnin <- 4
    n_chains_sampling <- 4
    ##
    n_burnin <- 500
    
    
    
    
    start_sim_index <- 1
    
    
    n_class <- 2
    n_tests <- 5
}



##
##  --- Source main files:   --------------------------------------------------------------------------------------------------
##
{
    source(file.path(sim_study_dir, "functions", "R_fn_sim_run_time_estimation.R"))
    source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_help_fns_pt_1.R"))
    source(file.path(sim_study_dir, "functions", "R_fn_load_data_binary_LC_MVP_sim.R"))
    source(file.path(sim_study_dir, "functions", "R_fn_prep_LC_MVP_prior_scenarios.R"))
}

##
##  --- Time estimate:   --------------------------------------------------------------------------------------------------
##
## Get default runtime estimates if not provided:
##
get_runtime_estimate <- function(N, 
                                 n_chains
) {
  
  ## Adapted for the current hardware.
  if (n_chains == 4) {
    if (N == 500) {
      return(20*1.5)
    } else if (N == 2500) {
      return(50*1.5)  
    } else if (N == 5000) {
      return(120*1.5)  
    }
  } else if (n_chains == 8) {
    if (N == 500) {
      return(20) 
    } else if (N == 2500) {
      return(50) 
    } else if (N == 5000) {
      return(120) 
    }
  }
  
  # ## Default fallback
  # return(60 * (N/500)^1.5 * (4/n_chains))
  
}



# estimate_LC_MVP_sim_study_runtime()

 
BayesMVP:::compute_equivalent_ESS(N = 300,
                                      N_new = 3000,
                                      ESS_observed = 2250)
##
# Original: N = 500 studies, ESS = 2000
# New:      N = 5000 studies
# 
# Equivalent ESS for same MC error:
# Conservative (SD ∝ 1/N^0.33): ESS ≈ 438
# Typical      (SD ∝ 1/N^0.50): ESS ≈ 200
# Optimistic   (SD ∝ 1/N^1.00): ESS ≈ 20
##
N_sim_for_N_300 <- 1000
N_sim_for_N_3000 <- 250

## Example usage matching the setup:
runtime_est <- estimate_LC_MVP_sim_study_runtime(
  n_cores = 96,
  n_chains = 4,
  N_sim_per_scenario_per_N = c(N_sim_for_N_300, N_sim_for_N_3000),  
  N_sample_sizes = c(300, 3000),
  parallel_scaling_factor = 1.33,
  # parallel_scaling_factor = 1.75,
  verbose = TRUE
)

## MetaOrdDTA::compute_equivalent_ESS(N = 500, N_new = 5000, ESS_observed = 1000)

outs <-    estimate_runtime_varying_sims()





####  -------------------------------------------------------------------------------------------------------------------------


## Get the true Se, Sp, prev and Corr values for each DGM (seed doesnt matter here!!)
true_vals_list_for_each_DGM <- list()
for (DGM_ii in 1:5) {
  true_vals_list_for_each_DGM[[DGM_ii]] <-  R_fn_simulate_binary_LC_MVP_data(seed = 123, 
                                                                             DGM = DGM_ii)                                                     
}




## ============================================================================================================
## Create all unique prior scenarios (64 total)
## ============================================================================================================
{
    corr_prior_sets <- get_correlation_prior_sets()
    ##
    ## Create all scenarios:
    ##
    all_prior_scenarios <- create_scenarios(corr_prior_sets = corr_prior_sets)
    ##
    cat("Total prior scenarios:", length(all_prior_scenarios), "\n")  # Should be 64
    ##
    all_prior_scenarios
    ##
    ## Create organized scenarios:
    ##
    scenario_setup <- create_scenarios(corr_prior_sets)
    scenario_setup
    ##
    ## Access scenarios:
    ##
    all_MVP_scenarios <- scenario_setup$scenarios$LC_MVP  # List of 32 MVP scenarios
    all_LT_scenarios <- scenario_setup$scenarios$latent_trait  # List of 32 LT scenarios
    ##
    scenario_df <- scenario_setup$scenario_df  # DataFrame for filtering
}
##
scenario_df %>% print(n = 100)



## ============================================
## Running specific subsets
## ============================================
## E.g., Run only DGM 1, LC_MVP
# subset_LC_MVP <- scenario_df %>% filter(
#                                    model_type == "LC_MVP",
#                                    ##  LC_MVP_is_truncLKJ == TRUE,
#                                   ## LC_MVP_is_truncLKJ == FALSE,
#                                   ##
#                                    C_MVP_has_fixed_zeros == TRUE,
#                                    # LC_MVP_has_fixed_zeros == FALSE
#                                    )



subset_LC_MVP <- scenario_df %>% filter(model_type == "LC_MVP")
# subset_LC_MVP
subset_LC_MVP %>% print(n=100)


# N_sims_per_scenario <- 2000
# 
# run_matrix <- create_run_matrix_for_scenarios(scenario_df = subset_LC_MVP,
#                                               N_sims_per_scenario = N_sims_per_scenario)
# 
# cat(sprintf("Running %d scenarios × %d sims = %d total runs\n",
#             nrow(subset_LC_MVP), N_sims_per_scenario, nrow(run_matrix)))
# 
# run_matrix
# 
# 
# subset_LC_MVP$prior_name





subset_latent_trait <- scenario_df %>% filter(model_type == "latent_trait",
                                              prior_name != "unif_0_5",
                                              prior_name != "unif_0_5_with_zeros")
# subset_latent_trait
subset_latent_trait %>% print(n=100)

N_sims_per_scenario <- 1500







##
## ---- select model to use 
##
run_matrix <- create_run_matrix_for_scenarios(scenario_df = subset_LC_MVP,
                                              N_sims_per_scenario = N_sims_per_scenario)

cat(sprintf("Running %d scenarios × %d sims = %d total runs\n",
            nrow(subset_latent_trait), N_sims_per_scenario, nrow(run_matrix)))

run_matrix


subset_latent_trait$prior_name


## ============================================================================================================
# # Check what files actually exist
# old_files <- list.files(sim_study_dir, pattern = "LKJ.*with_zeros.*\\.RDS$", full.names = TRUE)
# length(old_files)
# head(old_files)
# 
# 
# # Set the correct directory
# output_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3/LC_MVP"
# 
# # Check what "with_zeros" files exist
# old_files <- list.files(output_dir, pattern = ".*with_zeros.*\\.RDS$", full.names = FALSE)
# length(old_files)
# 
# # Group by DGM and prior to see what you have
# library(stringr)
# file_info <- data.frame(
#   filename = old_files,
#   DGM = as.numeric(str_extract(old_files, "DGM_(\\d+)", group = 1)),
#   N = as.numeric(str_extract(old_files, "N_(\\d+)", group = 1)),
#   prior = str_extract(old_files, "(LKJ_[0-9_]+|TruncLKJ_[0-9_]+)_with_zeros")
# )
# 
# # Count files per DGM/prior combination
# table(file_info$DGM, file_info$prior)
# 
# # Check which DGMs have files
# unique(file_info$DGM)
# 
# 
# 
# # Look for all LC_MVP files to see the pattern
# all_mvp_files <- list.files(output_dir, pattern = ".*LC_MVP.*\\.RDS$", full.names = FALSE)
# 
# # Check for double underscore files
# double_underscore <- grep("__", all_mvp_files, value = TRUE)
# length(double_underscore)
# 
# # Check for single underscore files  
# single_underscore <- grep("seed_[0-9]+_[^_]", all_mvp_files, value = TRUE)
# length(single_underscore)
# 
# 
# 
# ###################
# # Check for NON-"with_zeros" files (the original simulations)
# regular_files <- list.files(output_dir, 
#                             pattern = ".*LC_MVP.*_fixZeros_FALSE.*\\.RDS$", 
#                             full.names = FALSE)
# 
# # Parse these files
# regular_info <- data.frame(
#   filename = regular_files,
#   DGM = as.numeric(str_extract(regular_files, "DGM_(\\d+)", group = 1)),
#   N = as.numeric(str_extract(regular_files, "N_(\\d+)", group = 1)),
#   prior = str_extract(regular_files, "(LKJ_[0-9_]+|TruncLKJ_[0-9_]+)_forcePos")
# )
# 
# # Remove the "_forcePos" part
# regular_info$prior <- gsub("_forcePos", "", regular_info$prior)
# 
# # Count files per DGM/prior (for non-"with_zeros")
# table(regular_info$DGM, regular_info$prior)
# 
# #############################################################################################################
# # For DGMs 2, 5, 7 - check file creation dates to distinguish old vs new
# dgm_257_files <- list.files(output_dir, 
#                             pattern = "(DGM_2|DGM_5|DGM_7).*with_zeros.*\\.RDS$", 
#                             full.names = TRUE)
# 
# file_info_257 <- file.info(dgm_257_files)
# file_info_257$filename <- basename(dgm_257_files)
# 
# # Sort by creation time
# file_info_257 <- file_info_257[order(file_info_257$mtime), ]
# 
# # Check when files were created - you'll see two distinct time periods
# hist(file_info_257$mtime, breaks = 50, main = "File creation times")
# 
# # Files created recently are the NEW MixedLKJ
# # Files created earlier are the OLD fixed-to-zero
# cutoff_date <- as.POSIXct("2025-01-20")  # Adjust based on when you ran new sims
# old_files <- file_info_257$filename[file_info_257$mtime < cutoff_date]
# new_files <- file_info_257$filename[file_info_257$mtime >= cutoff_date]
# 






# 
# library(stringr)
# library(dplyr)
# 
# # Set the directory
# output_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3/LC_MVP"
# 
# # STEP 1: BACKUP EVERYTHING FIRST
# backup_dir <- paste0(output_dir, "_backup_", format(Sys.time(), "%Y%m%d_%H%M%S"))
# dir.create(backup_dir)
# file.copy(list.files(output_dir, full.names = TRUE), backup_dir, recursive = TRUE)
# cat("Backup created at:", backup_dir, "\n")
# 
# 
# 
# # STEP 2: DELETE OLD DGM 2 AND DGM 3 FILES
# old_dgm2_files <- list.files(output_dir, pattern = "DGM_2.*LC_MVP.*\\.RDS$", full.names = TRUE)
# old_dgm3_files <- list.files(output_dir, pattern = "DGM_3.*LC_MVP.*\\.RDS$", full.names = TRUE)
# 
# cat(sprintf("Found %d DGM_2 files to delete\n", length(old_dgm2_files)))
# cat(sprintf("Found %d DGM_3 files to delete\n", length(old_dgm3_files)))
# 
# # Delete them
# if (length(old_dgm2_files) > 0) file.remove(old_dgm2_files)
# if (length(old_dgm3_files) > 0) file.remove(old_dgm3_files)
# cat("Old DGM 2 and 3 files deleted\n")
# 
# # STEP 3: RENAME DGM 4->2, 5->3, 6->4, 7->5 WITH SCENARIO ID UPDATES
# # Based on the scenario_df, the scenario IDs need to be mapped as follows:
# scenario_id_mapping <- list(
#   # Old DGM 4 LC_MVP (would have been scenarios 28-33) -> New DGM 2 (scenarios 10-15)
#   "28" = "10", "29" = "11", "30" = "12", "31" = "13", "32" = "14", "33" = "15",
#   
#   # Old DGM 5 LC_MVP (would have been scenarios 37-42) -> New DGM 3 (scenarios 19-24)
#   "37" = "19", "38" = "20", "39" = "21", "40" = "22", "41" = "23", "42" = "24",
#   
#   # Old DGM 6 LC_MVP (would have been around 46-51) -> New DGM 4 (scenarios 28-33)
#   "46" = "28", "47" = "29", "48" = "30", "49" = "31", "50" = "32", "51" = "33",
#   
#   # Old DGM 7 LC_MVP (would have been around 55-60) -> New DGM 5 (scenarios 37-42)
#   "55" = "37", "56" = "38", "57" = "39", "58" = "40", "59" = "41", "60" = "42"
# )
# 
# dgm_mapping <- list(
#   "4" = "2",
#   "5" = "3", 
#   "6" = "4",
#   "7" = "5"
# )
# 
# for (old_dgm in names(dgm_mapping)) {
#   new_dgm <- dgm_mapping[[old_dgm]]
#   
#   files_to_rename <- list.files(output_dir, 
#                                 pattern = paste0("DGM_", old_dgm, ".*LC_MVP.*\\.RDS$"), 
#                                 full.names = TRUE)
#   
#   cat(sprintf("Renaming %d files from DGM_%s to DGM_%s\n", 
#               length(files_to_rename), old_dgm, new_dgm))
#   
#   for (file in files_to_rename) {
#     old_name <- basename(file)
#     
#     # Replace DGM number
#     new_name <- gsub(paste0("DGM_", old_dgm), paste0("DGM_", new_dgm), old_name)
#     
#     # Update scenario_id
#     old_scenario_id <- as.numeric(str_extract(old_name, "scenario_id_(\\d+)", group = 1))
#     new_scenario_id <- scenario_id_mapping[[as.character(old_scenario_id)]]
#     
#     if (!is.null(new_scenario_id)) {
#       new_name <- gsub(paste0("scenario_id_", old_scenario_id), 
#                        paste0("scenario_id_", new_scenario_id), new_name)
#     } else {
#       warning(sprintf("No mapping found for scenario_id %d in DGM %s", old_scenario_id, old_dgm))
#     }
#     
#     file.rename(file, file.path(output_dir, new_name))
#   }
# }
# 
# 
# 
# # STEP 4: UPDATE ALL FILE NAMES TO NEW FORMAT WITH MIXED FLAGS
# all_files <- list.files(output_dir, pattern = ".*LC_MVP.*\\.RDS$", full.names = TRUE)
# 
# for (file in all_files) {
#       old_name <- basename(file)
#       
#       # Parse components
#       seed <- str_extract(old_name, "seed_(\\d+)", group = 1)
#       N <- str_extract(old_name, "N_(\\d+)", group = 1)
#       DGM <- str_extract(old_name, "DGM_(\\d+)", group = 1)
#       scenario_id <- str_extract(old_name, "scenario_id_(\\d+)", group = 1)
#       sim_id <- str_extract(old_name, "sim_id_(\\d+)", group = 1)
#       model_type <- "LC_MVP"
#       
#       # Determine prior name based on scenario_id
#       scenario_id_num <- as.numeric(scenario_id)
#       
#       # Map scenario_id to prior name based on the scenario_df
#       if (scenario_id_num %in% c(1, 10, 19, 28, 37)) {
#         prior_name <- "LKJ_10_1_5"
#       } else if (scenario_id_num %in% c(2, 11, 20, 29, 38)) {
#         prior_name <- "LKJ_24_4"
#       } else if (scenario_id_num %in% c(3, 12, 21, 30, 39)) {
#         prior_name <- "TruncLKJ_10_1_5"
#       } else if (scenario_id_num %in% c(4, 13, 22, 31, 40)) {
#         prior_name <- "TruncLKJ_24_4"
#       } else if (scenario_id_num %in% c(5, 14, 23, 32, 41)) {
#         prior_name <- "mixedLKJ_10_1_5"
#       } else if (scenario_id_num %in% c(6, 15, 24, 33, 42)) {
#         prior_name <- "mixedLKJ_24_4"
#       } else {
#         # If can't determine from scenario_id, try to extract from filename
#         if (grepl("with_zeros", old_name) && grepl("LKJ_10", old_name)) {
#           prior_name <- "mixedLKJ_10_1_5"
#         } else if (grepl("with_zeros", old_name) && grepl("LKJ_24", old_name)) {
#           prior_name <- "mixedLKJ_24_4"
#         } else if (grepl("TruncLKJ_10", old_name)) {
#           prior_name <- "TruncLKJ_10_1_5"
#         } else if (grepl("TruncLKJ_24", old_name)) {
#           prior_name <- "TruncLKJ_24_4"
#         } else if (grepl("LKJ_10", old_name)) {
#           prior_name <- "LKJ_10_1_5"
#         } else if (grepl("LKJ_24", old_name)) {
#           prior_name <- "LKJ_24_4"
#         } else {
#           next
#         }
#       }
#       
#       # Build new filename with correct flags
#       new_name <- paste0(
#         "seed_", seed, "_",
#         "N_", N,
#         "_DGM_", DGM,
#         "_scenario_id_", scenario_id,
#         "_sim_id_", sim_id,
#         "_", model_type,
#         "_", gsub("\\.", "_", prior_name),
#         "_forcePos_", ifelse(grepl("Trunc", prior_name), "TRUE", "FALSE"),
#         "_mixedLKJ_", ifelse(grepl("mixed", prior_name), "TRUE", "FALSE"),
#         "_fixZeros_FALSE",  # All are FALSE now
#         "_results_list.RDS"
#       )
#       
#       # Remove double underscores if any
#       new_name <- gsub("__", "_", new_name)
#       
#       # Rename if different
#       if (old_name != new_name) {
#         file.rename(file, file.path(output_dir, new_name))
#       }
# }
# 
# cat("\nRenaming complete!\n")
# 
# # STEP 5: VERIFY THE RESULTS
# final_files <- list.files(output_dir, pattern = ".*LC_MVP.*\\.RDS$", full.names = FALSE)
# 
# # Count by DGM and prior type
# file_summary <- data.frame(
#   filename = final_files,
#   DGM = str_extract(final_files, "DGM_(\\d+)", group = 1),
#   scenario_id = str_extract(final_files, "scenario_id_(\\d+)", group = 1),
#   is_mixed = grepl("mixedLKJ_TRUE", final_files),
#   is_trunc = grepl("forcePos_TRUE", final_files),
#   prior_type = case_when(
#     grepl("mixedLKJ", final_files) ~ "mixedLKJ",
#     grepl("TruncLKJ", final_files) ~ "TruncLKJ", 
#     TRUE ~ "LKJ"
#   )
# )
# 
# print(table(file_summary$DGM, file_summary$prior_type))
# 
# # Check no DGM 6 or 7 remain
# remaining_6_7 <- sum(file_summary$DGM %in% c("6", "7"))
# if (remaining_6_7 > 0) {
#   warning(sprintf("Found %d files still with DGM 6 or 7!", remaining_6_7))
# }
# 
# # Show scenario_id distribution
# print(table(file_summary$scenario_id))
# 




# 
# # 
# 
# # STEP 1: Clear everything and restore from backup
# 
# # Set directories
# output_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3/LC_MVP"
# 
# # Find the backup folder (should be the most recent one)
# backup_folders <- list.files(dirname(output_dir), pattern = "LC_MVP_backup_", full.names = TRUE)
# backup_dir <- backup_folders[length(backup_folders)]  # Most recent backup
# 
# cat("Using backup from:", backup_dir, "\n")
# 
# # Empty the current directory completely
# current_files <- list.files(output_dir, full.names = TRUE)
# if (length(current_files) > 0) {
#   file.remove(current_files)
#   cat(sprintf("Deleted %d files from output directory\n", length(current_files)))
# }
# 
# # Copy everything from backup back to the original directory
# backup_files <- list.files(backup_dir, full.names = TRUE)
# file.copy(backup_files, output_dir)
# cat(sprintf("Restored %d files from backup\n", length(backup_files)))
# 
# # Verify restoration
# restored_count <- length(list.files(output_dir, pattern = "\\.RDS$"))
# cat(sprintf("Output directory now has %d RDS files\n", restored_count))


# 
# 


# 
# 
# library(stringr)
# library(dplyr)
# 
# output_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3/LC_MVP"
# 
# # STEP 1: Analyze what we actually have
# all_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = FALSE)
# 
# # Extract info from filenames
# file_info <- data.frame(
#   filename = all_files,
#   DGM = str_extract(all_files, "DGM_(\\d+)", group = 1),
#   has_with_zeros = grepl("with_zeros", all_files),
#   has_TruncLKJ = grepl("TruncLKJ", all_files),
#   stringsAsFactors = FALSE
# )
# 
# # Check distribution
# cat("Files by DGM and type:\n")
# print(table(file_info$DGM, file_info$has_with_zeros, file_info$has_TruncLKJ))
# 
# 
# 
# 
# # STEP 1: DELETE ALL DGM 2 AND 3 FILES (old DGMs being removed)
# all_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = TRUE)
# dgm2_files <- all_files[grepl("DGM_2", all_files)]
# dgm3_files <- all_files[grepl("DGM_3", all_files)]
# 
# cat(sprintf("Deleting %d DGM_2 files and %d DGM_3 files\n", 
#             length(dgm2_files), length(dgm3_files)))
# file.remove(c(dgm2_files, dgm3_files))
# 
# 
# 
# 
# 
# 
# # STEP 2: Process remaining files
# remaining_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = TRUE)
# 
# for (file in remaining_files) {
#   old_name <- basename(file)
#   
#   # Parse components
#   seed <- str_extract(old_name, "seed_(\\d+)", group = 1)
#   N <- str_extract(old_name, "N_(\\d+)", group = 1)
#   old_dgm <- str_extract(old_name, "DGM_(\\d+)", group = 1)
#   sim_id <- str_extract(old_name, "sim_id_(\\d+)", group = 1)
#   
#   # Skip if can't parse
#   if (is.na(old_dgm)) next
#   
#   # Map DGM numbers
#   new_dgm <- switch(old_dgm,
#                     "1" = "1",
#                     "4" = "2", 
#                     "5" = "3",
#                     "6" = "4",
#                     "7" = "5",
#                     old_dgm
#   )
#   
#   # Determine prior type from filename
#   has_with_zeros <- grepl("with_zeros", old_name)
#   has_trunc <- grepl("TruncLKJ", old_name)
#   
#   # Logic for prior naming:
#   # 1. with_zeros files in DGMs 1,4,6 (new 1,2,4) -> mixedLKJ
#   # 2. with_zeros files in DGMs 5,7 (new 3,5) -> DELETE (shouldn't exist)
#   # 3. TruncLKJ files -> keep as TruncLKJ
#   # 4. Regular LKJ files -> keep as LKJ
#   
#   if (has_with_zeros) {
#     if (old_dgm %in% c("1", "4", "6")) {
#       # These become mixedLKJ
#       if (grepl("LKJ_10", old_name)) {
#         prior_clean <- "mixedLKJ_10_1_5"
#       } else {
#         prior_clean <- "mixedLKJ_24_4"
#       }
#     } else {
#       # DGMs 5,7 with_zeros shouldn't exist - delete
#       file.remove(file)
#       next
#     }
#   } else if (has_trunc) {
#     if (grepl("TruncLKJ_10", old_name)) {
#       prior_clean <- "TruncLKJ_10_1_5"
#     } else {
#       prior_clean <- "TruncLKJ_24_4"
#     }
#   } else {
#     # Regular LKJ
#     if (grepl("LKJ_10", old_name)) {
#       prior_clean <- "LKJ_10_1_5"
#     } else {
#       prior_clean <- "LKJ_24_4"
#     }
#   }
#   
#   # Calculate scenario_id based on the scenario_df structure
#   dgm_num <- as.numeric(new_dgm)
#   prior_offset <- switch(prior_clean,
#                          "LKJ_10_1_5" = 0,
#                          "LKJ_24_4" = 1,
#                          "TruncLKJ_10_1_5" = 2,
#                          "TruncLKJ_24_4" = 3,
#                          "mixedLKJ_10_1_5" = 4,
#                          "mixedLKJ_24_4" = 5,
#                          0
#   )
#   
#   scenario_base <- switch(new_dgm,
#                           "1" = 1,
#                           "2" = 10,
#                           "3" = 19,
#                           "4" = 28,
#                           "5" = 37
#   )
#   
#   new_scenario_id <- scenario_base + prior_offset
#   
#   # Build new filename
#   new_filename <- paste0(
#     "seed_", seed,
#     "_N_", N,
#     "_DGM_", new_dgm,
#     "_scenario_id_", new_scenario_id,
#     "_sim_id_", sim_id,
#     "_LC_MVP",
#     "_", prior_clean,
#     "_forcePos_", ifelse(grepl("Trunc", prior_clean), "TRUE", "FALSE"),
#     "_mixedLKJ_", ifelse(grepl("mixed", prior_clean), "TRUE", "FALSE"),
#     "_fixZeros_FALSE",
#     "_results_list.RDS"
#   )
#   
#   # Rename file
#   new_path <- file.path(output_dir, new_filename)
#   if (file != new_path) {
#     file.rename(file, new_path)
#   }
# }
# 
# # STEP 3: Verify final results
# final_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = FALSE)
# 
# final_info <- data.frame(
#   DGM = str_extract(final_files, "DGM_(\\d+)", group = 1),
#   scenario_id = str_extract(final_files, "scenario_id_(\\d+)", group = 1),
#   prior = case_when(
#     grepl("mixedLKJ", final_files) ~ "mixedLKJ",
#     grepl("TruncLKJ", final_files) ~ "TruncLKJ",
#     TRUE ~ "LKJ"
#   )
# )
# 
# cat("\nFinal distribution:\n")
# print(table(final_info$DGM, final_info$prior))
# 
# cat("\nScenario IDs:\n")
# print(table(final_info$scenario_id))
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
# library(stringr)
# library(dplyr)
# 
# output_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3/LC_MVP"
# 
# # STEP 1: Delete DGM 2 and 3 files
# all_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = TRUE)
# dgm2_files <- all_files[grepl("DGM_2", all_files)]
# dgm3_files <- all_files[grepl("DGM_3", all_files)]
# 
# cat(sprintf("Deleting %d DGM_2 and %d DGM_3 files\n", length(dgm2_files), length(dgm3_files)))
# if(length(dgm2_files) > 0) file.remove(dgm2_files)
# if(length(dgm3_files) > 0) file.remove(dgm3_files)
# 
# # STEP 2: Process and rename all remaining files
# remaining_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = TRUE)
# renamed_count <- 0
# 
# for (file_path in remaining_files) {
#   old_name <- basename(file_path)
#   
#   # Skip FINAL_metrics files
#   if (grepl("FINAL_metrics", old_name)) {
#     file.remove(file_path)
#     next
#   }
#   
#   # Parse the existing filename
#   if (!grepl("^seed_", old_name)) {
#     # Skip files that don't start with seed_
#     next
#   }
#   
#   seed <- str_extract(old_name, "seed_(\\d+)", group = 1)
#   N <- str_extract(old_name, "N_(\\d+)", group = 1)
#   old_dgm <- str_extract(old_name, "DGM_(\\d+)", group = 1)
#   sim_id <- str_extract(old_name, "sim_id_(\\d+)", group = 1)
#   
#   # Map old DGM to new DGM
#   new_dgm <- switch(old_dgm,
#                     "1" = "1",
#                     "4" = "2",
#                     "5" = "3", 
#                     "6" = "4",
#                     "7" = "5",
#                     old_dgm
#   )
#   
#   # Determine actual prior type from original filename pattern
#   if (grepl("TruncLKJ_10_1_5", old_name)) {
#     prior_type <- "TruncLKJ_10_1_5"
#     prior_offset <- 2
#   } else if (grepl("TruncLKJ_24_4", old_name)) {
#     prior_type <- "TruncLKJ_24_4"
#     prior_offset <- 3
#   } else if (grepl("with_zeros", old_name)) {
#     # with_zeros files: only from DGMs 1,4,6 (new 1,2,4) become mixedLKJ
#     if (old_dgm %in% c("1", "4", "6")) {
#       if (grepl("LKJ_10_1_5_with_zeros", old_name)) {
#         prior_type <- "mixedLKJ_10_1_5"
#         prior_offset <- 4
#       } else {
#         prior_type <- "mixedLKJ_24_4"
#         prior_offset <- 5
#       }
#     } else {
#       # DGMs 5,7 with_zeros shouldn't exist in new scheme - delete
#       file.remove(file_path)
#       next
#     }
#   } else if (grepl("LKJ_10_1_5", old_name)) {
#     prior_type <- "LKJ_10_1_5"
#     prior_offset <- 0
#   } else if (grepl("LKJ_24_4", old_name)) {
#     prior_type <- "LKJ_24_4"
#     prior_offset <- 1
#   } else {
#     next
#   }
#   
#   # Calculate new scenario_id
#   scenario_base <- switch(new_dgm,
#                           "1" = 1,
#                           "2" = 10,
#                           "3" = 19,
#                           "4" = 28,
#                           "5" = 37
#   )
#   new_scenario_id <- scenario_base + prior_offset
#   
#   # Build completely new filename
#   new_filename <- paste0(
#     "seed_", seed,
#     "_N_", N,
#     "_DGM_", new_dgm,
#     "_scenario_id_", new_scenario_id,
#     "_sim_id_", sim_id,
#     "_LC_MVP",
#     "_", gsub("\\.", "_", prior_type),
#     "_forcePos_", ifelse(grepl("Trunc", prior_type), "TRUE", "FALSE"),
#     "_mixedLKJ_", ifelse(grepl("mixed", prior_type), "TRUE", "FALSE"),
#     "_fixZeros_FALSE",
#     "_results_list.RDS"
#   )
#   
#   new_path <- file.path(output_dir, new_filename)
#   
#   # Actually rename the file
#   if (file_path != new_path) {
#     success <- file.rename(file_path, new_path)
#     if (success) renamed_count <- renamed_count + 1
#   }
# }
# 
# cat(sprintf("Renamed %d files\n", renamed_count))
# 
# # STEP 3: Verify final distribution
# final_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = FALSE)
# 
# # Check what we have now
# final_check <- data.frame(
#   DGM = str_extract(final_files, "DGM_(\\d+)", group = 1),
#   has_mixed = grepl("mixedLKJ", final_files),
#   has_trunc = grepl("TruncLKJ", final_files),
#   has_regular = (!grepl("mixedLKJ", final_files) & !grepl("TruncLKJ", final_files) & grepl("LKJ", final_files))
# )
# 
# final_check$prior_type <- case_when(
#   final_check$has_mixed ~ "mixedLKJ",
#   final_check$has_trunc ~ "TruncLKJ",
#   final_check$has_regular ~ "LKJ",
#   TRUE ~ "UNKNOWN"
# )
# 
# cat("\nFinal distribution by DGM and prior type:\n")
# print(table(final_check$DGM, final_check$prior_type))
# 
# # Check scenario IDs
# scenario_ids <- str_extract(final_files, "scenario_id_(\\d+)", group = 1)
# cat("\nScenario ID distribution:\n")
# print(table(scenario_ids))







# 
# output_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3/LC_MVP"
# 
# # Clear view of what exists
# all_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = FALSE)
# 
# # Remove any FINAL_metrics files first
# metrics_files <- all_files[grepl("FINAL_metrics", all_files)]
# if(length(metrics_files) > 0) {
#   file.remove(file.path(output_dir, metrics_files))
#   cat(sprintf("Removed %d metrics files\n", length(metrics_files)))
# }
# 
# # Now get actual data files
# data_files <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = FALSE)
# 
# # Parse what we have
# file_info <- data.frame(
#   filename = data_files,
#   dgm = str_extract(data_files, "DGM_(\\d+)", group = 1),
#   has_with_zeros = grepl("with_zeros", data_files),
#   has_trunc = grepl("TruncLKJ", data_files),
#   stringsAsFactors = FALSE
# )
# 
# # What's the actual distribution?
# print(table(file_info$dgm, file_info$has_with_zeros, file_info$has_trunc))
# 
# 
# 
# 
# 
# # Just delete DGM 2 and 3
# dgm2_files <- data_files[file_info$dgm == "2"]
# dgm3_files <- data_files[file_info$dgm == "3"]
# 
# if(length(dgm2_files) > 0) {
#   file.remove(file.path(output_dir, dgm2_files))
#   cat(sprintf("Deleted %d DGM 2 files\n", length(dgm2_files)))
# }
# 
# if(length(dgm3_files) > 0) {
#   file.remove(file.path(output_dir, dgm3_files))
#   cat(sprintf("Deleted %d DGM 3 files\n", length(dgm3_files)))
# }
# 
# 
# 
# 
# remaining_files <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = TRUE)
# 
# for (file in remaining_files) {
#   old_name <- basename(file)
#   old_dgm <- str_extract(old_name, "DGM_(\\d+)", group = 1)
#   
#   # Just change the DGM number
#   new_name <- switch(old_dgm,
#                      "4" = gsub("DGM_4", "DGM_2", old_name),
#                      "5" = gsub("DGM_5", "DGM_3", old_name),
#                      "6" = gsub("DGM_6", "DGM_4", old_name),
#                      "7" = gsub("DGM_7", "DGM_5", old_name),
#                      old_name  # Keep DGM 1 as is
#   )
#   
#   if (old_name != new_name) {
#     file.rename(file, file.path(output_dir, new_name))
#   }
# }
# 
# # Check what we have now
# files_after_dgm_rename <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = FALSE)
# dgms_now <- str_extract(files_after_dgm_rename, "DGM_(\\d+)", group = 1)
# print(table(dgms_now))
# 
# 
# 
# 
# 
# 
# 
# 
# output_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3/LC_MVP"
# 
# # Clear view of what exists
# all_files <- list.files(output_dir, pattern = "\\.RDS$", full.names = FALSE)
# 
# # Remove any FINAL_metrics files first
# metrics_files <- all_files[grepl("FINAL_metrics", all_files)]
# if(length(metrics_files) > 0) {
#   file.remove(file.path(output_dir, metrics_files))
#   cat(sprintf("Removed %d metrics files\n", length(metrics_files)))
# }
# 
# # Now get actual data files
# data_files <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = FALSE)
# 
# # Parse what we have
# file_info <- data.frame(
#   filename = data_files,
#   dgm = str_extract(data_files, "DGM_(\\d+)", group = 1),
#   has_with_zeros = grepl("with_zeros", data_files),
#   has_trunc = grepl("TruncLKJ", data_files),
#   stringsAsFactors = FALSE
# )
# 
# # What's the actual distribution?
# print(table(file_info$dgm, file_info$has_with_zeros, file_info$has_trunc))
# 
# 
# 
# 
# 
# # Get all files with "with_zeros"
# with_zeros_files <- list.files(output_dir, pattern = ".*with_zeros.*\\.RDS$", full.names = TRUE)
# 
# cat(sprintf("Found %d with_zeros files to rename to mixedLKJ\n", length(with_zeros_files)))
# 
# for (file in with_zeros_files) {
#   old_name <- basename(file)
#   
#   # Replace the prior name pattern
#   if (grepl("LKJ_10_1_5_with_zeros", old_name)) {
#     new_name <- gsub("LKJ_10_1_5_with_zeros", "mixedLKJ_10_1_5", old_name)
#     new_name <- gsub("fixZeros_TRUE", "fixZeros_FALSE", new_name)
#     new_name <- gsub("_forcePos_FALSE", "_forcePos_FALSE_mixedLKJ_TRUE", new_name)
#   } else if (grepl("LKJ_24_4_with_zeros", old_name)) {
#     new_name <- gsub("LKJ_24_4_with_zeros", "mixedLKJ_24_4", old_name)
#     new_name <- gsub("fixZeros_TRUE", "fixZeros_FALSE", new_name)
#     new_name <- gsub("_forcePos_FALSE", "_forcePos_FALSE_mixedLKJ_TRUE", new_name)
#   } else {
#     new_name <- old_name
#   }
#   
#   if (old_name != new_name) {
#     file.rename(file, file.path(output_dir, new_name))
#   }
# }
# 
# 
# 
# # Check what we have
# current_files <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = FALSE)
# 
# check_df <- data.frame(
#   dgm = str_extract(current_files, "DGM_(\\d+)", group = 1),
#   prior = case_when(
#     grepl("mixedLKJ", current_files) ~ "mixedLKJ",
#     grepl("TruncLKJ", current_files) ~ "TruncLKJ",
#     grepl("LKJ", current_files) ~ "LKJ",
#     TRUE ~ "UNKNOWN"
#   )
# )
# 
# print(table(check_df$dgm, check_df$prior))
# 
# 
# 
# 
# # Get all files
# all_files <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = TRUE)
# 
# for (file in all_files) {
#   old_name <- basename(file)
#   
#   # Extract components
#   dgm <- str_extract(old_name, "DGM_(\\d+)", group = 1)
#   seed <- str_extract(old_name, "seed_(\\d+)", group = 1)
#   N <- str_extract(old_name, "N_(\\d+)", group = 1)
#   sim_id <- str_extract(old_name, "sim_id_(\\d+)", group = 1)
#   
#   # Determine prior type and calculate offset
#   if (grepl("mixedLKJ_10_1_5", old_name)) {
#     prior_offset <- 4  # scenario 5 within each DGM
#   } else if (grepl("mixedLKJ_24_4", old_name)) {
#     prior_offset <- 5  # scenario 6 within each DGM
#   } else if (grepl("TruncLKJ_10_1_5", old_name)) {
#     prior_offset <- 2  # scenario 3 within each DGM
#   } else if (grepl("TruncLKJ_24_4", old_name)) {
#     prior_offset <- 3  # scenario 4 within each DGM
#   } else if (grepl("LKJ_10_1_5", old_name)) {
#     prior_offset <- 0  # scenario 1 within each DGM
#   } else if (grepl("LKJ_24_4", old_name)) {
#     prior_offset <- 1  # scenario 2 within each DGM
#   } else {
#     next
#   }
#   
#   # Calculate new scenario_id
#   base_id <- switch(dgm,
#                     "1" = 1,
#                     "2" = 10,
#                     "3" = 19,
#                     "4" = 28,
#                     "5" = 37
#   )
#   
#   new_scenario_id <- base_id + prior_offset
#   
#   # Replace the scenario_id in the filename
#   new_name <- gsub("scenario_id_\\d+", paste0("scenario_id_", new_scenario_id), old_name)
#   
#   if (old_name != new_name) {
#     file.rename(file, file.path(output_dir, new_name))
#   }
# }
# 
# 
# 
# 
# # Final verification
# final_files <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = FALSE)
# 
# final_df <- data.frame(
#   dgm = str_extract(final_files, "DGM_(\\d+)", group = 1),
#   scenario_id = str_extract(final_files, "scenario_id_(\\d+)", group = 1),
#   prior = case_when(
#     grepl("mixedLKJ", final_files) ~ "mixedLKJ",
#     grepl("TruncLKJ", final_files) ~ "TruncLKJ",
#     grepl("LKJ", final_files) ~ "LKJ"
#   )
# )
# 
# # Should show proper distribution
# print(table(final_df$dgm, final_df$prior))
# 
# # Should show scenario IDs: 1-6, 10-15, 19-24, 28-33, 37-42
# print(sort(unique(as.numeric(final_df$scenario_id))))
# 
# 
# 
# 
# 
# # Spot check - show a few examples of each prior type
# sample_files <- final_files[sample(1:length(final_files), 6)]
# print(sample_files)
# 
# # Or check specific scenario examples
# dgm1_mixed <- final_files[grepl("DGM_1.*mixedLKJ.*scenario_id_5", final_files)][1]
# dgm2_trunc <- final_files[grepl("DGM_2.*TruncLKJ.*scenario_id_12", final_files)][1]
# dgm3_lkj <- final_files[grepl("DGM_3.*LKJ_10.*scenario_id_19", final_files)][1]
# 
# cat("Example files:\n")
# cat("DGM 1 mixedLKJ:", dgm1_mixed, "\n")
# cat("DGM 2 TruncLKJ:", dgm2_trunc, "\n")
# cat("DGM 3 LKJ:", dgm3_lkj, "\n")
# 
# 
# 
# 
# 
# 
# 
# 
# 
# # Check scenario_id distribution for each prior type
# scenario_check <- data.frame(
#   dgm = str_extract(final_files, "DGM_(\\d+)", group = 1),
#   scenario_id = str_extract(final_files, "scenario_id_(\\d+)", group = 1),
#   prior = case_when(
#     grepl("mixedLKJ_10_1_5", final_files) ~ "mixedLKJ_10_1.5",
#     grepl("mixedLKJ_24_4", final_files) ~ "mixedLKJ_24_4",
#     grepl("TruncLKJ_10_1_5", final_files) ~ "TruncLKJ_10_1.5",
#     grepl("TruncLKJ_24_4", final_files) ~ "TruncLKJ_24_4",
#     grepl("LKJ_10_1_5", final_files) ~ "LKJ_10_1.5",
#     grepl("LKJ_24_4", final_files) ~ "LKJ_24_4"
#   )
# )
# 
# # Expected mapping:
# # LKJ_10_1.5 -> scenarios 1, 10, 19, 28, 37
# # LKJ_24_4 -> scenarios 2, 11, 20, 29, 38
# # TruncLKJ_10_1.5 -> scenarios 3, 12, 21, 30, 39
# # TruncLKJ_24_4 -> scenarios 4, 13, 22, 31, 40
# # mixedLKJ_10_1.5 -> scenarios 5, 14, 23, 32, 41
# # mixedLKJ_24_4 -> scenarios 6, 15, 24, 33, 42
# 
# # Check if this is correct
# prior_scenario_mapping <- scenario_check %>%
#   group_by(prior) %>%
#   summarise(scenarios = paste(sort(unique(as.numeric(scenario_id))), collapse = ", "))
# 
# print(prior_scenario_mapping)
# 
# 
# 
# 
# 
# 








# 
# # Get all files that are missing the mixedLKJ flag
# all_files <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = TRUE)
# 
# # Files without mixedLKJ in the name at all
# files_missing_flag <- all_files[!grepl("mixedLKJ", all_files)]
# 
# cat(sprintf("Found %d files missing the mixedLKJ flag\n", length(files_missing_flag)))
# 
# # Add the mixedLKJ flag to files that don't have it
# for (file in files_missing_flag) {
#   old_name <- basename(file)
#   
#   # These should all be LKJ or TruncLKJ (not mixed), so add mixedLKJ_FALSE
#   # Insert it after forcePos flag and before fixZeros
#   new_name <- gsub("_fixZeros", "_mixedLKJ_FALSE_fixZeros", old_name)
#   
#   new_path <- file.path(output_dir, new_name)
#   file.rename(file, new_path)
# }
# 
# # Verify all files now have the mixedLKJ flag
# final_check <- list.files(output_dir, pattern = "seed.*\\.RDS$", full.names = FALSE)
# missing_flag <- sum(!grepl("mixedLKJ", final_check))
# cat(sprintf("Files still missing mixedLKJ flag: %d\n", missing_flag))
# 
# # Show example of corrected filename
# if (length(final_check) > 0) {
#   cat("\nExample corrected filenames:\n")
#   print(head(final_check[grepl("LKJ_10_1_5.*mixedLKJ_FALSE", final_check)], 2))
# }
# 
# 
# 




## ============================================================================================================
## ---- Parallel execution
## ============================================================================================================
require(parallel)
require(doParallel)
require(foreach)
##
## COMPLETED SCENARIOS (MCSE(RMSE) < 0.25)):
## LC_MVP ; DGM = 1: 1, 2, 3, 4
## LC_MVP ; DGM = 2: 10, 11, 9
## latent_trait:


{
  # Sys.setenv(RCPP_PARALLEL_BACKEND = "tinythread") 
  options(mc.cores = parallel::detectCores())
  Sys.setenv(OMP_NUM_THREADS = parallel::detectCores())
  RcppParallel::setThreadOptions(numThreads = parallel::detectCores())
}


# # This is likely the culprit with N=5000!
# # Check BLAS threads:
# library(RhpcBLASctl)
# blas_get_num_procs()
# get_num_procs()
# 
# install.packages("RhpcBLASctl")
# 
# 
# sessionInfo()  # Look for BLAS/LAPACK info
# La_library()  # Which LAPACK
# extSoftVersion()["BLAS"]  # Which BLAS
# 
# object.size(model_results) / 1024^2  # In MB
# object.size(y) / 1024^3  # In GB
# 
# # Prettier output
# format(object.size(model_results), units = "MB")
# ##
# format(object.size(init_object), units = "MB")
# ##
# format(object.size(sim_data), units = "MB")
# ##
# format(object.size(init_lists_per_chain), units = "MB")
# ##
# # format(object.size(model_fit_object), units = "MB")
# 
# 
# format(object.size(model_results$init_object), units = "MB")
# format(object.size(model_results$burnin_object), units = "MB")
# format(object.size(model_results$sampling_object), units = "MB")
# ##
# format(object.size(model_results$sampling_object[[1]]), units = "MB")
# format(object.size(model_results$sampling_object[[2]]), units = "MB")
# format(object.size(model_results$sampling_object[[3]]), units = "MB")
# format(object.size(model_results$sampling_object[[6]]), units = "MB")
# 
# str(model_results$sampling_object)
# 
# format(object.size(y), units = "GB")
# format(object.size(y), units = "auto")  # Automatically picks best unit


{
    system("ulimit -s")
    
    # This shows R's actual limits, not a new shell:
    system("cat /proc/self/limits | grep stack")
    
    # Or check R's process directly:
    pid <- Sys.getpid()
    system(paste0("cat /proc/", pid, "/limits | grep stack"))
    
    
    
    # Install and use unix package to change limits from within R:
    require(unix)
    
    # Set stack size to unlimited (or large value)
    rlimit_stack(cur = 256 * 1024 * 1024)  # 256 MB
    
    # Verify it worked:
    system("cat /proc/self/limits | grep stack")
}




##
N <- 3000
##
# # DGM_vals_vec <- c(5, 7) ## DGM=LC-MVP
# DGM_vals_vec <- c(4, 6) ## DGM=latent_trait
# DGM_vals_vec <- c(1) ## CI
# ##
# #### DGM_vals_vec <- c(4) ## DGM=latent_trait
# DGM_vals_vec <- c(6) ## DGM=latent_trait
##
# DGM_vals_vec <- c(4) ## DGM=latent_trait
#### DGM_vals_vec <- c(7) ## DGM=latent_trait
##
# DGM_vals_vec <- c(4, 5, 6)
model_type <- "LC_MVP"
##
DGM_vals_vec <- c(1, 2, 3, 4, 5)
##
prior_name_value_vec <- c("CI")
##
# prior_name_value <- "LKJ_10_1.5"Q
#### prior_name_value <- "LKJ_24_4" 
##
# prior_name_value <- "TruncLKJ_10_1.5"
#### prior_name_value <- "TruncLKJ_24_4"
##
# prior_name_value <- "LKJ_10_1.5_with_zeros"
# prior_name_value <- "LKJ_24_4_with_zeros" 
##
# prior_name_value <- "TruncLKJ_10_1.5_with_zeros"
# prior_name_value <- "TruncLKJ_24_4_with_zeros"
# 
# 
# DGM_vals_vec <- c(2, 5)
# # # ##
# prior_name_value_vec <- c("LKJ_10_1.5_with_zeros",
#                           "LKJ_24_4_with_zeros",
#                           "TruncLKJ_10_1.5_with_zeros",
#                           "TruncLKJ_24_4_with_zeros")
# ##
# DGM_vals_vec <- c(1:3)
# # DGM_vals_vec <- c(4:6)
# ##
# prior_name_value_vec <- c("LKJ_10_1.5", 
#                           "LKJ_24_4")
##
# DGM_vals_vec <- c(1:6)
# prior_name_value_vec <- c("LKJ_24_4")
##
# length(DGM_vals_vec)*length(prior_name_value_vec)
##
# # ###
# DGM_vals_vec <- c(1)
# DGM_vals_vec <- c(3)
# # ##
# prior_name_value_vec <- c("TruncLKJ_10_1.5",
#                           "TruncLKJ_24_4")
##
# prior_name_value_vec <- c("LKJ_24_4")
# prior_name_value_vec <- c(  "LKJ_10_1.5",
#                             "LKJ_24_4",
#                             "TruncLKJ_10_1.5",
#                             "TruncLKJ_24_4",
#                             "mixedLKJ_10_1.5",
#                             "mixedLKJ_24_4")
                          ##
                          # "LKJ_10_1.5_with_zeros",
                          # "LKJ_24_4_with_zeros",
                          # "TruncLKJ_10_1.5_with_zeros",
                          # "TruncLKJ_24_4_with_zeros")
#
# prior_name_value_vec <- c( "LKJ_24_4",
#                            "TruncLKJ_10_1.5",
#                            "TruncLKJ_24_4")



# prior_name_value <- "LKJ_10_1.5_with_zeros"
# DGM_value <- 2

##
## ---- Run latent_trait models:
##
# DGM_vals_vec <- c(1:6)
# # prior_name_value_vec <-  c("unif_0_5")
# # 
# # prior_name_value <- c("unif_0_5")
# ##
# # DGM_vals_vec <- 3
# # prior_name_value_vec <- "gamma_1_1"
# ##
# prior_name_value_vec <-  c("LKJ_10_1.5_with_zeros",
#                            "LKJ_24_4_with_zeros")
##
# prior_name_value_vec <-  c( "gamma_1_1")
                            # "Weibull_1.45_0.881_and_1.59_0.468", 
                            # "Weibull_1.33_1.25_and_1.52_0.633")
# prior_name_value_vec <- c(
#                           "gamma_1_1",
#                           "Weibull_1.45_0.881_and_1.59_0.468",
#                           "Weibull_1.33_1.25_and_1.52_0.633")
#                           ##
#                           # "gamma_1_1_with_zeros",
#                           # "Weibull_1.45_0.881_and_1.59_0.468_with_zeros",
#                           # "Weibull_1.33_1.25_and_1.52_0.633_with_zeros"
#                           )
# # prior_name_value_vec <- c("Weibull_1.45_0.881_and_1.59_0.468",
# #                           "Weibull_1.33_1.25_and_1.52_0.633")
# # # ##
# # DGM_value <- 2
# prior_name_value <- "gamma_1_1"
# prior_name_value <- "unif_0_5"
# prior_name_value <- "Weibull_1.45_0.881_and_1.59_0.468"
# prior_name_value <- "Weibull_1.33_1.25_and_1.52_0.633"
# #
# DGM_vals_vec <- c(2, 5)
# ##
# prior_name_value_vec <- c("gamma_1_1_with_zeros",
#                            ## "unif_0_5_with_zeros",
#                           "Weibull_1.45_0.881_and_1.59_0.468_with_zeros",
#                           "Weibull_1.33_1.25_and_1.52_0.633_with_zeros")
# ##
# prior_name_value_vec <- c("unif_0_5_with_zeros")
##
# rior_name_value <- "gamma_1_1_with_zeros"
# 
# 
# unique(subset_latent_trait$prior_name)


# DGM_value <- 2
# prior_name_value <- "Weibull_1.33_1.25_and_1.52_0.633"
#   
# DGM_vals_vec <- c(1:6)
# prior_name_value_vec <- c("Weibull_1.33_1.25_and_1.52_0.633")


# DGM_vals_vec <- 4
# prior_name_value_vec <- c("Weibull_1.33_1.25_and_1.52_0.633")


# DGM_vals_vec <- 4
# prior_name_value_vec <- c("Weibull_1.33_1.25_and_1.52_0.633")

# DGM_value = 6
# prior_name_value <- "gamma_1_1"



# DGM_vals_vec <- 4
# prior_name_value_vec <- c("Weibull_1.33_1.25_and_1.52_0.633")

# DGM_value = 6
# prior_name_value <- "gamma_1_1"



# DGM_vals_vec <- 4
# prior_name_value_vec <- c("Weibull_1.33_1.25_and_1.52_0.633")

# DGM_value = 3
# prior_name_value <- "gamma_1_1"



# DGM_value = 1
# 
# prior_name_value <- "LKJ_10_1.5"
# 
# {
#   run_matrix_filtered <- filter(run_matrix, 
#                                 DGM == DGM_value, 
#                                 prior_name == prior_name_value) %>% print(n=150)
# }
# 
# ## Get the true Se, Sp, prev and Corr values for each DGM:
# true_vals_list_for_each_DGM <- list()
# for (DGM_ii in 1:5) {
#   true_vals_list_for_each_DGM[[DGM_ii]] <-  R_fn_simulate_binary_LC_MVP_data(seed = 123, 
#                                                                              DGM = DGM_ii)                                                     
# }
# ##
# scenario_row <- run_matrix_filtered[1, ]  # always select the first row
# scenario_row
# ##
# scenario_id <- scenario_row$scenario_id
# DGM <- scenario_row$DGM
# model_type <- scenario_row$model_type
# prior_name <- scenario_row$prior_name
# sim_id <- scenario_row$sim_id
# 
# # 
# # prior_name_value <- prior_name_value_vec[1]
# # DGM_value <- DGM_vals_vec[1]
# # 
# # prior_name_value
# # DGM_value
# 
# 
# model_type <- "LC_MVP"
# ##
# output_dir <- file.path(sim_study_dir,
#                         "simulation_results_3",
#                         model_type)
# ##
# if (!dir.exists(output_dir)) {
#   dir.create(output_dir, recursive = TRUE)
# }
# output_dir <- normalizePath(output_dir, mustWork = TRUE)
# ##
# if (model_type == "LC_MVP") {
#   # Create file name string
#   file_name_string <- paste0(
#     "_N_", N,
#     "DGM_", DGM_value,
#     "scenario_id_", scenario_id,
#     "sim_id_", 1,
#     "_", model_type,
#     "_", gsub("\\.", "_", prior_name),
#     "_forcePos_", ifelse(grepl("Trunc", prior_name), "TRUE", "FALSE"),
#     "_mixedLKJ_", ifelse(grepl("mixed", prior_name), "TRUE", "FALSE"),
#     "_fixZeros_FALSE"
#   )
# } else { 
#   file_name_string <- paste0(
#     "_N_", N,
#     "DGM_", DGM_value,
#     "scenario_id_", scenario_id,
#     "sim_id_", 1,
#     "_", model_type,
#     "_", gsub("\\.", "_", prior_name),
#     "_forcePos_FALSE",
#     "_fixZeros_FALSE"
#   )
# }
# 
# 
# 
# ## Just load files directly by seed number
# complete_results_list <- list()
# 
# for (seed in 1:max_seed_to_check) {
#   file_path <- file.path(output_dir,
#                          paste0("seed_", seed, "_", 
#                                 file_name_string, "_results_list.RDS"))
#   try({ 
#     if (file.exists(file_path)) {
#       complete_results_list[[seed]] <- readRDS(file_path)
#     } 
#   })
# }
# 
# 















# 
# target_MCSE_RMSE = 0.25/100
# max_seed_to_check = 3000
# min_runs_needed = 30
# n_tests = 5
# 
# 
# 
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






for (prior_name_value in prior_name_value_vec) {
  for (DGM_value in DGM_vals_vec) {
    
    cond_1 <- TRUE ###  ( (str_detect(prior_name_value, "zeros")) && (DGM_value %in% c(2, 5)) )
    cond_2 <-  (!(str_detect(prior_name_value, "zeros")))
    
    if (cond_1 || cond_2) {
      
      {
        run_matrix_filtered <- filter(run_matrix, 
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
      source(file.path(sim_study_dir, "functions", "R_fn_load_data_binary_LC_MVP_sim.R"))
      source(file.path(sim_study_dir, "functions", "R_fn_prep_LC_MVP_prior_scenarios.R"))
      source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_help_fns_pt_1.R"))
      
      outs <- check_MCSE_status( output_dir = output_dir,
                                 file_name_string = file_name_string,
                                 max_seed_to_check = 3000,
                                 min_runs_needed = 30,
                                 target_MCSE_RMSE = 0.25/100,
                                 n_tests = 5,
                                 true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)
      ##
      outs$min_sims_needed
      outs$n_sims
      outs$mcse_value*100
      outs$n_sims -   outs$min_sims_needed
      
      {
        n_chains_per_worker <- 4
        ##
        ##### n_threads_to_use <- 180
       ## n_threads_to_use <- 128 
       n_threads_to_use  <- 96
        ## n_threads_to_use  <- 80
      ##   n_threads_to_use <- 64 ### -------------------------------------------------------
     ##     n_threads_to_use <- 48   ### -------------------------------------------------------
        #### n_threads_to_use <- 32
        ##
        n_workers_available <- floor(n_threads_to_use/n_chains_per_worker)
        n_workers <- n_workers_available  
        ##
        print(paste("n_workers = ", n_workers))
        print(paste("total threads to be used = ", n_workers*n_chains_per_worker))
        
        n_sims_total <- N_sims_per_scenario ##  UP TO this (will stop automatically when MCSE is sufficient)
        
        # BATCH CONFIGURATION - CHUNK THE SIMULATIONS, NOT THE WORKERS!
         # sims_per_batch <- 200  # Run 200 simulations per batch (adjust this!)
        # sims_per_batch <- 300  # Increase if you want larger batches
        # sims_per_batch <- 100  # Decrease if still getting RAM issues
       # sims_per_batch <- 50
        sims_per_batch <- 4 *  n_threads_to_use / n_chains_per_worker ; sims_per_batch   ### -------------------------------------------------------
        ##
         ## sims_per_batch <- n_sims_total
        
        print(paste("sims_per_batch = ", sims_per_batch))
      }
      
      try({
        stopCluster(cl)
      })
      
      {
          source(file.path(sim_study_dir, "functions", "R_fn_run_multiple_sims_v1.R")) 
          
          if (!exists("root_MCMC_seed")) root_MCMC_seed <- 123
          
          minimal_env <- new.env()
          ##
          minimal_env$run_multiple_sims
          minimal_env$root_MCMC_seed <- root_MCMC_seed
          minimal_env$sim_study_dir <- sim_study_dir
          minimal_env$n_chains_per_worker <- n_chains_per_worker
          minimal_env$N <- N
          minimal_env$DGM_value <- DGM_value
          ##
          minimal_env$run_matrix_filtered <- run_matrix_filtered
      }
      
      # =============================================================================
      # BATCHED EXECUTION - MULTIPLE ROUNDS OF FULL 128-THREAD FOREACH LOOPS
      # =============================================================================
      
      # Calculate simulation batches
      n_batches <- ceiling(n_sims_total / sims_per_batch)
      all_results <- list()
      
      # Track what sim_id we should start from (if you need to skip already completed ones)
         #
       starting_sim_offset <- 0 # Or set this based on existing completed simulations  -------------------------------------------------------
        ############     starting_sim_offset <- 50 + 200 + 500 # Or set this based on existing completed simulations  -------------------------------------------------------
      
      batch_id <- 1
      
      for (batch_id in 1:n_batches) {
                
                cat(sprintf("\n\n========== BATCH %d/%d ==========\n", batch_id, n_batches))
                
                # CHECK MCSE STATUS BEFORE STARTING THIS BATCH
                cat("Checking MCSE status before starting batch...\n")
                current_mcse_status <- check_MCSE_status(
                  output_dir = output_dir,
                  file_name_string = file_name_string,
                  max_seed_to_check = 5000,
                  min_runs_needed = 30,
                  target_MCSE_RMSE = 0.25/100,
                  n_tests = 5,
                  true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)
                
                # CHECK IF TARGET ALREADY MET
                sims_already_done <- current_mcse_status$n_sims
                mcse_current <- current_mcse_status$mcse_value * 100
                target_already_met <- (current_mcse_status$mcse_value < 0.25/100)
                
                cat(sprintf("Current status: %d sims completed, MCSE = %.3f%%, target met = %s\n",
                            sims_already_done, mcse_current, target_already_met))
                
                if (sims_already_done != 0) {
                  try({ 
                  if (target_already_met) {
                    cat("✓ TARGET MCSE ALREADY REACHED! Skipping remaining batches.\n")
                    break  # Exit the batch loop early
                  }
                  })
                }
                
                cat("Target not yet reached, proceeding with batch...\n")
                
                # FIXED: Calculate simulation range for this batch
                # If you want to continue from where you left off:
                start_sim <- starting_sim_offset + (batch_id - 1) * sims_per_batch + 1
                end_sim <- min(starting_sim_offset + batch_id * sims_per_batch, starting_sim_offset + n_sims_total)
                
                # OR if you want simple sequential numbering starting from 1:
                # start_sim <- (batch_id - 1) * sims_per_batch + 1
                # end_sim <- min(batch_id * sims_per_batch, n_sims_total)
                
                batch_sim_total <- end_sim - start_sim + 1
                
                # Validate the range
                if (start_sim > end_sim) {
                  cat(sprintf("ERROR: Invalid simulation range! start_sim=%d > end_sim=%d\n", start_sim, end_sim))
                  break
                }
                
                cat(sprintf("Running simulations %d to %d (%d sims this batch)\n", 
                            start_sim, end_sim, batch_sim_total))
                
                # Create sim_ids_chunk_list that uses ALL WORKERS
                sim_ids_chunk_list <- vector("list", n_workers)
                
                # Distribute the batch simulations across ALL workers
                sims_this_batch <- start_sim:end_sim
                
                # Round-robin distribution of simulations to workers
                for (worker_i in 1:n_workers) {
                  # Give each worker roughly equal share of this batch's sims
                  worker_sims <- sims_this_batch[seq(worker_i, length(sims_this_batch), by = n_workers)]
                  sim_ids_chunk_list[[worker_i]] <- worker_sims
                }
                
                # Print how work is distributed (with validation)
                cat("Work distribution for this batch:\n")
                total_sims_assigned <- 0
                for (i in 1:n_workers) {
                  n_sims_worker <- length(sim_ids_chunk_list[[i]])
                  total_sims_assigned <- total_sims_assigned + n_sims_worker
                  if (n_sims_worker > 0) {
                    cat(sprintf("  Worker %d: %d sims (IDs: %s)\n", i, n_sims_worker, 
                                paste(range(sim_ids_chunk_list[[i]]), collapse = "-")))
                  } else {
                    cat(sprintf("  Worker %d: 0 sims (idle)\n", i))
                  }
                }
                
                # Validate total assignment
                if (total_sims_assigned != batch_sim_total) {
                  cat(sprintf("WARNING: Assigned %d sims but expected %d!\n", total_sims_assigned, batch_sim_total))
                }
                
                
                
                # # Distribute the batch simulations across ALL workers
                # sims_this_batch <- start_sim:end_sim
                # for (worker_i in 1:n_workers) {
                #   # Give each worker roughly equal share of this batch's sims
                #   worker_sims <- sims_this_batch[seq(worker_i, length(sims_this_batch), by = n_workers)]
                #   sim_ids_chunk_list[[worker_i]] <- worker_sims
                # }
                
                # # Print how work is distributed
                # cat("Work distribution for this batch:\n")
                # for (i in 1:n_workers) {
                #   n_sims_worker <- length(sim_ids_chunk_list[[i]])
                #   if (n_sims_worker > 0) {
                #     cat(sprintf("  Worker %d: %d sims (%s)\n", i, n_sims_worker, 
                #                 paste(range(sim_ids_chunk_list[[i]]), collapse = "-")))
                #   } else {
                #     cat(sprintf("  Worker %d: 0 sims (will still start up)\n", i))
                #   }
                # }
                
                # Update minimal_env with this batch's chunk list
                minimal_env$sim_ids_chunk_list <- sim_ids_chunk_list
                
                # Create fresh cluster for this batch - ALL 16 WORKERS AT ONCE!
                cl <- makeCluster(n_workers, type = "PSOCK", outfile = "")
                registerDoParallel(cl)
                
                # Export environment to all workers
                clusterExport(cl,
                              ls(envir = minimal_env), 
                              envir = minimal_env)
                
                # Run ALL 16 workers simultaneously (128 threads total!)
                batch_results <- foreach(ii = 1:n_workers,
                                         .combine = 'list',
                                         .errorhandling = "pass") %dopar% {
                                           
                                           on.exit(gc(), add = TRUE)
                                           
                                           # Use a different variable name to avoid conflicts
                                           sim_result <- list(worker_id = ii,
                                                              batch_id = batch_id,
                                                              status = "starting",
                                                              start_time = Sys.time())
                                           
                                           tryCatch({
                                             
                                             library(unix)
                                             library(bridgestan)
                                             library(cmdstanr)
                                             library(Rcpp)
                                             library(RcppParallel)
                                             library(BayesMVPsim)
                                             library(tidyverse)
                                             require(matrixcalc)
                                             
                                             Sys.sleep((ii * 0.5) + ii*0.1)  # Each worker waits a bit longer
                                             
                                             stack_per_worker <- 1024*0.5
                                             rlimit_stack(cur = stack_per_worker * 1024 * 1024)  
                                             
                                             # Force single-threaded BLAS
                                             Sys.setenv(OMP_NUM_THREADS = "1")
                                             Sys.setenv(OPENBLAS_NUM_THREADS = "1")
                                             Sys.setenv(MKL_NUM_THREADS = "1")
                                             
                                             options(mc.cores = n_chains_per_worker)
                                             Sys.setenv(OMP_NUM_THREADS = n_chains_per_worker)
                                             RcppParallel::setThreadOptions(numThreads = n_chains_per_worker)
                                             
                                             set.seed(root_MCMC_seed + ii + batch_id * 1000)  # Different seed per batch
                                             
                                             source(file.path(sim_study_dir, "functions", "R_fn_run_multiple_sims_v1.R"))
                                             
                                             scenario_row <- run_matrix_filtered[1, ]  # always select the first row
                                             
                                             run_multiple_sims(  MCMC_seed = root_MCMC_seed + ii + batch_id * 1000,
                                                                 ##
                                                                 sim_ids_chunk = sim_ids_chunk_list[[ii]],
                                                                 n_chains = n_chains_per_worker,
                                                                 N = N,
                                                                 scenario_row = scenario_row,
                                                                 sim_study_dir = sim_study_dir,
                                                                 output_dir = output_dir,
                                                                 ##
                                                                 max_seed_to_check = 5000,
                                                                 min_runs_needed = 30,
                                                                 target_MCSE_RMSE = 0.25/100,
                                                                 check_MCSE_interval = 1,
                                                                 stop_early_if_target_met = TRUE)
                                             
                                             # Update our result object
                                             sim_result$status <- "completed"
                                             sim_result$end_time <- Sys.time()
                                             sim_result$duration_mins <- as.numeric(difftime(sim_result$end_time, sim_result$start_time, units = "mins"))
                                             
                                             cat(sprintf("\n===== Batch %d Worker %d: Completed in %.1f minutes =====\n", 
                                                         batch_id, ii, sim_result$duration_mins))
                                             
                                             gc()
                                             gc(verbose = FALSE, reset = TRUE, full = TRUE)
                                             
                                           }, error = function(e) {
                                             cat(sprintf("\nBatch %d Worker %d ERROR: %s\n", batch_id, ii, e$message))
                                             
                                             sim_result$status <- "error"
                                             sim_result$error_message <- e$message
                                             sim_result$error_call <- toString(e$call)
                                           })
                                           
                                           # Return the result
                                           sim_result
                                         }
                
                # CRITICAL: Stop cluster after each batch to free memory!
                stopCluster(cl)
                
                # Store results from this batch
                batch_key <- paste0("batch_", batch_id)
                all_results[[batch_key]] <- batch_results
                
                # Force garbage collection between batches
                gc()
                gc(verbose = FALSE, reset = TRUE, full = TRUE)
                
                cat(sprintf("\n===== BATCH %d COMPLETED, ALL 128 THREADS + RAM CLEARED =====\n", batch_id))
                
                # CHECK MCSE STATUS AFTER BATCH COMPLETION
                cat("Checking MCSE status after batch completion...\n")
                post_batch_mcse_status <- check_MCSE_status(
                  output_dir = output_dir,
                  file_name_string = file_name_string,
                  max_seed_to_check = 3000,
                  min_runs_needed = 30,
                  target_MCSE_RMSE = 0.25/100,
                  n_tests = 5,
                  true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)
                
                sims_now_done <- post_batch_mcse_status$n_sims
                mcse_now <- post_batch_mcse_status$mcse_value * 100 ; mcse_now
                target_now_met <- (post_batch_mcse_status$mcse_value < 0.25/100) ; target_now_met
                
                cat(sprintf("Post-batch status: %d sims completed, MCSE = %s%%, target met = %s\n",
                            sims_now_done, 
                            ifelse(is.na(mcse_now), "NA", sprintf("%.3f", mcse_now)),
                            target_now_met))
                
                # Use isTRUE() which converts NA to FALSE
                if (isTRUE(target_now_met)) {
                  cat("✓ TARGET MCSE REACHED AFTER THIS BATCH! Stopping early.\n")
                  break
                } else if (batch_id < n_batches) {
                  if (is.na(target_now_met)) {
                    cat("MCSE cannot be calculated yet (insufficient simulations or data issue).\n")
                  }
                  cat(sprintf("Continuing to batch %d...\n", batch_id + 1))
                }
        
      }
      
      # Flatten results for final output (FIXED: Properly handle nested list structure)
      if (length(all_results) > 0) {
        # Check if we have valid batch results to flatten
        valid_batches <- sapply(all_results, function(x) is.list(x) && length(x) > 0)
        
        if (any(valid_batches)) {
          # Manually flatten: extract worker results from each valid batch
          results <- list()
          worker_counter <- 0
          
          for (batch_name in names(all_results)[valid_batches]) {
            batch_results <- all_results[[batch_name]]
            
            # Add each worker result from this batch
            for (worker_result in batch_results) {
              worker_counter <- worker_counter + 1
              results[[worker_counter]] <- worker_result
            }
          }
          
          cat(sprintf("Flattened %d worker results from %d batches\n", 
                      worker_counter, sum(valid_batches)))
          
        } else {
          # No valid results to flatten
          results <- list()
        }
      } else {
        # No batches ran (target already met from start)
        results <- list()
        cat("No batches needed - target was already met!\n")
      }
      
      # Check results
      cat("\n\n========== FINAL RESULTS ==========\n")
      
      # Show which batches actually ran
      batches_run <- length(all_results)
      batches_planned <- n_batches
      cat(sprintf("Batches: %d/%d completed\n", batches_run, batches_planned))
      
      if (batches_run < batches_planned) {
        cat("✓ Stopped early - target MCSE reached!\n")
      }
      
      # Final MCSE status
      final_mcse_status <- check_MCSE_status(
        output_dir = output_dir,
        file_name_string = file_name_string,
        max_seed_to_check = 3000,
        min_runs_needed = 30,
        target_MCSE_RMSE = 0.25/100,
        n_tests = 5,
        true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)
      
      cat(sprintf("FINAL: %d sims completed, MCSE = %.3f%%, target = 0.25%%\n",
                  final_mcse_status$n_sims, 
                  final_mcse_status$mcse_value * 100))
      
      batch_summary <- list()
      for (batch_name in names(all_results)) {
        batch_results <- all_results[[batch_name]]
        completed <- sum(sapply(batch_results, function(r) if(is.list(r) && !is.null(r$status)) r$status == "completed" else FALSE))
        batch_summary[[batch_name]] <- sprintf("%s: %d/%d workers completed", batch_name, completed, length(batch_results))
      }
      
      for (summary in batch_summary) {
        cat(summary, "\n")
      }
      
      gc() ; gc()
      
    }
    
  }
  
}





# mod <- cmdstanr::cmdstan_model(file = "")
# 
# 













# ## ----Efficiency stats:: ------------------------------------------------------------------------------------------------------

subset_LC_MVP <- scenario_df %>% filter(model_type == "LC_MVP")
# subset_LC_MVP
subset_LC_MVP %>% print(n=100)



subset_latent_trait <- scenario_df %>% filter(model_type == "latent_trait",
                                              prior_name != "unif_0_5",
                                              prior_name != "unif_0_5_with_zeros")
# subset_latent_trait
subset_latent_trait %>% print(n=100)

N_sims_per_scenario <- 1500


run_matrix_all <- create_run_matrix_for_scenarios( scenario_df = rbind( subset_LC_MVP, 
                                                                        subset_latent_trait),
                                                   N_sims_per_scenario = N_sims_per_scenario)



# ## get efficiency stats:
# efficiency_summary <- extract_efficiency_stats(complete_results_list, 
#                                                "total_time_to_1000_ESS_with_summaries")
# 
# cat(sprintf("Mean time to 1000 ESS: %.2f seconds (SD = %.2f, n = %d/%d simulations)\n",
#             efficiency_summary$mean,
#             efficiency_summary$sd,
#             efficiency_summary$n_valid,
#             efficiency_summary$n_total))



# Run for both N=300 and N=3000:
efficiency_results_N300 <- get_all_efficiency_stats(
  run_matrix = run_matrix_all,
  N = 300,
  max_seed_to_check = 5000,
  sim_study_dir = sim_study_dir
)

efficiency_results_N3000 <- get_all_efficiency_stats(
  run_matrix = run_matrix_all,
  N = 3000,
  max_seed_to_check = 5000,
  sim_study_dir = sim_study_dir
)

# Combine results
efficiency_results_all <- tibble(bind_rows(efficiency_results_N300, 
                                           efficiency_results_N3000))

# Create summary table for paper
efficiency_summary_table <- efficiency_results_all %>%
  mutate(time_summary = sprintf("%.1f (%.1f)", median_time_1000ESS, sd_time_1000ESS)) %>%
  select(N, DGM, model_type, prior_name, time_summary, median_time_1000ESS, n_valid_sims) %>%
  arrange(N, model_type, DGM, prior_name)

# View results
print(efficiency_summary_table, n = 100)

# # Save results
# write.csv(efficiency_results_all, 
#           file.path(sim_study_dir, "efficiency_statistics_all_scenarios.csv"),
#           row.names = FALSE)


efficiency_summary_table_N_300 <- filter(efficiency_summary_table, N == 300)
efficiency_summary_table_N_3000 <- filter(efficiency_summary_table, N == 3000)

efficiency_summary_table_N_300 %>% arrange(median_time_1000ESS) %>% print(n = 100)


efficiency_summary_table_N_3000 %>% arrange(median_time_1000ESS) %>% print(n = 100)








##
# ## ---- Summarise select runs: ------------------------------------------------------------------------------------------------
# ##
# 
# require(dplyr)
# 
# source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_helper_fns.R"))
# source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_help_fns_pt_1.R"))
# 
# 
# 
# model_type_val <- "latent_trait"
# ##
# N <- 500
# ##
# DGM_value <- 1
# ##
# # prior_name_value <- "LKJ_10_1.5"
# # prior_name_value <- "LKJ_24_4"
# # ##
# # prior_name_value <- "TruncLKJ_10_1.5"
# # prior_name_value <- "TruncLKJ_24_4"
#  
# 
# ## prior_name_value <- "LKJ_10_1.5_with_zeros"
# # prior_name_value <- "LKJ_24_4_with_zeros" 
# # prior_name_value <- "TruncLKJ_10_1.5_with_zeros"
# # prior_name_value <- "TruncLKJ_24_4_with_zeros"
# 
# DGM_value <- 6
# prior_name_value <- c("Weibull_1.33_1.25_and_1.52_0.633")
# 
# 
# ##
# scenario_df %>% print(n = 100)
# 
# scenario_df_filtered <- scenario_df %>% filter( prior_name == prior_name_value,
#                                                 DGM == DGM_value,
#                                                 model_type == model_type_val)
# 
# scenario_id_val <- scenario_df_filtered$global_id ; scenario_id_val
# 
# 
# scenario_df$prior_name
# # 
# # 
# # 
# # 
# prior_name_value <- "gamma_1_1"
# 
# 
# options(scipen = 999)
# 
# 
# 
# # prior_name_value_vec <- c("gamma_1_1_with_zeros",
# #                           ## "unif_0_5_with_zeros",
# #                           "Weibull_1.45_0.881_and_1.59_0.468_with_zeros",
# #                           "Weibull_1.33_1.25_and_1.52_0.633_with_zeros")
# 
# gamma_1_1_with_zeros
# Weibull_1.45_0.881_and_1.59_0.468_with_zeros
# Weibull_1.33_1.25_and_1.52_0.633_with_zeros
# 
# 
# prior_name_val = prior_name_value
# DGM_val = DGM_value
# 
# 
# 
# DGM_vals_vec <- c(1:6)
# ##
# prior_name_value_vec <- c("gamma_1_1",
#                          ##  "unif_0_5",
#                           "Weibull_1.45_0.881_and_1.59_0.468",
#                           "Weibull_1.33_1.25_and_1.52_0.633")
# # ##
# 
# # #
# # DGM_vals_vec <- c(2, 5)
# # ##
# # prior_name_value_vec <- c("gamma_1_1_with_zeros",
# #                            ## "unif_0_5_with_zeros",
# #                           "Weibull_1.45_0.881_and_1.59_0.468_with_zeros",
# #                           "Weibull_1.33_1.25_and_1.52_0.633_with_zeros")
# # ##
# 
# N <- 500
# 
# DGM_vals_vec <- 6
# prior_name_value_vec <- "gamma_1_1" ; model_type_value <- "latent_trait"
# ##
# DGM_vals_vec <- 1
# model_type_value <- "LC_MVP" 
# ##
# prior_name_value_vec <- "LKJ_10_1.5"
# prior_name_value_vec <- "LKJ_24_4"
# ##
# prior_name_value_vec <- "TruncLKJ_10_1.5"
# prior_name_value_vec <- "TruncLKJ_24_4"
# ##
# prior_name_value_vec <- "LKJ_10_1.5_with_zeros"
# prior_name_value_vec <- "LKJ_24_4_with_zeros"
# ##
# prior_name_value_vec <- "TruncLKJ_10_1.5_with_zeros"
# # prior_name_value_vec <- "TruncLKJ_24_4_with_zeros"
# 
# output_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3"
# 
# DGM_vals_vec <- c(2, 5)
# 
# # DGM_value <- 1
# # prior_name_value <- "TruncLKJ_10_1.5"
# 
# for (prior_name_value in prior_name_value_vec) {
#         for (DGM_value in DGM_vals_vec) {
#           
#                   scenario_df_filtered <- scenario_df %>% filter( prior_name == prior_name_value,
#                                                                   DGM == DGM_value,
#                                                                   model_type == model_type_value)
#                   
#                   scenario_id_val <- scenario_df_filtered$global_id 
#                   print(scenario_id_val)
#               
#               
#                   outs <- R_fn_summarise_sims( N = N,
#                                                output_dir = output_dir,
#                                                DGM_value = DGM_value,
#                                                model_type_value = model_type_value,
#                                                prior_name_value = prior_name_value)
#                   
#         }
# }
# ##
# pct_divs <- outs$pct_divs
# mean(pct_divs, na.rm =TRUE)
# 
# # cat(BayesMVP:::colourise(text = c("hello"), fg = "red", bg = NULL))
# # 
# # ?colourise
# 
# 
# 
# 
# 
# 
# 
# 
# seed_41__N_500DGM_1scenario_id_1sim_id_1_LC_MVP_LKJ_10_1_5_forcePos_FALSE_fixZeros_FALSE_results_list.RDS
# 
# seed_3000__N_5000DGM_6scenario_id_57sim_id_1_LC_MVP_LKJ_10_1_5_forcePos_FALSE_fixZeros_FALSE_results_list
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
# 
# 









# ============================================================================================================
# Main Script for Processing Simulation Results
# ============================================================================================================
# 
# rm(list = ls())
# gc()

# Load required packages
library(tidyverse)
library(patchwork)
library(scales)
library(BayesMVPsim)

# Set working directory
sim_study_dir <- file.path(Sys.getenv("PWD"), "Documents/Work/PhD_work/A_Sim_study_analysis")
setwd(sim_study_dir)

# Source helper functions
# source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_helper_fns.R"))
source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_help_fns_pt_1.R"))
source(file.path(sim_study_dir, "functions", "R_fn_load_data_binary_LC_MVP_sim.R"))
source(file.path(sim_study_dir, "functions", "R_fn_prep_LC_MVP_prior_scenarios.R"))
##
source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_plot_fns_RMSE_bias.R"))
source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_plot_fns_CI_width_and_coverage.R"))





# 
# # 1. First, check what files actually exist:
# test_dir <- output_dir
# list.files(test_dir, pattern = "seed.*DGM_6.*\\.RDS$")[1:5]
# 
# # 2. Test loading a single scenario manually:
# test_scenario <- scenarios_to_process %>% 
#   filter(DGM == 6, model_type == "LC_MVP", grepl("TruncLKJ_24_4", prior_name))
# 
# # 3. Build the filename pattern and check:
# N <- 500
# DGM_value <- 6
# scenario_id <- 60  # Check this matches!
# model_type_value <- "LC_MVP"
# prior_name_value <- "TruncLKJ_24_4"
# 
# file_name_string <- paste0(
#   "_N_", N,
#   "DGM_", DGM_value,
#   "scenario_id_", scenario_id,
#   "sim_id_", 1,
#   "_", model_type_value,
#   "_", gsub("\\.", "_", prior_name_value),
#   "_forcePos_", ifelse(grepl("Trunc", prior_name_value), "TRUE", "FALSE"),
#   "_fixZeros_", ifelse(grepl("with_zeros", prior_name_value), "TRUE", "FALSE")
# )
# 
# # Check what pattern you're building:
# expected_pattern <- paste0("seed_1335_", file_name_string, "_results_list.RDS")
# print(expected_pattern)
# 
# # 4. Check if file exists:
# test_file <- file.path(output_dir, expected_pattern)
# file.exists(test_file)
# 
# # 5. List files matching the pattern:
# list.files(output_dir, pattern = paste0("seed_.*", file_name_string), full.names = FALSE)[1:5]
# 



## ============================================================================================================
## ---- Setup
## ============================================================================================================
##
## ---- Get true values for each DGM:
##
true_vals_list_for_each_DGM <- list()
for (DGM_ii in 1:5) {
  true_vals_list_for_each_DGM[[DGM_ii]] <- R_fn_simulate_binary_LC_MVP_data(
    seed = 123, 
    DGM = DGM_ii
  )
}

# Get all scenarios
corr_prior_sets <- get_correlation_prior_sets()
scenario_setup  <- create_scenarios(corr_prior_sets)
scenario_df     <- scenario_setup$scenario_df

scenario_df %>% print(n = 100)
# 
# scenario_df <- scenario_df %>% filter( prior_name != "unif_0_5",
#                                        prior_name != "unif_0_5_with_zeros",
#                                        prior_name !=  "gamma_1_1_with_zeros",
#                                        prior_name !=  "Weibull_1.45_0.881_and_1.59_0.468_with_zeros",
#                                        prior_name !=  "Weibull_1.33_1.25_and_1.52_0.633_with_zeros")
# 
# scenario_df <- scenario_df %>% filter( #prior_name != "LKJ_10_1.5_with_zeros",
#                                        #prior_name != "LKJ_24_4_with_zeros",
#                                        prior_name != "TruncLKJ_10_1.5_with_zeros",
#                                        prior_name != "TruncLKJ_24_4_with_zeros",
#                                        DGM %in% c(1, 4, 5, 6, 7))

scenario_df %>% print(n = 100)








 





## ============================================================================================================
## ---- Run Processing
## ============================================================================================================
##
output_dir_MVP <- file.path( sim_study_dir, 
                             "simulation_results_3", 
                             "LC_MVP")
##
output_dir_latent_trait <- file.path( sim_study_dir, 
                                      "simulation_results_3", 
                                      "latent_trait")

##
## ---- Process LC_MVP results (N = 300):
##
cat("\nProcessing LC_MVP models...\n")
LC_MVP_results_N_300 <- process_all_scenarios(
  scenario_df = scenario_df,
  output_dir = output_dir_MVP,
  N_val = 300,
  model_type_filter = "LC_MVP",
  target_MCSE = 0.25/100
)
##
LC_MVP_results_N_300$summary_table %>% 
 # select(scenario_id, DGM, model_type, prior_name, N, mcse_met, max_MCSE, min_ESS, mean_ESS, n_sims, min_sims_needed) %>%
  print(n = 1000, width = 1000)

LC_MVP_results_N_300$summary_table$bias
##
## ---- Process LC_MVP results (N = 3000):
##
cat("\nProcessing LC_MVP models...\n")
LC_MVP_results_N_3000 <- process_all_scenarios(
  scenario_df = scenario_df,
  output_dir = output_dir_MVP,
  N_val = 3000,
  model_type_filter = "LC_MVP",
  target_MCSE = 0.25/100
)
##
LC_MVP_results_N_3000$summary_table %>% 
 # select(scenario_id, DGM, model_type, prior_name, N, mcse_met, max_MCSE, min_ESS, mean_ESS, n_sims, min_sims_needed) %>%
  print(n = 1000, width = 1000)
##

##
## ---- Process latent_trait results (N = 300):
##
cat("\nProcessing latent_trait models...\n")
latent_trait_results_N_300 <- process_all_scenarios(
  scenario_df = scenario_df,
  output_dir = output_dir_latent_trait,
  N_val = 300,
  model_type_filter = "latent_trait",
  target_MCSE = 0.25/100
)
##
latent_trait_results_N_300$summary_table %>%   
 # select(scenario_id, DGM, model_type, prior_name, N, mcse_met, max_MCSE, min_ESS, mean_ESS, n_sims, min_sims_needed) %>%
  print(n = 1000, width = 1000)

##
## ---- Process latent_trait results (N = 3000):
##
cat("\nProcessing latent_trait models...\n")
latent_trait_results_N_3000 <- process_all_scenarios(
  scenario_df = scenario_df,
  output_dir = output_dir_latent_trait,
  N_val = 3000,
  model_type_filter = "latent_trait",
  target_MCSE = 0.25/100
)
##
latent_trait_results_N_3000$summary_table %>% 
  # select(scenario_id, DGM, model_type, prior_name, N, mcse_met, max_MCSE, min_ESS, mean_ESS, n_sims, min_sims_needed) %>%
  print(n = 1000, width = 1000)

##
## ---- Combine results (N = 300):
##

all_results_N_300 <- bind_rows(
  LC_MVP_results_N_300$summary_table,
  latent_trait_results_N_300$summary_table
)
##
all_results_N_300 %>% print(n = 1000, width = 1000)
##
## ---- Combine results (N = 3000):
##
all_results_N_3000 <- bind_rows(
  LC_MVP_results_N_3000$summary_table,
  latent_trait_results_N_3000$summary_table
)
##
all_results_N_3000 %>% print(n = 1000, width = 1000)
##


 
all_results <- bind_rows(all_results_N_300, 
                         all_results_N_3000)
































# 
# library(stringr)
# 
# latent_trait_dir <- "/home/enzocerullo/Documents/Work/PhD_work/A_Sim_study_analysis/simulation_results_3/latent_trait"
# 
# # STEP 1: Delete old DGM 2 and 3 files (if any exist)
# all_files <- list.files(latent_trait_dir, pattern = "seed.*\\.RDS$", full.names = TRUE)
# dgm2_files <- all_files[grepl("DGM_2", all_files)]
# dgm3_files <- all_files[grepl("DGM_3", all_files)]
# 
# if(length(dgm2_files) > 0) file.remove(dgm2_files)
# if(length(dgm3_files) > 0) file.remove(dgm3_files)
# 
# # STEP 2: Process all files with proper mapping
# remaining_files <- list.files(latent_trait_dir, pattern = "seed.*\\.RDS$", full.names = TRUE)
# 
# # Define the exact scenario ID mappings based on the original IDs
# scenario_id_mapping <- list(
#   # DGM 1 mappings
#   "5" = 7,    # gamma_1_1
#   "7" = 8,    # Weibull_1.45
#   "8" = 9,    # Weibull_1.33
#   
#   # DGM 4 → DGM 2 mappings  
#   "37" = 16,  # gamma_1_1
#   "39" = 17,  # Weibull_1.45
#   "40" = 18,  # Weibull_1.33
#   
#   # DGM 5 → DGM 3 mappings
#   "49" = 25,  # gamma_1_1
#   "51" = 26,  # Weibull_1.45
#   "52" = 27,  # Weibull_1.33
#   
#   # DGM 6 → DGM 4 mappings
#   "61" = 34,  # gamma_1_1
#   "63" = 35,  # Weibull_1.45
#   "64" = 36,  # Weibull_1.33
#   
#   # DGM 7 → DGM 5 mappings
#   "73" = 43,  # gamma_1_1
#   "75" = 44,  # Weibull_1.45
#   "76" = 45   # Weibull_1.33
# )
# 
# for (file_path in remaining_files) {
#   old_name <- basename(file_path)
#   
#   # Parse components
#   seed <- str_extract(old_name, "seed_(\\d+)", group = 1)
#   N <- str_extract(old_name, "N_(\\d+)", group = 1)
#   old_dgm <- str_extract(old_name, "DGM_(\\d+)", group = 1)
#   old_scenario_id <- str_extract(old_name, "scenario_id_(\\d+)", group = 1)
#   sim_id <- str_extract(old_name, "sim_id_(\\d+)", group = 1)
#   
#   # Map DGM
#   new_dgm <- switch(old_dgm,
#                     "1" = "1",
#                     "4" = "2",
#                     "5" = "3",
#                     "6" = "4",
#                     "7" = "5",
#                     old_dgm
#   )
#   
#   # Map scenario ID
#   new_scenario_id <- scenario_id_mapping[[old_scenario_id]]
#   if (is.null(new_scenario_id)) {
#     # Handle case 17 or other outliers
#     if (old_scenario_id == "17" && old_dgm == "2") {
#       new_scenario_id <- 17  # Keep as is
#     } else {
#       cat(sprintf("Warning: No mapping for scenario_id %s in DGM %s\n", old_scenario_id, old_dgm))
#       next
#     }
#   }
#   
#   # Build new filename
#   new_name <- gsub(paste0("DGM_", old_dgm), paste0("DGM_", new_dgm), old_name)
#   new_name <- gsub(paste0("scenario_id_", old_scenario_id), paste0("scenario_id_", new_scenario_id), new_name)
#   
#   new_path <- file.path(latent_trait_dir, new_name)
#   
#   if (file_path != new_path) {
#     file.rename(file_path, new_path)
#   }
# }
# 
# # STEP 3: Update DGM values inside files
# all_files <- list.files(latent_trait_dir, pattern = "seed.*\\.RDS$", full.names = TRUE)
# 
# dgm_internal_mapping <- list("4" = 2, "5" = 3, "6" = 4, "7" = 5)
# updated_count <- 0
# 
# for (file_path in all_files) {
#   dgm_in_filename <- str_extract(basename(file_path), "DGM_(\\d+)", group = 1)
#   
#   data <- readRDS(file_path)
#   
#   if (!is.null(data$DGM)) {
#     old_dgm <- as.character(data$DGM)
#     
#     if (old_dgm %in% names(dgm_internal_mapping)) {
#       data$DGM <- dgm_internal_mapping[[old_dgm]]
#       saveRDS(data, file_path)
#       updated_count <- updated_count + 1
#     }
#   }
# }
# 
# cat(sprintf("Updated DGM values in %d files\n", updated_count))
# 
# # STEP 4: Verify
# final_files <- list.files(latent_trait_dir, pattern = "seed.*\\.RDS$", full.names = FALSE)
# verify <- data.frame(
#   DGM = str_extract(final_files, "DGM_(\\d+)", group = 1),
#   scenario_id = as.numeric(str_extract(final_files, "scenario_id_(\\d+)", group = 1))
# )
# 
# cat("\nFinal DGM distribution:\n")
# print(table(verify$DGM))
# 
# cat("\nScenario IDs by DGM:\n")
# for (d in 1:5) {
#   ids <- sort(unique(verify$scenario_id[verify$DGM == as.character(d)]))
#   cat(sprintf("DGM %d: %s\n", d, paste(ids, collapse=", ")))
# }
# 
# 

 

# (a) {10, 1.5} - 95% PI’s of 0.17, (0.01, 0.47) and 0.37, (0.02, 0.82)
# (b) {24, 4}   - 95% PI’s of 0.11, (0.01, 0.33) and 0.26, (0.01, 0.67)

## "strong" weibull priors:
# Weibull_1.45_0.881_and_1.59_0.468 = list( LT_prior_corr_bs = "Weibull", 
#                                           Weibull_nd = c(1.45, 0.881),
#                                           Weibull_d = c(1.59, 0.468)),
# ##
## "weak" weibull priors:
# Weibull_1.33_1.25_and_1.52_0.633 = list( LT_prior_corr_bs = "Weibull", 
#                                          Weibull_nd = c(1.33, 1.25),
#                                          Weibull_d = c(1.52, 0.633)))

# # R wrapper functions for the Stan programs
# library(rstan)
# library(tidyverse)
# library(ggplot2)
# library(bayesplot)

##
##  ---- Weibull prior set 1 (equiv to LKJ(24, 4) priors)
##
LT_b_shape <- matrix(NA, 2, 5)  # Your Weibull shapes
LT_b_shape[1, ] <- 1.59
LT_b_shape[2, ] <- 1.45
##
LT_b_scale <- matrix(NA, 2, 5)  # Your Weibull scales
LT_b_scale[1, ] <- 0.468
LT_b_scale[2, ] <- 0.881
##
##  ---- Weibull prior set 2 (equiv to LKJ(10, 1.5) priors):
##
LT_b_shape <- matrix(NA, 2, 5)  # Your Weibull shapes
LT_b_shape[1, ] <- 1.52
LT_b_shape[2, ] <- 1.33
##
LT_b_scale <- matrix(NA, 2, 5)  # Your Weibull scales
LT_b_scale[1, ] <- 0.633
LT_b_scale[2, ] <- 1.25

# Compile
require(rstan)
stan_model <- stan_model(file.path("stan_models", "lt_prior_simulation.stan"))

source(file.path(sim_study_dir, "functions", "R_fn_prep_LC_MVP_prior_scenarios.R"))
results <- plot_LT_priors( stan_model = stan_model,
                           LT_b_shape = LT_b_shape,
                           LT_b_scale = LT_b_scale,
                           n_iter = 500)

results$plots$density_class_1
results$plots$density_class_2

results$plots$LT_b_class_1
results$plots$LT_b_class_2



round(quantile(results$samples$LT_b[1:1000, 1, 5], c(0.025, 0.10, 0.50, 0.90, 0.975)), 2) ## class 1 (non-diseased)
round(quantile(results$samples$LT_b[1:1000, 2, 5], c(0.025, 0.10, 0.50, 0.90, 0.975)), 2) ## class 2 (diseased)
#
round(quantile(results$samples$Omega[1:1000, 1, 4, 5], c(0.025, 0.10, 0.50, 0.90, 0.975)), 2) ## class 1 (non-diseased)
round(quantile(results$samples$Omega[1:1000, 2, 4, 5], c(0.025, 0.10, 0.50, 0.90, 0.975)), 2) ## class 2 (diseased)




outs_plot_Se_Sp_priors <- plot_Se_Sp_priors(n_sims = 100000)
outs_plot_Se_Sp_priors
{
  png("Figure_Se_Sp_priors.png", units = "in", width = 16, height = 9, res=400)
  outs_plot_Se_Sp_priors
  dev.off()
}




outs_plot_LKJ_priors <- plot_LKJ_priors(n_sims = 100000)
outs_plot_LKJ_priors
{
  png("Figure_LKJ_and_TruncLKJ_priors.png", units = "in", width = 16, height = 9, res=400)
  print(outs_plot_LKJ_priors)
  dev.off()
}




outs_plot_LT_priors <- plot_LT_priors(n_sims = 100000)
outs_plot_LT_priors
{
  png("Figure_all_LT_LC_priors.png", units = "in", width = 16, height = 9, res=400)
  print(outs_plot_LT_priors)
  dev.off()
}




outs_plot_LT_vs_MVP_equivalent_priors <- plot_LT_vs_MVP_equivalent_priors(n_sims = 100000)
outs_plot_LT_vs_MVP_equivalent_priors
{
  png("Figure_LT_LC_vs_LC_MVP_approx_equiv_priors.png", units = "in", width = 16, height = 9, res=400)
  print(outs_plot_LT_vs_MVP_equivalent_priors)
  dev.off()
}





# Se - test 1 - DGM's 1-5:
prior_analysis <- analyze_Se_Sp_prior(
  Se_mean = 0.385,
  Se_sd = 0.45,
  ##
  Sp_mean = 2.33,
  Sp_sd = 0.5,
  ##
  test_idx = 1,
  make_plot = TRUE,
  plot_title = "DGM 1 Priors"
)

prior_analysis$plots$density
Test 1 - SENSITIVITY:
  Probit: N(0.385, 0.450)
Probability scale:
  Mean: 0.638 (SD: 0.153)
2.5%: 0.313
50%:  0.649
97.5%: 0.895

Test 1 - SPECIFICITY:
  Probit: N(2.330, 0.500)
Probability scale:
  Mean: 0.982 (SD: 0.025)
2.5%: 0.914
50%:  0.990
97.5%: 1.000



# Se - tests 2-5 - DGM's 1-5:
prior_analysis <- analyze_Se_Sp_prior(
  Se_mean = 0.50,
  Se_sd = 0.55,
  ##
  Sp_mean = 1.25,
  Sp_sd = 0.50,
  ##
  test_idx = 1,
  make_plot = TRUE,
  plot_title = "DGM 1 Priors"
)


Test 1 - SENSITIVITY:
  Probit: N(0.500, 0.550)
Probability scale:
  Mean: 0.669 (SD: 0.178)
2.5%: 0.280
50%:  0.693
97.5%: 0.942

Test 1 - SPECIFICITY:
  Probit: N(1.250, 0.500)
Probability scale:
  Mean: 0.869 (SD: 0.100)
2.5%: 0.609
50%:  0.897
97.5%: 0.987
# > 


# 
# # Se - test 1 - DGM 6:
# prior_analysis <- analyze_Se_Sp_prior(
#   Se_mean = 1.30,
#   Se_sd = 0.5,
#   ##
#   Sp_mean = 1.30,
#   Sp_sd = 0.5,
#   ##
#   test_idx = 1,
#   make_plot = TRUE,
#   plot_title = "DGM 1 Priors"
# )
# ##
# # Test 1 - SENSITIVITY:
# #   Probit: N(1.280, 0.500)
# # Probability scale:
# #   Mean: 0.873 (SD: 0.098)
# # 2.5%: 0.621
# # 50%:  0.899
# # 97.5%: 0.987
# # 
# # Test 1 - SPECIFICITY:
# #   Probit: N(1.280, 0.500)
# # Probability scale:
# #   Mean: 0.873 (SD: 0.100)
# # 2.5%: 0.620
# # 50%:  0.900
# # 97.5%: 0.988
# 
# 
# # Se - tests 2-5 - DGM 6:
# prior_analysis <- analyze_Se_Sp_prior(
#   Se_mean = 1.25,
#   Se_sd = 0.6,
#   ##
#   Sp_mean = 1.0,
#   Sp_sd = 0.6,
#   ##
#   test_idx = 1,
#   make_plot = TRUE,
#   plot_title = "DGM 1 Priors"
# )
# ##
# Test 1 - SENSITIVITY:
#   Probit: N(1.250, 0.600)
# Probability scale:
#   Mean: 0.857 (SD: 0.126)
# 2.5%: 0.528
# 50%:  0.894
# 97.5%: 0.993
# 
# Test 1 - SPECIFICITY:
#   Probit: N(1.000, 0.600)
# Probability scale:
#   Mean: 0.804 (SD: 0.148)
# 2.5%: 0.432
# 50%:  0.839
# 97.5%: 0.985
# 
# 
# 
# 




 

# Stan gives you all the summaries automatically!
# Access specific correlations like:
# results$samples$Omega[, 1, 1, 2]  # All samples of Omega[1][1,2]

# # Example 2: Find matching Weibull
# # Say you have correlations from a truncated LKJ or something
# target_correlations <- your_correlation_samples  # Values between 0 and 1
#
# matching <- find_matching_weibull_stan(target_correlations)
# # Returns the Weibull shape and scale that match the target



# 

##
## ---- Save combined results (N = 500):
##
saveRDS(all_results_N_300, file.path(sim_study_dir, "combined_simulation_results_N_300.RDS"))
write.csv(all_results_N_300, file.path(sim_study_dir, "combined_simulation_results_N_300.csv"), row.names = FALSE)
##
## ---- Save combined results (N = 5000):
##
saveRDS(all_results_N_3000, file.path(sim_study_dir, "combined_simulation_results_N_3000.RDS"))
write.csv(all_results_N_3000, file.path(sim_study_dir, "combined_simulation_results_N_3000.csv"), row.names = FALSE)


## ============================================================================================================
# ##
# ## ---- Generate report: (N = 500):
# ##
# generate_summary_report(summary_table = all_results_N_300)
# ##
# ## ---- Generate report: (N = 5000):
# ##
# generate_summary_report(summary_table = all_results_N_3000)
# 
# 
# 
output_dir <- file.path(sim_study_dir,
                        "simulation_results_final")


if (!dir.exists(output_dir)) {
  dir.create(output_dir, recursive = TRUE)
}




##
## ---- Summary:
##
source(file.path(sim_study_dir, "functions", "LC_MVP_sim_study_help_fns_summary.R"))
##
## ---- Run all main summaries:
##
metric <- "RMSE"
# metric <- "bias"
##
create_LC_MVP_summary(model_type = "LC_MVP", 
                      data = all_results_N_300, 
                      metric = metric)
create_LC_MVP_summary(model_type = "LC_MVP", 
                      data = all_results_N_3000, 
                      metric = metric)
##
create_LC_MVP_summary( model_type = "latent_trait", 
                       data = all_results_N_300,
                       metric = metric)
create_LC_MVP_summary( model_type = "latent_trait", 
                       data = all_results_N_3000,
                       metric = metric)
##
create_LC_MVP_summary(model_type = "all", 
                      data = all_results_N_300, 
                      metric = metric)
create_LC_MVP_summary(model_type = "all", 
                      data = all_results_N_3000, 
                      metric = metric)

all_results_N_300 %>% print(n = 1000)
##
# create_model_comparison(all_results_N_300)
# create_model_comparison(all_results_N_3000)
# ##
# ## ---- Additional diagnostic: Check convergence/ESS:
# ##
# cat("\n================================================================================\n")
# cat("CONVERGENCE DIAGNOSTICS\n")
# cat("================================================================================\n\n")
# ##
# ess_summary <- all_results_N_500 %>%
#   filter(!is.na(min_ESS)) %>%
#   group_by(model_type) %>%
#   summarise(
#     min_ESS_overall = min(min_ESS),
#     median_ESS = median(min_ESS),
#     scenarios_below_200 = sum(min_ESS < 200),
#     scenarios_below_100 = sum(min_ESS < 100)
#   )
# ##
# print(kable(ess_summary, format = "simple"))
# ##
# analyze_correlation_restriction(all_results_N_500)
# 
# 
# 
# 
# # Run the clean summary
# create_LC_MVP_summary_clean(all_results_N_500)
# 
# 
# all_results_N_500 %>% print(n = 10000, width = 10000)
# 
# 






## ============================================================================================================
## ---- RMSE plots
## ============================================================================================================
require(patchwork)

summary_data <- all_results
  
if (!dir.exists(output_dir)) {
  dir.create(output_dir, recursive = TRUE)
}

# Get unique DGMs
DGM_values <- c(1, 2, 3, 4, 5)

# Lists to store plots
rmse_plots <- list()
bias_plots <- list()
coverage_plots <- list()
ci_width_plots <- list()


summary_data %>% arrange(N, DGM) %>% print(n = 100, width = 1000)





DGM <- 3
##
base_size <- 24

for (DGM in DGM_values) {
  
        ##
        ## ---- RMSE plots -------------------------------------------------------------------------
        ##
        {
            plot_RMSE_Se <- create_RMSE_plot_v4(data = summary_data,
                                             DGM_name = DGM,
                                             metric_type = "Se",
                                             base_size = base_size,
                                             hide_legends = TRUE,
                                             hide_subplot_titles = FALSE)
            plot_RMSE_Se
            
            plot_RMSE_Sp <- create_RMSE_plot_v4(data = summary_data,
                                             DGM_name = DGM,
                                             metric_type = "Sp",
                                             base_size = base_size,
                                             hide_legends = FALSE,
                                             hide_subplot_titles = TRUE)
            plot_RMSE_Sp
            
            rmse_plots[[DGM]] <- plot_RMSE_Se / plot_RMSE_Sp +
              plot_annotation(title = paste("RMSE - DGM", DGM),
                              theme = theme(plot.title = element_text(size = 20, face = "bold")))
        }
        rmse_plots[[DGM]]
        ##  ``````````
        ## ---- Bias plots -------------------------------------------------------------------------
        ##
        {
            plot_bias_Se <- create_bias_plot_v4(data = summary_data,
                                             DGM_name = DGM,
                                             metric_type = "Se",
                                             base_size = base_size,
                                             hide_legends = TRUE,
                                             hide_subplot_titles = FALSE)
            plot_bias_Se
            
            plot_bias_Sp <- create_bias_plot_v4( data = summary_data,
                                                 DGM_name = DGM,
                                                 metric_type = "Sp",
                                                 base_size = base_size,
                                                 hide_legends = FALSE,
                                                 hide_subplot_titles = TRUE)
            plot_bias_Sp
            
            bias_plots[[DGM]] <- plot_bias_Se / plot_bias_Sp +
              # plot_layout(ncol = 2) +
              plot_annotation(title = paste("Bias - DGM", DGM),
                              theme = theme(plot.title = element_text(size = 20, face = "bold")))
        }
        bias_plots[[DGM]]
        ##
        ## ---- Coverage plots ----------------------------------------------------------------------
        ##
        {
            plot_coverage_Se <- create_coverage_plot_v4( data = summary_data,
                                                         DGM_name = DGM,
                                                         metric_type = "Se",
                                                         base_size = base_size,
                                                         hide_legends = TRUE,
                                                         hide_subplot_titles = FALSE)
            plot_coverage_Se
            
            plot_coverage_Sp <- create_coverage_plot_v4( data = summary_data,
                                                         DGM_name = DGM,
                                                         metric_type = "Sp",
                                                         base_size = base_size,
                                                         hide_legends = FALSE,
                                                         hide_subplot_titles = TRUE)
            plot_coverage_Sp
            
            coverage_plots[[DGM]] <- plot_coverage_Se / plot_coverage_Sp +
             ##  plot_layout(ncol = 2) +
              plot_annotation(title = paste("Coverage - DGM", DGM),
                              theme = theme(plot.title = element_text(size = 20, face = "bold")))
        }
        coverage_plots[[DGM]]
        ##
        ## ---- CI Width plots ----------------------------------------------------------------------
        ##
        {
            plot_width_Se <- create_CI_width_plot_v4( data = summary_data,
                                                      DGM_name = DGM,
                                                      metric_type = "Se",
                                                      base_size = base_size,
                                                      hide_legends = TRUE,
                                                      hide_subplot_titles = FALSE)
            plot_width_Se
            
            plot_width_Sp <- create_CI_width_plot_v4(data = summary_data,
                                                  DGM_name = DGM,
                                                  metric_type = "Sp",
                                                  base_size = base_size,
                                                  hide_legends = FALSE,
                                                  hide_subplot_titles = TRUE)
            plot_width_Sp
            
            ci_width_plots[[DGM]] <- plot_width_Se / plot_width_Sp +
              ##  plot_layout(ncol = 2) +
              plot_annotation(title = paste("CI Width - DGM", DGM),
                              theme = theme(plot.title = element_text(size = 20, face = "bold")))
        }
        ci_width_plots[[DGM]]
        
        # ---- Save all plots for this DGM ----
        ggsave(file.path(output_dir, paste0("Sim_study_RMSE_DGM_", DGM, ".png")), 
               rmse_plots[[DGM]], width = 21, height = 9, dpi = 100)
        
        ggsave(file.path(output_dir, paste0("Sim_study_Bias_DGM_", DGM, ".png")), 
               bias_plots[[DGM]], width = 21, height = 9, dpi = 100)
        
        ggsave(file.path(output_dir, paste0("Sim_study_Coverage_DGM_", DGM, ".png")), 
               coverage_plots[[DGM]], width = 21, height = 9, dpi = 100)
        
        ggsave(file.path(output_dir, paste0("Sim_study_CI_Width_DGM_", DGM, ".png")), 
               ci_width_plots[[DGM]], width = 21, height = 9, dpi = 100)
        
        cat("\nSaved plots for DGM", DGM, "\n")
  
}



##
## ---- Correlation stuff (for appendix):
##
# 
# output_dir = output_dir
# # DGM = 4
# model_type = "latent_trait"
# prior_name = "TruncLKJ_10_1.5"

scenario_df_all <- rbind(subset_latent_trait, 
                         subset_LC_MVP)
##
run_matrix_all <- create_run_matrix_for_scenarios( scenario_df = scenario_df_all,
                                                   N_sims_per_scenario = 10)
##
##  model_type <- "LC_MVP"
 model_type <- "latent_trait"
##
if (model_type == "LC_MVP") {
    prior_name_value_vec <- c("LKJ_10_1.5", 
                              "LKJ_24_4",
                              "TruncLKJ_10_1.5",
                              "TruncLKJ_24_4",
                              "mixedLKJ_10_1.5",
                              "mixedLKJ_24_4")
} else { 
    prior_name_value_vec <- c("gamma_1_1",
                              "Weibull_1.45_0.881_and_1.59_0.468",
                              "Weibull_1.33_1.25_and_1.52_0.633")
}
##
corr_analysis_list <- list()
##
# N <- 300
##
for (DGM_ii in c(1, 2, 3, 4, 5)) {
  corr_analysis_list[[paste0("DGM_", DGM_ii)]] <- list()
  for (prior_name_ii in prior_name_value_vec) {
    corr_analysis_list[[paste0("DGM_", DGM_ii)]][[paste0("prior_", prior_name_ii)]] <- process_correlation_analysis_both_N(  
                                                                                          run_matrix_all = run_matrix_all,
                                                                                          group = "diseased",
                                                                                          # N = N,
                                                                                          output_dir = output_dir,
                                                                                          DGM = DGM_ii,
                                                                                          model_type = model_type,
                                                                                          prior_name = prior_name_ii,
                                                                                          n_tests = 5,
                                                                                          max_seed_to_check = 5000)
  }
}



# # Check what correlations are stored for each DGM
# for(i in 1:5) {
#   cat("DGM", i, "- First correlation in diseased:", 
#       cov2cor(true_vals_list_for_each_DGM[[i]]$DGM_info$Omega_d)[1,2], "\n")
# }
# 
# 
# corr_out_LKJ_10_1.5$plots$bias_heatmap

model_type


# ## For DGM 2, N=3000
corr_summary_dgm2_3000 <- create_correlation_summary_table(
  corr_analysis_list = corr_analysis_list,
  DGM = 2,
  N = 3000,
  group = "diseased"
)

corr_summary_dgm2_3000
#





# Clean solution for correlation analysis combining both model types

# Step 1: Run for LC_MVP
model_type <- "LC_MVP"
prior_name_value_vec <- c("LKJ_10_1.5", "LKJ_24_4", "TruncLKJ_10_1.5",
                          "TruncLKJ_24_4", "mixedLKJ_10_1.5", "mixedLKJ_24_4")

corr_analysis_list_lcmvp <- list()
for (DGM_ii in c(1, 2, 3, 4, 5)) {
  corr_analysis_list_lcmvp[[paste0("DGM_", DGM_ii)]] <- list()
  for (prior_name_ii in prior_name_value_vec) {
    corr_analysis_list_lcmvp[[paste0("DGM_", DGM_ii)]][[paste0("prior_", prior_name_ii)]] <- 
      process_correlation_analysis_both_N(  
        run_matrix_all = run_matrix_all,
        group = "diseased",
        output_dir = output_dir,
        DGM = DGM_ii,
        model_type = model_type,
        prior_name = prior_name_ii,
        n_tests = 5,
        max_seed_to_check = 5000)
  }
}

# Step 2: Run for latent_trait
model_type <- "latent_trait"
prior_name_value_vec <- c("gamma_1_1", "Weibull_1.45_0.881_and_1.59_0.468",
                          "Weibull_1.33_1.25_and_1.52_0.633")

corr_analysis_list_lt <- list()
for (DGM_ii in c(1, 2, 3, 4, 5)) {
  corr_analysis_list_lt[[paste0("DGM_", DGM_ii)]] <- list()
  for (prior_name_ii in prior_name_value_vec) {
    corr_analysis_list_lt[[paste0("DGM_", DGM_ii)]][[paste0("prior_", prior_name_ii)]] <- 
      process_correlation_analysis_both_N(  
        run_matrix_all = run_matrix_all,
        group = "diseased",
        output_dir = output_dir,
        DGM = DGM_ii,
        model_type = model_type,
        prior_name = prior_name_ii,
        n_tests = 5,
        max_seed_to_check = 5000)
  }
}

# Step 3: Combine and analyze correlations
analyze_all_correlations <- function(DGM_val, N_val) {
  
  # Get LC_MVP correlations
  corr_lcmvp <- create_correlation_summary_table(
    corr_analysis_list = corr_analysis_list_lcmvp,
    DGM = DGM_val,
    N = N_val,
    group = "diseased"
  )
  
  # Get latent_trait correlations
  corr_lt <- create_correlation_summary_table(
    corr_analysis_list = corr_analysis_list_lt,
    DGM = DGM_val,
    N = N_val,
    group = "diseased"
  )
  
  # Combine
  RMSE_corr_total <- c(corr_lcmvp$total_rmse, corr_lt$total_rmse)
  RMSE_corr_test1 <- c(corr_lcmvp$test1_rmse, corr_lt$test1_rmse)
  RMSE_corr_test25 <- c(corr_lcmvp$test25_rmse, corr_lt$test25_rmse)
  
  # Get RMSE(Se) values - FROM THE TABLES
  # You need to provide these based on the results tables
  RMSE_Se <- get_rmse_se_values(DGM_val, N_val)  # You define this function
  
  # Compute correlations
  cor_total <- cor(RMSE_Se, RMSE_corr_total)
  cor_test1 <- cor(RMSE_Se, RMSE_corr_test1)
  cor_test25 <- cor(RMSE_Se, RMSE_corr_test25)
  
  cat("\n============ DGM", DGM_val, "N =", N_val, "============\n")
  cat("Correlation with total RMSE:", cor_total, "\n")
  cat("Correlation with test-1 RMSE:", cor_test1, "\n")
  cat("Correlation with tests 2-5 RMSE:", cor_test25, "\n")
  
  return(data.frame(
    DGM = DGM_val,
    N = N_val,
    cor_total = cor_total,
    cor_test1 = cor_test1,
    cor_test25 = cor_test25
  ))
}


# Function to get RMSE(Se) values - you fill these in from the tables
get_rmse_se_values <- function(DGM, N) {
  # Order: LC_MVP (6 values), then latent_trait (3 values)
  
  if (DGM == 1 && N == 300) {
    return(c(6.85, 6.88, 11.6, 10.1, 7.99, 7.55,    # LC_MVP
             9.44, 9.64, 10.9))                     # latent_trait
  } else if (DGM == 1 && N == 3000) {
    return(c(3.31, 3.04, 4.60, 4.36, 3.75, 3.33,
             2.74, 3.15, 3.09))
  } else if (DGM == 2 && N == 300) {
    return(c(9.64, 10.1, 7.59, 8.18, 7.75, 8.41,
             7.58, 7.58, 8.02))
  } else if (DGM == 2 && N == 3000) {
    return(c(5.40, 5.67, 4.94, 5.85, 5.76, 5.83,
             6.25, 4.76, 6.09))
  } else if (DGM == 3 && N == 300) {
    return(c(8.49, 8.78, 9.03, 8.82, 6.99, 7.47,
             8.90, 9.99, 9.29))
  } else if (DGM == 3 && N == 3000) {
    return(c(4.72, 4.77, 4.86, 4.99, 3.45, 3.92,
             10.86, 11.03, 11.19))
  } else if (DGM == 4 && N == 300) {
    return(c(5.09, 5.24, 5.97, 5.65, 4.92, 4.79,
             6.60, 5.89, 7.39))
  } else if (DGM == 4 && N == 3000) {
    return(c(3.88, 3.95, 2.98, 3.27, 2.30, 2.86,
             3.65, 3.16, 4.90))
  } else if (DGM == 5 && N == 300) {
    return(c(5.40, 5.68, 6.94, 6.56, 5.50, 5.45,
             7.92, 4.97, 5.44))
  } else if (DGM == 5 && N == 3000) {
    return(c(3.19, 3.16, 4.04, 3.61, 2.52, 2.57,
             11.6, 8.01, 9.77))
  }
}



# Run all analyses
results <- list()
for (dgm in c(1, 2, 3, 4, 5)) {
  for (n in c(300, 3000)) {
    name <- paste0("DGM", dgm, "_N", n)
    results[[name]] <- analyze_all_correlations(dgm, n)
  }
}

# Combine results
all_results <- do.call(rbind, results)
print(all_results)

# Summary
cat("\n============ SUMMARY ============\n")
cat("Average correlation with total RMSE:", mean(all_results$cor_total), "\n")
cat("Average correlation with test-1 RMSE:", mean(all_results$cor_test1), "\n")
cat("Average correlation with tests 2-5 RMSE:", mean(all_results$cor_test25), "\n")











# Comprehensive R vectors from all correlation tables
# Includes total RMSE, test-1 RMSE, tests 2-5 RMSE, and max values from ranges

# ========== DGM 1, N=300 ==========
# LC-MVP (6 priors: LKJ_10_1.5, LKJ_24_4, TruncLKJ_10_1.5, TruncLKJ_24_4, mixedLKJ_10_1.5, mixedLKJ_24_4)
dgm1_300_lcmvp_rmse_se <- c(6.85, 6.88, 11.6, 10.1, 7.99, 7.55)
dgm1_300_lcmvp_total <- c(1.81, 1.41, 3.09, 2.38, 2.34, 1.81)
dgm1_300_lcmvp_total_max <- c(0.19, 0.15, 0.35, 0.26, 0.26, 0.21)  # from ranges
dgm1_300_lcmvp_test1 <- c(0.71, 0.54, 1.36, 1.01, 0.84, 0.58)
dgm1_300_lcmvp_test1_max <- c(0.19, 0.14, 0.35, 0.26, 0.22, 0.15)
dgm1_300_lcmvp_test25 <- c(1.10, 0.86, 1.72, 1.37, 1.49, 1.23)
dgm1_300_lcmvp_test25_max <- c(0.19, 0.15, 0.29, 0.24, 0.26, 0.21)

# Latent trait (3 priors: gamma_1_1, Weibull_1.45, Weibull_1.33)
dgm1_300_lt_rmse_se <- c(9.44, 9.64, 10.9)
dgm1_300_lt_total <- c(1.86, 2.00, 2.56)
dgm1_300_lt_total_max <- c(0.21, 0.22, 0.30)
dgm1_300_lt_test1 <- c(0.81, 0.87, 1.15)
dgm1_300_lt_test1_max <- c(0.21, 0.22, 0.30)
dgm1_300_lt_test25 <- c(1.05, 1.13, 1.40)
dgm1_300_lt_test25_max <- c(0.18, 0.20, 0.24)

# ========== DGM 1, N=3000 ==========
dgm1_3000_lcmvp_rmse_se <- c(3.31, 3.04, 4.60, 4.36, 3.75, 3.33)
dgm1_3000_lcmvp_total <- c(0.95, 0.87, 1.31, 1.22, 1.25, 1.08)
dgm1_3000_lcmvp_total_max <- c(0.12, 0.11, 0.14, 0.13, 0.17, 0.13)
dgm1_3000_lcmvp_test1 <- c(0.43, 0.39, 0.52, 0.49, 0.62, 0.48)
dgm1_3000_lcmvp_test1_max <- c(0.12, 0.11, 0.14, 0.13, 0.17, 0.13)
dgm1_3000_lcmvp_test25 <- c(0.51, 0.48, 0.79, 0.74, 0.63, 0.60)
dgm1_3000_lcmvp_test25_max <- c(0.10, 0.09, 0.14, 0.13, 0.11, 0.11)

dgm1_3000_lt_rmse_se <- c(2.74, 3.15, 3.09)
dgm1_3000_lt_total <- c(0.46, 0.71, 0.74)
dgm1_3000_lt_total_max <- c(0.06, 0.08, 0.09)
dgm1_3000_lt_test1 <- c(0.19, 0.27, 0.29)
dgm1_3000_lt_test1_max <- c(0.06, 0.07, 0.09)
dgm1_3000_lt_test25 <- c(0.27, 0.44, 0.45)
dgm1_3000_lt_test25_max <- c(0.05, 0.08, 0.09)

# ========== DGM 2, N=300 ==========
dgm2_300_lcmvp_rmse_se <- c(9.64, 10.1, 7.59, 8.18, 7.75, 8.41)
dgm2_300_lcmvp_total <- c(3.01, 3.12, 1.34, 1.52, 1.89, 2.14)
dgm2_300_lcmvp_total_max <- c(0.40, 0.44, 0.18, 0.26, 0.25, 0.28)
dgm2_300_lcmvp_test1 <- c(0.92, 0.89, 0.49, 0.35, 0.88, 0.85)
dgm2_300_lcmvp_test1_max <- c(0.28, 0.28, 0.15, 0.10, 0.25, 0.25)
dgm2_300_lcmvp_test25 <- c(2.08, 2.23, 0.85, 1.17, 1.00, 1.28)
dgm2_300_lcmvp_test25_max <- c(0.40, 0.44, 0.18, 0.26, 0.21, 0.28)

dgm2_300_lt_rmse_se <- c(7.58, 7.58, 8.02)
dgm2_300_lt_total <- c(1.49, 1.33, 1.43)
dgm2_300_lt_total_max <- c(0.21, 0.23, 0.18)
dgm2_300_lt_test1 <- c(0.50, 0.38, 0.69)
dgm2_300_lt_test1_max <- c(0.14, 0.11, 0.18)
dgm2_300_lt_test25 <- c(0.99, 0.96, 0.74)
dgm2_300_lt_test25_max <- c(0.21, 0.23, 0.14)

# ========== DGM 2, N=3000 ==========
dgm2_3000_lcmvp_rmse_se <- c(5.40, 5.67, 4.94, 5.85, 5.76, 5.83)
dgm2_3000_lcmvp_total <- c(1.34, 1.48, 1.06, 1.28, 1.37, 1.49)
dgm2_3000_lcmvp_total_max <- c(0.16, 0.19, 0.13, 0.18, 0.22, 0.20)
dgm2_3000_lcmvp_test1 <- c(0.54, 0.49, 0.36, 0.34, 0.66, 0.58)
dgm2_3000_lcmvp_test1_max <- c(0.15, 0.14, 0.10, 0.10, 0.22, 0.20)
dgm2_3000_lcmvp_test25 <- c(0.80, 0.99, 0.70, 0.94, 0.71, 0.91)
dgm2_3000_lcmvp_test25_max <- c(0.16, 0.19, 0.13, 0.18, 0.14, 0.18)

dgm2_3000_lt_rmse_se <- c(6.25, 4.76, 6.09)
dgm2_3000_lt_total <- c(1.12, 0.85, 1.00)
dgm2_3000_lt_total_max <- c(0.13, 0.10, 0.14)
dgm2_3000_lt_test1 <- c(0.52, 0.38, 0.53)
dgm2_3000_lt_test1_max <- c(0.13, 0.10, 0.14)
dgm2_3000_lt_test25 <- c(0.60, 0.46, 0.47)
dgm2_3000_lt_test25_max <- c(0.11, 0.09, 0.09)

# ========== DGM 3, N=300 ==========
dgm3_300_lcmvp_rmse_se <- c(8.49, 8.78, 9.03, 8.82, 6.99, 7.47)
dgm3_300_lcmvp_total <- c(2.41, 2.36, 1.64, 1.44, 1.49, 1.43)
dgm3_300_lcmvp_total_max <- c(0.32, 0.37, 0.26, 0.23, 0.19, 0.26)
dgm3_300_lcmvp_test1 <- c(0.73, 0.59, 0.89, 0.64, 0.70, 0.56)
dgm3_300_lcmvp_test1_max <- c(0.19, 0.15, 0.26, 0.20, 0.18, 0.14)
dgm3_300_lcmvp_test25 <- c(1.69, 1.77, 0.75, 0.80, 0.79, 0.87)
dgm3_300_lcmvp_test25_max <- c(0.32, 0.37, 0.16, 0.23, 0.19, 0.26)

dgm3_300_lt_rmse_se <- c(8.90, 9.99, 9.29)
dgm3_300_lt_total <- c(1.84, 1.57, 1.49)
dgm3_300_lt_total_max <- c(0.28, 0.49, 0.37)
dgm3_300_lt_test1 <- c(0.74, 0.16, 0.48)
dgm3_300_lt_test1_max <- c(0.20, 0.04, 0.13)
dgm3_300_lt_test25 <- c(1.11, 1.40, 1.01)
dgm3_300_lt_test25_max <- c(0.28, 0.49, 0.37)

# ========== DGM 3, N=3000 ==========
dgm3_3000_lcmvp_rmse_se <- c(4.72, 4.77, 4.86, 4.99, 3.45, 3.92)
dgm3_3000_lcmvp_total <- c(1.12, 1.17, 1.00, 0.96, 0.87, 0.91)
dgm3_3000_lcmvp_total_max <- c(0.15, 0.15, 0.17, 0.17, 0.13, 0.13)
dgm3_3000_lcmvp_test1 <- c(0.53, 0.49, 0.59, 0.53, 0.48, 0.44)
dgm3_3000_lcmvp_test1_max <- c(0.15, 0.15, 0.17, 0.17, 0.13, 0.13)
dgm3_3000_lcmvp_test25 <- c(0.59, 0.68, 0.40, 0.43, 0.39, 0.47)
dgm3_3000_lcmvp_test25_max <- c(0.11, 0.13, 0.08, 0.10, 0.08, 0.11)

dgm3_3000_lt_rmse_se <- c(10.86, 11.03, 11.19)
dgm3_3000_lt_total <- c(2.13, 1.77, 1.92)
dgm3_3000_lt_total_max <- c(0.33, 0.42, 0.47)
dgm3_3000_lt_test1 <- c(0.82, 0.56, 0.73)
dgm3_3000_lt_test1_max <- c(0.22, 0.17, 0.25)
dgm3_3000_lt_test25 <- c(1.31, 1.21, 1.19)
dgm3_3000_lt_test25_max <- c(0.33, 0.42, 0.47)

# ========== DGM 4, N=300 ==========
dgm4_300_lcmvp_rmse_se <- c(5.09, 5.24, 5.97, 5.65, 4.92, 4.79)
dgm4_300_lcmvp_total <- c(3.05, 3.26, 1.30, 1.40, 1.52, 2.00)
dgm4_300_lcmvp_total_max <- c(0.45, 0.48, 0.19, 0.28, 0.20, 0.28)
dgm4_300_lcmvp_test1 <- c(0.74, 0.80, 0.59, 0.25, 0.65, 0.76)
dgm4_300_lcmvp_test1_max <- c(0.22, 0.23, 0.19, 0.10, 0.19, 0.23)
dgm4_300_lcmvp_test25 <- c(2.31, 2.46, 0.71, 1.15, 0.86, 1.24)
dgm4_300_lcmvp_test25_max <- c(0.45, 0.48, 0.18, 0.28, 0.20, 0.28)

dgm4_300_lt_rmse_se <- c(6.60, 5.89, 7.39)
dgm4_300_lt_total <- c(1.54, 1.33, 1.71)
dgm4_300_lt_total_max <- c(0.20, 0.24, 0.29)
dgm4_300_lt_test1 <- c(0.69, 0.46, 1.04)
dgm4_300_lt_test1_max <- c(0.20, 0.14, 0.29)
dgm4_300_lt_test25 <- c(0.85, 0.86, 0.67)
dgm4_300_lt_test25_max <- c(0.20, 0.24, 0.15)

# ========== DGM 4, N=3000 ==========
dgm4_3000_lcmvp_rmse_se <- c(3.88, 3.95, 2.98, 3.27, 2.30, 2.86)
dgm4_3000_lcmvp_total <- c(2.62, 2.68, 1.58, 1.54, 1.37, 1.73)
dgm4_3000_lcmvp_total_max <- c(0.36, 0.39, 0.21, 0.25, 0.18, 0.22)
dgm4_3000_lcmvp_test1 <- c(0.67, 0.68, 0.71, 0.37, 0.63, 0.63)
dgm4_3000_lcmvp_test1_max <- c(0.20, 0.20, 0.21, 0.12, 0.18, 0.19)
dgm4_3000_lcmvp_test25 <- c(1.95, 2.00, 0.87, 1.17, 0.74, 1.10)
dgm4_3000_lcmvp_test25_max <- c(0.36, 0.39, 0.19, 0.25, 0.15, 0.22)

dgm4_3000_lt_rmse_se <- c(3.65, 3.16, 4.90)
dgm4_3000_lt_total <- c(1.69, 1.42, 1.79)
dgm4_3000_lt_total_max <- c(0.21, 0.18, 0.29)
dgm4_3000_lt_test1 <- c(0.81, 0.60, 1.10)
dgm4_3000_lt_test1_max <- c(0.21, 0.16, 0.29)
dgm4_3000_lt_test25 <- c(0.88, 0.82, 0.69)
dgm4_3000_lt_test25_max <- c(0.18, 0.18, 0.12)

# ========== DGM 5, N=300 ==========
dgm5_300_lcmvp_rmse_se <- c(5.40, 5.68, 6.94, 6.56, 5.50, 5.45)
dgm5_300_lcmvp_total <- c(2.35, 2.35, 1.97, 1.64, 1.25, 1.25)
dgm5_300_lcmvp_total_max <- c(0.46, 0.51, 0.32, 0.31, 0.23, 0.32)
dgm5_300_lcmvp_test1 <- c(0.47, 0.37, 1.16, 0.76, 0.40, 0.31)
dgm5_300_lcmvp_test1_max <- c(0.14, 0.11, 0.32, 0.23, 0.12, 0.09)
dgm5_300_lcmvp_test25 <- c(1.89, 1.98, 0.81, 0.89, 0.85, 0.93)
dgm5_300_lcmvp_test25_max <- c(0.46, 0.51, 0.21, 0.31, 0.23, 0.32)

dgm5_300_lt_rmse_se <- c(7.92, 4.97, 5.44)
dgm5_300_lt_total <- c(2.35, 1.65, 1.63)
dgm5_300_lt_total_max <- c(0.32, 0.52, 0.41)
dgm5_300_lt_test1 <- c(1.24, 0.14, 0.53)
dgm5_300_lt_test1_max <- c(0.32, 0.04, 0.13)
dgm5_300_lt_test25 <- c(1.11, 1.51, 1.10)
dgm5_300_lt_test25_max <- c(0.27, 0.52, 0.41)

# ========== DGM 5, N=3000 ==========
dgm5_3000_lcmvp_rmse_se <- c(3.19, 3.16, 4.04, 3.61, 2.52, 2.57)
dgm5_3000_lcmvp_total <- c(1.95, 1.85, 1.86, 1.61, 1.16, 1.13)
dgm5_3000_lcmvp_total_max <- c(0.32, 0.32, 0.37, 0.29, 0.17, 0.20)
dgm5_3000_lcmvp_test1 <- c(0.52, 0.40, 1.22, 0.88, 0.52, 0.42)
dgm5_3000_lcmvp_test1_max <- c(0.15, 0.13, 0.37, 0.29, 0.17, 0.14)
dgm5_3000_lcmvp_test25 <- c(1.43, 1.45, 0.64, 0.74, 0.64, 0.71)
dgm5_3000_lcmvp_test25_max <- c(0.32, 0.32, 0.14, 0.21, 0.14, 0.20)

dgm5_3000_lt_rmse_se <- c(11.6, 8.01, 9.77)
dgm5_3000_lt_total <- c(3.17, 2.35, 2.59)
dgm5_3000_lt_total_max <- c(0.66, 0.54, 0.58)
dgm5_3000_lt_test1 <- c(1.78, 1.10, 1.40)
dgm5_3000_lt_test1_max <- c(0.66, 0.45, 0.58)
dgm5_3000_lt_test25 <- c(1.39, 1.25, 1.19)
dgm5_3000_lt_test25_max <- c(0.52, 0.54, 0.56)

# Quick function to combine and compute correlations with max values
analyze_max_correlations <- function(dgm, n) {
  se <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_rmse_se")), 
          get(paste0("dgm", dgm, "_", n, "_lt_rmse_se")))
  total_max <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_total_max")), 
                 get(paste0("dgm", dgm, "_", n, "_lt_total_max")))
  test1_max <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_test1_max")), 
                 get(paste0("dgm", dgm, "_", n, "_lt_test1_max")))
  test25_max <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_test25_max")), 
                  get(paste0("dgm", dgm, "_", n, "_lt_test25_max")))
  
  cat("\nDGM", dgm, "N =", n, "- Correlations with MAX values:\n")
  cat("  Total max:", cor(se, total_max), "\n")
  cat("  Test-1 max:", cor(se, test1_max), "\n")
  cat("  Tests 2-5 max:", cor(se, test25_max), "\n")
}

# Compute max correlations for all
for (dgm in 1:5) {
  for (n in c(300, 3000)) {
    analyze_max_correlations(dgm, n)
  }
}





# Additional analyses

# 1. Separate by model type
analyze_by_model_type <- function(dgm, n) {
  # LC-MVP only
  se_lcmvp <- get(paste0("dgm", dgm, "_", n, "_lcmvp_rmse_se"))
  total_lcmvp <- get(paste0("dgm", dgm, "_", n, "_lcmvp_total"))
  test1_lcmvp <- get(paste0("dgm", dgm, "_", n, "_lcmvp_test1"))
  test25_lcmvp <- get(paste0("dgm", dgm, "_", n, "_lcmvp_test25"))
  
  # Latent trait only
  se_lt <- get(paste0("dgm", dgm, "_", n, "_lt_rmse_se"))
  total_lt <- get(paste0("dgm", dgm, "_", n, "_lt_total"))
  test1_lt <- get(paste0("dgm", dgm, "_", n, "_lt_test1"))
  test25_lt <- get(paste0("dgm", dgm, "_", n, "_lt_test25"))
  
  cat("\nDGM", dgm, "N =", n, "\n")
  cat("LC-MVP only:\n")
  cat("  Total:", cor(se_lcmvp, total_lcmvp), "\n")
  cat("  Test-1:", cor(se_lcmvp, test1_lcmvp), "\n")
  cat("  Tests 2-5:", cor(se_lcmvp, test25_lcmvp), "\n")
  cat("Latent trait only:\n")
  cat("  Total:", cor(se_lt, total_lt), "\n")
  cat("  Test-1:", cor(se_lt, test1_lt), "\n")
  cat("  Tests 2-5:", cor(se_lt, test25_lt), "\n")
}

# 2. Variability analysis
analyze_variability <- function(dgm, n) {
  total <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_total")), 
             get(paste0("dgm", dgm, "_", n, "_lt_total")))
  cat("\nDGM", dgm, "N =", n, "- Total RMSE variability:\n")
  cat("  Mean:", mean(total), "\n")
  cat("  SD:", sd(total), "\n")
  cat("  CV:", sd(total)/mean(total), "\n")
}

# 3. Test ratio analysis
analyze_test_ratios <- function(dgm, n) {
  test1 <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_test1")), 
             get(paste0("dgm", dgm, "_", n, "_lt_test1")))
  test25 <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_test25")), 
              get(paste0("dgm", dgm, "_", n, "_lt_test25")))
  ratio <- test1/test25
  se <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_rmse_se")), 
          get(paste0("dgm", dgm, "_", n, "_lt_rmse_se")))
  
  cat("\nDGM", dgm, "N =", n, "- Test1/Test25 ratio:\n")
  cat("  Mean ratio:", mean(ratio), "\n")
  cat("  Correlation with RMSE(Se):", cor(se, ratio), "\n")
}

# # Run all additional analyses
# for (dgm in 1:5) {
#   for (n in c(300, 3000)) {
#     analyze_by_model_type(dgm, n)
#     analyze_variability(dgm, n)
#     analyze_test_ratios(dgm, n)
#   }
# }






# Normal RMSE correlation analysis (add this before the max correlations)
analyze_normal_correlations <- function(dgm, n) {
  # Combine LC-MVP and latent trait
  se <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_rmse_se")), 
          get(paste0("dgm", dgm, "_", n, "_lt_rmse_se")))
  total <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_total")), 
             get(paste0("dgm", dgm, "_", n, "_lt_total")))
  test1 <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_test1")), 
             get(paste0("dgm", dgm, "_", n, "_lt_test1")))
  test25 <- c(get(paste0("dgm", dgm, "_", n, "_lcmvp_test25")), 
              get(paste0("dgm", dgm, "_", n, "_lt_test25")))
  
  cat("\n============ DGM", dgm, "N =", n, "============\n")
  cat("Correlation with total RMSE:", cor(se, total), "\n")
  cat("Correlation with test-1 RMSE:", cor(se, test1), "\n")
  cat("Correlation with tests 2-5 RMSE:", cor(se, test25), "\n")
  
  return(data.frame(
    DGM = dgm,
    N = n,
    cor_total = cor(se, total),
    cor_test1 = cor(se, test1),
    cor_test25 = cor(se, test25)
  ))
}

# Run normal correlations and store results
results_list <- list()
for (dgm in 1:5) {
  for (n in c(300, 3000)) {
    name <- paste0("DGM", dgm, "_N", n)
    results_list[[name]] <- analyze_normal_correlations(dgm, n)
  }
}

# Combine and summarize normal correlation results
all_results <- do.call(rbind, results_list)
cat("\n============ SUMMARY OF NORMAL CORRELATIONS ============\n")
print(all_results)
cat("\nAverage correlation with total RMSE:", mean(all_results$cor_total), "\n")
cat("Average correlation with test-1 RMSE:", mean(all_results$cor_test1), "\n")
cat("Average correlation with tests 2-5 RMSE:", mean(all_results$cor_test25), "\n")

# Then run the max correlations
cat("\n============ MAX VALUE CORRELATIONS ============\n")
for (dgm in 1:5) {
  for (n in c(300, 3000)) {
    analyze_max_correlations(dgm, n)
  }
}

# Then run the additional analyses
cat("\n============ ADDITIONAL ANALYSES ============\n")
for (dgm in 1:5) {
  for (n in c(300, 3000)) {
    analyze_by_model_type(dgm, n)
    analyze_variability(dgm, n)
    analyze_test_ratios(dgm, n)
  }
}













# # Create vectors from the data
# RMSE_Se <- c(7.58, 7.58, 7.59, 7.75, 8.02, 8.18, 8.41, 9.64, 10.1)
# 
# RMSE_corr_total <- c(1.33, 1.49, 1.34, 1.89, 1.43, 1.52, 2.14, 3.01, 3.12)
# 
# RMSE_corr_test1 <- c(0.38, 0.50, 0.49, 0.88, 0.69, 0.35, 0.85, 0.92, 0.89)
# 
# RMSE_corr_test25 <- c(0.96, 0.99, 0.85, 1.00, 0.74, 1.17, 1.28, 2.08, 2.23)
# 
# # Compute correlations
# cor(RMSE_Se, RMSE_corr_total)
# cor(RMSE_Se, RMSE_corr_test1)
# cor(RMSE_Se, RMSE_corr_test25)
# 
# # If you want all correlations at once
# cor_matrix <- cor(data.frame(
#   RMSE_Se = RMSE_Se,
#   Total = RMSE_corr_total,
#   Test1 = RMSE_corr_test1,
#   Test25 = RMSE_corr_test25
# ))
# print(cor_matrix)
# 
# # To see which has highest correlation with RMSE_Se
# cors_with_Se <- cor_matrix["RMSE_Se", -1]
# sort(cors_with_Se, decreasing = TRUE)
# 




# Now you need to create accuracy_results_df from the simulation results
# This should have columns: prior_name, RMSE_Se, bias_Se, abs_bias_Se
# You can extract this from the summary tables

# Then analyze the relationship:
# relationship <- analyze_correlation_accuracy_relationship(
#   corr_summary_df = corr_summary_dgm2_3000,
#   accuracy_results_df = your_accuracy_df
# )



##
## ---- LC-MVP model:
##
DGM <- 5
##
corr_out_LKJ_10_1.5 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "LKJ_10_1.5")]]
corr_out_LKJ_10_1.5$metrics_300$pair_label
corr_out_LKJ_10_1.5$metrics_300$RMSE_d
sum(abs(corr_out_LKJ_10_1.5$metrics_300$RMSE_d)) ##
corr_out_LKJ_10_1.5$metrics_3000$RMSE_d
sum(abs(corr_out_LKJ_10_1.5$metrics_3000$RMSE_d))
##
##
##
corr_out_LKJ_24_4 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "LKJ_24_4")]]
corr_out_LKJ_24_4$metrics_300$pair_label
corr_out_LKJ_24_4$metrics_300$RMSE_d
sum(abs(corr_out_LKJ_24_4$metrics_300$RMSE_d))  ##
corr_out_LKJ_24_4$metrics_3000$RMSE_d
sum(abs(corr_out_LKJ_24_4$metrics_3000$RMSE_d))
##
##
##
corr_out_TruncLKJ_10_1.5 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "TruncLKJ_10_1.5")]]
corr_out_TruncLKJ_10_1.5$metrics_300$pair_label
corr_out_TruncLKJ_10_1.5$metrics_300$RMSE_d
sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$RMSE_d))  ##
corr_out_TruncLKJ_10_1.5$metrics_3000$RMSE_d
sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$RMSE_d))
##
##
##
corr_out_TruncLKJ_24_4 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "TruncLKJ_24_4")]]
corr_out_TruncLKJ_24_4$metrics_300$pair_label
corr_out_TruncLKJ_24_4$metrics_300$RMSE_d
sum(abs(corr_out_TruncLKJ_24_4$metrics_300$RMSE_d))  ##
corr_out_TruncLKJ_24_4$metrics_3000$RMSE_d
sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$RMSE_d))
##
##
##
corr_out_mixedLKJ_10_1.5 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "mixedLKJ_10_1.5")]]
corr_out_mixedLKJ_10_1.5$metrics_300$pair_label
corr_out_mixedLKJ_10_1.5$metrics_300$RMSE_d
sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$RMSE_d))  ##
corr_out_mixedLKJ_10_1.5$metrics_3000$RMSE_d
sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$RMSE_d))
##
##
##
corr_out_mixedLKJ_24_4 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "mixedLKJ_24_4")]]
corr_out_mixedLKJ_24_4$metrics_300$pair_label
corr_out_mixedLKJ_24_4$metrics_300$RMSE_d
sum(abs(corr_out_mixedLKJ_24_4$metrics_300$RMSE_d))  ##
corr_out_mixedLKJ_24_4$metrics_3000$RMSE_d
sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$RMSE_d))
##
# plot_corrs <- corr_out_LKJ_10_1.5$plots$bias_heatmap + corr_out_LKJ_24_4$plots$bias_heatmap +
#               corr_out_TruncLKJ_10_1.5$plots$bias_heatmap + corr_out_TruncLKJ_24_4$plots$bias_heatmap +
#               corr_out_mixedLKJ_10_1.5$plots$bias_heatmap + corr_out_mixedLKJ_24_4$plots$bias_heatmap +
#               plot_layout(ncol = 1)
# plot_corrs
# ##
# ggsave(file.path(output_dir, paste0("Sim_study_corr_plot_DGM_", DGM, 
#                                     "model_type_", model_type, 
#                                     ".png")), 
#        plot_corrs, width = 9, height = 13, dpi = 150)


##
## ---- For tables - N = 300:
##
DGM
##
# sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d)) ## for all corr's
# sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2)
# round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d)) ##
# sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_LKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d), 2)
# round(min(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_LKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)) ##
# sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2)
# round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d)) ##
# sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2)
# round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)) ##
# sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2)
# round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d)) ##
# sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2)
# round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
## ---- For tables - N = 3000:
##
DGM
##
# sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d)) ##
# sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2)
# round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d)) ##
# sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_LKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d), 2)
# round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)) ##
# sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2)
# round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d)) ##
# sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2)
# round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)) ##
# sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2)
# round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d)) ##
# sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2)
# round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only







##
> ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 1
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.04
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.03
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.01
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] 0.01
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.01
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] 2.91
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 1.31
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 1.6
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] 2.24
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.96
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 1.28
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] 1.66
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.29
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 1.36
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] 1.31
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.18
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 1.13
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 1
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.06
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.02
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.04
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.04
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.04
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 1.2
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.47
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.72
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 1.12
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.45
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.67
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.2
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.37
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.57
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.32
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.23
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.55



##
> ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 2
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -2.39
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.61
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.78
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -2.76
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.7
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -2.06
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.2
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.29
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.5
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.02
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.01
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.03
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.3
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.58
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.72
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.83
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.67
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.16
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 2
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.66
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.1
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.56
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -1.02
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.18
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.83
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.41
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.05
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.47
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.88
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.08
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.8
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.93
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.41
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.51
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -1.17
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.39
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.78





##
> ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 3
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.5
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.15
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.35
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.74
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.17
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.57
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] 0.79
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.81
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.02
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] 0.08
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.56
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.48
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.35
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.11
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.24
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.75
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.13
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.61
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 3
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.01
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.31
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.3
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.17
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.31
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.47
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.55
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.51
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.04
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.27
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.45
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.18
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.06
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.01
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.08
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.1
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.15
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.25







##
> ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 4
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -2.69
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.57
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -2.11
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -3.08
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.71
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -2.37
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] 0.06
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.54
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.48
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.97
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.12
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.08
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.15
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.52
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.63
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.87
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.71
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.16
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 4
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -2.2
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.47
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.72
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -2.42
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.58
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.85
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.01
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.63
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.62
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.82
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.22
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.04
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.81
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.33
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.48
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -1.46
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.49
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.96
> ##

  
  
  
  
  > ##
  > ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 5
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.6
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.04
> round(sum((corr_out_LKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.64
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.94
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.08
> round(sum((corr_out_LKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.85
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] 1.16
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 1.14
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.01
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] 0.17
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.73
> round(sum((corr_out_TruncLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.56
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.06
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.09
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.15
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.73
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] -0.09
> round(sum((corr_out_mixedLKJ_24_4$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.64
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 5
> ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -1.05
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.09
> round(sum((corr_out_LKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.13
> ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_LKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -1.18
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.07
> round(sum((corr_out_LKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.25
> ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 1.07
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 1.18
> round(sum((corr_out_TruncLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.12
> ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.37
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.84
> round(sum((corr_out_TruncLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.47
> ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.05
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.09
> round(sum((corr_out_mixedLKJ_10_1.5$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.04
> ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.36
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.06
> round(sum((corr_out_mixedLKJ_24_4$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.42
> 
  
  
  
  




##
## ---- latent-trait model:
##
DGM <- 5
##
corr_out_gamma_1_1 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "gamma_1_1")]]
corr_out_gamma_1_1$metrics_300$pair_label
corr_out_gamma_1_1$metrics_300$RMSE_d
sum(abs(corr_out_gamma_1_1$metrics_300$RMSE_d))
corr_out_gamma_1_1$metrics_3000$RMSE_d
sum(abs(corr_out_gamma_1_1$metrics_3000$RMSE_d))
##
corr_out_Weibull_1.45_0.881_and_1.59_0.468 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "Weibull_1.45_0.881_and_1.59_0.468")]]
corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$pair_label
corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$RMSE_d
sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$RMSE_d))
corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$RMSE_d
sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$RMSE_d))
##
corr_out_Weibull_1.33_1.25_and_1.52_0.633 <- corr_analysis_list[[paste0("DGM_", DGM)]][[paste0("prior_", "Weibull_1.33_1.25_and_1.52_0.633")]]
corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$pair_label
corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$RMSE_d
sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$RMSE_d))
corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$RMSE_d
sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$RMSE_d))
##
# plot_corrs <- corr_out_gamma_1_1$plots$bias_heatmap + 
#   corr_out_Weibull_1.45_0.881_and_1.59_0.468$plots$bias_heatmap +
#   corr_out_Weibull_1.33_1.25_and_1.52_0.633$plots$bias_heatmap +
#   plot_layout(ncol = 1)
# plot_corrs
# ##
# ggsave(file.path(output_dir, paste0("Sim_study_corr_plot_DGM_", DGM, 
#                                     "model_type_", model_type, 
#                                     ".png")), 
#        plot_corrs, width = 9, height = 9, dpi = 150)


##
## ---- For tables - N = 300:
##
DGM
##
# sum(abs(corr_out_gamma_1_1$metrics_300$bias_d)) ## for all corr's
# sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_gamma_1_1$metrics_300$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d), 2)
# round(min(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_gamma_1_1$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_gamma_1_1$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_gamma_1_1$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)) ##
# sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2)
# round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)) ##
# sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2)
# round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2)
# round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2)
round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)), 2)  ## for all corr's
round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
## ---- For tables - N = 3000:
##
DGM
##
# sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d)) ##
# sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_gamma_1_1$metrics_3000$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d), 2)
# round(min(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_gamma_1_1$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)) ##
# sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2)
# round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
##
# sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)) ##
# sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
# sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
# round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2)
# round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2)
# round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2)
round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)), 2)  ## for all corr's
round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only

















> ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 1
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_300$bias_d)), 2)  ## for all corr's
[1] 1.61
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.71
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.89
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)), 2)  ## for all corr's
[1] 1.85
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.81
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 1.04
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)), 2)  ## for all corr's
[1] 2.34
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 1.07
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 1.27
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 1
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.37
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.15
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.22
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.62
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.24
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.38
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.63
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.24
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.39






##
> ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 2
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.35
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.16
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.52
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.6
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.14
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.74
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)), 2)  ## for all corr's
[1] 0.43
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.53
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.1
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 2
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.29
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.32
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.03
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.1
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.22
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.12
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.48
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.38
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.1
> 
  
  
  
  ##
  > ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 3
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_300$bias_d)), 2)  ## for all corr's
[1] 0.46
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.58
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.13
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.25
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.11
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.36
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.27
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.43
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.69
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 3
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.31
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.59
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.29
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.52
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.36
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.88
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.58
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.59





##
> ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 4
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_300$bias_d)), 2)  ## for all corr's
[1] 0.16
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.55
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.39
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.32
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.39
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.71
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)), 2)  ## for all corr's
[1] 1.21
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.99
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.22
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 4
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.28
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.68
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.4
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.01
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.52
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.53
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 1.15
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 1.04
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.11
> 
  
  
  
  
  
  ##
  > ## ---- For tables - N = 300:
  > ##
  > DGM
[1] 5
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d)) ## for all corr's
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_300$bias_d)), 2)  ## for all corr's
[1] 1.23
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 1.16
> round(sum((corr_out_gamma_1_1$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] 0.07
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d)), 2)  ## for all corr's
[1] -1.37
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.12
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -1.5
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d)), 2)  ## for all corr's
[1] -0.38
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.51
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_300$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.89
> ##
  > ## ---- For tables - N = 3000:
  > ##
  > DGM
[1] 5
> ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_gamma_1_1$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_gamma_1_1$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_gamma_1_1$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 1.51
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 1.69
> round(sum((corr_out_gamma_1_1$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.18
> ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d)), 2)  ## for all corr's
[1] -0.01
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 0.96
> round(sum((corr_out_Weibull_1.45_0.881_and_1.59_0.468$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.96
> ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)) ##
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])) ## for test-1 correlation pairs only
  > # sum(abs(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])) ## for tests 2-5 correlation pairs only
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4]), 2)
  > # round(min(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2) ; round(max(corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10]), 2)
  > round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d)), 2)  ## for all corr's
[1] 0.8
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[1:4])), 2) ## for test-1 correlation pairs only
[1] 1.38
> round(sum((corr_out_Weibull_1.33_1.25_and_1.52_0.633$metrics_3000$bias_d[5:10])), 2) ## for tests 2-5 correlation pairs only
[1] -0.58




  
  



true_Omega_d_DGMs_3_5
##
true_Omega_d_DGMs_2_4


## Define Se/Sp sets
## For DGM's 4 and 6:
Se_set_1 <- c(0.65, 0.55, 0.60, 0.65, 0.70)
Sp_set_1 <- c(0.99, 0.95, 0.90, 0.90, 0.85)

## For DGM's 5 and 7:
Se_set_2 <- c(0.925, 0.86, 0.87, 0.91, 0.86)
Sp_set_2 <- c(0.95, 0.81, 0.70, 0.67, 0.85)

## Define correlation structures
Omega_CI <- diag(n_tests)

## "Varied" structure - from LC-LT model with b = (0.36, 1.10, 1.10, 1.25, 1.50):
# LT_bs <- c(0.36, 1.10, 1.10, 1.25, 1.50)
LT_bs <- c(0.40, 0.75, 1.10, 0.80, 1.25)
Sigma_varied <- diag(n_tests) + t(t(LT_bs)) %*% (t(LT_bs))
Omega_varied <- cov2cor(Sigma_varied)
Omega_varied <- round(Omega_varied, 3)
##
LT_bs_half <- 0.5*LT_bs
Sigma_varied_half <- diag(n_tests) + t(t(LT_bs_half)) %*% (t(LT_bs_half))
Omega_varied_half <- cov2cor(Sigma_varied_half)
Omega_varied_half <- round(Omega_varied_half, 3)
##
true_Omega_nd_DGMs_2_4 <- Omega_varied_half
true_Omega_d_DGMs_2_4  <- Omega_varied
##
##
##
off_diag_1 <- Omega_varied[lower.tri(Omega_varied)]
off_diag_1
mean(off_diag_1) ; median(off_diag_1)
sd(off_diag_1)
min(off_diag_1) ; max(off_diag_1)
max(off_diag_1) - min(off_diag_1)
# ##
# off_diag_1_half <- Omega_varied_half[lower.tri(Omega_varied_half)]
# off_diag_1_half
# sd(off_diag_1_half)
# min(off_diag_1_half) ; max(off_diag_1_half)
# max(off_diag_1_half) - min(off_diag_1_half)
##
## "Highly varied" structure - only from LC-MVP model:
##
Sigma_highly_varied <- matrix(c(1,       0.10,    0.10,    0.10,    0.10,
                                0.10,    1,       0.50,    0.25,    0.15,
                                0.10,    0.50,    1,       0.40,    0.35,
                                0.10,    0.25,    0.40,    1,       0.65,
                                0.10,    0.15,    0.35,    0.65,    1),
                              n_tests, n_tests)
Omega_highly_varied <- cov2cor(Sigma_highly_varied)
##
Sigma_highly_varied_half <- 0.5*Sigma_highly_varied
diag(Sigma_highly_varied_half) <- rep(1, n_tests)
Omega_highly_varied_half <- cov2cor(Sigma_highly_varied_half)
##
true_Omega_nd_DGMs_3_5 <- Omega_highly_varied_half
true_Omega_d_DGMs_3_5  <- Omega_highly_varied
##




# require(matrixcalc)
# 
# is.positive.definite(Omega_varied)
# is.positive.definite(Omega_varied_half)
# ##
# 
# ##
# is.positive.definite(Omega_highly_varied)
# is.positive.definite(Omega_highly_varied_half)
# 
off_diag_2 <- Sigma_highly_varied[lower.tri(Sigma_highly_varied)]
mean(off_diag_2) ; median(off_diag_2)
sd(off_diag_2)
min(off_diag_2) ; max(off_diag_2)
max(off_diag_2) - min(off_diag_2)






## bias is:    bias_nd[p] <- mean(est_nd) - true_val_nd
## so, if bias is NEGATIVE -> mean(est_nd) < true_val_nd -> UNDER-ESTIMATE of corr 

# View metrics table
print(corr_analysis$metrics)

##
## ---- Display plots:
##
corr_analysis$plots$bias_heatmap
corr_analysis$plots$comparison
##
corr_analysis$plots$combined







## 
# str(complete_results_list)
# length(complete_results_list)
# ##

# complete_results_list_subset <- list()
# 
# for (i in 1:5) { 
#   complete_results_list_subset[[i]] <-  complete_results_list[[i]]
# }



complete_results_list[[11]]$efficiency_info
complete_results_list[[11]]$divergences
##
metrics <- compute_simulation_metrics(complete_results_list = complete_results_list,
                                      n_tests = 5,
                                      true_vals_list_for_each_DGM = true_vals_list_for_each_DGM)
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
max_RMSE <- max(MCSE_RMSE_Se_Sp_prev)
max_RMSE*100
# ##
# complete_results_list[[2]]$efficiency_info$n_iter
# complete_results_list[[2]]$efficiency_info$time_burnin
# complete_results_list[[2]]$efficiency_info$time_sampling
# complete_results_list[[2]]$efficiency_info$time_total
# ##
# metrics$by_test

# Create nice tables
tables <- create_metrics_summary_table(metrics = metrics,
                                       n_tests = n_tests)


min_sim_size_RMSE <- calc_min_sim_size_RMSE(metrics = metrics,
                       target_MCSE_RMSE = 0.25/100,
                       n_tests = 5)
min_sim_size_RMSE
metrics$n_sims

metrics$n_sims - min_sim_size_RMSE

# calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.125/100, n_tests = 5)

metrics$n_sims
metrics$n_excluded
N
DGM_value
prior_name_value
ifelse(grepl("Trunc", prior_name_value), "TRUE", "FALSE")
ifelse(grepl("with_zeros", prior_name_value), "TRUE", "FALSE")





BayesMVPtest:::compute_equivalent_ESS(N = 500,
                                      N_new = 5000,
                                      ESS_observed = 2000)
##
# Original: N = 500 studies, ESS = 2000
# New:      N = 5000 studies
# 
# Equivalent ESS for same MC error:
# Conservative (SD ∝ 1/N^0.33): ESS ≈ 438
# Typical      (SD ∝ 1/N^0.50): ESS ≈ 200
# Optimistic   (SD ∝ 1/N^1.00): ESS ≈ 20
##
N_sim_for_N_500 <- 1000
N_sim_for_N_5000 <- 250

## Example usage matching the setup:
runtime_est <- estimate_LC_MVP_sim_study_runtime(
  n_cores = 196,
  n_chains = 4,
  N_sim_per_scenario_per_N = c(N_sim_for_N_500, N_sim_for_N_5000),  
  N_sample_sizes = c(500, 5000),
  # parallel_scaling_factor = 1.33,
  parallel_scaling_factor = 1.75,
  verbose = TRUE
)

## MetaOrdDTA::compute_equivalent_ESS(N = 500, N_new = 5000, ESS_observed = 1000)

outs <-    estimate_runtime_varying_sims()



# 
# ##
# ## ----- N = 500: -------------------------------------------------------------------------------
# ##
# # ## ---- DGM = 1; N = 500:
# # calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.25/100, n_tests = 5)
# # [1] 231
# 
# 
# # ## ---- DGM = 2; N = 500:
# # > calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.25/100, n_tests = 5)
# # [1] 841
# 
# 
# 
# # # ## ---- DGM = 6; N = 500
# # calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.25/100, n_tests = 5)
# # [1] 719
# # > metrics$n_sims
# # [1] 29
# # > metrics$n_excluded
# # [1] 1
# # > N
# # [1] 500
# # > DGM_value
# # [1] 6
# # > prior_name
# # [1] "LKJ_24_4"
# # > ifelse(grepl("Trunc", prior_name), "TRUE", "FALSE")
# # [1] "FALSE"
# # > ifelse(grepl("with_zeros", prior_name), "TRUE", "FALSE")
# # [1] "FALSE"
# # > 
# #   
#   
#   
# 
# ##
# ## ----- N = 5000:  ------------------------------------------------------------------------------
# ##
# ## ---- DGM = 1; N = 5000: 
# # > calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.25/100, n_tests = 5)
# # [1] 57
# 
#  
# ## ---- DGM = 2; N = 5000: 
# # calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.25/100, n_tests = 5)
# # [1] 241
# 
# 
# ## ---- DGM = 3; N = 5000: 
# # calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.25/100, n_tests = 5)
# # [1] 156
# # > metrics$n_sims
# # [1] 12
# # > metrics$n_excluded
# # [1] 18
# # > 
# 
# ## ---- DGM = 4; N = 5000: 
# # > calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.25/100, n_tests = 5)
# # [1] 282
# # > metrics$n_sims
# # [1] 9
# # > metrics$n_excluded
# # [1] 21
# 
# ## ---- DGM = 5; N = 5000: 
# # > calc_min_sim_size_RMSE(metrics = metrics, target_MCSE_RMSE = 0.25/100, n_tests = 5)
# # [1] 178
# # > metrics$n_sims
# # [1] 12
# # > metrics$n_excluded
# # [1] 16
# # > 
# 
# ## ---- DGM = 6; N = 5000: 
# 
# 
# 
# 
# 






# # Se - test 1 - DGM's 1-5:
# prior_analysis <- analyze_Se_Sp_prior(
#   Se_mean = 0.385,
#   Se_sd = 0.45,
#   ##
#   Sp_mean = 2.33,
#   Sp_sd = 0.5,
#   ##
#   test_idx = 1,
#   make_plot = TRUE,
#   plot_title = "DGM 1 Priors"
# )
# Test 1 - SENSITIVITY:
#   Probit: N(0.385, 0.450)
# Probability scale:
#   Mean: 0.638 (SD: 0.153)
# 2.5%: 0.313
# 50%:  0.649
# 97.5%: 0.895
# 
# Test 1 - SPECIFICITY:
#   Probit: N(2.330, 0.500)
# Probability scale:
#   Mean: 0.982 (SD: 0.025)
# 2.5%: 0.914
# 50%:  0.990
# 97.5%: 1.000
# 
# 
# 
# # Se - tests 2-5 - DGM's 1-5:
# prior_analysis <- analyze_Se_Sp_prior(
#   Se_mean = 0.50,
#   Se_sd = 0.55,
#   ##
#   Sp_mean = 1.25,
#   Sp_sd = 0.50,
#   ##
#   test_idx = 1,
#   make_plot = TRUE,
#   plot_title = "DGM 1 Priors"
# )
# 
# 
# Test 1 - SENSITIVITY:
#   Probit: N(0.500, 0.550)
# Probability scale:
#   Mean: 0.669 (SD: 0.178)
# 2.5%: 0.280
# 50%:  0.693
# 97.5%: 0.942
# 
# Test 1 - SPECIFICITY:
#   Probit: N(1.250, 0.500)
# Probability scale:
#   Mean: 0.869 (SD: 0.100)
# 2.5%: 0.609
# 50%:  0.897
# 97.5%: 0.987
# > 


# 
# # Se - test 1 - DGM 6:
# prior_analysis <- analyze_Se_Sp_prior(
#   Se_mean = 1.30,
#   Se_sd = 0.5,
#   ##
#   Sp_mean = 1.30,
#   Sp_sd = 0.5,
#   ##
#   test_idx = 1,
#   make_plot = TRUE,
#   plot_title = "DGM 1 Priors"
# )
# ##
# # Test 1 - SENSITIVITY:
# #   Probit: N(1.280, 0.500)
# # Probability scale:
# #   Mean: 0.873 (SD: 0.098)
# # 2.5%: 0.621
# # 50%:  0.899
# # 97.5%: 0.987
# # 
# # Test 1 - SPECIFICITY:
# #   Probit: N(1.280, 0.500)
# # Probability scale:
# #   Mean: 0.873 (SD: 0.100)
# # 2.5%: 0.620
# # 50%:  0.900
# # 97.5%: 0.988
# 
# 
# # Se - tests 2-5 - DGM 6:
# prior_analysis <- analyze_Se_Sp_prior(
#   Se_mean = 1.25,
#   Se_sd = 0.6,
#   ##
#   Sp_mean = 1.0,
#   Sp_sd = 0.6,
#   ##
#   test_idx = 1,
#   make_plot = TRUE,
#   plot_title = "DGM 1 Priors"
# )
# ##
# Test 1 - SENSITIVITY:
#   Probit: N(1.250, 0.600)
# Probability scale:
#   Mean: 0.857 (SD: 0.126)
# 2.5%: 0.528
# 50%:  0.894
# 97.5%: 0.993
# 
# Test 1 - SPECIFICITY:
#   Probit: N(1.000, 0.600)
# Probability scale:
#   Mean: 0.804 (SD: 0.148)
# 2.5%: 0.432
# 50%:  0.839
# 97.5%: 0.985
# 
# 
# 
# 








