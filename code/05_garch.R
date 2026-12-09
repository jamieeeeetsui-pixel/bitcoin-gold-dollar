##==============================================================================
## 05_garch.R
## Tables 6 and 7 of Baur et al. (2018): univariate AR(1)-GJR-GARCH(1,1)
## models, estimated separately for every asset, with normal errors.
##   r_t = c + delta r_{t-1} [+ b USDindex_t] + e_t
##   h_t = omega + alpha e_{t-1}^2 + gamma I(e_{t-1} > 0) e_{t-1}^2 + beta h_{t-1}
##
## Parameterisation. The paper uses Stata, whose GJR term switches on for
## POSITIVE shocks (paper, footnote 5). rugarch switches it on for NEGATIVE
## shocks: h_t = omega + (a + g I(e<0)) e^2 + beta h. Matching the two,
##   gamma_Stata = -g,   alpha_Stata = a + g.
## All results below are converted to the Stata form so that they can be
## compared with the paper directly; the t-statistic of alpha_Stata uses
## Var(a) + Var(g) + 2 Cov(a, g). Persistence alpha + beta + gamma/2 is the
## same in both forms. Standard errors are OPG, as in Stata's arch; the QML
## robust t-statistic of gamma is reported as a robustness check. As in Stata,
## the stationarity constraint is not imposed.
##
##   output/tables/table6_gjr_<period>.csv : Table 6, no regressor
##   output/tables/table7_gjrx_<period>.csv: Table 7, USD index in the mean
##   output/tables/gjr_btc_by_period.csv   : Bitcoin column of Table 6 by period
##   output/tables/gjr_btc_vendor_check.csv: Bitcoin column of Table 6 with
##                                           returns clipped to the paper's range
## Run from the repository root after 02_clean_data.R.
##==============================================================================

rm(list = ls());                 # refresh memory
suppressPackageStartupMessages(library(rugarch));

panel = read.csv("data/clean/panel_daily.csv");
panel$date = as.Date(panel$date);

periods = list(
  paper_ext  = c("2010-07-19", "2017-07-14"),
  post_paper = c("2017-07-17", "2026-05-22"),
  pre_etf    = c("2017-07-17", "2024-01-10"),
  post_etf   = c("2024-01-11", "2026-05-22"));

assets = c("btc", "usdeur", "usdgbp", "ftse", "msci", "gold_fut");
labels = c("Bitcoin", "USD/EUR", "USD/GBP", "FTSE 100", "MSCI World",
           "Gold future");

pct_ret = function(p) 100 * diff(log(p));

##------------------------------------------------------------------------------
## get_returns(): returns of one asset in a period, plus the USD index return
## on the same days. Bitcoin uses all calendar days unless weekdays_only.
##------------------------------------------------------------------------------
get_returns = function(asset, p, weekdays_only){
  d = panel[panel$date >= as.Date(p[1]) & panel$date <= as.Date(p[2]), ];
  if (asset != "btc" || weekdays_only) d = d[d$weekday == 1, ];
  list(r = pct_ret(d[[asset]]), usd = pct_ret(d$usdindex));
}

##------------------------------------------------------------------------------
## fit_gjr(): fit AR(1)-GJR-GARCH(1,1); returns estimates and t-statistics in
## the Stata parameterisation, in the row order of the paper
##------------------------------------------------------------------------------
fit_gjr = function(r, x = NULL){
  spec = ugarchspec(
    mean.model     = list(armaOrder = c(1, 0), include.mean = TRUE,
                          external.regressors = if (is.null(x)) NULL else matrix(x)),
    variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)),
    distribution.model = "norm");
  ## stationarity = 0: rugarch by default constrains alpha + beta + gamma/2 < 1
  ## during estimation. Stata does not, and the paper's point (iv) is exactly
  ## that Bitcoin's persistence exceeds 1, so the constraint must be off.
  fit = ugarchfit(spec, r, solver = "hybrid", fit.control = list(stationarity = 0));
  if (fit@fit$convergence != 0) warning("no convergence");

  b = coef(fit);
  ## Standard errors: outer product of gradients (OPG / BHHH), the default of
  ## Stata's arch command used in the paper. G holds the numerical gradient of
  ## each observation's log-likelihood; V = (G'G)^{-1}.
  ll_obs = function(theta){
    s = spec;
    setfixed(s) = setNames(as.list(theta), names(b));
    ugarchfilter(s, r)@filter$log.likelihoods;
  }
  G = numDeriv::jacobian(ll_obs, b);
  V = solve(crossprod(G));
  dimnames(V) = list(names(b), names(b));
  se = suppressWarnings(sqrt(diag(V)));

  est = c(Constant = b[["mu"]], AR1 = b[["ar1"]]);
  tst = c(b[["mu"]] / se[["mu"]], b[["ar1"]] / se[["ar1"]]);
  if (!is.null(x)){
    est = c(est, USDindex = b[["mxreg1"]]);
    tst = c(tst, b[["mxreg1"]] / se[["mxreg1"]]);
  }
  alpha_s = b[["alpha1"]] + b[["gamma1"]];
  se_as   = sqrt(V["alpha1", "alpha1"] + V["gamma1", "gamma1"] + 2 * V["alpha1", "gamma1"]);
  est = c(est, alpha = alpha_s, gamma = -b[["gamma1"]], beta = b[["beta1"]],
          omega = b[["omega"]]);
  tst = c(tst, alpha_s / se_as, -b[["gamma1"]] / se[["gamma1"]],
          b[["beta1"]] / se[["beta1"]], b[["omega"]] / se[["omega"]]);
  pers = b[["alpha1"]] + b[["beta1"]] + b[["gamma1"]] / 2;
  ## robustness: QML (Bollerslev-Wooldridge) t-statistic of gamma, valid
  ## under the fat tails of the returns, where OPG is too optimistic
  t_gam_rob = -fit@fit$robust.matcoef["gamma1", 3];
  list(est = est, t = tst, persistence = pers, n = length(r) - 1,
       loglik = likelihood(fit), t_gam_rob = t_gam_rob);
}

