##==============================================================================
## functions.R
## Helpers shared by several scripts. Each script sources this file right
## after rm(list = ls()), so the objects below exist in every script.
## Run from the repository root (all paths are relative to it).
##==============================================================================

# --- returns ------------------------------------------------------------------

## pct_ret(): percentage log return, 100 * [log(P_t) - log(P_{t-1})]
##   price : numeric vector of prices in time order
##   value : numeric vector one element shorter than price
pct_ret = function(price) 100 * diff(log(price));

# --- sample periods -----------------------------------------------------------

## sample_periods: first and last day of every sub-period used in the
## descriptive scripts (03, 04, 05); each script picks the ones it needs
sample_periods = list(
  replication = c("2010-07-19", "2015-05-22"),   # Dyhrberg (2016) sample
  paper_ext   = c("2010-07-19", "2017-07-14"),   # Baur et al. (2018) Section 3
  post_paper  = c("2017-07-17", "2026-05-22"),   # new data, after the paper
  pre_etf     = c("2017-07-17", "2024-01-10"),   # after the paper, before ETFs
  post_etf    = c("2024-01-11", "2026-05-22"));  # US spot Bitcoin ETFs trade

# --- significance stars -------------------------------------------------------

## stars_from_p(): significance stars from a two-sided p-value
##   p     : numeric vector of p-values
##   value : "***" (p < 0.01), "**" (p < 0.05), "*" (p < 0.10) or ""
stars_from_p = function(p){
  ifelse(p < 0.01, "***", ifelse(p < 0.05, "**", ifelse(p < 0.10, "*", "")));
}

# --- plot colours -------------------------------------------------------------

## blue, orange and green for the data series; grey for text, axes and grid
col_series = c("#2a78d6", "#eb6834", "#1baf7a");   # series colours
col_text   = "#52514e";                              # text and labels
col_grid   = "#e4e3df";                              # axes and grid lines
