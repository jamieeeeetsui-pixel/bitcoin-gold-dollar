# Bitcoin, gold and the US dollar: replication and extension

STAT 5200 final project. Author: Yifei Xu.

The project replicates

> Baur, D. G., Dimpfl, T., and Kuck, K. (2018). Bitcoin, gold and the US dollar –
> A replication and extension. *Finance Research Letters*, 25, 103–110.
> https://doi.org/10.1016/j.frl.2017.10.012

and asks whether its main conclusion (Bitcoin is uncorrelated with gold, the US
dollar and stocks, and has its own volatility dynamics) still holds after
2017, when Bitcoin futures (Dec 2017) and US spot Bitcoin ETFs (Jan 2024) brought
institutional investors into the market.

## Report and slides

The final report (STAT 5200 final project) is
[`report/final_report.pdf`](report/final_report.pdf); its LaTeX source is
`report/final_report.tex`. The 10-minute presentation of the paper, the
replication and the extension is
[`slides/replication_slides.pdf`](slides/replication_slides.pdf) (12 slides).

## How to run

Requires R (tested with R 4.6.1) and the packages `jsonlite`, `rugarch`,
`numDeriv`, `sandwich` and `strucchange`, which `00_main.R` installs if they
are missing. The exact package versions of the last run are in
`output/sessionInfo.txt`. A full run takes about 7-8 minutes, most of it in
`07_dyhrberg_garch.R` and `08_structural_breaks.R` (about 3-4 minutes each).

```r
setwd("path/to/bitcoin-gold-dollar")   # repository root
source("code/00_main.R")
```

`00_main.R` runs the scripts below in order; scripts 03-08 first source
`code/functions.R`, which holds the shared helpers (percentage log returns,
the sample periods, significance stars, plot colours). The raw data are included in
`data/raw/`, so nothing is downloaded unless `redownload = TRUE` is set in
`00_main.R`.

| Script | What it does | Output |
|---|---|---|
| `code/01_download_data.R` | downloads the raw series | `data/raw/*.csv` |
| `code/02_clean_data.R` | merges them on a 7-day calendar | `data/clean/panel_daily.csv` |
| `code/03_descriptive_stats.R` | Tables 1 and 4: summary statistics; Bitcoin correlations by period | `output/tables/table1_*.csv`, `table4_*.csv`, `corr_btc_by_period.csv` |
| `code/04_correlations.R` | Table 5: daily and weekly return correlations, by period | `output/tables/table5_*.csv` |
| `code/05_garch.R` | Tables 6 and 7: AR(1)-GJR-GARCH(1,1) per asset, by period | `output/tables/table6_*.csv`, `table7_*.csv`, `gjr_btc_by_period.csv`, `gjr_btc_vendor_check.csv` |
| `code/06_figures.R` | Figs. 1 and 2, full-sample prices, rolling correlations | `output/figures/fig1_*.png`, `fig2_*.png`, `fig3_*.png`, `output/tables/rolling_corr_btc.csv` |
| `code/07_dyhrberg_garch.R` | Tables 2 and 3: Dyhrberg's (2016) GARCH-X and EGARCH-X | `output/tables/table2_*.csv`, `table3_*.csv` (paper columns as printed, without stars) |
| `code/08_structural_breaks.R` | Break tests: event-date regressions with HAC Wald tests, the same regression with a 2020 break added (four periods), sup-Wald (plus slopes-only and 12-Mar-2020-dummy checks) and Bai-Perron, GJR-GARCH by event period | `output/tables/table8_*.csv`, `table9_*.csv`, `table10_*.csv`, `output/figures/fig4_supwald.png` |

Periods used throughout: `paper_ext` = 2010-07-19 to 2017-07-14 (the paper's
extended sample), `post_paper` = 2017-07-17 to 2026-05-22, split into
`pre_etf` (to 2024-01-10) and `post_etf` (from 2024-01-11, when US spot Bitcoin
ETFs began trading). Tables 1-3 use Dyhrberg's sample, 2010-07-19 to
2015-05-22.

