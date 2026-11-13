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

panel = read.csv("data/clean/panel_daily.csv");
panel$date = as.Date(panel$date);

periods = list(
  paper_ext  = c("2010-07-19", "2017-07-14"),   # Baur et al. (2018) Section 3
  post_paper = c("2017-07-17", "2026-05-22"),
  pre_etf    = c("2017-07-17", "2024-01-10"),
  post_etf   = c("2024-01-11", "2026-05-22"));

assets = c("btc", "usdeur", "usdgbp", "usdindex", "ftse", "msci", "gold_fut");
labels = c("Bitcoin", "USD/EUR", "USD/GBP", "USD index", "FTSE 100",
           "MSCI World", "Gold future");

pct_ret = function(p) 100 * diff(log(p));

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
## stars(): significance stars for a correlation r estimated from n pairs
##------------------------------------------------------------------------------
stars = function(r, n){
  t = r * sqrt((n - 2) / (1 - r^2));
  p = 2 * pt(-abs(t), df = n - 2);
  ifelse(p < 0.01, "***", ifelse(p < 0.05, "**", ifelse(p < 0.10, "*", "")));
}

##------------------------------------------------------------------------------
## corr_table(): lower-triangular correlation table as text, e.g. "0.574***"
##------------------------------------------------------------------------------
corr_table = function(r){
  n   = nrow(r);
  cm  = cor(r);
  out = matrix("", ncol(r), ncol(r), dimnames = list(labels, labels));
  for (i in seq_along(assets)) for (j in seq_len(i)){
    out[i, j] = if (i == j) "1" else
      paste0(sprintf("%.3f", cm[i, j]), stars(cm[i, j], n));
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
  col = c(paste0(sprintf("%.3f", cm), stars(cm, nrow(r))), nrow(r));
  btc_row = cbind(btc_row, col);
  colnames(btc_row)[ncol(btc_row)] = paste(f, p, sep = "_");
}
rownames(btc_row) = c(labels[-1], "Observations");
write.csv(btc_row, "output/tables/table5_btc_row_by_period.csv");
cat("\nCorrelation of Bitcoin with the other assets, by period\n");
print(noquote(btc_row));
