##==============================================================================
## 07_dyhrberg_garch.R
## Section 2 of Baur et al. (2018): the GARCH-X models of Dyhrberg (2016),
## Dyhrberg sample 2010-07-19 to 2015-05-22, all calendar days, decimal log
## returns of Bitcoin. Regressors are LAGGED LEVELS (fed funds, USD/EUR,
## USD/GBP, FTSE 100, gold futures) exactly as in Eqs. (1)-(4) of the paper.
## Gold cash (London fixing) has no free source and is left out.
##
##   Table 2, GARCH(1,1)-X (Eqs. 1-2), one-step ML written out by hand since
##   rugarch has no exp() form for the regressors in the variance:
##     y_t = a0 + a1 y_{t-1} + a2 y_{t-2} + b'x_{t-1} + e_t
##     s2_t = exp(l0 + l'x_{t-1}) + alpha e_{t-1}^2 + beta s2_{t-1}
##   Table 3, EGARCH(1,1)-X (Eqs. 3-4), two-step as in the paper: OLS mean
##   equation, then EGARCH with the regressors in ln s2 on its residuals.
##
## Standard errors: OPG (Stata's default for arch); OLS for the first step of
## Table 3. FTSE and gold enter divided by 1000 for numerical stability; their
## coefficients are converted back to the original units.
##   output/tables/table2_dyhrberg_garch.csv    : Table 2, mine and the paper's
##   output/tables/table2_flat_likelihood.csv  : variance-equation estimates of
##                                               the near-optimal starts
##   output/tables/table3_dyhrberg_egarch.csv   : Table 3, mine and the paper's
## The paper columns show the published coefficients and t-statistics as
## printed, without stars.
## Run from the repository root after 02_clean_data.R.
##==============================================================================

rm(list = ls());                 # refresh memory
source("code/functions.R");      # shared helpers: pct_ret, periods, stars, colours
my_random_seed = 5200;           # seed for the random optimiser starts
suppressPackageStartupMessages(library(rugarch));

panel = read.csv("data/clean/panel_daily.csv");
panel$date = as.Date(panel$date);
d = panel[panel$date <= as.Date("2015-05-22"), ];

xvars = c("fedfunds", "usdeur", "usdgbp", "ftse", "gold_fut");
xlab  = c("Fed funds", "USD/EUR", "USD/GBP", "FTSE 100", "Gold future");
x_divisor = c(1, 1, 1, 1000, 1000);      # divisor used in estimation

## y_t, y_{t-1}, y_{t-2} and x_{t-1}, aligned; the first 3 days are lost
y  = diff(log(d$btc));                   # y[k] is the return on day k+1
n  = length(y);
X  = sweep(as.matrix(d[, xvars]), 2, x_divisor, "/");
obs_idx = 3:n;                           # usable return positions
Y  = y[obs_idx];                         # y_t
Y1 = y[obs_idx - 1];  Y2 = y[obs_idx - 2];   # y_{t-1}, y_{t-2}
x_lag = X[obs_idx, ];                    # level on day t-1 (row obs_idx of d is day t-1)

## fmt(): "estimate stars (t)" with 3 significant digits; stars from the
## normal two-sided p-value of t_stat
fmt = function(b, t_stat){
  sprintf("%s%s (%.2f)", formatC(b, digits = 3, format = "fg", flag = "#"),
          stars_from_p(2 * pnorm(-abs(t_stat))), t_stat);
}
## published values, kept as printed (strings) and without stars
fmt_paper = function(b, t_stat) sprintf("%s (%.2f)", b, t_stat);

##==============================================================================
## 1. Table 2: GARCH(1,1) with exp(.) regressors in the variance, one-step ML
##==============================================================================
Z  = cbind(1, Y1, Y2, x_lag);               # mean regressors
k  = ncol(Z);
kx = ncol(x_lag);