`08_structural_breaks.R` uses periods defined by events instead:
`pre_futures` (to 2017-12-10), `futures_to_etf` (2017-12-11 to 2024-01-10) and
`post_etf` (from 2024-01-11). Cboe Bitcoin futures started trading on the
evening of Sunday 2017-12-10, so 2017-12-11 is the first weekday return with
futures trading; the CME launch (first full day 2017-12-18) and the end of the
paper's sample (2017-07-17) are used as alternative first break dates.

### Building the report

From `report/`, run `pdflatex final_report.tex` twice (TinyTeX is enough; the
bibliography is written by hand, so no BibTeX run is needed). The figures are
read from `../output/figures/`, so run `00_main.R` first.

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
rises. The point estimates of its volatility persistence are below 1 (before
2017 they were compatible with integrated volatility), and the point estimate
of gamma has turned to the equity-like negative sign (bad news raises
volatility more), although that sign change is not significant with robust
standard errors. See `output/figures/fig3_rolling_corr.png`; the rise in the
stock correlation is sharpest in March 2020 and persists after the crash days
leave the rolling window.

Caveat: the 2024-26 window has only 616 weekday returns, so its estimates are
imprecise. The windows above start at the end of the paper's sample and compute
returns inside each window (2024-26 starts with the 12 Jan 2024 return); the
break tests below use event periods in which every return is assigned to the
period it ends in (post-ETF starts with the 11 Jan 2024 return, 617 weekdays,
123 weeks), so counts differ by one.

### Break tests (`08_structural_breaks.R`)

Regression of Bitcoin returns on MSCI World, gold-future and USD-index returns,
all coefficients by event period, Newey-West HAC standard errors (lag 9 daily,
6 weekly):

| | Pre-futures | Futures to ETF | Post-ETF |
|---|---|---|---|
| Daily MSCI World slope (HAC t) | 0.357 (1.35) | 1.223\*\*\* (5.51) | 1.240\*\*\* (3.84) |
| Daily USD index slope (HAC t) | 0.799 (1.15) | 0.072 (0.20) | 0.194 (0.43) |

| Wald test of equal slopes | Daily p | Weekly p |
|---|---|---|
| Pre-futures = futures-to-ETF | 0.001 | 0.019 |
| Futures-to-ETF = post-ETF | 0.164 | 0.421 |
| Same, first break at CME launch (2017-12-18) | 0.001 | 0.017 |
| Same, first break at paper end (2017-07-17) | 0.001 | 0.046 |

- HAC sup-Wald (Andrews 1993, 15% trimming, Hansen 1997 p-values): full daily
  sample 26.87 (p = 0.0006), largest for a new regime from 2017-12-18; but
  the statistic is between 20.7 and 26.9 for every date from 2017-12-18 to 2020-03-09, so
  the break date is not well identified. Weekly: maximum at 2020-03-18.
- From the futures launch on: sup-Wald rejects (daily p = 0.002, weekly
  p = 0.021) with the maximum in 2020 (13 Nov daily, 1 Apr weekly); the Wald
  statistic at the ETF launch is 5.16 (p = 0.27).
- Checks (`table9_supwald_robust.csv`). The standard test includes the
  constant, and Bitcoin's mean return fell sharply after 2017 (0.614% per
  weekday before the futures launch, about 0 after). (a) Constant free, only
  the 3 slopes tested: full daily maximum moves to 2020-03-10 (21.94,
  p = 0.002; at the Cboe date 16.89). (b) All 4 coefficients with a dummy for
  the 12 Mar 2020 return: maximum 2020-06-11 (36.88). (c) Both: 2020-06-08
  (32.67). The dummy hardly changes the statistics for dates before the crash
  (11 Dec 2017: 26.59 to 25.05) but raises those after it (13 Mar 2020: 8.88
  to 22.09): when the crash return sits in the old regime it hides the 2020
  break. Weekly, every version peaks in Mar-Apr 2020. From the futures launch
  every version rejects (p <0.001 to 0.029) with the maximum in 2020, and none
  rejects at the ETF date. On the full weekly sample the standard test rejects
  at the ETF date (10.53, p = 0.032), but with slopes only it does not
  (5.95, p = 0.114).
