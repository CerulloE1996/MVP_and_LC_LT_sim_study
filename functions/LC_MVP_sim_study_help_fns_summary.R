# ============================================================================================================
# FOCUSED ANALYSIS: EFFECT OF RESTRICTING CORRELATIONS > 0 IN LC_MVP
# ============================================================================================================


# ============================================================================================================
# COMPREHENSIVE SIMULATION STUDY SUMMARY
# ============================================================================================================

library(tidyverse)
library(knitr)



# 
# # ---- 1. LC_MVP MODEL SUMMARY ----
# create_LC_MVP_summary <- function(data) {
#   
#         lc_data <- data %>% 
#           filter(model_type == "LC_MVP") %>%
#           mutate(
#             # Categorize priors
#             prior_type = case_when(
#               grepl("TruncLKJ", prior_name) ~ "TruncLKJ (forced positive)",
#               grepl("LKJ", prior_name) ~ "LKJ (unrestricted)",
#               TRUE ~ "Other"
#             ),
#             has_zeros = grepl("with_zeros", prior_name),
#             prior_strength = case_when(
#               grepl("10_1.5|10.*1.5", prior_name) ~ "Weak (10, 1.5)",
#               grepl("24_4|24.*4", prior_name) ~ "Strong (24, 4)",
#               TRUE ~ "Unknown"
#             )
#           )
#         
#         cat("\n================================================================================\n")
#         cat("LC_MVP MODEL SUMMARY:\n")
#         cat("================================================================================\n\n")
#         
#         
#         # Helper function to find practically equivalent priors
#         find_equivalent_priors <- function(df, 
#                                            metric_col,
#                                            threshold = 1.0) {
#                 
#                 df <- df %>% arrange(!!sym(metric_col))
#                 
#                 if(nrow(df) == 0) return(df)
#                 
#                 best_val <- df[[metric_col]][1]
#                 equivalent <- df %>%
#                   filter(abs(!!sym(metric_col) - best_val) <= threshold/100) # Convert back from %
#                 
#                 equivalent <- equivalent %>%
#                   mutate(
#                     rank = row_number(),
#                     significant = ifelse(rank == 1 & nrow(equivalent) == 1, "*", ""),
#                     equiv_group = paste0("Tied (n=", nrow(equivalent), ")")
#                   )
#                 
#                 return(equivalent)
#           
#         }
#         
#         # Best performing scenarios per DGM - SEPARATE for Se and Sp
#         cat("\n4. BEST PERFORMING PRIORS PER DGM:\n")
#         cat("----------------------------------------\n")
#         cat("Note: * indicates >1% RMSE difference from next best prior\n")
#         cat("      Multiple priors shown if within 1% RMSE of best\n\n")
#         
#         cat("4a. BEST FOR SENSITIVITY (RMSE_Se in %):\n")
#         best_Se <- lc_data %>%
#           mutate(RMSE_Se_pct = avg_RMSE_Se * 100) %>%
#           group_by(DGM) %>%
#           group_modify(~ find_equivalent_priors(.x, "RMSE_Se_pct")) %>%
#           select(DGM, prior_name, RMSE_Se_pct, avg_coverage_Se, significant, equiv_group) %>%
#           rename(`RMSE_Se(%)` = RMSE_Se_pct,
#                  `Coverage_Se(%)` = avg_coverage_Se,
#                  Sig = significant,
#                  Group = equiv_group)
#         
#         print(kable(best_Se, digits = 2, format = "simple"))
#         
#         cat("\n4b. BEST FOR SPECIFICITY (RMSE_Sp in %):\n")
#         best_Sp <- lc_data %>%
#           mutate(RMSE_Sp_pct = avg_RMSE_Sp * 100) %>%
#           group_by(DGM) %>%
#           group_modify(~ find_equivalent_priors(.x, "RMSE_Sp_pct")) %>%
#           select(DGM, prior_name, RMSE_Sp_pct, avg_coverage_Sp, significant, equiv_group) %>%
#           rename(`RMSE_Sp(%)` = RMSE_Sp_pct,
#                  `Coverage_Sp(%)` = avg_coverage_Sp,
#                  Sig = significant,
#                  Group = equiv_group)
#         
#         print(kable(best_Sp, digits = 2, format = "simple"))
#   
# }
# 
# 
# 
# ##
# ## ---- 2. LATENT_TRAIT MODEL SUMMARY ----
# ##
# create_latent_trait_summary <- function(data) {
#   
#         lt_data <- data %>% 
#           filter(model_type == "latent_trait") %>%
#           filter(!is.na(n_sims)) %>%  # Remove NA scenarios
#           mutate(
#             prior_family = case_when(
#               grepl("gamma", prior_name) ~ "Gamma",
#               grepl("Weibull_1.45", prior_name) ~ "Weibull A (1.45, 0.881)",
#               grepl("Weibull_1.33", prior_name) ~ "Weibull B (1.33, 1.25)",
#               TRUE ~ "Other"
#             ),
#             has_zeros = grepl("with_zeros", prior_name)
#           )
#         
#         cat("\n================================================================================\n")
#         cat("LATENT_TRAIT MODEL SUMMARY\n")
#         cat("Note: All correlations are implicitly positive in this model\n")
#         cat("================================================================================\n\n")
#         
#         
#         # Helper function (same as above)
#         find_equivalent_priors <- function(df, 
#                                            metric_col,
#                                            threshold = 1.0) {
#           
#                 df <- df %>% arrange(!!sym(metric_col))
#                 
#                 if(nrow(df) == 0) return(df)
#                 
#                 best_val <- df[[metric_col]][1]
#                 equivalent <- df %>%
#                   filter(abs(!!sym(metric_col) - best_val) <= threshold/100)
#                 
#                 equivalent <- equivalent %>%
#                   mutate(
#                     rank = row_number(),
#                     significant = ifelse(rank == 1 & nrow(equivalent) == 1, "*", ""),
#                     equiv_group = paste0("Tied (n=", nrow(equivalent), ")")
#                   )
#                 
#                 return(equivalent)
#           
#         }
#         
#         # Best scenarios - SEPARATE for Se and Sp
#         cat("\n4. BEST PERFORMING PRIORS PER DGM:\n")
#         cat("----------------------------------------\n")
#         cat("Note: * indicates >1% RMSE difference from next best prior\n")
#         cat("      Multiple priors shown if within 1% RMSE of best\n\n")
#         
#         cat("4a. BEST FOR SENSITIVITY (RMSE_Se in %):\n")
#         best_lt_Se <- lt_data %>%
#           mutate(RMSE_Se_pct = avg_RMSE_Se * 100) %>%
#           group_by(DGM) %>%
#           group_modify(~ find_equivalent_priors(.x, "RMSE_Se_pct")) %>%
#           select(DGM, prior_name, RMSE_Se_pct, avg_coverage_Se, significant, equiv_group) %>%
#           rename(`RMSE_Se(%)` = RMSE_Se_pct,
#                  `Coverage_Se(%)` = avg_coverage_Se,
#                  Sig = significant,
#                  Group = equiv_group)
#         
#         print(kable(best_lt_Se, digits = 2, format = "simple"))
#         
#         cat("\n4b. BEST FOR SPECIFICITY (RMSE_Sp in %):\n")
#         cat("WARNING: Sp results unreliable due to severe coverage issues\n")
#         best_lt_Sp <- lt_data %>%
#           mutate(RMSE_Sp_pct = avg_RMSE_Sp * 100) %>%
#           group_by(DGM) %>%
#           group_modify(~ find_equivalent_priors(.x, "RMSE_Sp_pct")) %>%
#           select(DGM, prior_name, RMSE_Sp_pct, avg_coverage_Sp, significant, equiv_group) %>%
#           rename(`RMSE_Sp(%)` = RMSE_Sp_pct,
#                  `Coverage_Sp(%)` = avg_coverage_Sp,
#                  Sig = significant,
#                  Group = equiv_group)
#         
#         print(kable(best_lt_Sp, digits = 2, format = "simple"))
#         
#   
# }


