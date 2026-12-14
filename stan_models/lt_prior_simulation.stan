// lt_prior_simulation.stan
// Purpose: Generate samples from the prior distribution of correlations
// given Weibull parameters for LT_b

functions {
  matrix cov2cor(matrix V) {
    int p = rows(V);
    vector[p] Is = inv_sqrt(diagonal(V));
    return quad_form_diag(V, Is); 
  }
}


data {
  int<lower=2> n_tests;
  int<lower=1> n_class;
  
  // Weibull prior parameters for LT_b
  matrix<lower=0>[n_class, n_tests] LT_b_shape;  // Weibull shape parameters
  matrix<lower=0>[n_class, n_tests] LT_b_scale;  // Weibull scale parameters
  
  // Optional: Fixed values for some b's
  matrix<lower=0>[n_class, n_tests] LT_known_bs_indicator;  // 1 if fixed, 0 otherwise
  matrix<lower=0>[n_class, n_tests] LT_known_bs_values;     // Fixed values
}


parameters {
  // Empty - we're just using generated quantities for prior simulation
}


model {
  // Empty - no likelihood, just prior simulation
}


generated quantities {
  // Generate ONE sample per iteration - Stan will handle the rest!
  array[n_class] matrix[n_tests, n_tests] Omega;
  array[n_class] vector[n_tests] LT_b;
  
  for (c in 1:n_class) {
    // Sample LT_b from Weibull priors
    for (t in 1:n_tests) {
      if (LT_known_bs_indicator[c, t] == 1) {
        LT_b[c][t] = LT_known_bs_values[c, t];
      } else {
        LT_b[c][t] = weibull_rng(LT_b_shape[c, t], LT_b_scale[c, t]);
      }
    }
    
    // Construct covariance matrix: Sigma = I + b*b'
    matrix[n_tests, n_tests] Sigma = diag_matrix(rep_vector(1.0, n_tests)) + 
                                      LT_b[c] * LT_b[c]';
    
    // Convert to correlation
    Omega[c] = cov2cor(Sigma);
}

}



  
  