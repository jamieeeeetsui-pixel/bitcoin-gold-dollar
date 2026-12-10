##==============================================================================
## 06_figures.R
## Figures for the replication and the extension (base R graphics, PNG).
##   output/figures/fig1_prices_paper.png  : Fig. 1 of the paper, 2010-2017
##   output/figures/fig2_returns_paper.png : Fig. 2 of the paper, 2010-2017
##   output/figures/fig1_prices_full.png   : Fig. 1 on the full sample
##                                           (Bitcoin on a log scale)
##   output/figures/fig3_rolling_corr.png  : 1-year rolling correlation of
##                                           Bitcoin with stocks, gold and USD
##   output/tables/rolling_corr_btc.csv    : the rolling correlations
## Run from the repository root after 02_clean_data.R.
##==============================================================================

rm(list = ls());                 # refresh memory
source("code/functions.R");      # shared helpers: pct_ret, periods, stars, colours

panel = read.csv("data/clean/panel_daily.csv");
panel$date = as.Date(panel$date);

paper_end = as.Date("2017-07-14");          # end of the paper's extended sample
events    = as.Date(c("2017-12-11", "2024-01-11"));
event_lab = c("BTC futures", "Spot BTC ETFs");

## colours (functions.R): blue, orange and green for the series; grey for
## text, axes and grid

dir.create("output/figures", recursive = TRUE, showWarnings = FALSE);

##------------------------------------------------------------------------------
## panel_plot(): one small panel in the style used throughout
##------------------------------------------------------------------------------
panel_plot = function(x, y, main, ylim = NULL, log = ""){
  plot(x, y, type = "n", main = main, xlab = "", ylab = "", ylim = ylim,
       log = log, axes = FALSE, col.main = "#0b0b0b", font.main = 1);
  grid(nx = NA, ny = NULL, col = col_grid, lty = 1);
  lines(x, y, col = col_series[1], lwd = 1);
  axis.Date(1, x, col = col_grid, col.axis = col_text, col.ticks = col_grid);
  if (log == "y"){
    at = 10^(-1:5);
    axis(2, at = at, labels = c("0.1", "1", "10", "100", "1k", "10k", "100k"),
         las = 1, col = col_grid, col.axis = col_text, col.ticks = col_grid);
  } else {
    axis(2, las = 1, col = col_grid, col.axis = col_text, col.ticks = col_grid);
  }
}

## four assets plotted in Figs. 1 and 2 of the paper
fig_assets = c(btc = "Bitcoin", usdindex = "USD index (broad)",
               gold_fut = "Gold future", msci = "MSCI World");

##==============================================================================
## 1. Fig. 1 and Fig. 2 of the paper, 2010-07-19 to 2017-07-14
##==============================================================================
d = panel[panel$date <= paper_end, ];

png("output/figures/fig1_prices_paper.png", width = 2000, height = 1400, res = 220);
par(mfrow = c(2, 2), mar = c(2.5, 4, 2, 1));
for (a in names(fig_assets)) panel_plot(d$date, d[[a]], fig_assets[a]);
dev.off();

## returns: Bitcoin on all days, the others on weekdays; common y-axis as in
## the paper, so the difference in dispersion is visible
png("output/figures/fig2_returns_paper.png", width = 2000, height = 1400, res = 220);
par(mfrow = c(2, 2), mar = c(2.5, 4, 2, 1));
for (a in names(fig_assets)){
  dd = if (a == "btc") d else d[d$weekday == 1, ];
  panel_plot(dd$date[-1], pct_ret(dd[[a]]), paste(fig_assets[a], "returns (%)"),
             ylim = c(-70, 45));
}
dev.off();

##==============================================================================
## 2. Fig. 1 on the full sample, 2010-2026
##==============================================================================
png("output/figures/fig1_prices_full.png", width = 2000, height = 1400, res = 220);
par(mfrow = c(2, 2), mar = c(2.5, 4, 2, 1));
for (a in names(fig_assets)){
  panel_plot(panel$date, panel[[a]],
             if (a == "btc") "Bitcoin (log scale)" else fig_assets[a],
             log = if (a == "btc") "y" else "");
  abline(v = c(paper_end, events), col = col_text, lty = 3);
}
dev.off();

##==============================================================================
## 3. Rolling correlation of daily (weekday) Bitcoin returns with MSCI World,
##    gold futures and the USD index, 250-day (about one year) window
##==============================================================================
w   = panel[panel$weekday == 1, ];
r   = sapply(c("btc", "msci", "gold_fut", "usdindex"), function(a) pct_ret(w[[a]]));
dts = w$date[-1];
win = 250;
roll = t(sapply(win:nrow(r), function(i){
  x = r[(i - win + 1):i, ];
  cor(x)[1, -1];
}));
roll_dates = dts[win:nrow(r)];
write.csv(data.frame(date = roll_dates, round(roll, 4)),
          "output/tables/rolling_corr_btc.csv", row.names = FALSE);

png("output/figures/fig3_rolling_corr.png", width = 2200, height = 1200, res = 220);
par(mar = c(2.5, 4, 3, 7.5), xpd = FALSE);
plot(roll_dates, roll[, 1], type = "n", ylim = c(-0.4, 0.7), axes = FALSE,
     xlab = "", ylab = "Correlation with Bitcoin", col.lab = col_text,
     main = "Bitcoin's 1-year rolling correlation (daily returns, weekdays)",
     col.main = "#0b0b0b", font.main = 1);
grid(nx = NA, ny = NULL, col = col_grid, lty = 1);
abline(h = 0, col = col_text, lwd = 1);
rect(min(roll_dates), -0.4, paper_end, 0.7, col = "#f3f2ef", border = NA);
abline(v = events, col = col_text, lty = 3);
text(events, 0.68, event_lab, pos = 4, cex = 0.85, col = col_text);          # event labels
text(min(roll_dates), 0.68, "Baur et al. sample", pos = 4, cex = 0.85, col = col_text);
for (k in 1:3) lines(roll_dates, roll[, k], col = col_series[k], lwd = 2);
axis.Date(1, at = seq(as.Date("2011-01-01"), as.Date("2027-01-01"), by = "2 years"),
          format = "%Y", col = col_grid, col.axis = col_text, col.ticks = col_grid);
axis(2, las = 1, col = col_grid, col.axis = col_text, col.ticks = col_grid);
## direct labels at the right end of each line (legend for >= 2 series)
par(xpd = TRUE);
last = roll[nrow(roll), ];
ylab_pos = last;
ylab_pos[order(last)] = pmax(sort(last), sort(last)[1] + c(0, 0.08, 0.16));
text(max(roll_dates) + 60, ylab_pos, c("MSCI World", "Gold future", "USD index"),
     col = col_text, pos = 4, cex = 0.85);
segments(max(roll_dates) + 10, last, max(roll_dates) + 70, ylab_pos,
         col = col_series, lwd = 2);                 # leader lines to the labels
dev.off();

cat("figures written to output/figures/\n");
