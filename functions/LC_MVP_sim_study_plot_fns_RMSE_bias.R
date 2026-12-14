# 
# 
# ##
# ## ---- Function to create RMSE plots for LC_MVP only (Standard vs Positive Constrained) -------------------
# ##
# create_RMSE_plot_LC_MVP_only <- function(data, 
#                                          DGM_name, 
#                                          metric_type = c("Se", "Sp"),
#                                          base_size = 16,
#                                          hide_legends = FALSE
# ) {
#   
#         require(dplyr)
#         require(ggplot2)
#         require(patchwork)
#         
#         metric_type <- match.arg(metric_type)
#         
#         # Filter to LC_MVP only and remove NAs
#         plot_data <- data %>%
#           filter(DGM == DGM_name, model_type == "LC_MVP") %>%
#           filter(!is.na(avg_RMSE_Se) & !is.na(avg_RMSE_Sp)) %>%
#           mutate(prior_label = case_when(
#             prior_name == "LKJ_10_1.5" ~ "LKJ(10, 1.5)",
#             prior_name == "LKJ_24_4" ~ "LKJ(24, 4)",
#             prior_name == "TruncLKJ_10_1.5" ~ "TruncLKJ(10, 1.5)",
#             prior_name == "TruncLKJ_24_4" ~ "TruncLKJ(24, 4)",
#             prior_name == "LKJ_10_1.5_with_zeros" ~ "LKJ(10, 1.5) + zeros",
#             prior_name == "LKJ_24_4_with_zeros" ~ "LKJ(24, 4) + zeros",
#             prior_name == "TruncLKJ_10_1.5_with_zeros" ~ "TruncLKJ(10, 1.5) + zeros",
#             prior_name == "TruncLKJ_24_4_with_zeros" ~ "TruncLKJ(24, 4) + zeros",
#             TRUE ~ prior_name
#           ))
#         
#         if (metric_type == "Se") {
#           rmse_col <- "avg_RMSE_Se"
#           mcse_col <- "avg_MCSE_RMSE_Se"
#           title_suffix <- "Sensitivity (Se)"
#         } else {
#           rmse_col <- "avg_RMSE_Sp"
#           mcse_col <- "avg_MCSE_RMSE_Sp"
#           title_suffix <- "Specificity (Sp)"
#         }
#         
#         # Split data by model variant (Standard vs Positive Constrained)
#         data_standard <- plot_data %>% filter(!grepl("Trunc", prior_name))
#         data_positive <- plot_data %>% filter(grepl("Trunc", prior_name))
#         
#         # Convert to factors
#         data_standard <- data_standard %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
#         data_positive <- data_positive %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
#         # Get labels
#         standard_labels <- levels(data_standard$prior_label)
#         positive_labels <- levels(data_positive$prior_label)
#         
#         # Create color vectors
#         colors_standard <- c(
#           "LKJ(10, 1.5)" = "#66C2A5",
#           "LKJ(24, 4)" = "#FC8D62",
#           "LKJ(10, 1.5) + zeros" = "#A6D854",
#           "LKJ(24, 4) + zeros" = "#FFD92F"
#         )[standard_labels]
#         
#         colors_positive <- c(
#           "TruncLKJ(10, 1.5)" = "#8DA0CB",
#           "TruncLKJ(24, 4)" = "#E78AC3",
#           "TruncLKJ(10, 1.5) + zeros" = "#E5C494",
#           "TruncLKJ(24, 4) + zeros" = "#B3B3B3"
#         )[positive_labels]
#         
#         # Remove NAs
#         colors_standard <- colors_standard[!is.na(colors_standard)]
#         colors_positive <- colors_positive[!is.na(colors_positive)]
#         
#         # Plot for Standard LC_MVP
#         p_standard <- ggplot(data_standard, aes(x = prior_label, y = .data[[rmse_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           geom_errorbar(aes(ymin = .data[[rmse_col]] - 1.96*.data[[mcse_col]], 
#                             ymax = .data[[rmse_col]] + 1.96*.data[[mcse_col]]),
#                         width = 0.25) +
#           scale_fill_manual(values = colors_standard, 
#                             name = "Prior",
#                             breaks = standard_labels,
#                             drop = FALSE) +
#           labs(y = paste0("RMSE (%) - ", metric_type),
#                x = NULL,
#                title = "LC_MVP Standard") +
#           theme_bw(base_size = base_size) + 
#           theme(axis.text.x = element_blank(),
#                 axis.ticks.x = element_blank(),
#                 legend.position = "none",
#                 plot.title = element_text(hjust = 0.5, face = "bold"))
#         
#         # Plot for Positive Constrained LC_MVP
#         p_positive <- ggplot(data_positive, aes(x = prior_label, y = .data[[rmse_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           geom_errorbar(aes(ymin = .data[[rmse_col]] - 1.96*.data[[mcse_col]], 
#                             ymax = .data[[rmse_col]] + 1.96*.data[[mcse_col]]),
#                         width = 0.25) +
#           scale_fill_manual(values = colors_positive, 
#                             name = "Prior",
#                             breaks = positive_labels,
#                             drop = FALSE) +
#           labs(y = NULL,
#                x = NULL,
#                title = "LC_MVP (corr > 0)") +
#           theme_bw(base_size = base_size) + 
#           theme(axis.text.x = element_blank(),
#                 axis.ticks.x = element_blank(),
#                 legend.position = "none",
#                 plot.title = element_text(hjust = 0.5, face = "bold"))
#         
#         if (hide_legends == FALSE) {
#           p_standard <- p_standard + 
#             theme(legend.position = "bottom",
#                   legend.direction = "vertical",
#                   legend.title = element_text(face = "bold", size = base_size * 0.8),
#                   legend.text = element_text(size = base_size * 0.6),
#                   legend.key.size = unit(0.6, "cm")) +
#             guides(fill = guide_legend(ncol = 2))
#           
#           p_positive <- p_positive + 
#             theme(legend.position = "bottom",
#                   legend.direction = "vertical",
#                   legend.title = element_text(face = "bold", size = base_size * 0.8),
#                   legend.text = element_text(size = base_size * 0.6),
#                   legend.key.size = unit(0.6, "cm")) +
#             guides(fill = guide_legend(ncol = 2))
#         }
#         
#         # Combine plots
#         combined <- p_standard + p_positive + 
#           plot_layout(widths = c(1, 1)) +
#           plot_annotation(
#             title = paste0("LC_MVP RMSE Comparison: DGM ", DGM_name, " - ", title_suffix),
#             theme = theme(plot.title = element_text(size = base_size * 1.3, face = "bold", hjust = 0.5))
#           )
#         
#         return(combined)
#   
# }
# 



