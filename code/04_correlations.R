##==============================================================================
## 04_correlations.R
## Table 5 of Baur et al. (2018): contemporaneous return correlations, daily
## (weekdays only) and weekly (Wednesday-to-Wednesday close), with
## significance stars from the t-test of zero correlation.
##   output/tables/table5_corr_daily_<period>.csv
##   output/tables/table5_corr_weekly_<period>.csv
##   output/tables/table5_btc_row_by_period.csv : Bitcoin row only, by period
## Run from the repository root after 02_clean_data.R.
##==============================================================================

rm(list = ls());                 # refresh memory
source("code/functions.R");      # shared helpers: pct_ret, periods, stars, colours

panel = read.csv("data/clean/panel_daily.csv");
panel$date = as.Date(panel$date);

## periods used here (from functions.R): the paper's sample and the three
## windows after it
periods = sample_periods[c("paper_ext", "post_paper", "pre_etf", "post_etf")];

assets = c("btc", "usdeur", "usdgbp", "usdindex", "ftse", "msci", "gold_fut");
asset_labels = c("Bitcoin", "USD/EUR", "USD/GBP", "USD index", "FTSE 100",
                 "MSCI World", "Gold future");          # row and column names

##------------------------------------------------------------------------------
## returns(): matrix of percentage log returns in a period.
##   freq = "daily"  : consecutive weekdays (weekends dropped, as in the paper)
##   freq = "weekly" : consecutive Wednesdays
##------------------------------------------------------------------------------
returns = function(p, freq){
  d = panel[panel$date >= as.Date(p[1]) & panel$date <= as.Date(p[2]), ];
  if (freq == "daily")  d = d[d$weekday == 1, ];
  if (freq == "weekly") d = d[format(d$date, "%u") == "3", ];
  sapply(assets, function(a) pct_ret(d[[a]]));
}

##------------------------------------------------------------------------------
## stars_corr(): significance stars for a correlation r estimated from n
## pairs, from the t-test of zero correlation with n - 2 degrees of freedom
##------------------------------------------------------------------------------
stars_corr = function(r, n){
  t_stat = r * sqrt((n - 2) / (1 - r^2));      # t-statistic of r
  p      = 2 * pt(-abs(t_stat), df = n - 2);   # two-sided p-value
  stars_from_p(p);
}

##------------------------------------------------------------------------------
## corr_table(): lower-triangular correlation table as text, e.g. "0.574***"
##------------------------------------------------------------------------------
corr_table = function(r){
  n   = nrow(r);
  cm  = cor(r);
  out = matrix("", ncol(r), ncol(r), dimnames = list(asset_labels, asset_labels));
  for (i in seq_along(assets)) for (j in seq_len(i)){
    out[i, j] = if (i == j) "1" else
      paste0(sprintf("%.3f", cm[i, j]), stars_corr(cm[i, j], n));
  }
  rbind(out, Observations = c(n, rep("", ncol(r) - 1)));
}

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE);

##==============================================================================
## 1. Full correlation matrices for every period and frequency
##==============================================================================
for (p in names(periods)) for (f in c("daily", "weekly")){
  tab = corr_table(returns(periods[[p]], f));
  write.csv(tab, sprintf("output/tables/table5_corr_%s_%s.csv", f, p));
  if (p == "paper_ext"){
    cat(sprintf("\nTable 5, %s returns, %s\n", f, p));
    print(noquote(tab));
  }
}

##==============================================================================
## 2. Bitcoin row only, side by side across periods (for the slides)
##==============================================================================
btc_row = NULL;
for (f in c("daily", "weekly")) for (p in names(periods)){
  r   = returns(periods[[p]], f);
  cm  = cor(r)["btc", -1];
  col = c(paste0(sprintf("%.3f", cm), stars_corr(cm, nrow(r))), nrow(r));
  btc_row = cbind(btc_row, col);
  colnames(btc_row)[ncol(btc_row)] = paste(f, p, sep = "_");
}
rownames(btc_row) = c(asset_labels[-1], "Observations");
write.csv(btc_row, "output/tables/table5_btc_row_by_period.csv");
cat("\nCorrelation of Bitcoin with the other assets, by period\n");
print(noquote(btc_row));
