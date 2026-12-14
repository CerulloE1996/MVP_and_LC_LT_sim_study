# MVP_and_LC_LT_sim_study

Stan models, simulation data-generating functions, prior-matching and prior-plotting scripts, and BayesMVP/Stan fitting scripts for:

**Latent class multivariate probit and latent trait models for evaluating test accuracy without a gold standard: A simulation study**

Models in the simulation study are fitted using [BayesMVP](https://github.com/CerulloE1996/BayesMVP) (which runs as an extension of [NicoStan](https://github.com/CerulloE1996/NicoStan); see https://cerulloe1996.github.io/NicoStan/bayesmvp.html for package documentation and worked binary `2LC-MVP` and latent trait examples).

## Contents

### Stan models
- `LC_MVP_binary_Spinkney_bouds_opt.stan`: Two-class latent class multivariate probit (`2LC-MVP`) Stan model with Pinkney constrained correlation priors (`TruncLKJ`).
- `latent_trait_binary_as_MVP_v2.stan`, `latent_trait_binary_as_MVP_v3.stan`: Two-class binary latent trait (`LT`) Stan models (Qu et al. / Dendukuri & Joseph parameterisations).
- `latent_trait_b_priors_v1.stan`: Prior-matching Stan model used to derive approximate Weibull priors on the latent-trait correlation parameters matching `TruncLKJ` correlation priors.

### Simulation, prior-matching, and fitting scripts
- `R_fn_load_data_binary_LC_MVP_sim.R`: Generates simulated binary test accuracy datasets across the data-generating mechanisms (DGMs) and sample sizes (`N = 500, 1000, 2500, 5000, 12500, 25000`).
- `BayesMVP_LC_MVP_prep.R`: Data, prior, and initial-value preparation for `BayesMVP` binary `2LC-MVP` and `LT` fits.
- `Sim_study_priors_plots.R`: Prior predictive checks, prior-matching diagnostics, and prior density plots (`Figure_all_LT_LC_priors`, etc.).
- `run_BINARY_Stan_models_v13.R`: Binary `2LC-MVP` and `LT` model fitting and simulation workflow.

## Author

Enzo Cerullo