# 
# ##
# ## ---- Function to create Bias plots for LC_MVP only -----------------------------------------------------------
# ##
# create_bias_plot_LC_MVP_only <- function(data, 
#                                          DGM_name, 
#                                          metric_type = c("Se", "Sp"), 
#                                          base_size = 16,
#                                          hide_legends = FALSE
# ) {
#   
#         require(dplyr)
#         require(ggplot2)
#         require(patchwork)
#         
#         metric_type <- match.arg(metric_type)
#         
#         # Filter to LC_MVP only and remove NAs
#         plot_data <- data %>%
#           filter(DGM == DGM_name, model_type == "LC_MVP") %>%
#           filter(!is.na(avg_bias_Se) & !is.na(avg_bias_Sp)) %>%
#           mutate(prior_label = case_when(
#             prior_name == "LKJ_10_1.5" ~ "LKJ(10, 1.5)",
#             prior_name == "LKJ_24_4" ~ "LKJ(24, 4)",
#             prior_name == "TruncLKJ_10_1.5" ~ "TruncLKJ(10, 1.5)",
#             prior_name == "TruncLKJ_24_4" ~ "TruncLKJ(24, 4)",
#             prior_name == "LKJ_10_1.5_with_zeros" ~ "LKJ(10, 1.5) + zeros",
#             prior_name == "LKJ_24_4_with_zeros" ~ "LKJ(24, 4) + zeros",
#             prior_name == "TruncLKJ_10_1.5_with_zeros" ~ "TruncLKJ(10, 1.5) + zeros",
#             prior_name == "TruncLKJ_24_4_with_zeros" ~ "TruncLKJ(24, 4) + zeros",
#             TRUE ~ prior_name
#           ))
#         
#         if (metric_type == "Se") {
#           bias_col <- "avg_bias_Se"
#           mcse_col <- "avg_MCSE_bias_Se"
#           title_suffix <- "Sensitivity (Se)"
#         } else {
#           bias_col <- "avg_bias_Sp"
#           mcse_col <- "avg_MCSE_bias_Sp"
#           title_suffix <- "Specificity (Sp)"
#         }
#         
#         # Split data
#         data_standard <- plot_data %>% filter(!grepl("Trunc", prior_name))
#         data_positive <- plot_data %>% filter(grepl("Trunc", prior_name))
#         
#         # Convert to factors
#         data_standard <- data_standard %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         data_positive <- data_positive %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
#         # Get labels and colors (same as RMSE function)
#         standard_labels <- levels(data_standard$prior_label)
#         positive_labels <- levels(data_positive$prior_label)
#         
#         colors_standard <- c(
#           "LKJ(10, 1.5)" = "#66C2A5",
#           "LKJ(24, 4)" = "#FC8D62",
#           "LKJ(10, 1.5) + zeros" = "#A6D854",
#           "LKJ(24, 4) + zeros" = "#FFD92F"
#         )[standard_labels]
#         
#         colors_positive <- c(
#           "TruncLKJ(10, 1.5)" = "#8DA0CB",
#           "TruncLKJ(24, 4)" = "#E78AC3",
#           "TruncLKJ(10, 1.5) + zeros" = "#E5C494",
#           "TruncLKJ(24, 4) + zeros" = "#B3B3B3"
#         )[positive_labels]
#         
#         colors_standard <- colors_standard[!is.na(colors_standard)]
#         colors_positive <- colors_positive[!is.na(colors_positive)]
#         
#         # Plots
#         p_standard <- ggplot(data_standard, aes(x = prior_label, y = .data[[bias_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           geom_errorbar(aes(ymin = .data[[bias_col]] - 1.96*.data[[mcse_col]], 
#                             ymax = .data[[bias_col]] + 1.96*.data[[mcse_col]]),
#                         width = 0.25) +
#           scale_fill_manual(values = colors_standard, name = "Prior") +
#           labs(y = paste0("Bias - ", metric_type), x = NULL, title = "LC_MVP Standard") +
#           theme_bw(base_size = base_size) + 
#           theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(),
#                 legend.position = "none", plot.title = element_text(hjust = 0.5, face = "bold"))
#         
#         p_positive <- ggplot(data_positive, aes(x = prior_label, y = .data[[bias_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           geom_errorbar(aes(ymin = .data[[bias_col]] - 1.96*.data[[mcse_col]], 
#                             ymax = .data[[bias_col]] + 1.96*.data[[mcse_col]]),
#                         width = 0.25) +
#           scale_fill_manual(values = colors_positive, name = "Prior") +
#           labs(y = NULL, x = NULL, title = "LC_MVP (corr > 0)") +
#           theme_bw(base_size = base_size) + 
#           theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(),
#                 legend.position = "none", plot.title = element_text(hjust = 0.5, face = "bold"))
#         
#         if (hide_legends == FALSE) {
#           p_standard <- p_standard + 
#             theme(legend.position = "bottom") +
#             guides(fill = guide_legend(ncol = 2))
#           p_positive <- p_positive + 
#             theme(legend.position = "bottom") +
#             guides(fill = guide_legend(ncol = 2))
#         }
#         
#         # Combine
#         combined <- p_standard + p_positive + 
#           plot_layout(widths = c(1, 1)) +
#           plot_annotation(
#             title = paste0("LC_MVP Bias Comparison: DGM ", DGM_name, " - ", title_suffix),
#             theme = theme(plot.title = element_text(size = base_size * 1.3, face = "bold", hjust = 0.5))
#           )
#         
#         return(combined)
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
# ##
# ## ---- Function to create RMSE plots with MCSE error bars ---------------------------------------------------
# ##
# create_RMSE_plot_v3 <- function(data, 
#                                 DGM_name, 
#                                 metric_type = c("Se", "Sp"),
#                                 base_size = 16,
#                                 hide_legends = FALSE
# ) {
#   
#         require(dplyr)
#         require(ggplot2)
#         require(patchwork)
#         
#         metric_type <- match.arg(metric_type)
#         
#         # Filter and remove NAs
#         plot_data <- data %>%
#           filter(DGM == DGM_name) %>%
#           filter(!is.na(avg_RMSE_Se) & !is.na(avg_RMSE_Sp)) %>%
#           mutate(prior_label = case_when(
#             prior_name == "LKJ_10_1.5" ~ "LKJ(10)/LKJ(1.5)",
#             prior_name == "LKJ_24_4" ~ "LKJ(24)/LKJ(4)",
#             prior_name == "TruncLKJ_10_1.5" ~ "TruncLKJ(10)/TruncLKJ(1.5)",
#             prior_name == "TruncLKJ_24_4" ~ "TruncLKJ(24)/TruncLKJ(4)",
#             prior_name == "LKJ_10_1.5_with_zeros" ~ "LKJ(10)/LKJ(1.5) - w/ zeros",
#             prior_name == "LKJ_24_4_with_zeros" ~ "LKJ(24)/LKJ(4) - w/ zeros",
#             prior_name == "TruncLKJ_10_1.5_with_zeros" ~ "TruncLKJ(10)/TruncLKJ(1.5) - w/ zeros",
#             prior_name == "TruncLKJ_24_4_with_zeros" ~ "TruncLKJ(24)/TruncLKJ(4) - w/ zeros",
#             prior_name == "gamma_1_1" ~ "gamma(1, 1)",
#             prior_name == "gamma_1_1_with_zeros" ~ "gamma(1, 1) w/ zeros",
#             prior_name == "Weibull_1.45_0.881_and_1.59_0.468" ~ "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)",
#             prior_name == "Weibull_1.33_1.25_and_1.52_0.633" ~ "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)",
#             prior_name == "Weibull_1.45_0.881_and_1.59_0.468_with_zeros" ~ "Weibull(1.45, 0.881)/Weibull(1.59, 0.468) w/ zeros",
#             prior_name == "Weibull_1.33_1.25_and_1.52_0.633_with_zeros" ~ "Weibull(1.33, 1.25)/Weibull(1.52, 0.633) w/ zeros",
#             TRUE ~ prior_name
#           ))
#         
#         if (metric_type == "Se") {
#           rmse_col <- "avg_RMSE_Se"
#           mcse_col <- "avg_MCSE_RMSE_Se"
#           title_suffix <- "Sensitivity (Se)"
#         } else {
#           rmse_col <- "avg_RMSE_Sp"
#           mcse_col <- "avg_MCSE_RMSE_Sp"
#           title_suffix <- "Specificity (Sp)"
#         }
#         
#         # Split data by model type
#         data_lt <- plot_data %>% filter(model_type == "latent_trait")
#         data_lc <- plot_data %>% filter(model_type == "LC_MVP")
#         
#         # Convert to factors - ONLY include levels that exist in each subset
#         data_lt <- data_lt %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
#         data_lc <- data_lc %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
#         # Get actual labels present in each dataset
#         lt_labels <- levels(data_lt$prior_label)
#         lc_labels <- levels(data_lc$prior_label)
#         
#         # Create color vectors with ONLY the labels that exist
#         colors_lt <- c(
#           "gamma(1, 1)" = "#1B9E77",
#           "gamma(1, 1) w/ zeros" = "#D95F02",
#           "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)" = "#7570B3",
#           "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)" = "#E7298A",
#           "Weibull(1.45, 0.881)/Weibull(1.59, 0.468) w/ zeros" = "#66A61E",
#           "Weibull(1.33, 1.25)/Weibull(1.52, 0.633) w/ zeros" = "#E6AB02"
#         )[lt_labels]  # Filter to only existing labels
#         
#         colors_lc <- c(
#           "LKJ(10)/LKJ(1.5)" = "#66C2A5",
#           "LKJ(24)/LKJ(4)" = "#FC8D62",
#           "TruncLKJ(10)/TruncLKJ(1.5)" = "#8DA0CB",
#           "TruncLKJ(24)/TruncLKJ(4)" = "#E78AC3",
#           "LKJ(10)/LKJ(1.5) - w/ zeros" = "#A6D854",
#           "LKJ(24)/LKJ(4) - w/ zeros" = "#FFD92F",
#           "TruncLKJ(10)/TruncLKJ(1.5) - w/ zeros" = "#E5C494",
#           "TruncLKJ(24)/TruncLKJ(4) - w/ zeros" = "#B3B3B3"
#         )[lc_labels]  # Filter to only existing labels
#         
#         # Remove NAs from color vectors
#         colors_lt <- colors_lt[!is.na(colors_lt)]
#         colors_lc <- colors_lc[!is.na(colors_lc)]
#         
#         # Plot for latent_trait
#         p_lt <- ggplot(data_lt, aes(x = prior_label, y = .data[[rmse_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           geom_errorbar(aes(ymin = .data[[rmse_col]] - 1.96*.data[[mcse_col]], 
#                             ymax = .data[[rmse_col]] + 1.96*.data[[mcse_col]]),
#                         width = 0.25) +
#           scale_fill_manual(values = colors_lt, 
#                             name = "Priors/config",
#                             breaks = lt_labels,  # Explicitly set breaks
#                             drop = FALSE) +
#           labs(y = paste0("RMSE (%) - ", metric_type),
#                x = NULL,
#                title = "latent_trait") +
#           theme_bw(base_size = base_size) + 
#           theme(  axis.text.x  = element_blank(),
#                   axis.ticks.x = element_blank(),
#                   legend.position = "none")
#         
#         # Plot for LC_MVP
#         p_lc <- ggplot(data_lc, aes(x = prior_label, y = .data[[rmse_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           geom_errorbar(aes(ymin = .data[[rmse_col]] - 1.96*.data[[mcse_col]], 
#                             ymax = .data[[rmse_col]] + 1.96*.data[[mcse_col]]),
#                         width = 0.25) +
#           scale_fill_manual(values = colors_lc, 
#                             name = "Priors/config",
#                             breaks = lc_labels,  # Explicitly set breaks
#                             drop = FALSE) +
#           labs(y = NULL,
#                x = NULL,
#                title = "LC_MVP") +
#           theme_bw(base_size = base_size) + 
#           theme(  axis.text.x  = element_blank(),
#                   axis.ticks.x = element_blank(),
#                   legend.position = "none")
#         
#         if (hide_legends == FALSE) { 
#           
#               p_lt <- p_lt + theme(axis.text.x = element_blank(),
#                                    axis.ticks.x = element_blank(),
#                                    legend.title.position = "top",
#                                    legend.position = "bottom",
#                                    legend.direction = "vertical",  # Change to horizontal
#                                    legend.box = "vertical",
#                                    legend.ncol = 2,  # 3 columns for latent_trait (has fewer items)
#                                    legend.title = element_text(face = "bold", size = base_size * 0.8),
#                                    legend.text = element_text(size = base_size * 0.6),
#                                    legend.key.size = unit(0.6, "cm"),
#                                    plot.title = element_text(hjust = 0.5, face = "bold")) +
#                 guides(fill = guide_legend(ncol = 2))  # Add this to ensure 3 columns
#               
#               p_lc <- p_lc + theme(axis.text.x = element_blank(),
#                                    axis.ticks.x = element_blank(),
#                                    legend.title.position = "top",
#                                    legend.position = "bottom",
#                                    legend.direction = "vertical",  # Change to horizontal
#                                    legend.box = "vertical",
#                                    legend.ncol = 2,  # 3 columns for latent_trait (has fewer items)
#                                    legend.title = element_text(face = "bold", size = base_size * 0.8),
#                                    legend.text = element_text(size = base_size * 0.6),
#                                    legend.key.size = unit(0.6, "cm"),
#                                    plot.title = element_text(hjust = 0.5, face = "bold")) +
#                 guides(fill = guide_legend(ncol = 2))  # Add this to ensure 3 columns
#               
#         }
#         
#         # Combine plots with patchwork
#         combined <- p_lt + p_lc + 
#           plot_layout(widths = c(1, 1.6)) +
#           plot_annotation(
#             title = paste0("RMSE Comparison: DGM ", DGM_name, " - ", title_suffix),
#             theme = theme(plot.title = element_text(size = base_size * 1.3, face = "bold", hjust = 0.5))
#           )
#         
#         return(combined)
#   
# }
# 


 


