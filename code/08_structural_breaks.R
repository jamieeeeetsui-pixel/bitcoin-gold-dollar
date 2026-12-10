##==============================================================================
## 08_structural_breaks.R
## Formal tests of whether Bitcoin's relation to stocks, gold and the dollar
## changed, with break dates tied to market-structure events:
##   futures : 2017-12-11, first full trading day of Cboe Bitcoin futures
##             (launched Sunday evening 2017-12-10; CME followed on
##             2017-12-17/18, used as a robustness check)
##   etf     : 2024-01-11, first trading day of US spot Bitcoin ETFs
##
## 1. Break regression. Bitcoin returns on MSCI World, gold-futures and
##    USD-index returns, with all coefficients allowed to differ in the three
##    periods (before futures, futures to ETF, after ETF):
##      btc_t = sum_g D_gt (c_g + b_g msci_t + d_g gold_t + u_g usd_t) + e_t
##    Newey-West (1987) HAC standard errors, Bartlett kernel, lag
##    floor(4 (T/100)^(2/9)); Wald tests that the slopes are equal across
##    periods. Daily (weekdays) and weekly (Wednesday-to-Wednesday) returns.
## 2. Unknown break date. Andrews (1993) sup-Wald test on the same regression
##    without dummies (break in all 4 coefficients, 15% trimming, HAC Wald
##    statistic), on the full sample and on the sample after the futures
##    launch; Bai-Perron (1998, 2003) break dates chosen by BIC. Checks:
##    (a) only the 3 slopes are tested (the constant may break but is not
##    part of the test), (b) a dummy for the return that contains the crash
##    of 12 March 2020, (c) both.
## 2b. The break regression with four periods: the 2020 break found in step 2
##    is added to the two event dates (with a dummy for the crash return).
## 3. Bitcoin AR(1)-GJR-GARCH(1,1) in the three periods (all calendar days, as
##    in 05_garch.R), with a likelihood-ratio test (pooled vs split) and QML
##    robust Wald tests of equal variance parameters across adjacent periods.
##
##   output/tables/table8_break_regression.csv : coefficients by period
##   output/tables/table8_wald_tests.csv       : Wald tests of equal slopes
##   output/tables/table8_four_periods.csv     : regression with a 2020 break added
##   output/tables/table8_four_period_tests.csv: Wald tests between its periods
##   output/tables/table8_period_moments.csv   : SDs and correlation by period
##   output/tables/table9_supwald.csv          : sup-Wald and Bai-Perron
##   output/tables/table9_supwald_robust.csv   : sup-Wald checks (a)-(c)
##   output/tables/table9_supwald_path.csv     : daily Wald statistics by date
##   output/tables/table10_gjr_break.csv       : Bitcoin GJR by period
##   output/tables/table10_gjr_tests.csv       : tests of equal GJR parameters
##   output/figures/fig4_supwald.png           : Wald statistic by break date
## Run from the repository root after 02_clean_data.R. About 3-4 minutes, most
## of it in the daily Bai-Perron search and the sup-Wald checks.
##==============================================================================

rm(list = ls());                 # refresh memory
source("code/functions.R");      # shared helpers: pct_ret, periods, stars, colours
suppressPackageStartupMessages(library(sandwich));
suppressPackageStartupMessages(library(strucchange));
suppressPackageStartupMessages(library(rugarch));

panel = read.csv("data/clean/panel_daily.csv");
panel$date = as.Date(panel$date);

## break dates: first day of each new period
breaks_main  = as.Date(c(futures = "2017-12-11", etf = "2024-01-11"));
breaks_cme   = as.Date(c(futures = "2017-12-18", etf = "2024-01-11"));
breaks_paper = as.Date(c(futures = "2017-07-17", etf = "2024-01-11"));
period_lab   = c("pre_futures", "futures_to_etf", "post_etf");
march_2020   = as.Date("2020-03-09");   # Monday of the March 2020 crash week
crash_day    = as.Date("2020-03-12");   # Bitcoin -47% (log), MSCI World -10%

xvars  = c("msci", "gold_fut", "usdindex");
xlab   = c("MSCI World", "Gold future", "USD index");

##------------------------------------------------------------------------------
## get_returns(): percentage log returns of Bitcoin and the regressors, dated
## by the end of the return interval, on the whole sample.
##   freq = "daily"  : consecutive weekdays
##   freq = "weekly" : consecutive Wednesdays
##------------------------------------------------------------------------------
get_returns = function(freq){
  d = panel[panel$weekday == 1, ];
  if (freq == "weekly") d = d[format(d$date, "%u") == "3", ];
  r = data.frame(date = d$date[-1]);
  for (a in c("btc", xvars)) r[[a]] = pct_ret(d[[a]]);
  r;
}