##------------------------------------------------------------------------------
## format_col(): stack "estimate stars" over "(t)" as in the paper's tables
##------------------------------------------------------------------------------
format_col = function(f){
  p  = 2 * pnorm(-abs(f$t));
  st = ifelse(p < 0.01, "***", ifelse(p < 0.05, "**", ifelse(p < 0.10, "*", "")));
  out = as.vector(rbind(paste0(formatC(f$est, digits = 3, format = "fg", flag = "#"), st),
                        sprintf("(%.2f)", f$t)));
  names(out) = as.vector(rbind(names(f$est), ""));
  c(out, "gamma, QML robust t" = sprintf("(%.2f)", f$t_gam_rob),
    "alpha+beta+gamma/2" = sprintf("%.3f", f$persistence),
    Observations = f$n);
}

##------------------------------------------------------------------------------
## gjr_table(): one column per asset for a period
##------------------------------------------------------------------------------
gjr_table = function(p, with_usd){
  cols = lapply(assets, function(a){
    d = get_returns(a, p, weekdays_only = with_usd);
    format_col(fit_gjr(d$r, if (with_usd) d$usd else NULL));
  });
  tab = do.call(cbind, cols);
  colnames(tab) = labels;
  rownames(tab) = names(cols[[1]]);
  tab;
}

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE);

##==============================================================================
## 1. Tables 6 and 7 for every period
##==============================================================================
btc_by_period = NULL;
for (p in names(periods)){
  t6 = gjr_table(periods[[p]], with_usd = FALSE);
  t7 = gjr_table(periods[[p]], with_usd = TRUE);
  write.csv(t6, sprintf("output/tables/table6_gjr_%s.csv", p));
  write.csv(t7, sprintf("output/tables/table7_gjrx_%s.csv", p));
  btc_by_period = cbind(btc_by_period, t6[, "Bitcoin"]);
  cat(sprintf("\nTable 6 (GJR-GARCH), %s\n", p));  print(noquote(t6));
  cat(sprintf("\nTable 7 (GJR-GARCH-X), %s\n", p)); print(noquote(t7));
}

##==============================================================================
## 2. Bitcoin column of Table 6 across periods (for the slides)
##==============================================================================
colnames(btc_by_period) = names(periods);
rownames(btc_by_period) = rownames(t6);
write.csv(btc_by_period, "output/tables/gjr_btc_by_period.csv");
cat("\nBitcoin GJR-GARCH by period\n");
print(noquote(btc_by_period));

##==============================================================================
## 3. Vendor check. Coin Metrics has larger crash-day returns than the paper's
##    coindesk series (2013-04-11: -66.5% here, smallest return in the paper's
##    Table 4: -49.15%). Clip the Bitcoin returns of the paper's sample to the
##    range of the paper's Table 4 and re-estimate, to see whether those few
##    days explain why gamma is half the published value.
##==============================================================================
paper_min = -49.1528;  paper_max = 42.4580;    # paper, Table 4, Bitcoin return
d   = get_returns("btc", periods$paper_ext, weekdays_only = FALSE);
r_c = pmin(pmax(d$r, paper_min), paper_max);
vendor = cbind(coin_metrics = format_col(fit_gjr(d$r)),
               clipped      = format_col(fit_gjr(r_c)));
vendor = rbind(vendor, "Returns clipped" = c(0, sum(r_c != d$r)));
write.csv(vendor, "output/tables/gjr_btc_vendor_check.csv");
cat("\nBitcoin GJR-GARCH, paper's sample, returns clipped to the paper's range\n");
print(noquote(vendor));
