# MVP_and_LC_LT_sim_study

Stan models and accompanying documentation for:

**Latent class multivariate probit and latent trait models for evaluating test accuracy without a gold standard: A simulation study**

Models in the simulation study are fitted using [BayesMVP](https://github.com/CerulloE1996/BayesMVP) (which is an extension of [NicoStan](https://github.com/CerulloE1996/NicoStan); see https://cerulloe1996.github.io/NicoStan/bayesmvp.html for package documentation and worked binary `2LC-MVP` and latent trait examples).

## Contents

- `LC_MVP_binary_Spinkney_bouds_opt.stan`: Two-class latent class multivariate probit (`2LC-MVP`) Stan model with Pinkney constrained correlation priors (`TruncLKJ`).
- `latent_trait_binary_as_MVP_v2.stan`, `latent_trait_binary_as_MVP_v3.stan`: Two-class binary latent trait (`LT`) Stan models (Qu et al. / Dendukuri & Joseph parameterisations).
- `latent_trait_b_priors_v1.stan`: Prior-matching Stan model used to derive approximate Weibull priors on the latent-trait correlation parameters matching `TruncLKJ` correlation priors.

For fast C++/Stan fitting of binary `2LC-MVP` and `LT` models, data-generation utilities (`R_fn_load_data_binary_LC_MVP_sim.R`), and worked examples (`inst/examples/`), see [BayesMVP](https://github.com/CerulloE1996/BayesMVP).

## Author

Enzo Cerullo