## nw_lag(): Newey-West lag truncation rule floor(4 (T/100)^(2/9))
nw_lag = function(n) floor(4 * (n / 100)^(2 / 9));

##------------------------------------------------------------------------------
## wald(): Wald test of R b = 0 with covariance V; returns statistic, df, p
##------------------------------------------------------------------------------
wald = function(b, V, R){
  R = matrix(R, ncol = length(b));
  d = R %*% b;
  W = as.numeric(t(d) %*% solve(R %*% V %*% t(R)) %*% d);
  c(stat = W, df = nrow(R), p = pchisq(W, nrow(R), lower.tail = FALSE));
}

##------------------------------------------------------------------------------
## slope_diff_test(): one linear combination r_row' b of the coefficients
## (here a slope difference between two periods), its HAC standard error and
## the p-value of the Wald test that it is zero
##------------------------------------------------------------------------------
slope_diff_test = function(b, V, r_row){
  c(diff = sum(r_row * b),
    se   = sqrt(as.numeric(t(r_row) %*% V %*% r_row)),
    p    = unname(wald(b, V, r_row)["p"]));
}

##------------------------------------------------------------------------------
## break_reg(): three-period interaction regression with HAC covariance.
## Coefficients are ordered by period: (c, b_msci, b_gold, b_usd) for period
## 1, then period 2, then period 3.
##------------------------------------------------------------------------------
break_reg = function(r, brk){
  g = 1 + (r$date >= brk[1]) + (r$date >= brk[2]);
  X = NULL;
  for (k in 1:3){
    D = as.numeric(g == k);
    X = cbind(X, D, D * as.matrix(r[, xvars]));
  }
  colnames(X) = as.vector(outer(c("const", xvars), period_lab, paste, sep = ":"));
  fit = lm(r$btc ~ X - 1);
  L   = nw_lag(nrow(r));
  V   = NeweyWest(fit, lag = L, prewhite = FALSE);
  b   = coef(fit);
  names(b) = colnames(X);  dimnames(V) = list(colnames(X), colnames(X));
  ## R^2 within each period
  e   = resid(fit);
  r2  = sapply(1:3, function(k){
    y = r$btc[g == k];
    1 - sum(e[g == k]^2) / sum((y - mean(y))^2);
  });
  list(b = b, V = V, n = as.vector(table(g)), r2 = r2, lag = L,
       first = tapply(r$date, g, min), last = tapply(r$date, g, max));
}

## sel(): row vector picking coefficient j (1 = const, ..., 4 = usd) of period k
sel = function(k, j){ s = numeric(12); s[(k - 1) * 4 + j] = 1; s; }

##------------------------------------------------------------------------------
## slope_tests(): Wald tests of equal slopes for one fitted break regression
##------------------------------------------------------------------------------
slope_tests = function(f, freq, brk_name){
  R12 = t(sapply(2:4, function(j) sel(2, j) - sel(1, j)));
  R23 = t(sapply(2:4, function(j) sel(3, j) - sel(2, j)));
  tests = list("All slopes equal in the three periods" = rbind(R12, R23),
               "Slopes equal before and after the first break" = R12,
               "Slopes equal before and after the ETF launch" = R23);
  for (j in 2:4){
    tests[[paste0(xlab[j - 1], " slope, first break")]] = R12[j - 1, ];
    tests[[paste0(xlab[j - 1], " slope, ETF launch")]] = R23[j - 1, ];
  }
  out = t(sapply(tests, function(R) wald(f$b, f$V, R)));
  data.frame(test = names(tests), frequency = freq, break_dates = brk_name,
             statistic = round(out[, "stat"], 3), df = out[, "df"],
             p_value = signif(out[, "p"], 3), row.names = NULL);
}

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE);
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE);

