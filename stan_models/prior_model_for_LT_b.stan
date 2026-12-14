

data {
  int<lower=0> N;
  vector<lower=0>[N] y_samps_to_copy;
}



parameters {
  real<lower=0> prior_param_1;
  real<lower=0> prior_param_2;
}


model {

  prior_param_1 ~ normal(0, 5);
  prior_param_2 ~ normal(0, 5);

  target +=  weibull_lpdf( y_samps_to_copy | prior_param_1, prior_param_2);

}