## per-observation Gaussian log-likelihood
ll_obs = function(theta_hat){
  b  = theta_hat[1:k];
  l  = theta_hat[k + 1:(kx + 1)];
  al = theta_hat[k + kx + 2];  be = theta_hat[k + kx + 3];
  e  = as.vector(Y - Z %*% b);
  w  = exp(as.vector(cbind(1, x_lag) %*% l));
  s2 = numeric(length(e));
  s2[1] = var(e);
  for (i in 2:length(e)) s2[i] = w[i] + al * e[i - 1]^2 + be * s2[i - 1];
  -0.5 * (log(2 * pi) + log(s2) + e^2 / s2);
}

ols = lm(Y ~ Z - 1);
th0 = c(coef(ols), log(var(resid(ols)) * 0.1), rep(0, kx), 0.15, 0.80);
lo  = c(rep(-Inf, k + kx + 1), 1e-6, 1e-6);
hi  = c(rep( Inf, k + kx + 1), 1, 1);
nll = function(theta_hat){ v = -sum(ll_obs(theta_hat)); if (is.finite(v)) v else 1e10 };

## The likelihood is very flat in the variance regressors (they are highly
## collinear, non-stationary levels), so a single start gets stuck. Use 12
## starts: OLS-based, the published estimates, and 10 random draws; each is
## run through L-BFGS-B -> Nelder-Mead -> L-BFGS-B and the best is kept.
fit_from = function(start){
  o = optim(start, nll, method = "L-BFGS-B", lower = lo, upper = hi,
            control = list(maxit = 10000, parscale = pmax(abs(start), 0.01)));
  o = optim(o$par, nll, method = "Nelder-Mead", control = list(maxit = 20000));
  optim(o$par, nll, method = "L-BFGS-B", lower = lo, upper = hi,
        control = list(maxit = 10000));
}
starts = list(th0);
start_paper = th0;  start_paper[k + 1:(kx + 1)] = c(-4.205, -9.239, 12.78, -8.592, -0.625, 17.6);
start_paper[k + kx + 2:3] = c(0.276, 0.724);
starts[[2]] = start_paper;
set.seed(my_random_seed);                # same seed as in 00_main.R
for (j in 1:10){ s = th0; s[k + 1:(kx + 1)] = c(-8, rnorm(kx, 0, 2)); starts[[j + 2]] = s; }
fits = suppressWarnings(lapply(starts, fit_from));
lls  = -sapply(fits, `[[`, "value");
opt  = fits[[which.max(lls)]];
theta_hat   = opt$par;
cat(sprintf(paste("Table 2: log-likelihood over 12 starts, best %.2f (start %d;",
                  "1 = OLS-based, 2 = published estimates); %d starts within",
                  "1 point of it\n"),
            max(lls), which.max(lls), sum(lls > max(lls) - 1)));
cat("log-likelihood by start:", sprintf("%.2f", lls), "\n");
## how different are the near-optimal solutions? (evidence of a flat likelihood)
near = sapply(fits[lls > max(lls) - 1], `[[`, "par")[k + 1:(kx + 1), , drop = FALSE];
rownames(near) = c("Var: constant", paste("Var:", xlab));
near = sweep(near, 1, c(1, 1 / x_divisor), "*");
cat("Variance-equation estimates of the near-optimal starts:\n");
print(signif(near, 3));
write.csv(signif(near, 4), "output/tables/table2_flat_likelihood.csv");
G  = numDeriv::jacobian(ll_obs, theta_hat);
se = sqrt(diag(solve(crossprod(G))));

nm2 = c("Constant", "Bitcoin return t-1", "Bitcoin return t-2", xlab,
        "Var: constant", paste("Var:", xlab), "alpha", "beta");
## undo the scaling of FTSE and gold (mean positions 7:8, variance 13:14)
resc = rep(1, length(theta_hat));
resc[c(3 + 4:5, k + 1 + 4:5)] = 1 / 1000;
coef_garchx = theta_hat * resc;  se_garchx = se * resc;

paper2 = c("-0.0505", "0.0775", "-0.0131", "0.108", "0.0530", "-0.0749", "0.0000100",
           "0.000161", "-4.205", "-9.239", "12.78", "-8.592", "-0.000625", "0.0176",
           "0.276", "0.724");