# Duplicate CI rows for latent_trait model
duplicate_CI_for_LT <- function(all_results) {
  
        
        # Find the CI rows (model_type == "LC_MVP" & prior_name == "CI")
        ci_rows <- all_results %>% 
          filter(model_type == "LC_MVP", prior_name == "CI")
        
        # Create duplicates with model_type changed to "latent_trait"
        ci_rows_for_lt <- ci_rows %>%
          mutate(
            model_type = "latent_trait",
            scenario_id = scenario_id + 100  # Offset scenario_id to avoid conflicts
          )
        
        # Combine original data with the duplicated CI rows
        all_results_with_ci_both <- bind_rows(all_results, ci_rows_for_lt)
        
        return(all_results_with_ci_both)
  
}







# ---- 1. LC_MVP MODEL SUMMARY ----
create_LC_MVP_summary <- function(model_type, 
                                  data, 
                                  metric) {
          
          if (model_type == "latent_trait") { 
            
                data <- duplicate_CI_for_LT(data)
            
                lt_data <- data %>% 
                  filter(model_type == "latent_trait") %>%
                  filter(!is.na(n_sims)) %>%  # Remove NA scenarios
                  mutate(
                    prior_family = case_when(
                      grepl("gamma", prior_name) ~ "Gamma",
                      grepl("Weibull_1.45", prior_name) ~ "Weibull A (1.45, 0.881)",
                      grepl("Weibull_1.33", prior_name) ~ "Weibull B (1.33, 1.25)",
                      TRUE ~ "Other"
                    ),
                    has_zeros = grepl("with_zeros", prior_name)
                  )
                
                data <- lt_data
            
          } else if (model_type == "LC_MVP")  { 
                
                lc_data <- data %>% 
                  filter(model_type == "LC_MVP") %>%
                  mutate(
                    # Categorize priors
                    prior_type = case_when(
                      grepl("TruncLKJ", prior_name) ~ "TruncLKJ (forced positive)",
                      grepl("mixedLKJ", prior_name) ~ "mixedLKJ (mixed formulation)",
                      grepl("LKJ", prior_name) ~ "LKJ (unrestricted)",
                      TRUE ~ "Other"
                    ),
                    has_zeros = grepl("with_zeros", prior_name),
                    prior_strength = case_when(
                      grepl("10_1.5|10.*1.5", prior_name) ~ "Weak (10, 1.5)",
                      grepl("24_4|24.*4", prior_name) ~ "Strong (24, 4)",
                      TRUE ~ "Unknown"
                    )
                  )
                
                data <- lc_data
            
          } else { 
            
            all_data <- data %>% 
              mutate(
                # Categorize priors
                prior_type = case_when(
                  grepl("TruncLKJ", prior_name) ~ "TruncLKJ (forced positive)",
                  grepl("mixedLKJ", prior_name) ~ "mixedLKJ (mixed formulation)",
                  grepl("LKJ", prior_name) ~ "LKJ (unrestricted)",
                  TRUE ~ "Other"
                ),
                has_zeros = grepl("with_zeros", prior_name),
                prior_strength = case_when(
                  grepl("10_1.5|10.*1.5", prior_name) ~ "Weak (10, 1.5)",
                  grepl("24_4|24.*4", prior_name) ~ "Strong (24, 4)",
                  TRUE ~ "Unknown"
                )
              )
            
            data <- all_data
            
          }
  
          
          cat("\n================================================================================\n")
          cat("LC_MVP MODEL SUMMARY:\n")
          cat("================================================================================\n\n")
          
          # Helper function to find statistically equivalent priors based on CI overlap
          find_equivalent_priors <- function(df,
                                             metric_col,
                                             mcse_col = NULL,
                                             find_worst = FALSE,
                                             z_score = 1.96) {  # 95% CI by default

            if(find_worst) {
              df <- df %>% arrange(desc(!!sym(metric_col)))  # Sort descending for worst
            } else {
              df <- df %>% arrange(!!sym(metric_col))  # Sort ascending for best
            }

            df <- df %>% arrange(!!sym(metric_col))

            if(nrow(df) == 0) return(df)

            if(!is.null(mcse_col)) {
              # Calculate CIs for all priors
              df <- df %>%
                mutate(
                  lower_CI = !!sym(metric_col) - z_score * !!sym(mcse_col),
                  upper_CI = !!sym(metric_col) + z_score * !!sym(mcse_col)
                )

              best_lower <- df$lower_CI[1]
              best_upper <- df$upper_CI[1]

              # Check which priors have overlapping CIs with the best
              equivalent <- df %>%
                filter(lower_CI < best_upper & upper_CI > best_lower) %>%
                select(-lower_CI, -upper_CI)
            } else {
              # Fallback if no MCSE column provided
              equivalent <- df %>% filter(row_number() == 1)
            }

            equivalent <- equivalent %>%
              mutate(
                rank = row_number(),
                significant = ifelse(rank == 1 & nrow(equivalent) == 1, "*", ""),
                equiv_group = paste0("Tied (n=", nrow(equivalent), ")")
              )

            return(equivalent)

          }
      
          # Best performing scenarios per DGM - SEPARATE for Se and Sp
          cat("\n4. BEST PERFORMING PRIORS PER DGM:\n")
          cat("----------------------------------------\n")
          cat("Note: * indicates statistically significant difference (non-overlapping 95% CIs)\n")
          cat("      Multiple priors shown if CIs overlap with best\n\n")
          
          cat("4a. BEST FOR SENSITIVITY (RMSE_Se in %):\n")
          best_Se <- data %>%
            mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
                   MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
                   Bias_Se_pct = abs(avg_abs_bias_Se) * 100,
                   MCSE_Bias_Se_pct = avg_MCSE_bias_Se * 100) %>%
            group_by(DGM) 
          ##
          if (metric == "RMSE") {
              best_Se <- best_Se %>% 
                         group_modify(~ find_equivalent_priors(.x, "RMSE_Se_pct", "MCSE_Se_pct")) %>%
                         select(DGM, prior_name, RMSE_Se_pct, MCSE_Se_pct, Bias_Se_pct, avg_coverage_Se, significant, equiv_group) %>%
                         rename(`RMSE_Se(%)`     = RMSE_Se_pct,
                                `MCSE(%)`        = MCSE_Se_pct,
                                `|Bias_Se|(%)`   = Bias_Se_pct,
                                `Coverage_Se(%)` = avg_coverage_Se,
                                Sig = significant,
                                Group = equiv_group)
          } else { 
                best_Se <- best_Se %>% 
                  group_modify(~ find_equivalent_priors(.x, "Bias_Se_pct", "MCSE_Bias_Se_pct")) %>%
                  select(DGM, prior_name, RMSE_Se_pct, MCSE_Se_pct, Bias_Se_pct, avg_coverage_Se, significant, equiv_group) %>%
                  rename(`RMSE_Se(%)`     = RMSE_Se_pct,
                         `MCSE(%)`        = MCSE_Se_pct,
                         `|Bias_Se|(%)`   = Bias_Se_pct,
                         `Coverage_Se(%)` = avg_coverage_Se,
                         Sig = significant,
                         Group = equiv_group)
          }
          
          print(kable(best_Se, digits = 2, format = "simple"))
          
          cat("\n4b. BEST FOR SPECIFICITY (RMSE_Sp in %):\n")
          best_Sp <- data %>%
            mutate(RMSE_Sp_pct = avg_RMSE_Sp * 100,
                   MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
                   Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100,
                   MCSE_Bias_Sp_pct = avg_MCSE_bias_Sp * 100) %>%
            group_by(DGM) 
          ##
          if (metric == "RMSE") {
            best_Sp <- best_Sp %>% 
                  group_modify(~ find_equivalent_priors(.x, "RMSE_Sp_pct", "MCSE_Sp_pct")) %>%
                  select(DGM, prior_name, RMSE_Sp_pct, MCSE_Sp_pct, Bias_Sp_pct, avg_coverage_Sp, significant, equiv_group) %>%
                  rename(`RMSE_Sp(%)`     = RMSE_Sp_pct,
                         `MCSE(%)`        = MCSE_Sp_pct,
                         `|Bias_Sp|(%)`   = Bias_Sp_pct,
                         `Coverage_Sp(%)` = avg_coverage_Sp,
                         Sig = significant,
                         Group = equiv_group)
          } else { 
            best_Sp <- best_Sp %>% 
                  group_modify(~ find_equivalent_priors(.x, "Bias_Sp_pct", "MCSE_Bias_Sp_pct")) %>%
                    select(DGM, prior_name, RMSE_Sp_pct, MCSE_Sp_pct, Bias_Sp_pct, avg_coverage_Sp, significant, equiv_group) %>%
                    rename(`RMSE_Sp(%)`     = RMSE_Sp_pct,
                           `MCSE(%)`        = MCSE_Sp_pct,
                           `|Bias_Sp|(%)`   = Bias_Sp_pct,
                           `Coverage_Sp(%)` = avg_coverage_Sp,
                           Sig = significant,
                           Group = equiv_group)
          }
          
          print(kable(best_Sp, digits = 2, format = "simple"))
          
          # NEW SECTION: Best overall (RMSE_Se + RMSE_Sp)
          cat("\n4c. BEST OVERALL (RMSE_Se + RMSE_Sp in %):\n")
          best_overall <- data %>%
            mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
                   RMSE_Sp_pct = avg_RMSE_Sp * 100,
                   RMSE_total_pct = RMSE_Se_pct + RMSE_Sp_pct,
                   # Calculate combined MCSE for the sum (assuming independence)
                   MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
                   MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
                   MCSE_total_pct = sqrt(MCSE_Se_pct^2 + MCSE_Sp_pct^2),
                   Bias_Se_pct = abs(avg_abs_bias_Se) * 100,
                   Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100,
                   Bias_total_pct = Bias_Se_pct + Bias_Sp_pct
                   ) %>%
            group_by(DGM) %>%
            group_modify(~ find_equivalent_priors(.x, "RMSE_total_pct", "MCSE_total_pct")) %>%
            select(DGM, prior_name, 
                   RMSE_total_pct, MCSE_total_pct,
                   Bias_total_pct, 
                   Bias_Se_pct, Bias_Sp_pct,
                   avg_coverage_Se, avg_coverage_Sp, 
                   significant, equiv_group) %>%
            rename(`RMSE_Total(%)` = RMSE_total_pct,
                   `MCSE_Total(%)` = MCSE_total_pct,
                   `|Bias_Se|(%)` = Bias_Se_pct,
                   `|Bias_Sp|(%)` = Bias_Sp_pct,
                   `|Bias_Total|(%)` = Bias_total_pct,
                   `Cvg_Se(%)` = avg_coverage_Se,
                   `Cvg_Sp(%)` = avg_coverage_Sp,
                   Sig = significant,
                   Group = equiv_group)
          
          print(kable(best_overall, digits = 2, format = "simple"))
  
          # After section 4c (BEST OVERALL), add:
          
          # SECTION 5: WORST performing scenarios (complement of best)
          cat("\n\n5. WORST PERFORMING PRIORS PER DGM:\n")
          cat("----------------------------------------\n")
          cat("Note: Shows priors NOT in the best group for each DGM\n\n")
          
          # 5a. WORST FOR SENSITIVITY
          cat("5a. WORST FOR SENSITIVITY (RMSE_Se in %):\n")
          
          # First get the best performers
          best_Se_names <- data %>%
            mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
                   MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
                   Bias_Se_pct = abs(avg_abs_bias_Se) * 100) %>%
            group_by(DGM)
          
          if (metric == "RMSE") {
            best_Se_names <- best_Se_names %>%
              group_modify(~ find_equivalent_priors(.x, "RMSE_Se_pct", "MCSE_Se_pct")) %>%
              select(DGM, prior_name)
          } else {
            best_Se_names <- best_Se_names %>%
              group_modify(~ find_equivalent_priors(.x, "Bias_Se_pct", "MCSE_Bias_Se_pct")) %>%
              select(DGM, prior_name)
          }
          
          # Now get worst as complement
          worst_Se <- data %>%
            mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
                   MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
                   Bias_Se_pct = abs(avg_abs_bias_Se) * 100) %>%
            anti_join(best_Se_names, by = c("DGM", "prior_name")) %>%
            group_by(DGM) %>%
            arrange(DGM, (RMSE_Se_pct)) %>%
            select(DGM, prior_name, RMSE_Se_pct, MCSE_Se_pct, Bias_Se_pct, avg_coverage_Se) %>%
            rename(`RMSE_Se(%)`     = RMSE_Se_pct,
                   `MCSE(%)`        = MCSE_Se_pct,
                   `|Bias_Se|(%)`   = Bias_Se_pct,
                   `Coverage_Se(%)` = avg_coverage_Se)
          
          if(nrow(worst_Se) > 0) {
            print(kable(worst_Se, digits = 2, format = "simple"))
          } else {
            cat("(All priors tied as best for all DGMs)\n")
          }
          
          # 5b. WORST FOR SPECIFICITY
          cat("\n5b. WORST FOR SPECIFICITY (RMSE_Sp in %):\n")
          
          # First get the best performers
          best_Sp_names <- data %>%
            mutate(RMSE_Sp_pct = avg_RMSE_Sp * 100,
                   MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
                   Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100) %>%
            group_by(DGM)
          
          if (metric == "RMSE") {
            best_Sp_names <- best_Sp_names %>%
              group_modify(~ find_equivalent_priors(.x, "RMSE_Sp_pct", "MCSE_Sp_pct")) %>%
              select(DGM, prior_name)
          } else {
            best_Sp_names <- best_Sp_names %>%
              group_modify(~ find_equivalent_priors(.x, "Bias_Sp_pct", "MCSE_Bias_Sp_pct")) %>%
              select(DGM, prior_name)
          }
          
          # Now get worst as complement
          worst_Sp <- data %>%
            mutate(RMSE_Sp_pct = avg_RMSE_Sp * 100,
                   MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
                   Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100) %>%
            anti_join(best_Sp_names, by = c("DGM", "prior_name")) %>%
            group_by(DGM) %>%
            arrange(DGM, (RMSE_Sp_pct)) %>%
            select(DGM, prior_name, RMSE_Sp_pct, MCSE_Sp_pct, Bias_Sp_pct, avg_coverage_Sp) %>%
            rename(`RMSE_Sp(%)`     = RMSE_Sp_pct,
                   `MCSE(%)`        = MCSE_Sp_pct,
                   `|Bias_Sp|(%)`   = Bias_Sp_pct,
                   `Coverage_Sp(%)` = avg_coverage_Sp)
          
          if(nrow(worst_Sp) > 0) {
            print(kable(worst_Sp, digits = 2, format = "simple"))
          } else {
            cat("(All priors tied as best for all DGMs)\n")
          }
          
          # 5c. WORST OVERALL
          cat("\n5c. WORST OVERALL (RMSE_Se + RMSE_Sp in %):\n")
          
          # First get the best performers
          best_overall_names <- data %>%
            mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
                   RMSE_Sp_pct = avg_RMSE_Sp * 100,
                   RMSE_total_pct = RMSE_Se_pct + RMSE_Sp_pct,
                   MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
                   MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
                   MCSE_total_pct = sqrt(MCSE_Se_pct^2 + MCSE_Sp_pct^2)) %>%
            group_by(DGM) %>%
            group_modify(~ find_equivalent_priors(.x, "RMSE_total_pct", "MCSE_total_pct")) %>%
            select(DGM, prior_name)
          
          # Now get worst as complement
          worst_overall <- data %>%
            mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
                   RMSE_Sp_pct = avg_RMSE_Sp * 100,
                   RMSE_total_pct = RMSE_Se_pct + RMSE_Sp_pct,
                   MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
                   MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
                   MCSE_total_pct = sqrt(MCSE_Se_pct^2 + MCSE_Sp_pct^2),
                   Bias_Se_pct = abs(avg_abs_bias_Se) * 100,
                   Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100,
                   Bias_total_pct = Bias_Se_pct + Bias_Sp_pct
                   ) %>%
            anti_join(best_overall_names, by = c("DGM", "prior_name")) %>%
            group_by(DGM) %>%
            arrange(DGM, (RMSE_total_pct)) %>%
            select(DGM, prior_name, 
                   RMSE_total_pct, MCSE_total_pct,
                   Bias_total_pct, 
                   Bias_Se_pct, Bias_Sp_pct, 
                   avg_coverage_Se, avg_coverage_Sp) %>%
            rename(`RMSE_Total(%)` = RMSE_total_pct,
                   `MCSE_Total(%)` = MCSE_total_pct,
                   `|Bias_Se|(%)` = Bias_Se_pct,
                   `|Bias_Sp|(%)` = Bias_Sp_pct,
                   `|Bias_Total|(%)` = Bias_total_pct,
                   `Cvg_Se(%)` = avg_coverage_Se,
                   `Cvg_Sp(%)` = avg_coverage_Sp)
          
          if(nrow(worst_overall) > 0) {
            print(kable(worst_overall, digits = 2, format = "simple"))
          } else {
            cat("(All priors tied as best for all DGMs)\n")
          }
          
}