##==============================================================================
## 1. Break regression with event dates, daily and weekly
##==============================================================================
tab8  = NULL;
tests = NULL;
rets  = list(daily = get_returns("daily"), weekly = get_returns("weekly"));
for (freq in names(rets)){
  r = rets[[freq]];
  f = break_reg(r, breaks_main);
  se = sqrt(diag(f$V));
  for (k in 1:3){
    idx = (k - 1) * 4 + 1:4;
    p   = 2 * pnorm(-abs(f$b[idx] / se[idx]));
    col = as.vector(rbind(paste0(sprintf("%.3f", f$b[idx]), stars_from_p(p)),
                          sprintf("(%.2f)", f$b[idx] / se[idx])));
    col = c(col, sprintf("%.3f", f$r2[k]), f$n[k],
            format(as.Date(f$first[k], origin = "1970-01-01")),
            format(as.Date(f$last[k], origin = "1970-01-01")));
    tab8 = cbind(tab8, col);
    colnames(tab8)[ncol(tab8)] = paste(freq, period_lab[k], sep = "_");
  }
  cat(sprintf("%s break regression: Newey-West lag %d\n", freq, f$lag));
  tests = rbind(tests, slope_tests(f, freq, "Cboe futures 2017-12-11, ETF 2024-01-11"));
  ## robustness: CME launch date, and the end of the paper's sample
  f_cme = break_reg(r, breaks_cme);
  f_pap = break_reg(r, breaks_paper);
  tests = rbind(tests, slope_tests(f_cme, freq, "CME futures 2017-12-18, ETF 2024-01-11")[1:3, ]);
  tests = rbind(tests, slope_tests(f_pap, freq, "paper end 2017-07-17, ETF 2024-01-11")[1:3, ]);
}
rownames(tab8) = c(as.vector(rbind(c("Constant", xlab), "")), "R2 (within period)",
                   "Observations", "First return", "Last return");
write.csv(tab8, "output/tables/table8_break_regression.csv");
write.csv(tests, "output/tables/table8_wald_tests.csv", row.names = FALSE);
cat("\nBreak regression of Bitcoin returns, by period (HAC t in parentheses)\n");
print(noquote(tab8));
cat("\nWald tests of equal slopes\n");
print(tests);

##==============================================================================
## 2. Unknown break date: HAC sup-Wald (Andrews 1993) and Bai-Perron
##==============================================================================
## sup_wald(): Wald statistic for a break in all 4 coefficients at every
## admissible date (15% trimming); strucchange computes it with the supplied
## HAC covariance, and the p-value of the supremum from Hansen's (1997)
## approximation to Andrews' (1993) limit distribution
sup_wald = function(r){
  L  = nw_lag(nrow(r));
  fs = Fstats(btc ~ msci + gold_fut + usdindex, data = r, from = 0.15,
              vcov. = function(x, ...) NeweyWest(x, lag = L, prewhite = FALSE));
  st = sctest(fs, type = "supF");
  cv = boundary(fs, alpha = 0.05)[1];
  ## Fstats point i = break after observation i; the new regime starts at i+1
  from = fs$breakpoint - which.max(fs$Fstats) + 1;
  pts  = from:(from + length(fs$Fstats) - 1);
  list(fs = fs, stat = unname(st$statistic), p = unname(st$p.value), cv = cv,
       sample = range(r$date),
       new_regime = r$date[fs$breakpoint + 1],
       path = data.frame(date = r$date[pts + 1], wald = as.numeric(fs$Fstats)));
}

## wald_at(): Wald statistic on the path at a given date (known-date test,
## chi-squared with df = number of tested coefficients); NA if the date is
## outside the trimmed range
wald_at = function(sw, dt, df = 4){
  i = which(sw$path$date >= dt)[1];
  if (is.na(i) || i == 1) return(c(NA, NA));
  c(sw$path$wald[i], pchisq(sw$path$wald[i], df, lower.tail = FALSE));
}

samples = list(
  daily_full         = list(freq = "daily",  from = as.Date("2010-07-19")),
  daily_post_futures = list(freq = "daily",  from = breaks_main[["futures"]]),
  weekly_full        = list(freq = "weekly", from = as.Date("2010-07-19")),
  weekly_post_futures = list(freq = "weekly", from = breaks_main[["futures"]]));

tab9 = NULL;
sw_list = list();
for (s in names(samples)){
  r  = rets[[samples[[s]]$freq]];
  r  = r[r$date >= samples[[s]]$from, ];
  sw = sup_wald(r);
  sw_list[[s]] = sw;
  ## Bai-Perron: break dates minimising the sum of squared residuals for
  ## 0 to 5 breaks, number of breaks chosen by BIC
  bp = breakpoints(btc ~ msci + gold_fut + usdindex, data = r, h = 0.15, breaks = 5);
  n_bp_breaks = as.integer(names(which.min(summary(bp)$RSS["BIC", ])));   # BIC choice
  bp_dates = if (n_bp_breaks == 0) "none" else
    paste(format(r$date[breakpoints(bp, breaks = n_bp_breaks)$breakpoints + 1]),
          collapse = ", ");
  w_fut = wald_at(sw, breaks_main[["futures"]]);
  w_cov = wald_at(sw, march_2020);
  w_etf = wald_at(sw, breaks_main[["etf"]]);
  tab9 = rbind(tab9, data.frame(
    sample = s, first_return = format(min(r$date)), last_return = format(max(r$date)),
    obs = nrow(r), nw_lag = nw_lag(nrow(r)),
    candidates = paste(format(range(sw$path$date)), collapse = " to "),
    sup_wald = round(sw$stat, 3), p_value = signif(sw$p, 3), cv_5pct = round(sw$cv, 3),
    estimated_break = format(sw$new_regime),
    wald_futures = round(w_fut[1], 3), p_futures = signif(w_fut[2], 3),
    wald_march2020 = round(w_cov[1], 3), p_march2020 = signif(w_cov[2], 3),
    wald_etf = round(w_etf[1], 3), p_etf = signif(w_etf[2], 3),
    bai_perron_bic_breaks = n_bp_breaks, bai_perron_dates = bp_dates));
  cat(sprintf(paste("%s: sup-Wald %.2f (p = %.4f) with new regime from %s;",
                    "Bai-Perron (BIC) %d break(s): %s\n"),
              s, sw$stat, sw$p, format(sw$new_regime), n_bp_breaks, bp_dates));
}
write.csv(tab9, "output/tables/table9_supwald.csv", row.names = FALSE);