- Bai-Perron (SSR, BIC): one break on 2020-03-09 (daily), none (weekly).
- Once stocks are controlled for, the dollar slope is insignificant in every
  period: the negative Bitcoin-dollar correlation mostly reflects the dollar's
  negative correlation with stocks.
- Gold slope at the ETF date: falls from 0.389 to 0.065 (daily p = 0.030,
  weekly p = 0.106). MSCI slope at the futures date: daily p = 0.012, weekly
  p = 0.223. MSCI slope difference at the ETF date 0.016, HAC se 0.392, so
  the 95% confidence interval for the change in beta is about -0.75 to +0.78.
- Four periods (`table8_four_periods.csv`, `table8_four_period_tests.csv`):
  the futures-to-ETF period is split at 2020-03-10 (daily slopes-only maximum;
  the 12 Mar 2020 return has its own dummy). Daily MSCI slopes 0.357 / 0.529 /
  1.227 / 1.240, gold slopes 0.126 / 0.839 / 0.170 / 0.065; weekly MSCI 0.783 /
  1.442 / 1.511 / 1.749. Wald p (daily, weekly): futures launch 0.156, 0.470;
  2020 date 0.027, 0.034 (a pretest, since the date was picked from the same
  data); ETF launch 0.881, 0.949. With 2020-11-13 instead: 0.026 / <0.001 /
  0.434 daily, 0.423 / 0.061 / 0.984 weekly. With 2020-06-08 (the maximum of
  the slopes-only test with the crash dummy): 0.157 / <0.001 / 0.431 daily,
  0.679 / 0.037 / 0.947 weekly; daily MSCI slope 0.666 (t = 2.78) before and
  1.458 after the June break (p = 0.008). Without the crash dummy the results
  are close to the main specification. In the main specification the 2020
  rejection comes, with weekly data, mainly from the gold slope falling back
  (p = 0.026; MSCI 1.442 to 1.511, p = 0.917); with daily data gold and stocks
  contribute about equally (gold -0.668, p = 0.048; MSCI +0.698, p = 0.071). The weekly MSCI slope rises instead at the
  futures launch (0.783 to 1.442, p = 0.419). The weekly dollar slope is 4.171
  (t = 2.35) in Dec 2017 - Mar 2020, the only significant dollar slope in the
  main specification.
- Moments by period (`table8_period_moments.csv`): weekday correlation with
  MSCI World 0.026 / 0.067 / 0.423 / 0.356 in the four periods (0.308 to 0.356
  across the ETF date with three periods); Bitcoin daily SD 4.40 to 2.98 and
  MSCI SD 1.08 to 0.86 across the ETF date. Excluding the 12 Mar 2020 crash
  return, 2020-2023 has correlation 0.362 daily / 0.426 weekly (post-ETF 0.356
  / 0.453), Bitcoin SD 3.99 and MSCI SD 1.15 (with it: 0.423 / 0.493, 4.25 and
  1.20).
- Bitcoin GJR-GARCH by event period (2700 / 2221 / 862 obs.): QML robust Wald
  test of equal (alpha, gamma, beta) rejects between pre-futures and
  futures-to-ETF (p = 0.028), but no single parameter differs significantly
  (gamma p = 0.20, persistence p = 0.059). Persistence 1.020 (QML t vs 1:
  0.60), 0.944 (-2.47), 0.933 (-1.59). No difference between futures-to-ETF
  and post-ETF (p = 0.99). The Gaussian LR test rejects both, but it ignores
  the fat tails and includes the halving of the variance constant (0.865 to
  0.431) after the ETF launch.