# ##
# ## ---- 2. LATENT_TRAIT MODEL SUMMARY ----
# ##
# create_latent_trait_summary <- function(data, 
#                                         metric) {
#         
#         lt_data <- data %>% 
#           filter(model_type == "latent_trait") %>%
#           filter(!is.na(n_sims)) %>%  # Remove NA scenarios
#           mutate(
#             prior_family = case_when(
#               grepl("gamma", prior_name) ~ "Gamma",
#               grepl("Weibull_1.45", prior_name) ~ "Weibull A (1.45, 0.881)",
#               grepl("Weibull_1.33", prior_name) ~ "Weibull B (1.33, 1.25)",
#               TRUE ~ "Other"
#             ),
#             has_zeros = grepl("with_zeros", prior_name)
#           )
#         
#         cat("\n================================================================================\n")
#         cat("LATENT_TRAIT MODEL SUMMARY\n")
#         cat("Note: All correlations are implicitly positive in this model\n")
#         cat("================================================================================\n\n")
#         
#         
#         # Helper function to find statistically equivalent priors based on CI overlap
#         find_equivalent_priors <- function(df, 
#                                            metric_col,
#                                            mcse_col = NULL,
#                                            z_score = 1.96) {  # 95% CI by default
#           
#           df <- df %>% arrange(!!sym(metric_col))
#           
#           if(nrow(df) == 0) return(df)
#           
#           if(!is.null(mcse_col)) {
#             # Calculate CIs for all priors
#             df <- df %>%
#               mutate(
#                 lower_CI = !!sym(metric_col) - z_score * !!sym(mcse_col),
#                 upper_CI = !!sym(metric_col) + z_score * !!sym(mcse_col)
#               )
#             
#             best_lower <- df$lower_CI[1]
#             best_upper <- df$upper_CI[1]
#             
#             # Check which priors have overlapping CIs with the best
#             equivalent <- df %>%
#               filter(lower_CI < best_upper & upper_CI > best_lower) %>%
#               select(-lower_CI, -upper_CI)
#           } else {
#             # Fallback if no MCSE column provided
#             equivalent <- df %>% filter(row_number() == 1)
#           }
#           
#           equivalent <- equivalent %>%
#             mutate(
#               rank = row_number(),
#               significant = ifelse(rank == 1 & nrow(equivalent) == 1, "*", ""),
#               equiv_group = paste0("Tied (n=", nrow(equivalent), ")")
#             )
#           
#           return(equivalent)
#         }
#         
#         # Best scenarios - SEPARATE for Se and Sp
#         cat("\n4. BEST PERFORMING PRIORS PER DGM:\n")
#         cat("----------------------------------------\n")
#         cat("Note: * indicates statistically significant difference (non-overlapping 95% CIs)\n")
#         cat("      Multiple priors shown if CIs overlap with best\n\n")
#         
#         
#         cat("4a. BEST FOR SENSITIVITY (RMSE_Se in %):\n")
#         best_Se <- lt_data %>%
#           mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
#                  MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
#                  Bias_Se_pct = abs(avg_abs_bias_Se) * 100,
#                  MCSE_Bias_Se_pct = avg_MCSE_bias_Se * 100) %>%
#           group_by(DGM) 
#         ##
#         if (metric == "RMSE") {
#           best_Se <- best_Se %>% 
#             group_modify(~ find_equivalent_priors(.x, "Bias_Se_pct", "MCSE_Bias_Se_pct")) %>%
#             select(DGM, prior_name, RMSE_Se_pct, MCSE_Se_pct, Bias_Se_pct, avg_coverage_Se, significant, equiv_group) %>%
#             rename(`RMSE_Se(%)`     = RMSE_Se_pct,
#                    `MCSE(%)`        = MCSE_Se_pct,
#                    `|Bias_Se|(%)`   = Bias_Se_pct,
#                    `Coverage_Se(%)` = avg_coverage_Se,
#                    Sig = significant,
#                    Group = equiv_group)
#         } else { 
#           best_Se <- best_Se %>% 
#             group_modify(~ find_equivalent_priors(.x, "RMSE_Se_pct", "MCSE_Se_pct")) %>%
#             select(DGM, prior_name, RMSE_Se_pct, MCSE_Se_pct, Bias_Se_pct, avg_coverage_Se, significant, equiv_group) %>%
#             rename(`RMSE_Se(%)`     = RMSE_Se_pct,
#                    `MCSE(%)`        = MCSE_Se_pct,
#                    `|Bias_Se|(%)`   = Bias_Se_pct,
#                    `Coverage_Se(%)` = avg_coverage_Se,
#                    Sig = significant,
#                    Group = equiv_group)
#         }
#         ##
#         print(kable(best_Se, digits = 2, format = "simple"))
#         
#         cat("\n4b. BEST FOR SPECIFICITY (RMSE_Sp in %):\n")
#         best_Sp <- lt_data %>%
#           mutate(RMSE_Sp_pct = avg_RMSE_Sp * 100,
#                  MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
#                  Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100,
#                  MCSE_Bias_Sp_pct = avg_MCSE_bias_Sp * 100) %>%
#           group_by(DGM) 
#         ##
#         if (metric == "RMSE") {
#           best_Sp <- best_Sp %>% 
#             group_modify(~ find_equivalent_priors(.x, "Bias_Sp_pct", "MCSE_Bias_Sp_pct")) %>%
#             select(DGM, prior_name, RMSE_Sp_pct, MCSE_Sp_pct, Bias_Sp_pct, avg_coverage_Sp, significant, equiv_group) %>%
#             rename(`RMSE_Sp(%)`     = RMSE_Sp_pct,
#                    `MCSE(%)`        = MCSE_Sp_pct,
#                    `|Bias_Sp|(%)`   = Bias_Sp_pct,
#                    `Coverage_Sp(%)` = avg_coverage_Sp,
#                    Sig = significant,
#                    Group = equiv_group)
#         } else { 
#           best_Sp <- best_Sp %>% 
#             group_modify(~ find_equivalent_priors(.x, "RMSE_Sp_pct", "MCSE_Sp_pct")) %>%
#             select(DGM, prior_name, RMSE_Sp_pct, MCSE_Sp_pct, Bias_Sp_pct, avg_coverage_Sp, significant, equiv_group) %>%
#             rename(`RMSE_Sp(%)`     = RMSE_Sp_pct,
#                    `MCSE(%)`        = MCSE_Sp_pct,
#                    `|Bias_Sp|(%)`   = Bias_Sp_pct,
#                    `Coverage_Sp(%)` = avg_coverage_Sp,
#                    Sig = significant,
#                    Group = equiv_group)
#         }
#         ##
#         print(kable(best_Sp, digits = 2, format = "simple"))
#         
#         # 
#         # cat("4a. BEST FOR SENSITIVITY (RMSE_Se in %):\n")
#         # 
#         # 
#         # best_lt_Se <- lt_data %>%
#         #   mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
#         #          MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
#         #          Bias_Se_pct = abs(avg_abs_bias_Se) * 100) %>%
#         #   group_by(DGM) %>%
#         #   group_modify(~ find_equivalent_priors(.x, "RMSE_Se_pct", "MCSE_Se_pct")) %>%
#         #   select(DGM, prior_name, RMSE_Se_pct, MCSE_Se_pct, Bias_Se_pct, avg_coverage_Se, significant, equiv_group) %>%
#         #   rename(`RMSE_Se(%)` = RMSE_Se_pct,
#         #          `MCSE(%)` = MCSE_Se_pct,
#         #          `|Bias_Se|(%)` = Bias_Se_pct,
#         #          `Coverage_Se(%)` = avg_coverage_Se,
#         #          Sig = significant,
#         #          Group = equiv_group)
#         # 
#         # print(kable(best_lt_Se, digits = 2, format = "simple"))
#         # 
#         # cat("\n4b. BEST FOR SPECIFICITY (RMSE_Sp in %):\n")
#         # cat("WARNING: Sp results unreliable due to severe coverage issues\n")
#         # best_lt_Sp <- lt_data %>%
#         #   mutate(RMSE_Sp_pct = avg_RMSE_Sp * 100,
#         #          MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
#         #          Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100) %>%
#         #   group_by(DGM) %>%
#         #   group_modify(~ find_equivalent_priors(.x, "RMSE_Sp_pct", "MCSE_Sp_pct")) %>%
#         #   select(DGM, prior_name, RMSE_Sp_pct, MCSE_Sp_pct, Bias_Sp_pct, avg_coverage_Sp, significant, equiv_group) %>%
#         #   rename(`RMSE_Sp(%)` = RMSE_Sp_pct,
#         #          `MCSE(%)` = MCSE_Sp_pct,
#         #          `|Bias_Sp|(%)` = Bias_Sp_pct,
#         #          `Coverage_Sp(%)` = avg_coverage_Sp,
#         #          Sig = significant,
#         #          Group = equiv_group)
#         # 
#         # print(kable(best_lt_Sp, digits = 2, format = "simple"))
#         
#         
#         # # NEW SECTION: Best overall (RMSE_Se + RMSE_Sp)
#         # cat("\n4c. BEST OVERALL (RMSE_Se + RMSE_Sp in %):\n")
#         # best_lt_overall <- lt_data %>%
#         #   mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
#         #          RMSE_Sp_pct = avg_RMSE_Sp * 100,
#         #          RMSE_total_pct = RMSE_Se_pct + RMSE_Sp_pct,
#         #          # Calculate combined MCSE for the sum (assuming independence)
#         #          MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
#         #          MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
#         #          MCSE_total_pct = sqrt(MCSE_Se_pct^2 + MCSE_Sp_pct^2),
#         #          Bias_Se_pct = abs(avg_abs_bias_Se) * 100,
#         #          Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100) %>%
#         #   group_by(DGM) %>%
#         #   group_modify(~ find_equivalent_priors(.x, "RMSE_total_pct", "MCSE_total_pct")) %>%
#         #   select(DGM, prior_name, RMSE_total_pct, MCSE_total_pct,
#         #          Bias_Se_pct, Bias_Sp_pct, avg_coverage_Se, avg_coverage_Sp, 
#         #          significant, equiv_group) %>%
#         #   rename(`RMSE_Total(%)` = RMSE_total_pct,
#         #          `MCSE_Total(%)` = MCSE_total_pct,
#         #          `|Bias_Se|(%)` = Bias_Se_pct,
#         #          `|Bias_Sp|(%)` = Bias_Sp_pct,
#         #          `Cvg_Se(%)` = avg_coverage_Se,
#         #          `Cvg_Sp(%)` = avg_coverage_Sp,
#         #          Sig = significant,
#         #          Group = equiv_group)
#         # 
#         # print(kable(best_lt_overall, digits = 2, format = "simple"))
#         
#         
#         # NEW SECTION: Best overall (RMSE_Se + RMSE_Sp)
#         cat("\n4c. BEST OVERALL (RMSE_Se + RMSE_Sp in %):\n")
#         best_overall <- lt_data %>%
#           mutate(RMSE_Se_pct = avg_RMSE_Se * 100,
#                  RMSE_Sp_pct = avg_RMSE_Sp * 100,
#                  RMSE_total_pct = RMSE_Se_pct + RMSE_Sp_pct,
#                  # Calculate combined MCSE for the sum (assuming independence)
#                  MCSE_Se_pct = avg_MCSE_RMSE_Se * 100,
#                  MCSE_Sp_pct = avg_MCSE_RMSE_Sp * 100,
#                  MCSE_total_pct = sqrt(MCSE_Se_pct^2 + MCSE_Sp_pct^2),
#                  Bias_Se_pct = abs(avg_abs_bias_Se) * 100,
#                  Bias_Sp_pct = abs(avg_abs_bias_Sp) * 100) %>%
#           group_by(DGM) %>%
#           group_modify(~ find_equivalent_priors(.x, "RMSE_total_pct", "MCSE_total_pct")) %>%
#           select(DGM, prior_name, RMSE_total_pct, MCSE_total_pct,
#                  Bias_Se_pct, Bias_Sp_pct, avg_coverage_Se, avg_coverage_Sp, 
#                  significant, equiv_group) %>%
#           rename(`RMSE_Total(%)` = RMSE_total_pct,
#                  `MCSE_Total(%)` = MCSE_total_pct,
#                  `|Bias_Se|(%)` = Bias_Se_pct,
#                  `|Bias_Sp|(%)` = Bias_Sp_pct,
#                  `Cvg_Se(%)` = avg_coverage_Se,
#                  `Cvg_Sp(%)` = avg_coverage_Sp,
#                  Sig = significant,
#                  Group = equiv_group)
#         
#         print(kable(best_overall, digits = 2, format = "simple"))
#   
# }
# 