##------------------------------------------------------------------------------
## hac_cov(): Newey-West covariance of OLS estimates (Bartlett kernel, lag L,
## no prewhitening), the estimator of sandwich::NeweyWest(fit, lag = L,
## prewhite = FALSE) used above, written out so it can be called inside a
## loop on a design matrix
##------------------------------------------------------------------------------
hac_cov = function(X, e, L){
  u = X * e;
  S = crossprod(u);
  for (l in 1:L){
    G = crossprod(u[-(1:l), , drop = FALSE], u[1:(nrow(u) - l), , drop = FALSE]);
    S = S + (1 - l / (L + 1)) * (G + t(G));
  }
  B = solve(crossprod(X));
  B %*% S %*% B;
}

##------------------------------------------------------------------------------
## sup_wald_partial(): HAC sup-Wald test by hand, for the checks that Fstats
## cannot do (it lets every coefficient break and tests all of them).
##   mode = "all"    : constant and slopes break, all 4 are tested
##   mode = "slopes" : constant and slopes break, only the 3 slopes are tested
##   dummy           : optional 0/1 regressor whose coefficient does not break
## p-value and 5% critical value: Hansen's (1997) approximation with k tested
## coefficients, from strucchange's internal pvalue.Fstats (used by sctest)
##------------------------------------------------------------------------------
sup_wald_partial = function(r, mode, dummy = NULL, trim = 0.15){
  n    = nrow(r);
  L    = nw_lag(n);
  X    = cbind(1, as.matrix(r[, xvars]));
  from = floor(trim * n);
  to   = n - from;
  k    = if (mode == "all") 4 else 3;
  wald_tau = function(i){
    D = as.numeric(seq_len(n) > i);           # new regime from observation i+1
    Z = if (mode == "all") cbind(X, D * X) else cbind(X, D, D * X[, -1]);
    if (!is.null(dummy)) Z = cbind(dummy, Z);
    idx = ncol(Z) - (k - 1):0;                # tested coefficients are last
    f = lm.fit(Z, r$btc);
    V = hac_cov(Z, f$residuals, L);
    b = f$coefficients[idx];
    as.numeric(t(b) %*% solve(V[idx, idx]) %*% b);
  }
  st  = sapply(from:to, wald_tau);
  lam = ((n - from) * to) / (from * (n - to));
  ## internal strucchange function, the same one sctest() uses; called directly
  ## because sctest() only covers a break in all coefficients, not this partial one
  pv  = function(x) strucchange:::pvalue.Fstats(x, type = "supF", k = k, lambda = lam);
  cv  = uniroot(function(x) pv(x) - 0.05, c(1, 100))$root;
  list(stat = max(st), p = pv(max(st)), cv = cv, k = k, sample = range(r$date),
       new_regime = r$date[from + which.max(st)],
       path = data.frame(date = r$date[(from:to) + 1], wald = st));
}

## crash_dummy(): 1 for the return interval that contains 12 March 2020 (the
## daily return of that day, the weekly return to Wednesday 18 March 2020)
crash_dummy = function(r){
  prev = c(r$date[1] - 1, head(r$date, -1));
  as.numeric(r$date >= crash_day & prev < crash_day);
}

specs = list(all          = list(mode = "all",    dummy = FALSE),
             slopes       = list(mode = "slopes", dummy = FALSE),
             all_dummy    = list(mode = "all",    dummy = TRUE),
             slopes_dummy = list(mode = "slopes", dummy = TRUE));