Interpretation: Bitcoin's correlation with world stocks rose from 0.025
(2010-2017) to 0.299, so it is no longer a hedge for stocks. Its daily stock
beta is about 1.2 since March 2020 (0.53, t = 1.50, from Dec 2017 to Mar 2020).
The stock exposure rose between 2017 and 2020, but it cannot be dated
precisely: daily data put most of the rise in 2020, weekly data at the futures
launch, and neither change is significant on its own in the main four-period
specification; a gradual rise fits as well. The standard daily sup-Wald test
peaks in Dec 2017; the weekly test, the post-futures samples and the
slopes-only / crash-dummy checks (whose p-values allow for the search over
dates) put the break in 2020. With a 2020 break added the slopes do not change
significantly at the futures launch, but this depends on the data-chosen 2020
date (with 2020-11-13 the daily test rejects, p = 0.026, through gold) and the
2018-2020 segment is short. The rejection at March 2020 runs mainly through
gold with weekly data and through both gold and stocks with daily data. At the ETF launch equal slopes are not rejected (stock beta 1.223 vs
1.240 in the three-period split), with a wide confidence interval. Excluding
the crash day, the post-ETF correlation with stocks is about the same as in
2020-2023 daily and slightly higher weekly. Holding stocks and the dollar
fixed, Bitcoin's gold slope was significant only between the futures launch
and March 2020 (with the data-chosen split); plain correlations with gold are
small. None of this is causal: the futures launch coincides with the 2017
bubble peak and 2020 with the COVID crash.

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
  Bitcoin (beta: about 42 vs 139; gamma becomes insignificant) and fail (NaN) when
  beta is near 1; OPG is used here and matches the paper's magnitudes.
- **Data vendor.** Bitcoin from Coin Metrics (00:00 UTC reference rate) rather
  than coindesk. Daily returns differ around crashes (2013-04-11: -66% here vs a
  minimum of -49% in the paper). The Bitcoin gamma is half the published size;
  clipping the two returns outside the paper's range leaves it at 0.0388
  (`gjr_btc_vendor_check.csv`), so the crash days do not explain the gap.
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
- **Holidays.** Carrying prices forward gives zero returns on 3.4-5.1% of
  weekdays for the non-Bitcoin assets over 2010-2026 (FTSE 3.4%, MSCI 3.8%,
  USD/EUR 5.1%). This follows the paper (it reproduces the
  paper's 1824 observations) but slightly lowers their volatility and
  correlations.
- **Data checks.** Bitcoin from Coin Metrics is the end-of-day (00:00 UTC next
  day) reference rate, so day-t returns line up with day-t closes of the US
  markets. The largest post-2017 moves were checked against known events (March
  2020, April 2025 tariffs, the gold crash of 30 January 2026: -11.4%, too large
  to be a futures roll).
- Gold spot is unavailable, so Tables 2 and 3 contain gold futures only.
- **Break tests.** The sup-Wald statistic uses the HAC covariance (strucchange
  `Fstats` with `vcov.`), so its maximum can differ from the Bai-Perron dates,
  which minimise the sum of squared residuals and are dominated by the extreme
  days of March 2020 (on 2020-03-12 Bitcoin's log return was -47%, a 37.5%
  fall). Moving that one day
  from the new regime to the old one lowers the Wald statistic from 25.0 to
  8.9. The GARCH Wald tests treat the estimates of different periods as
  independent.
- **Degenerate fit.** In `table7_gjrx_post_etf.csv` the USD/GBP GJR-X model
  is degenerate (alpha -0.0135, beta 1.00, QML t of gamma 555); that column is
  not used in the report.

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
- The paper describes its dollar series only as a trade-weighted US dollar
  index from Datastream. The Fed's broad index `DTWEXBGS` is used here (the
  Fed's major-currencies index has its last observation in December 2019 and
  was discontinued in January 2020). The EUR trade-weighted index is not used.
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
report/        final report (LaTeX source and PDF)
slides/        presentation (PDF)
```
