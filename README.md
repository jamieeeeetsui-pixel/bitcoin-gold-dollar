# Bitcoin, gold and the US dollar: replication and extension

STAT 5200 final project.

The project replicates

> Baur, D. G., Dimpfl, T., and Kuck, K. (2018). Bitcoin, gold and the US dollar –
> A replication and extension. *Finance Research Letters*, 25, 103–110.
> https://doi.org/10.1016/j.frl.2017.10.012

and asks whether its main conclusion (Bitcoin is uncorrelated with gold, the US
dollar and stocks, and has its own volatility dynamics) still holds after
2017, when Bitcoin futures (Dec 2017) and US spot Bitcoin ETFs (Jan 2024) brought
institutional investors into the market.

## Slides

The 10-minute presentation of the paper, the replication and the extension:
[`slides/replication_slides.pdf`](slides/replication_slides.pdf) (12 slides).

## How to run

Requires R (tested with R 4.6.1) and the packages `jsonlite`, `rugarch` and
`numDeriv`, which `00_main.R` installs if they are missing. A full run takes
about 4 minutes, most of it in `07_dyhrberg_garch.R`.

```r
setwd("path/to/bitcoin-gold-dollar")   # repository root
source("code/00_main.R")
```

`00_main.R` runs the scripts below in order. The raw data are included in
`data/raw/`, so nothing is downloaded unless `redownload = TRUE` is set in
`00_main.R`.

| Script | What it does | Output |
|---|---|---|
| `code/01_download_data.R` | downloads the raw series | `data/raw/*.csv` |
| `code/02_clean_data.R` | merges them on a 7-day calendar | `data/clean/panel_daily.csv` |
| `code/03_descriptive_stats.R` | Tables 1 and 4: summary statistics | `output/tables/table1_*.csv`, `table4_*.csv` |
| `code/04_correlations.R` | Table 5: daily and weekly return correlations, by period | `output/tables/table5_*.csv` |
| `code/05_garch.R` | Tables 6 and 7: AR(1)-GJR-GARCH(1,1) per asset, by period | `output/tables/table6_*.csv`, `table7_*.csv`, `gjr_btc_by_period.csv` |
| `code/06_figures.R` | Figs. 1 and 2, full-sample prices, rolling correlations | `output/figures/*.png` |
| `code/07_dyhrberg_garch.R` | Tables 2 and 3: Dyhrberg's (2016) GARCH-X and EGARCH-X | `output/tables/table2_*.csv`, `table3_*.csv` |

Periods used throughout: `paper_ext` = 2010-07-19 to 2017-07-14 (the paper's
extended sample), `post_paper` = 2017-07-17 to 2026-05-22, split into
`pre_etf` (to 2024-01-10) and `post_etf` (from 2024-01-11, when US spot Bitcoin
ETFs began trading). Tables 1-3 use Dyhrberg's sample, 2010-07-19 to
2015-05-22.

## Results

### Replication (paper's sample)

| | Baur et al. (2018) | This replication |
|---|---|---|
| Table 1, mean Bitcoin price | 170.31 | 169.99 |
| Table 5, daily corr. of Bitcoin with MSCI / gold / USD-EUR | 0.016 / 0.005 / 0.031, all n.s. | 0.025 / 0.008 / -0.002, all n.s. |
| Table 6, Bitcoin GJR: alpha, gamma, beta | 0.222, **0.080**\*\*\*, 0.759 | 0.225, **0.040**\*\*, 0.775 |
| Table 6, Bitcoin persistence alpha+beta+gamma/2 | 1.021 (> 1) | 1.020 (> 1) |
| Table 6, FTSE / MSCI gamma | -0.222\*\*\* / -0.175\*\*\* | -0.212\*\*\* / -0.170\*\*\* |
| Table 7, USD index coefficient for Bitcoin | 0.031 (n.s.) | 0.001 (n.s.) |
| Table 7, USD index coefficient for gold future | -1.468\*\*\* | -1.40\*\*\* |
| Table 3 (EGARCH-X), size effect gamma / persistence delta | 0.494 / 0.877 | 0.433 / 0.881 |

The main conclusions replicate: Bitcoin is uncorrelated with gold, the dollar
and stocks; its volatility is the most persistent (alpha+beta+gamma/2 > 1);
its volatility asymmetry has the opposite sign to stocks (gamma > 0); and it
does not move with the dollar. One caveat: Bitcoin's gamma is significant with
the paper's OPG standard errors but not with QML robust ones (t = 0.69),
whereas the stock-market gammas are significant under both.

### Extension (after the paper)

| | 2010-2017 | 2017-2026 | ETF era (2024-2026) |
|---|---|---|---|
| Daily corr. Bitcoin-MSCI World | 0.025 | 0.299\*\*\* | 0.356\*\*\* |
| Daily corr. Bitcoin-USD index | 0.008 | -0.149\*\*\* | -0.124\*\*\* |
| Bitcoin GJR gamma (OPG) | 0.040\*\* | **-0.064**\*\*\* | **-0.084**\*\*\* |
| Bitcoin GJR gamma, QML robust t | 0.69 | -1.31 | -1.66 |
| Bitcoin persistence alpha+beta+gamma/2 | 1.020 | 0.965 | 0.931 |
| Table 7, USD index coefficient for Bitcoin | 0.001 | -1.92\*\*\* | -1.13\*\*\* |