# 
# 
# 
# ##
# ## ----  BIAS PLOT -----------------------------------------------------------------------------------------------
# ##
# create_bias_plot_v3 <- function(data, 
#                                 DGM_name, 
#                                 metric_type = c("Se", "Sp"), 
#                                 base_size = 16,
#                                 hide_legends = FALSE
# ) {
#   
#         require(dplyr)
#         require(ggplot2)
#         
#         metric_type <- match.arg(metric_type)
#         
#         # Filter and remove NAs
#         plot_data <- data %>%
#           filter(DGM == DGM_name) %>%
#           filter(!is.na(avg_RMSE_Se) & !is.na(avg_RMSE_Sp)) %>%
#           mutate(prior_label = case_when(
#             prior_name == "LKJ_10_1.5" ~ "LKJ(10)/LKJ(1.5)",
#             prior_name == "LKJ_24_4" ~ "LKJ(24)/LKJ(4)",
#             prior_name == "TruncLKJ_10_1.5" ~ "TruncLKJ(10)/TruncLKJ(1.5)",
#             prior_name == "TruncLKJ_24_4" ~ "TruncLKJ(24)/TruncLKJ(4)",
#             prior_name == "LKJ_10_1.5_with_zeros" ~ "LKJ(10)/LKJ(1.5) - w/ zeros",
#             prior_name == "LKJ_24_4_with_zeros" ~ "LKJ(24)/LKJ(4) - w/ zeros",
#             prior_name == "TruncLKJ_10_1.5_with_zeros" ~ "TruncLKJ(10)/TruncLKJ(1.5) - w/ zeros",
#             prior_name == "TruncLKJ_24_4_with_zeros" ~ "TruncLKJ(24)/TruncLKJ(4) - w/ zeros",
#             prior_name == "gamma_1_1" ~ "gamma(1, 1)",
#             prior_name == "gamma_1_1_with_zeros" ~ "gamma(1, 1) w/ zeros",
#             prior_name == "Weibull_1.45_0.881_and_1.59_0.468" ~ "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)",
#             prior_name == "Weibull_1.33_1.25_and_1.52_0.633" ~ "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)",
#             prior_name == "Weibull_1.45_0.881_and_1.59_0.468_with_zeros" ~ "Weibull(1.45, 0.881)/Weibull(1.59, 0.468) w/ zeros",
#             prior_name == "Weibull_1.33_1.25_and_1.52_0.633_with_zeros" ~ "Weibull(1.33, 1.25)/Weibull(1.52, 0.633) w/ zeros",
#             TRUE ~ prior_name
#           ))
#         
#         if (metric_type == "Se") {
#           bias_col <- "avg_bias_Se"
#           mcse_col <- "avg_MCSE_bias_Se"
#           title_suffix <- "Sensitivity (Se)"
#         } else {
#           bias_col <- "avg_bias_Sp"
#           mcse_col <- "avg_MCSE_bias_Sp"
#           title_suffix <- "Specificity (Sp)"
#         }
#         
#         # Split data by model type
#         data_lt <- plot_data %>% filter(model_type == "latent_trait")
#         data_lc <- plot_data %>% filter(model_type == "LC_MVP")
#         
#         # Convert to factors - ONLY include levels that exist in each subset
#         data_lt <- data_lt %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
#         data_lc <- data_lc %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
#         # Get actual labels present in each dataset
#         lt_labels <- levels(data_lt$prior_label)
#         lc_labels <- levels(data_lc$prior_label)
#         
#         # Create color vectors with ONLY the labels that exist
#         colors_lt <- c(
#           "gamma(1, 1)" = "#1B9E77",
#           "gamma(1, 1) w/ zeros" = "#D95F02",
#           "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)" = "#7570B3",
#           "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)" = "#E7298A",
#           "Weibull(1.45, 0.881)/Weibull(1.59, 0.468) w/ zeros" = "#66A61E",
#           "Weibull(1.33, 1.25)/Weibull(1.52, 0.633) w/ zeros" = "#E6AB02"
#         )[lt_labels]  # Filter to only existing labels
#         
#         colors_lc <- c(
#           "LKJ(10)/LKJ(1.5)" = "#66C2A5",
#           "LKJ(24)/LKJ(4)" = "#FC8D62",
#           "TruncLKJ(10)/TruncLKJ(1.5)" = "#8DA0CB",
#           "TruncLKJ(24)/TruncLKJ(4)" = "#E78AC3",
#           "LKJ(10)/LKJ(1.5) - w/ zeros" = "#A6D854",
#           "LKJ(24)/LKJ(4) - w/ zeros" = "#FFD92F",
#           "TruncLKJ(10)/TruncLKJ(1.5) - w/ zeros" = "#E5C494",
#           "TruncLKJ(24)/TruncLKJ(4) - w/ zeros" = "#B3B3B3"
#         )[lc_labels]  # Filter to only existing labels
#         
#         # Remove NAs from color vectors
#         colors_lt <- colors_lt[!is.na(colors_lt)]
#         colors_lc <- colors_lc[!is.na(colors_lc)]
#         
#         # Plot for latent_trait
#         p_lt <- ggplot(data_lt, aes(x = prior_label, y = .data[[bias_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           geom_errorbar(aes(ymin = .data[[bias_col]] - 1.96*.data[[mcse_col]], 
#                             ymax = .data[[bias_col]] + 1.96*.data[[mcse_col]]),
#                         width = 0.25) +
#           scale_fill_manual(values = colors_lt, 
#                             name = "Priors/config",
#                             breaks = lt_labels,  # Explicitly set breaks
#                             drop = FALSE) +
#           labs(y = paste0("Bias - ", metric_type),
#                x = NULL,
#                title = "latent_trait") +
#           theme_bw(base_size = base_size) + 
#           theme(  axis.text.x  = element_blank(),
#                   axis.ticks.x = element_blank(),
#                   legend.position = "none")
#         
#         # Plot for LC_MVP
#         p_lc <- ggplot(data_lc, aes(x = prior_label, y = .data[[bias_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           geom_errorbar(aes(ymin = .data[[bias_col]] - 1.96*.data[[mcse_col]], 
#                             ymax = .data[[bias_col]] + 1.96*.data[[mcse_col]]),
#                         width = 0.25) +
#           scale_fill_manual(values = colors_lc, 
#                             name = "Priors/config",
#                             breaks = lc_labels,  # Explicitly set breaks
#                             drop = FALSE) +
#           labs(y = NULL,
#                x = NULL,
#                title = "LC_MVP") +
#           theme_bw(base_size = base_size) + 
#           theme(  axis.text.x = element_blank(),
#                   axis.ticks.x = element_blank(),
#                   legend.position = "none")
#         
#         if (hide_legends == FALSE) { 
#           
#                 p_lt <- p_lt + theme(axis.text.x = element_blank(),
#                                      axis.ticks.x = element_blank(),
#                                      legend.title.position = "top",
#                                      legend.position = "bottom",
#                                      legend.direction = "vertical",  # Change to horizontal
#                                      legend.box = "vertical",
#                                      legend.ncol = 2,  # 3 columns for latent_trait (has fewer items)
#                                      legend.title = element_text(face = "bold", size = base_size * 0.8),
#                                      legend.text = element_text(size = base_size * 0.6),
#                                      legend.key.size = unit(0.6, "cm"),
#                                      plot.title = element_text(hjust = 0.5, face = "bold")) +
#                   guides(fill = guide_legend(ncol = 2))  # Add this to ensure 3 columns
#                 
#                 p_lc <- p_lc + theme(axis.text.x = element_blank(),
#                                      axis.ticks.x = element_blank(),
#                                      legend.title.position = "top",
#                                      legend.position = "bottom",
#                                      legend.direction = "vertical",  # Change to horizontal
#                                      legend.box = "vertical",
#                                      legend.ncol = 2,  # 3 columns for latent_trait (has fewer items)
#                                      legend.title = element_text(face = "bold", size = base_size * 0.8),
#                                      legend.text = element_text(size = base_size * 0.6),
#                                      legend.key.size = unit(0.6, "cm"),
#                                      plot.title = element_text(hjust = 0.5, face = "bold")) +
#                   guides(fill = guide_legend(ncol = 2))  # Add this to ensure 3 columns
#           
#         }
#         
#         # Combine plots with patchwork
#         combined <- p_lt + p_lc + 
#           plot_layout(widths = c(1, 1.6)) +
#           plot_annotation(
#             title = paste0("RMSE Comparison: DGM ", DGM_name, " - ", title_suffix),
#             theme = theme(plot.title = element_text(size = base_size * 1.3, face = "bold", hjust = 0.5))
#           )
#         
#         return(combined)
#         
#   
# }