paper2_t = c(-1.11, 2.54, -0.49, 2.87, 2.87, -2.52, 2.97, 0.98,
             -1.86, -6.10, 10.33, -4.55, -2.91, 1.40, 16.61, 68.85);
t2 = data.frame(row.names = nm2,
                replication = fmt(coef_garchx, coef_garchx / se_garchx),
                baur_et_al  = fmt_paper(paper2, paper2_t));
t2 = rbind(t2, "Log-likelihood" = c(sprintf("%.1f", -opt$value), ""),
               Observations     = c(length(Y), 1767));
write.csv(t2, "output/tables/table2_dyhrberg_garch.csv");
cat("\nTable 2: GARCH(1,1)-X (Dyhrberg 2016), replication vs Baur et al.\n");
print(t2);

##==============================================================================
## 2. Table 3: EGARCH(1,1)-X, two-step
##==============================================================================
## step 1: OLS mean equation (Eq. 3). Only one lag of y here, so the sample
## starts one day earlier than in Table 2 (1767 observations, as in the paper)
obs_idx = 2:n;                           # one lag only: one more observation
Y  = y[obs_idx];  Y1 = y[obs_idx - 1];  x_lag = X[obs_idx, ];
m1 = lm(Y ~ x_lag + Y1);
e1 = resid(m1);
sm = summary(m1)$coefficients;

## step 2: EGARCH with the lagged levels in ln s2 (Eq. 4), rugarch form
## ln s2_t = omega + zeta'x_{t-1} + alpha z_{t-1} + gamma(|z_{t-1}| - E|z|) + beta ln s2_{t-1}
spec = ugarchspec(
  mean.model     = list(armaOrder = c(0, 0), include.mean = FALSE),
  variance.model = list(model = "eGARCH", garchOrder = c(1, 1),
                        external.regressors = x_lag),
  distribution.model = "norm");
fit = ugarchfit(spec, e1, solver = "hybrid");
b   = coef(fit);
ll3 = function(theta){
  s = spec;
  setfixed(s) = setNames(as.list(theta), names(b));
  ugarchfilter(s, e1)@filter$log.likelihoods;
}
se3 = sqrt(diag(solve(crossprod(numDeriv::jacobian(ll3, b)))));
names(se3) = names(b);

vx  = paste0("vxreg", 1:kx);
bm  = c(sm[2:(kx + 1), 1] / x_divisor, sm["Y1", 1], sm[1, 1]);
tm  = c(sm[2:(kx + 1), 3], sm["Y1", 3], sm[1, 3]);
bv  = c(b[vx] / x_divisor, b[c("omega", "alpha1", "gamma1", "beta1")]);
tv  = c(b[vx] / se3[vx], b[c("omega", "alpha1", "gamma1", "beta1")] /
          se3[c("omega", "alpha1", "gamma1", "beta1")]);

nm3 = c(xlab, "Bitcoin return t-1", "Constant",
        paste("Var:", xlab), "Var: constant", "alpha (sign)", "gamma (size)",
        "delta (persistence)");
paper3 = c("0.132", "0.103", "-0.0853", "0.0000122", "0.000287", "0.107", "-0.1000",
           "-0.834", "1.368", "-1.277", "-0.000110", "0.000249", "0.890", "0.0211",
           "0.494", "0.877");
paper3_t = c(2.72, 3.31, -1.87, 2.48, 1.07, 3.73, -1.46,
             -4.38, 9.98, -6.11, -5.14, 0.17, 3.25, 1.39, 22.50, 126.89);
t3 = data.frame(row.names = nm3,
                replication = fmt(c(bm, bv), c(tm, tv)),
                baur_et_al  = fmt_paper(paper3, paper3_t));
t3 = rbind(t3, Observations = c(length(Y), 1767));
write.csv(t3, "output/tables/table3_dyhrberg_egarch.csv");
cat("\nTable 3: EGARCH(1,1)-X (Dyhrberg 2016), two-step, replication vs Baur et al.\n");
print(t3);