tab9r  = NULL;
paths  = list();
for (s in names(samples)){
  r = rets[[samples[[s]]$freq]];
  r = r[r$date >= samples[[s]]$from, ];
  for (sp in names(specs)){
    sw = sup_wald_partial(r, specs[[sp]]$mode,
                          if (specs[[sp]]$dummy) crash_dummy(r) else NULL);
    ## the hand-coded version must reproduce strucchange in the main case
    if (sp == "all") stopifnot(isTRUE(all.equal(sw$stat, sw_list[[s]]$stat)));
    if (s == "daily_full") paths[[sp]] = sw$path$wald;
    w_fut = wald_at(sw, breaks_main[["futures"]], sw$k);
    w_cov = wald_at(sw, march_2020, sw$k);
    w_etf = wald_at(sw, breaks_main[["etf"]], sw$k);
    tab9r = rbind(tab9r, data.frame(
      sample = s, spec = sp, tested = sw$k,
      sup_wald = round(sw$stat, 3), p_value = signif(sw$p, 3), cv_5pct = round(sw$cv, 3),
      estimated_break = format(sw$new_regime),
      wald_futures = round(w_fut[1], 3), p_futures = signif(w_fut[2], 3),
      wald_march2020 = round(w_cov[1], 3), p_march2020 = signif(w_cov[2], 3),
      wald_etf = round(w_etf[1], 3), p_etf = signif(w_etf[2], 3)));
    if (s %in% c("daily_full", "daily_post_futures")) sw_list[[paste(s, sp, sep = ":")]] = sw;
  }
}
write.csv(tab9r, "output/tables/table9_supwald_robust.csv", row.names = FALSE);
cat("\nsup-Wald checks (all = break in all 4 coefficients; slopes = only the\n",
    "slopes tested; dummy = 12 March 2020 dummy)\n");
print(tab9r[, 1:7]);

path = sw_list$daily_full$path;
write.csv(data.frame(date = path$date, wald = round(path$wald, 3),
                     wald_slopes = round(paths$slopes, 3),
                     wald_all_dummy = round(paths$all_dummy, 3),
                     wald_slopes_dummy = round(paths$slopes_dummy, 3)),
          "output/tables/table9_supwald_path.csv", row.names = FALSE);

##==============================================================================
## 2b. Four periods: the 2020 break added to the event dates
##==============================================================================
## The futures-to-ETF period contains the 2020 break found above, so the event
## regression compares post-ETF with a mixture. Here the regression has four
## periods: pre-futures | futures to the 2020 break | 2020 break to ETF |
## post-ETF. Main 2020 date: 2020-03-10, the maximum of the daily slopes-only
## sup-Wald test (new period from the 10 March return, so the crash day of
## 12 March is in the third period); the crash return gets its own dummy, so
## it does not enter any slope. Alternative: 2020-11-13, the maximum of the
## sup-Wald test on the sample after the futures launch. Both dates were
## chosen from the same data (pretest), so the Wald test at the 2020 date is
## not a clean test; the tests at the futures and ETF dates are the point.
##------------------------------------------------------------------------------
four_lab = c("pre_futures", "futures_to_2020", "from_2020_to_etf", "post_etf");

## break_reg_k(): interaction regression with length(brk)+1 periods and an
## optional dummy whose coefficient is the same in all periods
break_reg_k = function(r, brk, dummy = NULL){
  K = length(brk) + 1;
  g = 1 + rowSums(sapply(brk, function(b) r$date >= b));
  X = NULL;
  for (k in 1:K){
    D = as.numeric(g == k);
    X = cbind(X, D, D * as.matrix(r[, xvars]));
  }
  colnames(X) = as.vector(outer(c("const", xvars), four_lab[1:K], paste, sep = ":"));
  if (!is.null(dummy)) X = cbind(X, crash = dummy);
  fit = lm(r$btc ~ X - 1);
  b   = coef(fit);  names(b) = colnames(X);
  V   = NeweyWest(fit, lag = nw_lag(nrow(r)), prewhite = FALSE);
  dimnames(V) = list(colnames(X), colnames(X));
  list(b = b, V = V, n = as.vector(table(g)), K = K, g = g,
       first = tapply(r$date, g, min), last = tapply(r$date, g, max));
}

## selk(): row vector picking coefficient j (1 = const, ..., 4 = usd) of period k
selk = function(f, k, j){ s = numeric(length(f$b)); s[(k - 1) * 4 + j] = 1; s; }

four_specs = list(
  "2020-03-10, crash dummy"    = list(brk = as.Date("2020-03-10"), dummy = TRUE),
  "2020-11-13, crash dummy"    = list(brk = as.Date("2020-11-13"), dummy = TRUE),
  "2020-03-10, no crash dummy" = list(brk = as.Date("2020-03-10"), dummy = FALSE),
  "2020-06-08, crash dummy"    = list(brk = as.Date("2020-06-08"), dummy = TRUE));