##
## ---- Updated RMSE Plot with both N values ---------------------------------------------------
##
create_RMSE_plot_v4 <- function(data, 
                                DGM_name, 
                                metric_type = c("Se", "Sp"),
                                base_size = 16,
                                hide_legends = FALSE,
                                hide_subplot_titles = FALSE
) {
  
        require(dplyr)
        require(ggplot2)
        require(patchwork)
        
        metric_type <- match.arg(metric_type)
        
        # Filter and prepare data
        plot_data <- data %>%
          filter(DGM == DGM_name) %>%
          filter(!is.na(avg_RMSE_Se) & !is.na(avg_RMSE_Sp)) %>%
          mutate(
            N = factor(N, levels = c(300, 3000)),
            ##
            avg_RMSE_Se = avg_RMSE_Se * 100,
            avg_RMSE_Sp = avg_RMSE_Sp * 100,
            avg_MCSE_RMSE_Se = avg_MCSE_RMSE_Se * 100,
            avg_MCSE_RMSE_Sp = avg_MCSE_RMSE_Sp * 100,
            ##
            prior_label = case_when(
              prior_name == "LKJ_10_1.5" ~ "LKJ(10)/LKJ(1.5)",
              prior_name == "LKJ_24_4" ~ "LKJ(24)/LKJ(4)",
              ##
              prior_name == "TruncLKJ_10_1.5" ~ "TruncLKJ(10)/TruncLKJ(1.5)",
              prior_name == "TruncLKJ_24_4" ~ "TruncLKJ(24)/TruncLKJ(4)",
              ##
              prior_name == "mixedLKJ_10_1.5" ~ "mixedLKJ(10)/mixedLKJ(1.5)",
              prior_name == "mixedLKJ_24_4" ~ "mixedLKJ(24)/mixedLKJ(4)",
              # ##
              # prior_name == "LKJ_10_1.5_with_zeros" ~ "LKJ(10)/LKJ(1.5) - w/ zeros",
              # prior_name == "LKJ_24_4_with_zeros" ~ "LKJ(24)/LKJ(4) - w/ zeros",
              # prior_name == "TruncLKJ_10_1.5_with_zeros" ~ "TruncLKJ(10)/TruncLKJ(1.5) - w/ zeros",
              # prior_name == "TruncLKJ_24_4_with_zeros" ~ "TruncLKJ(24)/TruncLKJ(4) - w/ zeros",
              ##
              prior_name == "gamma_1_1" ~ "gamma(1, 1)",
              prior_name == "Weibull_1.45_0.881_and_1.59_0.468" ~ "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)",
              prior_name == "Weibull_1.33_1.25_and_1.52_0.633" ~ "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)",
              TRUE ~ prior_name
            ))
        
        if (metric_type == "Se") {
          rmse_col <- "avg_RMSE_Se"
          mcse_col <- "avg_MCSE_RMSE_Se"
          title_suffix <- "Sensitivity (Se)"
        } else {
          rmse_col <- "avg_RMSE_Sp"
          mcse_col <- "avg_MCSE_RMSE_Sp"
          title_suffix <- "Specificity (Sp)"
        }
        
        # Split data by model type
        data_lt <- plot_data %>% filter(model_type == "latent_trait")
        data_lc <- plot_data %>% filter(model_type == "LC_MVP")
        
        # Set factor levels for priors
        data_lt <- data_lt %>%
          mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
        
        data_lc <- data_lc %>%
          mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
        
        # Get color schemes
        lt_labels <- levels(data_lt$prior_label)
        lc_labels <- levels(data_lc$prior_label)
        
        colors_lt <- c(
          "gamma(1, 1)" = "#1B9E77",
          "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)" = "#7570B3",
          "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)" = "#E7298A"
        )[lt_labels]
        
        colors_lc <- c(
          "LKJ(10)/LKJ(1.5)" = "#66C2A5",
          "LKJ(24)/LKJ(4)" = "#FC8D62",
          "TruncLKJ(10)/TruncLKJ(1.5)" = "#8DA0CB",
          "TruncLKJ(24)/TruncLKJ(4)" = "#E78AC3",
          "mixedLKJ(10)/mixedLKJ(1.5)" = "#A6D854",
          "mixedLKJ(24)/mixedLKJ(4)" = "#FFD92F"
        )[lc_labels]
        
        colors_lt <- colors_lt[!is.na(colors_lt)]
        colors_lc <- colors_lc[!is.na(colors_lc)]
        
        
        # Calculate common y-axis limits for this metric across both model types
        if (metric_type == "Se") {
          # Get max values including error bars for Se
          max_y_lt <- max(data_lt$avg_RMSE_Se + 1.96*data_lt$avg_MCSE_RMSE_Se, na.rm = TRUE)
          max_y_lc <- max(data_lc$avg_RMSE_Se + 1.96*data_lc$avg_MCSE_RMSE_Se, na.rm = TRUE)
          max_y <- max(c(max_y_lt, max_y_lc))
          
          # Add some padding (5% of range)
          y_limits <- c(0, max_y * 1.05)
        } else {
          # Get max values including error bars for Sp
          max_y_lt <- max(data_lt$avg_RMSE_Sp + 1.96*data_lt$avg_MCSE_RMSE_Sp, na.rm = TRUE)
          max_y_lc <- max(data_lc$avg_RMSE_Sp + 1.96*data_lc$avg_MCSE_RMSE_Sp, na.rm = TRUE)
          max_y <- max(c(max_y_lt, max_y_lc))
          
          # Add some padding (5% of range)
          y_limits <- c(0, max_y * 1.05)
        }
        
        # Plot for latent_trait with dodged bars
        p_lt <- ggplot(data_lt, aes(x = prior_label, y = .data[[rmse_col]], 
                                    fill = prior_label, alpha = N)) +
          geom_col(position = position_dodge(width = 0.8), width = 0.7) +
          geom_errorbar(aes(ymin = .data[[rmse_col]] - 1.96*.data[[mcse_col]], 
                            ymax = .data[[rmse_col]] + 1.96*.data[[mcse_col]]),
                        position = position_dodge(width = 0.8), width = 0.25) +
          scale_fill_manual(values = colors_lt, 
                            name = "Priors",
                            breaks = lt_labels) +
          scale_alpha_manual(values = c("300" = 0.6, "3000" = 1),
                             name = "Sample Size",
                             labels = c("N=300", "N=3000")) +
          labs(y = paste0("RMSE (%) - ", metric_type),
               x = NULL,
               title = if(hide_subplot_titles) NULL else "latent trait") +
          theme_bw(base_size = base_size) + 
          theme(axis.text.x = element_blank(),
                axis.ticks.x = element_blank(),
                legend.position = "none",
                plot.title = element_text(hjust = 0.5, face = "bold")) + 
          ylim(y_limits)
        
        # Plot for LC_MVP with dodged bars
        p_lc <- ggplot(data_lc, aes(x = prior_label, y = .data[[rmse_col]], 
                                    fill = prior_label, alpha = N)) +
          geom_col(position = position_dodge(width = 0.8), width = 0.7) +
          geom_errorbar(aes(ymin = .data[[rmse_col]] - 1.96*.data[[mcse_col]], 
                            ymax = .data[[rmse_col]] + 1.96*.data[[mcse_col]]),
                        position = position_dodge(width = 0.8), width = 0.25) +
          scale_fill_manual(values = colors_lc, 
                            name = "Priors",
                            breaks = lc_labels) +
          scale_alpha_manual(values = c("300" = 0.6, "3000" = 1),
                             name = "Sample Size",
                             labels = c("N=300", "N=3000")) +
          labs(y = NULL,
               x = NULL,
               title = if(hide_subplot_titles) NULL else "LC-MVP") +
          theme_bw(base_size = base_size) + 
          theme(axis.text.x = element_blank(),
                axis.ticks.x = element_blank(),
                legend.position = "none",
                plot.title = element_text(hjust = 0.5, face = "bold")) + 
          ylim(y_limits) 
        
        if (hide_legends == FALSE) { 
          p_lt <- p_lt + theme(legend.position = "bottom",
                               legend.box = "vertical",
                               legend.title = element_text(face = "bold", size = base_size * 0.8),
                               legend.text = element_text(size = base_size * 0.6),
                               legend.key.size = unit(0.5, "cm")) +
            guides(fill = guide_legend(ncol = 2, order = 1),
                   alpha = guide_legend(order = 2))
          
          p_lc <- p_lc + theme(legend.position = "bottom",
                               legend.box = "vertical",
                               legend.title = element_text(face = "bold", size = base_size * 0.8),
                               legend.text = element_text(size = base_size * 0.6),
                               legend.key.size = unit(0.5, "cm")) +
            guides(fill = guide_legend(ncol = 2, order = 1),
                   alpha = guide_legend(order = 2))
        }
        
        # Combine plots
        combined <- p_lt + p_lc + 
          plot_layout(widths = c(1, 1.6)) +
          plot_annotation(
            title = paste0("RMSE Comparison: DGM ", DGM_name, " - ", title_suffix, " (N=300 vs N=3000)"),
            theme = theme(plot.title = element_text(size = base_size * 1.3, face = "bold", hjust = 0.5))
          )
        
        return(combined)
  
}