After 2017 Bitcoin looks like an ordinary risk asset: it co-moves with global
stocks (significant at daily and weekly frequency) and falls when the dollar
rises. Its volatility is no longer explosive (persistence < 1), and the point
estimate of gamma has turned to the equity-like negative sign (bad news raises
volatility more), although that sign change is not significant with robust
standard errors. See `output/figures/fig3_rolling_corr.png`; the break is
sharpest in March 2020.

Caveats: the sub-periods start at the end of the paper's sample (July 2017),
not at the futures launch (December 2017); differences between periods are
not formally tested for a structural break; and the post-ETF sample has only
615 weekdays, so its GARCH estimates are imprecise.

### Notes on the replication

- **Software parameterisation.** Stata's GJR term is switched on by positive
  shocks, rugarch's by negative ones. Estimates are converted
  (gamma_Stata = -gamma_R, alpha_Stata = alpha_R + gamma_R); without this the
  sign of the key Bitcoin result would be reversed.
- **Stationarity constraint.** rugarch by default forces
  alpha+beta+gamma/2 < 1 during estimation; Stata does not. With the default
  the Bitcoin persistence sticks at the bound (0.999) and the paper's finding
  that it exceeds 1 disappears. The constraint is switched off
  (`fit.control = list(stationarity = 0)`), which gives 1.020 vs 1.021 in the
  paper.
- **Standard errors.** Stata's `arch` reports OPG (BHHH) standard errors by
  default. rugarch's Hessian-based ones give much smaller t-statistics for
  Bitcoin (beta: 43 vs 143; gamma becomes insignificant) and fail (NaN) when
  beta is near 1; OPG is used here and matches the paper's magnitudes.
- **Data vendor.** Bitcoin from Coin Metrics (00:00 UTC reference rate) rather
  than coindesk. Daily returns differ around crashes (2013-04-11: -66% here vs a
  minimum of -49% in the paper), which is the most likely reason why the
  Bitcoin gamma is half the published size.
- **Table 2.** The likelihood of Dyhrberg's GARCH-X is nearly flat in the
  variance regressors (collinear, non-stationary levels): 8 of 12 optimiser
  starts end within one log-likelihood point of each other with variance
  constants between -0.6 and -3.3 (`table2_flat_likelihood.csv`). This backs
  the paper's criticism of that specification.
- Of the 12 starts in Table 2 the best is a random one, not the start at the
  published estimates, so the result is not steered towards the paper.
- **Robust standard errors.** Returns are fat-tailed (Bitcoin kurtosis 21), for
  which OPG standard errors are too small. Tables 6 and 7 also report the QML
  (Bollerslev-Wooldridge) robust t of gamma. Bitcoin's gamma is not robustly
  significant in any period; the stock-index gammas are.
- **ADF tests.** The paper does not report its lag length or deterministic
  terms, and they seem to differ across variables (its FTSE statistic, -3.59,
  is matched exactly only with a trend; its Bitcoin-return statistic, -15.04,
  only with several lags). Table 1 uses no lags and no trend; the conclusion
  (levels I(1), returns I(0)) is the same either way.
- **Fed funds in Table 4.** The paper reports it in unexplained units (mean
  0.0005); it is kept in percent here. It is not used in any model of the
  extended sample.
- **Holidays.** Carrying prices forward gives zero returns on 4-5% of weekdays
  for the non-Bitcoin assets. This follows the paper (it reproduces the
  paper's 1824 observations) but slightly lowers their volatility and
  correlations.
- **Data checks.** Bitcoin from Coin Metrics is the end-of-day (00:00 UTC next
  day) reference rate, so day-t returns line up with day-t closes of the US
  markets. The largest post-2017 moves were checked against known events (March
  2020, April 2025 tariffs, the gold crash of 30 January 2026: -11.4%, too large
  to be a futures roll).
- Gold spot is unavailable, so Tables 2 and 3 contain gold futures only.

## Data

Daily data, 19 July 2010 to 22 May 2026.

| Variable | Source | ID |
|---|---|---|
| Bitcoin price (USD) | Coin Metrics community data | `PriceUSD` in `btc.csv` |
| Effective federal funds rate | FRED | `DFF` |
| USD per EUR | FRED | `DEXUSEU` |
| USD per GBP | FRED | `DEXUSUK` |
| Broad trade-weighted USD index | FRED | `DTWEXBGS` |
| FTSE 100 | Yahoo Finance | `^FTSE` |
| MSCI World (USD, price) | Yahoo Finance | `^990100-USD-STRD` |
| COMEX gold futures | Yahoo Finance | `GC=F` |

Differences from the paper's data:

- The paper uses coindesk.com for Bitcoin and Datastream for everything else.
  Neither is freely available, so the sources above are used instead.
- Gold spot (London fixing) is no longer on FRED and has no free daily source,
  so only gold futures are used. In the paper the two have a return correlation
  of 0.88.
- The paper's USD index is the Fed's major-currencies index, which was
  discontinued in 2019; the broad index `DTWEXBGS` is used instead. The EUR
  trade-weighted index is not used.
- The Coin Metrics community repository stopped updating on 24 May 2026, which
  sets the end of the sample.

Weekends and holidays: as in the paper, prices of assets that do not trade on a
given day are carried forward (zero return). Bitcoin statistics use all days;
those of the other assets and all correlations use weekdays only.

## Structure

```
code/          R scripts, run through 00_main.R
data/raw/      downloaded series, one CSV per variable (date, value)
data/clean/    merged daily panel
output/tables/ tables as CSV
output/figures/ figures as PNG
slides/        presentation (PDF)
```