tab8f   = NULL;
tests_f = NULL;
for (freq in names(rets)){
  r = rets[[freq]];
  for (sp in names(four_specs)){
    brk = c(breaks_main[["futures"]], four_specs[[sp]]$brk, breaks_main[["etf"]]);
    f   = break_reg_k(r, brk, if (four_specs[[sp]]$dummy) crash_dummy(r) else NULL);
    se  = sqrt(diag(f$V));
    col = NULL;
    for (k in 1:4){
      idx = (k - 1) * 4 + 1:4;
      p   = 2 * pnorm(-abs(f$b[idx] / se[idx]));
      col = c(col, as.vector(rbind(paste0(sprintf("%.3f", f$b[idx]), stars_from_p(p)),
                                   sprintf("(%.2f)", f$b[idx] / se[idx]))));
    }
    col = c(col, f$n);
    tab8f = cbind(tab8f, col);
    colnames(tab8f)[ncol(tab8f)] = paste(freq, sp, sep = ": ");
    ## Wald tests of equal slopes between adjacent periods, plus the MSCI
    ## World and gold slope differences with their HAC standard errors
    for (k in 1:3){
      R  = t(sapply(2:4, function(j) selk(f, k + 1, j) - selk(f, k, j)));
      w  = wald(f$b, f$V, R);
      msci_test = slope_diff_test(f$b, f$V, R[1, ]);   # MSCI World slope
      gold_test = slope_diff_test(f$b, f$V, R[2, ]);   # gold slope
      tests_f = rbind(tests_f, data.frame(
        frequency = freq, spec = sp,
        comparison = paste(four_lab[k], "vs", four_lab[k + 1]),
        wald_slopes = round(w["stat"], 3), p_slopes = signif(w["p"], 3),
        msci_diff = round(msci_test["diff"], 3), msci_diff_se = round(msci_test["se"], 3),
        p_msci = signif(msci_test["p"], 3),
        gold_diff = round(gold_test["diff"], 3), gold_diff_se = round(gold_test["se"], 3),
        p_gold = signif(gold_test["p"], 3), row.names = NULL));
    }
  }
}
rownames(tab8f) = c(as.vector(outer(c("", " t"), paste(rep(four_lab, each = 4),
                    c("Constant", xlab), sep = ": "), function(a, b) paste0(b, a))),
                    paste("Observations:", four_lab));
write.csv(tab8f, "output/tables/table8_four_periods.csv");
## for comparison: the same differences at the ETF launch in the
## three-period regression of section 1 (no 2020 break)
for (freq in names(rets)){
  f3 = break_reg(rets[[freq]], breaks_main);
  R  = t(sapply(2:4, function(j) sel(3, j) - sel(2, j)));
  w  = wald(f3$b, f3$V, R);
  msci_test = slope_diff_test(f3$b, f3$V, R[1, ]);    # MSCI World slope
  gold_test = slope_diff_test(f3$b, f3$V, R[2, ]);    # gold slope
  tests_f = rbind(tests_f, data.frame(
    frequency = freq, spec = "three periods, no 2020 break",
    comparison = "futures_to_etf vs post_etf",
    wald_slopes = round(w["stat"], 3), p_slopes = signif(w["p"], 3),
    msci_diff = round(msci_test["diff"], 3), msci_diff_se = round(msci_test["se"], 3),
    p_msci = signif(msci_test["p"], 3),
    gold_diff = round(gold_test["diff"], 3), gold_diff_se = round(gold_test["se"], 3),
    p_gold = signif(gold_test["p"], 3), row.names = NULL));
}
write.csv(tests_f, "output/tables/table8_four_period_tests.csv", row.names = FALSE);
cat("\nFour-period regression (HAC t in parentheses)\n");
print(noquote(tab8f));
print(tests_f);

## moments of weekday returns by event period: Bitcoin and MSCI World
## standard deviations and their correlation (three event periods, the four
## periods of the main specification, and the four periods without the
## return that contains 12 March 2020, which the regressions dummy out)
mom = NULL;
brk4 = c(breaks_main[["futures"]], as.Date("2020-03-10"), breaks_main[["etf"]]);
for (scheme_def in list(list(lab = period_lab, brk = breaks_main, scheme = "3"),
                list(lab = four_lab, brk = brk4, scheme = "4"),
                list(lab = four_lab, brk = brk4, scheme = "4, crash return excluded"))){
  for (freq in names(rets)){
    r = rets[[freq]];
    if (scheme_def$scheme == "4, crash return excluded") r = r[crash_dummy(r) == 0, ];
    g = 1 + rowSums(sapply(scheme_def$brk, function(b) r$date >= b));
    for (k in seq_along(scheme_def$lab)){
      x = r[g == k, ];
      mom = rbind(mom, data.frame(frequency = freq, scheme = scheme_def$scheme,
                                  period = scheme_def$lab[k], obs = nrow(x),
                                  sd_btc = round(sd(x$btc), 3), sd_msci = round(sd(x$msci), 3),
                                  corr_btc_msci = round(cor(x$btc, x$msci), 3)));
    }
  }
}
write.csv(mom, "output/tables/table8_period_moments.csv", row.names = FALSE);
print(mom);