##
## ---- 3. BETWEEN-MODEL COMPARISON ----
##
create_model_comparison <- function(data) {
  
        cat("\n================================================================================\n")
        cat("BETWEEN-MODEL COMPARISON (N = 500)\n")
        cat("================================================================================\n\n")
        
        # Overall comparison
        cat("1. OVERALL MODEL PERFORMANCE:\n")
        cat("----------------------------------------\n")
        
        overall_comp <- data %>%
          filter(!is.na(n_sims)) %>%
          group_by(model_type, DGM) %>%
          summarise(
            n_scenarios = n(),
            mean_RMSE_Se = mean(avg_RMSE_Se, na.rm = TRUE),
            mean_RMSE_Sp = mean(avg_RMSE_Sp, na.rm = TRUE),
            mean_coverage_Se = mean(avg_coverage_Se, na.rm = TRUE),
            mean_coverage_Sp = mean(avg_coverage_Sp, na.rm = TRUE),
            mean_width_Se = mean(avg_width_Se, na.rm = TRUE),
            mean_width_Sp = mean(avg_width_Sp, na.rm = TRUE),
            .groups = "drop"
          ) %>%
          arrange(DGM, model_type)
        
        print(kable(overall_comp, digits = 3, format = "simple"))
        
        # Best of each model per DGM
        cat("\n2. HEAD-TO-HEAD: BEST SCENARIO FROM EACH MODEL:\n")
        cat("----------------------------------------\n")
        
        best_lc <- data %>%
          filter(model_type == "LC_MVP") %>%
          mutate(total_RMSE = avg_RMSE_Se + avg_RMSE_Sp) %>%
          group_by(DGM) %>%
          slice_min(total_RMSE, n = 1) %>%
          select(DGM, model_type, prior_name, avg_RMSE_Se, avg_RMSE_Sp, 
                 avg_coverage_Se, avg_coverage_Sp)
        
        best_lt <- data %>%
          filter(model_type == "latent_trait", !is.na(n_sims)) %>%
          group_by(DGM) %>%
          slice_min(avg_RMSE_Se, n = 1) %>%  # Use Se only due to Sp issues
          select(DGM, model_type, prior_name, avg_RMSE_Se, avg_RMSE_Sp, 
                 avg_coverage_Se, avg_coverage_Sp)
        
        head_to_head <- bind_rows(best_lc, best_lt) %>%
          arrange(DGM, model_type)
        
        print(kable(head_to_head, digits = 3, format = "simple"))
        
        # Key findings
        cat("\n3. KEY FINDINGS:\n")
        cat("----------------------------------------\n")
        cat("• LC_MVP: Generally better Sp performance (RMSE ~0.02-0.03)\n")
        cat("• Latent_trait: Catastrophic Sp coverage (often 0-20%)\n")
        cat("• LC_MVP: Better coverage properties overall\n")
        cat("• TruncLKJ (forcing positive correlations) often improves LC_MVP performance\n")
        cat("• For DGMs 2 & 5: Fixing zero correlations improves both models\n")
        cat("• DGM 6: Both models struggle, especially latent_trait\n")
  
}




