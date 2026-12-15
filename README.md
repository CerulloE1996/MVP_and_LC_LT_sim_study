# MVP_and_LC_LT_sim_study

Stan models, simulation data-generating functions, prior-matching and prior-plotting scripts, and BayesMVP/Stan fitting scripts for:

**Latent class multivariate probit and latent trait models for evaluating test accuracy without a gold standard: A simulation study**

Models in the simulation study are fitted using [BayesMVP](https://github.com/CerulloE1996/BayesMVP) (which runs as an extension of [NicoStan](https://github.com/CerulloE1996/NicoStan); see https://cerulloe1996.github.io/NicoStan/bayesmvp.html for package documentation and worked binary `2LC-MVP` and latent trait examples).

## Contents

### Stan models
- `LC_MVP_binary_Spinkney_bouds_opt.stan`: Two-class latent class multivariate probit (`2LC-MVP`) Stan model with Pinkney constrained correlation priors (`TruncLKJ`).
- `latent_trait_binary_as_MVP_v2.stan`, `latent_trait_binary_as_MVP_v3.stan`: Two-class binary latent trait (`LT`) Stan models (Qu et al. / Dendukuri & Joseph parameterisations).
- `latent_trait_b_priors_v1.stan`: Prior-matching Stan model used to derive approximate Weibull priors on the latent-trait correlation parameters matching `TruncLKJ` correlation priors.

### Main simulation runners & functions (`functions/`)
- `run_sims_v6.R`, `run_sims_v7.R`: Main batch simulation runners across all data-generating mechanisms (DGMs 1--5), sample sizes, and prior specifications (run from the repository root directory).
- `functions/R_fn_run_multiple_sims_v1.R`: Core multi-replicate simulation driver calling `BayesMVP`.
- `functions/R_fn_sim_run_time_estimation.R`: Runtime estimation utilities sourced by the simulation runners.
- `functions/R_fn_load_data_binary_LC_MVP_sim.R`, `load_data_binary_LC_MVP_sim.R`: Generate simulated binary test-accuracy datasets across all DGMs and sample sizes.
- `functions/R_fn_prep_LC_MVP_prior_scenarios.R`: Builds all `2LC-MVP` (`TruncLKJ` / Pinkney constrained correlation priors) and latent trait (`LT`) prior scenarios.
- `functions/LC_MVP_sim_study_help_fns_pt_1.R`, `functions/LC_MVP_sim_study_help_fns_summary.R`: Aggregates replicate outputs into bias, RMSE, coverage, credible interval width, and correlation recovery summary tables.
- `functions/LC_MVP_sim_study_plot_fns_RMSE_bias.R`, `functions/LC_MVP_sim_study_plot_fns_coverage.R`, `functions/LC_MVP_sim_study_plot_fns_CI_width.R`, `functions/LC_MVP_sim_study_plot_fns_CI_width_and_coverage.R`: Generates all manuscript and appendix figures (`figures/`).
- `load_R_packages.R`, `BayesMVP_LC_MVP_prep.R`, `prior_model_for_LT_b.R`, `Sim_study_priors_plots.R`, `run_BINARY_Stan_models_v13.R`: Package setup, prior-matching diagnostics, prior density plots, and standalone binary Stan/BayesMVP fitting scripts.

### Summary CSVs & figures (`figures/` and root)
- `combined_simulation_results.csv`, `combined_simulation_results_N_300.csv`, `combined_simulation_results_N_500.csv`, `combined_simulation_results_N_3000.csv`, `combined_simulation_results_N_5000.csv`, `efficiency_statistics_all_scenarios.csv`, `simulation_summary_report.txt`.
- `figures/`: All 30 simulation study paper figures (`Sim_study_RMSE_DGM_1..5.png`, `Sim_study_Bias_DGM_1..5.png`, `Sim_study_Coverage_DGM_1..5.png`, `Sim_study_CI_Width_DGM_1..5.png`, `Sim_study_corr_plot_DGM_1..5model_type_*.png`) plus the 4 prior figures at root.
- `stan_models/`: Full Stan model suite (`LC_MVP_bin_PartialLog_v5.stan`, `LC_MVP_bin_w_mnl_cpp_grad_v1.stan`, `latent_trait_bin_v1.stan`, `latent_trait_w_mnl_cpp_grad_v1.stan`, `PO_LC_MVP_bin.stan`, `PO_latent_trait_bin.stan`, `prior_model_for_LT_b.stan`, `lt_prior_simulation.stan`).

## Author

Enzo Cerullo