##==============================================================================
## 3. Bitcoin GJR-GARCH in the three event periods
##==============================================================================
spec = ugarchspec(
  mean.model     = list(armaOrder = c(1, 0), include.mean = TRUE),
  variance.model = list(model = "gjrGARCH", garchOrder = c(1, 1)),
  distribution.model = "norm");

## btc_returns(): Bitcoin returns on all calendar days between two dates
btc_returns = function(from, to){
  d = panel[panel$date >= from & panel$date <= to, ];
  pct_ret(d$btc);
}

##------------------------------------------------------------------------------
## fit_btc(): AR(1)-GJR-GARCH(1,1) as in 05_garch.R (no stationarity
## constraint). Returns rugarch-form coefficients, OPG and QML robust
## covariance, log-likelihood, and Stata-form estimates for the table.
##------------------------------------------------------------------------------
fit_btc = function(r){
  fit = ugarchfit(spec, r, solver = "hybrid", fit.control = list(stationarity = 0));
  if (fit@fit$convergence != 0) warning("no convergence");
  b = coef(fit);
  ll_obs = function(theta){
    s = spec;
    setfixed(s) = setNames(as.list(theta), names(b));
    ugarchfilter(s, r)@filter$log.likelihoods;
  }
  G  = numDeriv::jacobian(ll_obs, b);
  Vo = solve(crossprod(G));
  Vr = fit@fit$robust.cvar;
  dimnames(Vo) = dimnames(Vr) = list(names(b), names(b));
  ## observations as in 05_garch.R: returns minus the one lost to the AR(1)
  list(b = b, V_opg = Vo, V_rob = Vr, ll = likelihood(fit), n = length(r) - 1);
}

## stata_rows: each row maps the rugarch coefficients (mu, ar1, omega,
## alpha1, beta1, gamma1) to one Stata-form quantity (alpha, gamma, beta,
## omega, persistence); used as estimate = row' b and as its gradient
stata_rows = rbind(alpha       = c(0, 0, 0, 1, 0, 1),
                   gamma       = c(0, 0, 0, 0, 0, -1),
                   beta        = c(0, 0, 0, 0, 1, 0),
                   omega       = c(0, 0, 1, 0, 0, 0),
                   persistence = c(0, 0, 0, 1, 1, 0.5));

ends = list(pre_futures    = c(as.Date("2010-07-19"), breaks_main[["futures"]] - 1),
            futures_to_etf = c(breaks_main[["futures"]] - 1, breaks_main[["etf"]] - 1),
            post_etf       = c(breaks_main[["etf"]] - 1, as.Date("2026-05-22")));
## each period's prices start on the last day of the previous period, so
## that the first return of a period is the one ending on its first day
fits = lapply(ends, function(e) fit_btc(btc_returns(e[1], e[2])));

tab10 = NULL;
for (k in names(fits)){
  f   = fits[[k]];
  est = as.vector(stata_rows %*% f$b);
  t_o = est / sqrt(diag(stata_rows %*% f$V_opg %*% t(stata_rows)));
  t_r = est / sqrt(diag(stata_rows %*% f$V_rob %*% t(stata_rows)));
  ## the t-statistic of persistence is for H0: persistence = 1
  t_o[5] = (est[5] - 1) / sqrt(stata_rows[5, ] %*% f$V_opg %*% stata_rows[5, ]);
  t_r[5] = (est[5] - 1) / sqrt(stata_rows[5, ] %*% f$V_rob %*% stata_rows[5, ]);
  col = as.vector(rbind(sprintf("%.3f", est), sprintf("(%.2f)", t_o), sprintf("[%.2f]", t_r)));
  tab10 = cbind(tab10, c(col, sprintf("%.1f", f$ll), f$n));
}
colnames(tab10) = names(fits);
rownames(tab10) = c(as.vector(rbind(rownames(stata_rows), "OPG t", "QML robust t")),
                    "Log-likelihood", "Observations");
write.csv(tab10, "output/tables/table10_gjr_break.csv");
cat("\nBitcoin GJR-GARCH by event period (OPG t in (), QML robust t in [])\n");
print(noquote(tab10));