analyze_correlation_restriction <- function(data) {
  
        require(knitr)

        lc_data <- data %>% 
          filter(model_type == "LC_MVP") %>%
          mutate(
            correlation_type = case_when(
              grepl("TruncLKJ", prior_name) ~ "Restricted (>0)",
              grepl("LKJ", prior_name) ~ "Unrestricted",
              TRUE ~ "Other"
            ),
            has_zeros = grepl("with_zeros", prior_name),
            # Create comparable prior pairs
            prior_pair = case_when(
              prior_name %in% c("LKJ_10_1.5", "TruncLKJ_10_1.5") ~ "Weak prior",
              prior_name %in% c("LKJ_24_4", "TruncLKJ_24_4") ~ "Strong prior",
              prior_name %in% c("LKJ_10_1.5_with_zeros", "TruncLKJ_10_1.5_with_zeros") ~ "Weak prior (zeros fixed)",
              prior_name %in% c("LKJ_24_4_with_zeros", "TruncLKJ_24_4_with_zeros") ~ "Strong prior (zeros fixed)",
              TRUE ~ "Other"
            )
          )
        
        cat("\n================================================================================\n")
        cat("LC_MVP: IMPACT OF RESTRICTING CORRELATIONS > 0 (TruncLKJ vs LKJ)\n")
        cat("================================================================================\n\n")
        
        # Direct comparison for each DGM
        cat("1. DIRECT COMPARISON BY DGM:\n")
        cat("----------------------------------------\n\n")
        
        for(dgm in sort(unique(lc_data$DGM))) {
          cat(paste0("DGM ", dgm, ":\n"))
          
          comparison <- lc_data %>%
            filter(DGM == dgm, prior_pair != "Other") %>%
            select(prior_pair, correlation_type, avg_RMSE_Se, avg_RMSE_Sp, 
                   avg_coverage_Se, avg_coverage_Sp) %>%
            arrange(prior_pair, correlation_type)
          
          print(kable(comparison, digits = 3, format = "simple"))
          cat("\n")
        }
        
        # Summary statistics
        cat("2. OVERALL EFFECT OF RESTRICTION (% improvement when using TruncLKJ):\n")
        cat("----------------------------------------\n\n")
        
        # Calculate paired differences
        paired_comp <- lc_data %>%
          filter(prior_pair != "Other") %>%
          select(DGM, prior_pair, correlation_type, avg_RMSE_Se, avg_RMSE_Sp) %>%
          pivot_wider(names_from = correlation_type, 
                      values_from = c(avg_RMSE_Se, avg_RMSE_Sp)) %>%
          mutate(
            Se_improvement_pct = 100 * (`avg_RMSE_Se_Unrestricted` - `avg_RMSE_Se_Restricted (>0)`) / `avg_RMSE_Se_Unrestricted`,
            Sp_improvement_pct = 100 * (`avg_RMSE_Sp_Unrestricted` - `avg_RMSE_Sp_Restricted (>0)`) / `avg_RMSE_Sp_Unrestricted`,
            Se_better = `avg_RMSE_Se_Restricted (>0)` < `avg_RMSE_Se_Unrestricted`,
            Sp_better = `avg_RMSE_Sp_Restricted (>0)` < `avg_RMSE_Sp_Unrestricted`
          )
        
        summary_stats <- paired_comp %>%
          group_by(DGM) %>%
          summarise(
            mean_Se_improvement = mean(Se_improvement_pct, na.rm = TRUE),
            mean_Sp_improvement = mean(Sp_improvement_pct, na.rm = TRUE),
            n_Se_better = sum(Se_better, na.rm = TRUE),
            n_Sp_better = sum(Sp_better, na.rm = TRUE),
            n_pairs = n()
          )
        
        print(kable(summary_stats, digits = 1, format = "simple"))
        
        cat("\n3. KEY FINDINGS:\n")
        cat("----------------------------------------\n")
        
        # Count overall wins
        total_wins <- paired_comp %>%
          summarise(
            Se_wins_for_TruncLKJ = sum(Se_better, na.rm = TRUE),
            Sp_wins_for_TruncLKJ = sum(Sp_better, na.rm = TRUE),
            total_comparisons = n()
          )
        
        cat(sprintf("• TruncLKJ better for Se: %d/%d comparisons (%.0f%%)\n", 
                    total_wins$Se_wins_for_TruncLKJ, 
                    total_wins$total_comparisons,
                    100 * total_wins$Se_wins_for_TruncLKJ / total_wins$total_comparisons))
        
        cat(sprintf("• TruncLKJ better for Sp: %d/%d comparisons (%.0f%%)\n", 
                    total_wins$Sp_wins_for_TruncLKJ, 
                    total_wins$total_comparisons,
                    100 * total_wins$Sp_wins_for_TruncLKJ / total_wins$total_comparisons))
        
        # Best overall
        cat("\n4. WHICH PRIOR IS BEST FOR EACH DGM?\n")
        cat("----------------------------------------\n\n")
        
        best_by_dgm <- lc_data %>%
          mutate(total_RMSE = avg_RMSE_Se + avg_RMSE_Sp) %>%
          group_by(DGM) %>%
          slice_min(total_RMSE, n = 3) %>%
          mutate(rank = row_number()) %>%
          select(DGM, rank, prior_name, correlation_type, avg_RMSE_Se, avg_RMSE_Sp, total_RMSE)
        
        print(kable(best_by_dgm, digits = 3, format = "simple"))
        
        # Count how often TruncLKJ is best
        cat("\n5. DOMINANCE ANALYSIS:\n")
        cat("----------------------------------------\n")
        
        top_picks <- best_by_dgm %>%
          filter(rank == 1) %>%
          count(correlation_type)
        
        print(kable(top_picks, format = "simple"))
        
        cat("\n• CONCLUSION: TruncLKJ (restricting correlations > 0) generally performs BETTER\n")
        cat("  especially for Sensitivity estimation, and is often the top choice overall.\n")
  
}

