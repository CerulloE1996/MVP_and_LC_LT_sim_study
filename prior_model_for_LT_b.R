##
## ==== prior_model_for_LT_b.R ===================================================================================
##
## ---- truncated-LKJ(eta) draws -> latent-trait b of each draw -> Weibull(shape, scale) of b by Stan sampling.
##
{
      roots_of_the_work_folder <-  c("/home/enzocerullo/Documents/Work/PhD_work",
                                     "/home/enzo/Documents/Work/PhD_work")
      ##
      root_of_the_work_folder <-  roots_of_the_work_folder[dir.exists(roots_of_the_work_folder)][1]
      sim_study_dir <-  file.path(root_of_the_work_folder, "A_Sim_study_analysis")
      n_tests <-  5
      eta <-  10 ## 10 (non-diseased) or 1.5 (diseased)
      N <-  1000
      seed <-  1
}
##
## ---- truncated-LKJ(eta) draws (every correlation > 0), by rejection sampling on LKJ(eta):
##
set.seed(seed, kind = "L'Ecuyer-CMRG")
Omega_samps <-  list()
n_tried <-  0
pb <-  utils::txtProgressBar(min = 0, max = N, style = 3)
while (length(Omega_samps) < N) {

      Omega <-  clusterGeneration::rcorrmatrix(d = n_tests, alphad = eta)
      n_tried <-  n_tried + 1
      if (all(Omega[lower.tri(Omega)] > 0)) {
            Omega_samps[[length(Omega_samps) + 1]] <-  Omega
            utils::setTxtProgressBar(pb, length(Omega_samps))
      }

}
close(pb)
message(paste0(N, " truncated-LKJ(", eta, ") draws kept of ", n_tried, " tried"))
##
## ---- b of each draw: Omega[i, j] = b_i * b_j / (sqrt(1 + b_i^2) * sqrt(1 + b_j^2)) = r_i * r_j, with
##      r_t = b_t / sqrt(1 + b_t^2); so r_t^2 from the other tests j, k, and b_t = r_t / sqrt(1 - r_t^2):
##
r_sq_samps <-  matrix(NA_real_, nrow = N, ncol = n_tests)
for (n in 1:N) {

      Omega <-  Omega_samps[[n]]
      for (t in 1:n_tests) {

            pairs <-  utils::combn(setdiff(1:n_tests, t), 2)
            r_sq_samps[n, t] <-  sum(Omega[t, pairs[1, ]] * Omega[t, pairs[2, ]]) /
                                 sum(Omega[cbind(pairs[1, ], pairs[2, ])])

      }

}
is_restricted <-  apply(r_sq_samps < 1, 1, all)
message(paste0(sum(!is_restricted), " of ", N, " draws have no b (r_t^2 >= 1 for a test) and are left out"))
b_samps <-  sqrt(r_sq_samps[is_restricted, ] / (1 - r_sq_samps[is_restricted, ]))
##
## ---- Weibull(prior_param_1 = shape, prior_param_2 = scale) of b:
##
model <-  cmdstanr::cmdstan_model(file.path(sim_study_dir, "stan_models", "prior_model_for_LT_b.stan"))
fit <-  model$sample(data = list(N = length(b_samps),
                                 y_samps_to_copy = as.vector(b_samps)),
                     seed = seed,
                     chains = 4,
                     parallel_chains = 4,
                     iter_warmup = 200,
                     iter_sampling = 200,
                     init = rep(list(list(prior_param_1 = 1, prior_param_2 = 1)), 4))
summary_of_the_fit <-  fit$summary()
print(summary_of_the_fit)
saveRDS(list(summary_of_the_fit = summary_of_the_fit,
             draws = fit$draws(format = "draws_matrix"),
             eta = eta,
             n_tests = n_tests,
             N = N,
             n_tried = n_tried,
             n_left_out = sum(!is_restricted)),
        file.path(sim_study_dir, paste0("prior_model_for_LT_b_LKJ_", eta, ".rds")))





