##------------------------------------------------------------------------------
## Tests between adjacent periods:
##   LR  : pooled fit over both periods vs separate fits, all 6 parameters
##         (valid under normal errors only)
##   Wald: QML robust, independent subsamples, V = V_1 + V_2
##------------------------------------------------------------------------------
gjr_tests = NULL;
pairs = list(c("pre_futures", "futures_to_etf"), c("futures_to_etf", "post_etf"));
for (pr in pairs){
  f1 = fits[[pr[1]]];  f2 = fits[[pr[2]]];
  pooled = fit_btc(btc_returns(ends[[pr[1]]][1], ends[[pr[2]]][2]));
  LR = 2 * (f1$ll + f2$ll - pooled$ll);
  d  = f2$b - f1$b;
  V  = f2$V_rob + f1$V_rob;
  Rv = stata_rows[c("alpha", "gamma", "beta"), ];
  w_var  = wald(d, V, Rv);
  w_gam  = wald(d, V, stata_rows["gamma", ]);
  w_pers = wald(d, V, stata_rows["persistence", ]);
  gjr_tests = rbind(gjr_tests, data.frame(
    comparison = paste(pr, collapse = " vs "),
    test = c("LR, all 6 parameters equal (normal likelihood)",
             "QML robust Wald, alpha, gamma, beta equal",
             "QML robust Wald, gamma equal",
             "QML robust Wald, persistence equal"),
    statistic = round(c(LR, w_var[1], w_gam[1], w_pers[1]), 3),
    df = c(6, 3, 1, 1),
    p_value = signif(c(pchisq(LR, 6, lower.tail = FALSE), w_var[3], w_gam[3], w_pers[3]), 3)));
}
write.csv(gjr_tests, "output/tables/table10_gjr_tests.csv", row.names = FALSE);
cat("\nTests of equal GJR-GARCH parameters in adjacent periods\n");
print(gjr_tests);

##==============================================================================
## 4. Figure: HAC Wald statistic by candidate break date, daily returns
##==============================================================================
## colours (functions.R) and axes as in 06_figures.R. The x-axis covers the
## whole sample; the Wald statistic exists only inside the trimmed range.

## wald_panel(): main test (all 4 coefficients) and the check with only the
## slopes tested and the 12 March 2020 dummy, each with its 5% critical value
wald_panel = function(sw, sw2, main){
  plot(sw$path$date, sw$path$wald, type = "n", main = main, xlab = "",
       ylab = "HAC Wald statistic", ylim = c(0, max(sw$path$wald, sw2$path$wald) * 1.12),
       axes = FALSE, col.lab = col_text, col.main = "#0b0b0b", font.main = 1,
       xlim = sw$sample);
  grid(nx = NA, ny = NULL, col = col_grid, lty = 1);
  abline(h = c(sw$cv, sw2$cv), col = col_series[1:2], lty = 2);
  abline(v = c(breaks_main, march_2020), col = col_text, lty = 3);
  lines(sw2$path$date, sw2$path$wald, col = col_series[2], lwd = 1.5);
  lines(sw$path$date, sw$path$wald, col = col_series[1], lwd = 1.5);
  ## year ticks inside the sample, every second year on the long panel
  step = if (diff(as.numeric(format(sw$sample, "%Y"))) > 10) "2 years" else "1 year";
  at   = seq(as.Date("2010-01-01"), as.Date("2027-01-01"), by = step);
  axis.Date(1, at = at[at >= sw$sample[1] & at <= sw$sample[2]], format = "%Y",
            col = col_grid, col.axis = col_text, col.ticks = col_grid);
  axis(2, las = 1, col = col_grid, col.axis = col_text, col.ticks = col_grid);
  usr = par("usr");
  text(c(breaks_main, march_2020), usr[4] * 0.97, c("Futures", "Spot ETFs", "Mar 2020"),
       pos = 4, cex = 0.85, col = col_text);
  legend("topright", inset = c(0.01, 0.1), bg = "white", box.col = "white",
         cex = 0.85, text.col = col_text,
         col = c(col_series[1:2], col_text), lty = c(1, 1, 2), lwd = c(1.5, 1.5, 1),
         legend = c("All 4 coefficients", "Slopes only, 12 Mar 2020 dummy",
                    "5% critical values"));
}

png("output/figures/fig4_supwald.png", width = 2200, height = 1700, res = 220);
par(mfrow = c(2, 1), mar = c(2.5, 4.5, 2, 1));
wald_panel(sw_list$daily_full, sw_list[["daily_full:slopes_dummy"]],
           "Full sample, 2010-2026");
wald_panel(sw_list$daily_post_futures, sw_list[["daily_post_futures:slopes_dummy"]],
           "After the futures launch, 2017-2026");
dev.off();
cat("figure written to output/figures/fig4_supwald.png\n");