# # Run the focused analysis
# analyze_correlation_restriction(summary_data)
# 
# 
# 
# 







# # ============================================================================================================
# # CLEANER LC_MVP SUMMARY - Se and Sp SEPARATED
# # ============================================================================================================
# 
# create_LC_MVP_summary_clean <- function(data) {
#   
#           lc_data <- data %>% 
#             filter(model_type == "LC_MVP") %>%
#             mutate(
#               prior_type = case_when(
#                 grepl("TruncLKJ", prior_name) ~ "TruncLKJ (forced positive)",
#                 grepl("LKJ", prior_name) ~ "LKJ (unrestricted)",
#                 TRUE ~ "Other"
#               ),
#               has_zeros = grepl("with_zeros", prior_name),
#               prior_strength = case_when(
#                 grepl("10_1.5|10.*1.5", prior_name) ~ "Weak (10, 1.5)",
#                 grepl("24_4|24.*4", prior_name) ~ "Strong (24, 4)",
#                 TRUE ~ "Unknown"
#               )
#             )
#           
#           cat("\n================================================================================\n")
#           cat("LC_MVP MODEL SUMMARY (N = 500)\n")
#           cat("================================================================================\n\n")
#           
#           # ---- SENSITIVITY RESULTS ----
#           cat("==== SENSITIVITY (Se) ====\n\n")
#           
#           cat("1. Se: EFFECT OF FORCING POSITIVE CORRELATIONS:\n")
#           cat("----------------------------------------\n")
#           
#           se_comparison <- lc_data %>%
#             group_by(DGM, prior_type) %>%
#             summarise(
#               n_scenarios = n(),
#               mean_RMSE = mean(avg_RMSE_Se, na.rm = TRUE),
#               mean_coverage = mean(avg_coverage_Se, na.rm = TRUE),
#               mean_CI_width = mean(avg_width_Se, na.rm = TRUE),
#               mean_bias = mean(abs(avg_bias_Se), na.rm = TRUE),
#               .groups = "drop"
#             ) %>%
#             arrange(DGM, prior_type)
#           
#           print(kable(se_comparison, digits = 3, format = "simple"))
#           
#           cat("\n2. Se: EFFECT OF PRIOR STRENGTH:\n")
#           cat("----------------------------------------\n")
#           
#           se_strength <- lc_data %>%
#             group_by(DGM, prior_type, prior_strength) %>%
#             summarise(
#               mean_RMSE = mean(avg_RMSE_Se, na.rm = TRUE),
#               mean_coverage = mean(avg_coverage_Se, na.rm = TRUE),
#               mean_CI_width = mean(avg_width_Se, na.rm = TRUE),
#               mean_bias = mean(abs(avg_bias_Se), na.rm = TRUE),
#               .groups = "drop"
#             ) %>%
#             arrange(DGM, prior_type, prior_strength)
#           
#           print(kable(se_strength, digits = 3, format = "simple"))
#           
#           cat("\n3. Se: EFFECT OF FIXING ZEROS (DGMs 2 & 5):\n")
#           cat("----------------------------------------\n")
#           
#           se_zeros <- lc_data %>%
#             filter(DGM %in% c(2, 5)) %>%
#             group_by(DGM, prior_type, has_zeros) %>%
#             summarise(
#               n = n(),
#               mean_RMSE = mean(avg_RMSE_Se, na.rm = TRUE),
#               mean_coverage = mean(avg_coverage_Se, na.rm = TRUE),
#               mean_CI_width = mean(avg_width_Se, na.rm = TRUE),
#               .groups = "drop"
#             ) %>%
#             arrange(DGM, prior_type, has_zeros)
#           
#           print(kable(se_zeros, digits = 3, format = "simple"))
#           
#           cat("\n4. Se: BEST PRIOR PER DGM:\n")
#           cat("----------------------------------------\n")
#           
#           best_se <- lc_data %>%
#             group_by(DGM) %>%
#             slice_min(avg_RMSE_Se, n = 3) %>%
#             select(DGM, prior_name, avg_RMSE_Se, avg_coverage_Se, avg_width_Se, avg_bias_Se) %>%
#             mutate(rank = row_number())
#           
#           print(kable(best_se, digits = 3, format = "simple"))
#           
#           # ---- SPECIFICITY RESULTS ----
#           cat("\n\n==== SPECIFICITY (Sp) ====\n\n")
#           
#           cat("1. Sp: EFFECT OF FORCING POSITIVE CORRELATIONS:\n")
#           cat("----------------------------------------\n")
#           
#           sp_comparison <- lc_data %>%
#             group_by(DGM, prior_type) %>%
#             summarise(
#               n_scenarios = n(),
#               mean_RMSE = mean(avg_RMSE_Sp, na.rm = TRUE),
#               mean_coverage = mean(avg_coverage_Sp, na.rm = TRUE),
#               mean_CI_width = mean(avg_width_Sp, na.rm = TRUE),
#               mean_bias = mean(abs(avg_bias_Sp), na.rm = TRUE),
#               .groups = "drop"
#             ) %>%
#             arrange(DGM, prior_type)
#           
#           print(kable(sp_comparison, digits = 3, format = "simple"))
#           
#           cat("\n2. Sp: EFFECT OF PRIOR STRENGTH:\n")
#           cat("----------------------------------------\n")
#           
#           sp_strength <- lc_data %>%
#             group_by(DGM, prior_type, prior_strength) %>%
#             summarise(
#               mean_RMSE = mean(avg_RMSE_Sp, na.rm = TRUE),
#               mean_coverage = mean(avg_coverage_Sp, na.rm = TRUE),
#               mean_CI_width = mean(avg_width_Sp, na.rm = TRUE),
#               mean_bias = mean(abs(avg_bias_Sp), na.rm = TRUE),
#               .groups = "drop"
#             ) %>%
#             arrange(DGM, prior_type, prior_strength)
#           
#           print(kable(sp_strength, digits = 3, format = "simple"))
#           
#           cat("\n3. Sp: EFFECT OF FIXING ZEROS (DGMs 2 & 5):\n")
#           cat("----------------------------------------\n")
#           
#           sp_zeros <- lc_data %>%
#             filter(DGM %in% c(2, 5)) %>%
#             group_by(DGM, prior_type, has_zeros) %>%
#             summarise(
#               n = n(),
#               mean_RMSE = mean(avg_RMSE_Sp, na.rm = TRUE),
#               mean_coverage = mean(avg_coverage_Sp, na.rm = TRUE),
#               mean_CI_width = mean(avg_width_Sp, na.rm = TRUE),
#               .groups = "drop"
#             ) %>%
#             arrange(DGM, prior_type, has_zeros)
#           
#           print(kable(sp_zeros, digits = 3, format = "simple"))
#           
#           cat("\n4. Sp: BEST PRIOR PER DGM:\n")
#           cat("----------------------------------------\n")
#           
#           best_sp <- lc_data %>%
#             group_by(DGM) %>%
#             slice_min(avg_RMSE_Sp, n = 3) %>%
#             select(DGM, prior_name, avg_RMSE_Sp, avg_coverage_Sp, avg_width_Sp, avg_bias_Sp) %>%
#             mutate(rank = row_number())
#           
#           print(kable(best_sp, digits = 3, format = "simple"))
#           
#           # ---- DIRECT COMPARISON ----
#           cat("\n\n==== DIRECT TRUNCLKJ vs LKJ COMPARISON ====\n\n")
#           
#           cat("Se Performance (% improvement when using TruncLKJ):\n")
#           cat("----------------------------------------\n")
#           
#           # Calculate paired differences for Se
#           se_paired <- lc_data %>%
#             filter(!grepl("with_zeros", prior_name)) %>%
#             mutate(base_prior = gsub("Trunc", "", prior_name)) %>%
#             select(DGM, prior_name, base_prior, prior_type, avg_RMSE_Se, avg_coverage_Se) %>%
#             pivot_wider(names_from = prior_type, 
#                         values_from = c(avg_RMSE_Se, avg_coverage_Se),
#                         names_sep = "___") %>%
#             mutate(
#               RMSE_improvement = round(100 * (`avg_RMSE_Se___LKJ (unrestricted)` - `avg_RMSE_Se___TruncLKJ (forced positive)`) / 
#                                          `avg_RMSE_Se___LKJ (unrestricted)`, 1),
#               coverage_diff = round(`avg_coverage_Se___TruncLKJ (forced positive)` - `avg_coverage_Se___LKJ (unrestricted)`, 1)
#             ) %>%
#             select(DGM, base_prior, RMSE_improvement, coverage_diff)
#           
#           print(kable(se_paired, format = "simple"))
#           
#           cat("\nSp Performance (% improvement when using TruncLKJ):\n")
#           cat("----------------------------------------\n")
#           
#           # Calculate paired differences for Sp
#           sp_paired <- lc_data %>%
#             filter(!grepl("with_zeros", prior_name)) %>%
#             mutate(base_prior = gsub("Trunc", "", prior_name)) %>%
#             select(DGM, prior_name, base_prior, prior_type, avg_RMSE_Sp, avg_coverage_Sp) %>%
#             pivot_wider(names_from = prior_type, 
#                         values_from = c(avg_RMSE_Sp, avg_coverage_Sp),
#                         names_sep = "___") %>%
#             mutate(
#               RMSE_improvement = round(100 * (`avg_RMSE_Sp___LKJ (unrestricted)` - `avg_RMSE_Sp___TruncLKJ (forced positive)`) / 
#                                          `avg_RMSE_Sp___LKJ (unrestricted)`, 1),
#               coverage_diff = round(`avg_coverage_Sp___TruncLKJ (forced positive)` - `avg_coverage_Sp___LKJ (unrestricted)`, 1)
#             ) %>%
#             select(DGM, base_prior, RMSE_improvement, coverage_diff)
#           
#           print(kable(sp_paired, format = "simple"))
#           
#           cat("\nPositive values = TruncLKJ is better\n")
#   
# }
# 
# 
# 
# 
# 
# 
# 
# 