##
## ---- Updated Bias Plot with both N values ---------------------------------------------------
##
create_bias_plot_v4 <- function(data, 
                                DGM_name, 
                                metric_type = c("Se", "Sp"),
                                base_size = 16,
                                hide_legends = FALSE,
                                hide_subplot_titles = FALSE
) {
  
        require(dplyr)
        require(ggplot2)
        require(patchwork)
        
        metric_type <- match.arg(metric_type)
        
        # Filter and prepare data
        plot_data <- data %>%
          filter(DGM == DGM_name) %>%
          filter(!is.na(avg_abs_bias_Se) & !is.na(avg_abs_bias_Sp)) %>%
          mutate(
            N = factor(N, levels = c(300, 3000)),
            ##
            avg_abs_bias_Se = avg_abs_bias_Se * 100,
            avg_abs_bias_Sp = avg_abs_bias_Sp * 100,
            ##
            avg_MCSE_bias_Se = avg_MCSE_bias_Se * 100,
            avg_MCSE_bias_Sp = avg_MCSE_bias_Sp * 100,
            ##
            prior_label = case_when(
              prior_name == "LKJ_10_1.5" ~ "LKJ(10)/LKJ(1.5)",
              prior_name == "LKJ_24_4" ~ "LKJ(24)/LKJ(4)",
              ##
              prior_name == "TruncLKJ_10_1.5" ~ "TruncLKJ(10)/TruncLKJ(1.5)",
              prior_name == "TruncLKJ_24_4" ~ "TruncLKJ(24)/TruncLKJ(4)",
              ##
              prior_name == "mixedLKJ_10_1.5" ~ "mixedLKJ(10)/mixedLKJ(1.5)",
              prior_name == "mixedLKJ_24_4" ~ "mixedLKJ(24)/mixedLKJ(4)",
              ##
              prior_name == "gamma_1_1" ~ "gamma(1, 1)",
              prior_name == "Weibull_1.45_0.881_and_1.59_0.468" ~ "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)",
              prior_name == "Weibull_1.33_1.25_and_1.52_0.633" ~ "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)",
              TRUE ~ prior_name
            ))
        
        if (metric_type == "Se") {
          bias_col <- "avg_abs_bias_Se"
          mcse_col <- "avg_MCSE_bias_Se"
          title_suffix <- "Sensitivity (Se)"
        } else {
          bias_col <- "avg_abs_bias_Sp"
          mcse_col <- "avg_MCSE_bias_Sp"
          title_suffix <- "Specificity (Sp)"
        }
        
        # Split data by model type
        data_lt <- plot_data %>% filter(model_type == "latent_trait")
        data_lc <- plot_data %>% filter(model_type == "LC_MVP")
        
        # Set factor levels for priors
        data_lt <- data_lt %>%
          mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
        
        data_lc <- data_lc %>%
          mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
        
        # Get color schemes (same as RMSE plot)
        lt_labels <- levels(data_lt$prior_label)
        lc_labels <- levels(data_lc$prior_label)
        
        colors_lt <- c(
          "gamma(1, 1)" = "#1B9E77",
          "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)" = "#7570B3",
          "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)" = "#E7298A"
        )[lt_labels]
        
        colors_lc <- c(
          "LKJ(10)/LKJ(1.5)" = "#66C2A5",
          "LKJ(24)/LKJ(4)" = "#FC8D62",
          "TruncLKJ(10)/TruncLKJ(1.5)" = "#8DA0CB",
          "TruncLKJ(24)/TruncLKJ(4)" = "#E78AC3",
          "mixedLKJ(10)/mixedLKJ(1.5)" = "#A6D854",
          "mixedLKJ(24)/mixedLKJ(4)" = "#FFD92F"
        )[lc_labels]
        
        colors_lt <- colors_lt[!is.na(colors_lt)]
        colors_lc <- colors_lc[!is.na(colors_lc)]
        
        # Calculate common y-axis limits for this metric across both model types
        if (metric_type == "Se") {
          # Get max values including error bars for Se
          max_y_lt <- max(data_lt$avg_abs_bias_Se + 1.96*data_lt$avg_MCSE_RMSE_Se, na.rm = TRUE)
          max_y_lc <- max(data_lc$avg_abs_bias_Se + 1.96*data_lc$avg_MCSE_RMSE_Se, na.rm = TRUE)
          max_y <- max(c(max_y_lt, max_y_lc))
          
          # Add some padding (5% of range)
          y_limits <- c(0, max_y * 1.05)
        } else {
          # Get max values including error bars for Sp
          max_y_lt <- max(data_lt$avg_abs_bias_Sp + 1.96*data_lt$avg_MCSE_RMSE_Sp, na.rm = TRUE)
          max_y_lc <- max(data_lc$avg_abs_bias_Sp + 1.96*data_lc$avg_MCSE_RMSE_Sp, na.rm = TRUE)
          max_y <- max(c(max_y_lt, max_y_lc))
          
          # Add some padding (5% of range)
          y_limits <- c(0, max_y * 1.05)
        }
        
        # # Calculate common y-axis limits for this metric across both model types
        # if (metric_type == "Se") {
        #   # Get max values including error bars for Se
        #   min_y_lt <- min(data_lt$avg_abs_bias_Se - 1.96*data_lt$avg_MCSE_bias_Se, na.rm = TRUE)
        #   min_y_lc <- min(data_lc$avg_abs_bias_Se - 1.96*data_lc$avg_MCSE_bias_Se, na.rm = TRUE)
        #   min_y <- min(c(min_y_lt, min_y_lc))
        #   ##
        #   max_y_lt <- max(data_lt$avg_abs_bias_Se + 1.96*data_lt$avg_MCSE_bias_Se, na.rm = TRUE)
        #   max_y_lc <- max(data_lc$avg_abs_bias_Se + 1.96*data_lc$avg_MCSE_bias_Se, na.rm = TRUE)
        #   max_y <- max(c(max_y_lt, max_y_lc))
        #   ##
        #   # Add some padding (5% of range)
        #   y_limits <- c(min_y * 1.05, max_y * 1.05)
        # } else {
        #   min_y_lt <- min(data_lt$avg_abs_bias_Sp - 1.96*data_lt$avg_MCSE_bias_Sp, na.rm = TRUE)
        #   min_y_lc <- min(data_lc$avg_abs_bias_Sp - 1.96*data_lc$avg_MCSE_bias_Sp, na.rm = TRUE)
        #   min_y <- min(c(min_y_lt, min_y_lc))
        #   ##
        #   # Get max values including error bars for Sp
        #   max_y_lt <- max(data_lt$avg_abs_bias_Sp + 1.96*data_lt$avg_MCSE_bias_Sp, na.rm = TRUE)
        #   max_y_lc <- max(data_lc$avg_abs_bias_Sp + 1.96*data_lc$avg_MCSE_bias_Sp, na.rm = TRUE)
        #   max_y <- max(c(max_y_lt, max_y_lc))
        #   
        #   # Add some padding (5% of range)
        #   y_limits <- c(min_y * 1.05, max_y * 1.05)
        # }
        
        # Plot for latent_trait with dodged bars
        p_lt <- ggplot(data_lt, aes(x = prior_label, y = .data[[bias_col]], 
                                    fill = prior_label, alpha = N)) +
          geom_col(position = position_dodge(width = 0.8), width = 0.7) +
          geom_errorbar(aes(ymin = .data[[bias_col]] - 1.96*.data[[mcse_col]], 
                            ymax = .data[[bias_col]] + 1.96*.data[[mcse_col]]),
                        position = position_dodge(width = 0.8), width = 0.25) +
          scale_fill_manual(values = colors_lt, 
                            name = "Priors",
                            breaks = lt_labels) +
          scale_alpha_manual(values = c("300" = 0.6, "3000" = 1),
                             name = "Sample Size",
                             labels = c("N=300", "N=3000")) +
          labs(y = paste0("Bias (%) - ", metric_type),
               x = NULL,
               title = if(hide_subplot_titles) NULL else "latent trait") + 
          theme_bw(base_size = base_size) + 
          theme(axis.text.x = element_blank(),
                axis.ticks.x = element_blank(),
                legend.position = "none",
                plot.title = element_text(hjust = 0.5, face = "bold")) + 
          ylim(y_limits) 
        
        # Plot for LC_MVP with dodged bars
        p_lc <- ggplot(data_lc, aes(x = prior_label, y = .data[[bias_col]], 
                                    fill = prior_label, alpha = N)) +
          geom_col(position = position_dodge(width = 0.8), width = 0.7) +
          geom_errorbar(aes(ymin = .data[[bias_col]] - 1.96*.data[[mcse_col]], 
                            ymax = .data[[bias_col]] + 1.96*.data[[mcse_col]]),
                        position = position_dodge(width = 0.8), width = 0.25) +
          scale_fill_manual(values = colors_lc, 
                            name = "Priors",
                            breaks = lc_labels) +
          scale_alpha_manual(values = c("300" = 0.6, "3000" = 1),
                             name = "Sample Size",
                             labels = c("N=300", "N=3000")) +
          labs(y = NULL,
               x = NULL,
               title = if(hide_subplot_titles) NULL else "LC-MVP") + 
          theme_bw(base_size = base_size) + 
          theme(axis.text.x = element_blank(),
                axis.ticks.x = element_blank(),
                legend.position = "none",
                plot.title = element_text(hjust = 0.5, face = "bold")) + 
          ylim(y_limits) 
        
        if (hide_legends == FALSE) { 
          p_lt <- p_lt + theme(legend.position = "bottom",
                               legend.box = "vertical",
                               legend.title = element_text(face = "bold", size = base_size * 0.8),
                               legend.text = element_text(size = base_size * 0.6),
                               legend.key.size = unit(0.5, "cm")) +
            guides(fill = guide_legend(ncol = 2, order = 1),
                   alpha = guide_legend(order = 2))
          
          p_lc <- p_lc + theme(legend.position = "bottom",
                               legend.box = "vertical",
                               legend.title = element_text(face = "bold", size = base_size * 0.8),
                               legend.text = element_text(size = base_size * 0.6),
                               legend.key.size = unit(0.5, "cm")) +
            guides(fill = guide_legend(ncol = 2, order = 1),
                   alpha = guide_legend(order = 2))
        }
        
        # Combine plots
        combined <- p_lt + p_lc + 
          plot_layout(widths = c(1, 1.6)) +
          plot_annotation(
            title = paste0("Bias Comparison: DGM ", DGM_name, " - ", title_suffix, " (N=300 vs N=3000)"),
            theme = theme(plot.title = element_text(size = base_size * 1.3, face = "bold", hjust = 0.5))
          )
        
        return(combined)
  
}






