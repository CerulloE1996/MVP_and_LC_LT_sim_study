


# ##
# ## ---- Function to create CI Width plots for LC_MVP only -------------------------------------------------------
# ##
# create_CI_width_plot_LC_MVP_only <- function(data, 
#                                              DGM_name,
#                                              metric_type = c("Se", "Sp"), 
#                                              base_size = 16,
#                                              hide_legends = FALSE
# ) {
#   
#         require(dplyr)
#         require(ggplot2)
#         require(patchwork)
#         
#         metric_type <- match.arg(metric_type)
#         
#         # Filter to LC_MVP only
#         plot_data <- data %>%
#           filter(DGM == DGM_name, model_type == "LC_MVP") %>%
#           filter(!is.na(avg_width_Se) & !is.na(avg_width_Sp)) %>%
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
#           width_col <- "avg_width_Se"
#           title_suffix <- "Sensitivity (Se)"
#         } else {
#           width_col <- "avg_width_Sp"
#           title_suffix <- "Specificity (Sp)"
#         }
#         
#         # Split data
#         data_standard <- plot_data %>% filter(!grepl("Trunc", prior_name))
#         data_positive <- plot_data %>% filter(grepl("Trunc", prior_name))
#         
#         # Create factors and colors (same approach)
#         data_standard <- data_standard %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         data_positive <- data_positive %>%
#           mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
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
#         p_standard <- ggplot(data_standard, aes(x = prior_label, y = .data[[width_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           scale_fill_manual(values = colors_standard, name = "Prior") +
#           labs(y = paste0("Mean CI Width (%) - ", metric_type), x = NULL, title = "LC_MVP Standard") +
#           theme_bw(base_size = base_size) + 
#           theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(),
#                 legend.position = "none", plot.title = element_text(hjust = 0.5, face = "bold"))
#         
#         p_positive <- ggplot(data_positive, aes(x = prior_label, y = .data[[width_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           scale_fill_manual(values = colors_positive, name = "Prior") +
#           labs(y = NULL, x = NULL, title = "LC_MVP (corr > 0)") +
#           theme_bw(base_size = base_size) + 
#           theme(axis.text.x = element_blank(), axis.ticks.x = element_blank(),
#                 legend.position = "none", plot.title = element_text(hjust = 0.5, face = "bold"))
#         
#         if (hide_legends == FALSE) {
#           p_standard <- p_standard + theme(legend.position = "bottom") +
#             guides(fill = guide_legend(ncol = 2))
#           p_positive <- p_positive + theme(legend.position = "bottom") +
#             guides(fill = guide_legend(ncol = 2))
#         }
#         
#         # Combine
#         combined <- p_standard + p_positive + 
#           plot_layout(widths = c(1, 1)) +
#           plot_annotation(
#             title = paste0("LC_MVP Confidence Interval Width: DGM ", DGM_name, " - ", title_suffix),
#             subtitle = "Narrower = more precise",
#             theme = theme(plot.title = element_text(size = base_size * 1.3, face = "bold", hjust = 0.5),
#                           plot.subtitle = element_text(size = base_size * 0.9, hjust = 0.5))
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
# ## ---- CI WIDTH PLOTS ------------------------------------------------------------------------------------------------
# ##
# create_CI_width_plot_v3 <- function(data, 
#                                     DGM_name,
#                                     metric_type = c("Se", "Sp"), 
#                                     base_size = 16,
#                                     hide_legends = FALSE
# ) {
#         
#         require(dplyr)
#         require(ggplot2)
#         require(patchwork)
#         
#         metric_type <- match.arg(metric_type)
#         
#         # Filter and transform
#         plot_data <- data %>%
#           filter(DGM == DGM_name) %>%
#           filter(!is.na(avg_width_Se) & !is.na(avg_width_Sp)) %>%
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
#           width_col <- "avg_width_Se"
#           title_suffix <- "Sensitivity (Se)"
#         } else {
#           width_col <- "avg_width_Sp"
#           title_suffix <- "Specificity (Sp)"
#         }
#         
#         # Split data
#         data_lt <- plot_data %>% filter(model_type == "latent_trait")
#         data_lc <- plot_data %>% filter(model_type == "LC_MVP")
#         
#         # Create factors
#         data_lt <- data_lt %>% mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         data_lc <- data_lc %>% mutate(prior_label = factor(prior_label, levels = unique(prior_label)))
#         
#         # Get labels and colors
#         lt_labels <- levels(data_lt$prior_label)
#         lc_labels <- levels(data_lc$prior_label)
#         
#         colors_lt <- c(
#           "gamma(1, 1)" = "#1B9E77",
#           "gamma(1, 1) w/ zeros" = "#D95F02",
#           "Weibull(1.45, 0.881)/Weibull(1.59, 0.468)" = "#7570B3",
#           "Weibull(1.33, 1.25)/Weibull(1.52, 0.633)" = "#E7298A",
#           "Weibull(1.45, 0.881)/Weibull(1.59, 0.468) w/ zeros" = "#66A61E",
#           "Weibull(1.33, 1.25)/Weibull(1.52, 0.633) w/ zeros" = "#E6AB02"
#         )[lt_labels]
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
#         )[lc_labels]
#         
#         colors_lt <- colors_lt[!is.na(colors_lt)]
#         colors_lc <- colors_lc[!is.na(colors_lc)]
#         
#         # Plot for latent_trait
#         p_lt <- ggplot(data_lt, aes(x = prior_label, y = .data[[width_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           scale_fill_manual(values = colors_lt, 
#                             name = "Priors/config",
#                             breaks = lt_labels,
#                             drop = FALSE) +
#           labs(y = paste0("Mean CI Width (%) - ", metric_type),
#                x = NULL,
#                title = "latent_trait") +
#           theme_bw(base_size = base_size) + 
#           theme(  axis.text.x = element_blank(),
#                   axis.ticks.x = element_blank(),
#                   legend.position = "none")
#         
#         # Plot for LC_MVP
#         p_lc <- ggplot(data_lc, aes(x = prior_label, y = .data[[width_col]], fill = prior_label)) +
#           geom_col(alpha = 0.8) +
#           scale_fill_manual(values = colors_lc, 
#                             name = "Priors/config",
#                             breaks = lc_labels,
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
#                 p_lt <- p_lt +            theme(axis.text.x = element_blank(),
#                                                 axis.ticks.x = element_blank(),
#                                                 legend.title.position = "top",
#                                                 legend.position = "bottom",
#                                                 legend.direction = "horizontal",
#                                                 legend.title = element_text(face = "bold", size = base_size * 0.8),
#                                                 legend.text = element_text(size = base_size * 0.6),
#                                                 legend.key.size = unit(0.4, "cm"),
#                                                 plot.title = element_text(hjust = 0.5, face = "bold")) +
#                   guides(fill = guide_legend(ncol = 2))
#                 
#                 p_lc <- p_lc +           theme(axis.text.x = element_blank(),
#                                                axis.ticks.x = element_blank(),
#                                                legend.title.position = "top",
#                                                axis.text.y = element_blank(),
#                                                axis.ticks.y = element_blank(),
#                                                legend.position = "bottom",
#                                                legend.direction = "horizontal",
#                                                legend.title = element_text(face = "bold", size = base_size * 0.8),
#                                                legend.text = element_text(size = base_size * 0.6),
#                                                legend.key.size = unit(0.4, "cm"),
#                                                plot.title = element_text(hjust = 0.5, face = "bold")) +
#                   guides(fill = guide_legend(ncol = 3))
#                 
#         }
#         
#         # Combine
#         combined <- p_lt + p_lc + 
#           plot_layout(widths = c(1, 1.6)) +
#           plot_annotation(
#             title = paste0("Confidence Interval Width: DGM ", DGM_name, " - ", title_suffix),
#             subtitle = "Narrower = more precise",
#             theme = theme(plot.title = element_text(size = base_size * 1.3, face = "bold", hjust = 0.5),
#                           plot.subtitle = element_text(size = base_size * 0.9, hjust = 0.5))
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
# 
# 
# 
# 
# 
