# Supplement: Rain, Snow and the T

Tiffany Lin · Senior Data Science Capstone, Fall 2026

This supplement documents the full investigation behind the poster: the question, the data and how it was organized, the scatterplot matrices, the three models and their diagnostics, the station-level (spatial) analysis, the Shiny app, and what the evidence does and does not support. Every number here is produced by the notebooks in this repository (`01_prepare_data.ipynb`, `02_models_and_figures.ipynb`, `03_station_map.ipynb`, random seed 42).

---

## 1. Question (QDOR)

**Question.** After accounting for the calendar and ridership growth, how much does weather change daily entries at MBTA gated stations (October 2024 to September 2026), and which stations lose the most riders in bad weather?

**Why this question.** Weather is something the MBTA cannot control but can plan around: if bad weather reliably lowers ridership at particular stations, that points to where shelter, heating or connecting service may matter most. An earlier question for this project (repeat FDA food recalls) produced an outcome that was mostly zeros and models no better than guessing the average; this question was chosen partly because daily ridership varies widely and measurably.

**Definitions.**

| Role | Definition |
|---|---|
| Individuals (models) | 730 service days, October 1, 2024 to September 30, 2026 |
| Individuals (station analysis) | Station-days: one gated station on one service date (51,106 rows, 71 stations) |
| Outcome (models) | System-wide gated entries per day, in thousands |
| Outcome (station analysis) | A station's gated entries per day (log scale in the regressions) |
| Weather predictors | Precipitation, snowfall and previous-day snowfall (inches); daily high temperature (°F); all at Boston Logan |
| Calendar controls | Saturday, Sunday, Monday, Friday, federal holiday, Christmas-to-New-Year week, weekday next to a holiday, summer (June to August), December (all 0/1) |
| Growth control | Years since October 1, 2024 |
| Interaction | Weekend × precipitation (bad weather might deter optional weekend trips more than commutes) |

**Association, not causation.** The models estimate how ridership differs on days with different weather, holding the other variables fixed. They do not establish that weather causes those differences, though weather is plausibly exogenous to ridership (riders don't change the weather), which makes a causal reading more defensible than usual. Unmeasured factors that move with weather (service problems during storms, school closures, events) are bundled into the estimates.

---

## 2. Data

### Sources and acquisition

| Source | Content | How obtained |
|---|---|---|
| MBTA Gated Station Entries (MBTA Open Data Portal) | Fare-gate entries per station, line and 30-minute window | Downloaded by hand as CSV (about 180 MB); the portal keeps a rolling two-year window |
| NOAA NCEI Daily Summaries, Boston Logan (USW00014739) | Daily high and low temperature, precipitation, snowfall | Downloaded in code from the NCEI Access Data Service |
| MBTA V3 API | Station coordinates | Downloaded in code (`03_station_map.ipynb`) |

The MBTA file is the one manual step. Because the portal keeps only the most recent two years, a fresh download will cover later dates than this analysis; `station_days.csv` in this repository preserves the exact data used.

### Organization

- **Raw file:** 2,234,111 rows, one per station × line × service date × 30-minute window (October 1, 2024 to September 30, 2026; 730 dates). Columns: service date, time period, stop ID, station name, line, gated entries.
- **Station-days:** summed across 30-minute windows and across lines at transfer stations (where entries are split fractionally between lines). Each station was given one "main" line, the line with the most entries there.
- **Service days:** station-days summed across stations, giving 730 rows of system-wide entries.
- **Join:** NOAA weather joined by date (every date matched). Calendar variables built from the date and the U.S. federal holiday calendar. Previous-day snowfall is the prior date's snowfall.
- **Transformations:** entries in thousands for the system models; log entries for the station regressions (station sizes differ by a factor of about 90); temperature kept in °F; time trend in years.

### Missingness, exclusions and data-quality decisions

- **Missing station-days mean closures, not missing data.** A station has no row on days it recorded no entries. These cluster at stations that were closed for construction or shutdowns (Symphony is missing 126 of 730 days; the Green Line Extension stations about 30 each), so they are not random.
- **Longwood dropped:** present on only 18 days. Stations present on fewer than half the days are excluded, leaving 71.
- **Near-empty station-days:** 3.2% of station-days have fewer than 50 entries, mostly partial closures. These are dropped from the station regressions so that a closure isn't mistaken for a weather effect; they remain in the system totals.
- **Mattapan:** the whole trolley line appears as one "station" in the source data, so it is treated as one.
- **Only 19 blank stop IDs**, and no other missing values in the raw file; the weather series has no missing days.
- **Coverage limits:** gated subway stations only, so no commuter rail, buses or Green Line surface stops (which have no fare gates).

### Context: the temporal pattern

![Daily weekday entries over two years, with snowstorm days marked](figures/fig_timeline.png)

*Each point is one non-holiday weekday.* Weekday ridership rose over the two years (the rolling median goes from about 290,000 in fall 2024 to about 320,000 in fall 2026), with dips every winter holiday season. The two lowest weekdays both followed major storms: February 23, 2026 (17.1 inches of snow that day; about 35,000 entries) and January 26, 2026 (after 16.7 inches on January 25; about 45,000 entries), against a typical weekday of about 299,000. This growth trend and holiday seasonality are why both are controlled for in every model.

---

## 3. Scatterplot matrices

Eight variables, ordered outcome first, then calendar, then weather, then time: entries (thousands), weekend (0/1), holiday (0/1), high temperature, precipitation, snowfall, previous-day snowfall, years since October 2024. Made in ShowMyData's *Correlation: Multiple Measures* app from `showmydata_export.csv` (730 days), colored by strength of correlation with separate colors for positive (purple) and negative (green) associations, statistics shown in the lower panels, straight lines and splines in the upper panels (curve smoothness 80).

ShowMyData dashboard links: **[Pearson dashboard link](https://showmydata.shinyapps.io/multiplecorrelations/?color1=purple&color2=haash47E342&options=dotvisibility&dotsize=17&jitter_perc=35&dotopacity=50&cats=2&maxtintcorr=0.5&digits=2&stattextsize=1&lw=25&smoothness=80&cushion=10&variablenamesize=1&ticklabelsize=30&plotsize=100&dottype=16&upper=data&lower=stats&fit=both&filetype=png&spearman=FALSE&poly=FALSE&tint=TRUE&tint2=TRUE&setmaxtintcorr=FALSE&showp=FALSE&equateaxes=FALSE&datalink=https://goosheet/d/1wyPqKxqmLg7vLF6dIWPfy_MgF_tXr7r0sk4qbhK-1yE/edit?gid=319640088#gid=319640088)** · **[Spearman dashboard link](https://showmydata.shinyapps.io/multiplecorrelations/?color1=purple&color2=haash47E342&options=perc&dotsize=17&jitter_perc=35&dotopacity=50&cats=2&maxtintcorr=0.5&digits=2&stattextsize=1&lw=25&smoothness=80&cushion=10&variablenamesize=1&ticklabelsize=30&plotsize=100&dottype=16&upper=data&lower=stats&fit=both&filetype=png&spearman=TRUE&poly=FALSE&tint=TRUE&tint2=TRUE&setmaxtintcorr=FALSE&showp=FALSE&equateaxes=FALSE&datalink=https://goosheet/d/1wyPqKxqmLg7vLF6dIWPfy_MgF_tXr7r0sk4qbhK-1yE/edit?gid=319640088#gid=319640088)**

**Original scale, Pearson correlations (on the poster).** Red circles mark the panels discussed below.

![Pearson scatterplot matrix with key panels circled](figures/showmydata_pearson_matrix_annotated.png)

**Percentile ranks, Spearman correlations.**

![Spearman scatterplot matrix](figures/showmydata_spearman_matrix.png)

**What the matrices show**

| Pair | Pearson r | Spearman ρ | What the plotted data show |
|---|---|---|---|
| Entries vs. weekend | −0.69 | −0.68 | Two separate columns; weekends sit far lower. By far the strongest association. |
| Entries vs. high temperature | +0.25 | +0.24 | More riders on warmer days, but the spline flattens at the hot end. |
| Entries vs. precipitation | −0.13 | −0.14 | Weak downward slope; most days have little or no rain. |
| Entries vs. snowfall | −0.24 | −0.18 | Most days sit at zero; the steep line is pulled by two ~17-inch storm days. |
| Entries vs. previous-day snow | −0.16 | −0.13 | Same pattern, weaker. |
| Entries vs. years | +0.28 | +0.32 | Steady growth; ranks capture it better because it isn't linear (winter dips). |
| High temperature vs. snowfall | −0.18 | −0.32 | Snow days are colder, more clearly in ranks, which mostly compare snow days with snow-free days. |

**Differences between the matrices.** Snow's association with entries weakens in ranks (−0.24 to −0.18) because the two extreme storms lose their leverage when values become ranks; the original-scale correlation depends heavily on a few days. Conversely, snow's associations with temperature (−0.18 to −0.32), precipitation (0.14 to 0.28) and previous-day snow (0.17 to 0.26) strengthen in ranks, because with most days tied at zero, ranks mainly distinguish "any snow" from "none." Temperature and the trend correlate (0.28) only because the window starts in October and ends in a hot September.

**Why the Pearson matrix is on the poster.** It keeps meaningful units (thousands of entries, inches, °F) and shows the storm-day outliers directly, which is central to the story. The rank matrix is harder to read for this data: binary and mostly-zero variables collapse into clumps of tied points, and the splines jump between clumps. Its main contribution, shown here, is evidence that the snow association rests on a few extreme days.

**What this means for the models.** Weather associations look modest in the raw matrix because the weekday/weekend gap dominates daily variation. The models therefore need calendar controls to measure weather fairly, and the temperature–snow link means both must be included so a "snow effect" isn't partly a "cold effect."

---

## 4. Models

### Setup

- **Outcome:** system-wide entries per day (thousands).
- **Predictors (identical in all three models):** the 14 variables listed in Section 1. The linear model adds the weekend × precipitation interaction; trees find interactions on their own.
- **Validation:** 80/20 random split of days (584 training, 146 test; seed 42). A random split is defensible here because no predictor uses past ridership, so test days don't leak information through lagged outcomes, and every season (and some snow days: 17 training, 4 test) appears in both sets. Because the data are temporal, a time-based split is also reported (Section 5).
- **Baseline:** the training-set mean, 262,000 entries, for every day.
- **Metrics on the held-out days:** MAE, C-index (share of pairs of days ordered correctly), RMSE, R², with bootstrap 95% intervals from 1,000 resamples of the test days.

### Results

| Model | MAE | C-index | RMSE | R² |
|---|---|---|---|---|
| Baseline (training mean) | 55.5k | 0.50 | 68.5k | 0.00 |
| Linear regression | 24.3k | 0.84 | 34.1k | 0.75 |
| Decision tree (depth 3) | 33.0k | 0.70 | 45.5k | 0.56 |
| Random forest | 24.4k | 0.84 | 35.0k | 0.74 |

![Test R² and RMSE with bootstrap intervals](figures/fig_model_comparison.png)

*Individuals: 146 held-out service days.* All three models roughly halve the baseline's error. Linear regression and the random forest are statistically indistinguishable (their R² intervals, roughly 0.6 to 0.8, overlap almost completely); the depth-3 tree is clearly weaker.

![Predicted vs. observed on held-out days](figures/fig_pred_vs_obs.png)

### Linear regression: what the coefficients say

![Weather and trend coefficients with Newey-West 95% intervals](figures/fig_coefficients.png)

Coefficients from the model fit to all 730 days, with Newey–West standard errors (7 lags; see Section 5 for why and for a sensitivity check). Each is the difference in system-wide daily entries associated with a one-unit change, holding the other predictors fixed.

| Term | Estimate | 95% CI |
|---|---|---|
| Rain, per inch (weekday) | −21,300 | −30,600 to −12,000 |
| Snow that day, per inch | −8,300 | −14,000 to −2,600 |
| Snow the day before, per inch | −7,700 | −10,900 to −4,500 |
| High temperature, per 10 °F | +4,700 | +2,400 to +7,000 |
| Long-run trend, per year | +31,000 | +23,700 to +38,300 |
| Christmas-to-New-Year week | −65,000 | −88,000 to −41,500 |

- **Rain** is the headline: about 7% of a typical 299,000-entry weekday per inch.
- **Snow** lowers ridership both on the day and the day after (cleanup, closures, people staying home). The day-after effect is nearly as large as the same-day effect.
- **The weekend × precipitation interaction** (an extra −19,800 per inch on weekends, 95% CI −52,800 to +13,300) is not clearly different from zero, so the larger weekend drop seen in raw comparisons is not confirmed once other factors are held fixed.
- **Interpretability:** high. Each estimate has a direct meaning, units and an interval. The cost is that effects are assumed linear and additive unless terms are added by hand (for example, rain's effect per inch is assumed the same for the first and the third inch).

### Decision tree (depth 3)

![Decision tree](figures/fig_tree.png)

The tree splits first on Sunday, then on Saturday, then on holidays and the trend:

| Path | Mean entries | Training days |
|---|---|---|
| Weekday, not a holiday | 300,500 | 395 |
| Weekday holiday | 171,700 | 20 |
| Saturday, before about March 2026 | 192,200 | 57 |
| Saturday, after about March 2026 | 249,000 | 26 |
| Sunday before ~March 2026, high ≤ 52 °F | 135,600 | 29 |
| Sunday before ~March 2026, high > 52 °F | 155,800 | 33 |
| Sunday after ~March 2026, precipitation ≤ 0.07 in. | 190,600 | 14 |
| Sunday after ~March 2026, precipitation > 0.07 in. | 172,500 | 10 |

- **Thresholds and interactions.** Weather enters only within Sundays: cold Sundays average about 20,000 fewer entries than mild ones, and recent wet Sundays about 18,000 fewer than dry ones. That is an interaction the linear model would need explicit terms to show: weather matters most on the least commute-driven day.
- **The trend split near March 2026** shows a jump in weekend ridership between the two periods (Saturdays about 57,000 higher). The data don't say why; it is worth checking against service changes or events.
- **Interpretability:** the easiest model to explain, but it predicts only eight values (all 395 ordinary weekdays get the same prediction), so it cannot show how much each inch of rain matters, and its accuracy is the lowest. Cross-validation on the training data shows deeper trees predict better (RMSE 42.5k at depth 3 vs. 36.3k at depth 8), so depth 3 deliberately trades accuracy for readability.

### Random forest

- 500 trees, minimum leaf size 3, and half the predictors considered at each split (chosen by out-of-bag R² on the training data: 0.80, 0.82 and 0.81 for one-third, one-half and all predictors).
- **Does combining trees help?** Yes, substantially: test RMSE 35.0k vs. 45.5k for the single tree, and R² 0.74 vs. 0.56. It matches, but does not beat, linear regression.
- **What it says:** permutation importance (increase in test RMSE when a variable is shuffled) ranks Sunday (37.6k), Saturday (20.4k), the trend (9.7k), holidays (6.0k) and temperature (3.2k) far ahead of precipitation (0.4k) and snow (about 0).
- **Interpretability:** low. It cannot be read directly, and importance shows only how much a variable helps prediction, not the direction or size of its effect. Rain and snow add little to overall accuracy because heavy-weather days are rare, even though the regression shows their effect on those days is substantial. Prediction importance and effect size answer different questions.

### Interpretability vs. prediction, side by side

| | Linear regression | Decision tree | Random forest |
|---|---|---|---|
| Prediction (test R²) | 0.75 | 0.56 | 0.74 |
| Later-period prediction (R²) | 0.67 | 0.37 | 0.63 |
| Answers "how much per inch?" | Yes, with intervals | No | No |
| Shows interactions | Only if specified | Yes (weather matters on Sundays) | Implicitly, not readable |
| Extrapolates the growth trend | Yes | No | No |

Linear regression is emphasized because it predicts as well as the forest, better on future dates, and directly answers the quantitative question.

---

## 5. Error analysis and diagnostics

### Where the models fail

| Day type | Linear RMSE | Tree RMSE | Forest RMSE |
|---|---|---|---|
| Weekday | 29.6k | 47.2k | 32.8k |
| Weekend | 36.2k | 37.6k | 32.1k |
| Holiday | 115.5k | 80.7k | 112.8k |

- **Holidays and the days around them** produce the largest errors for every model: Christmas Eve 2024 and 2025, December 26 and 30, 2024, and Thanksgiving 2025. A single holiday indicator treats very different holidays (Thanksgiving vs. Juneteenth) as one category.
- **After storms:** February 24, 2026, the day after the 17-inch storm, is overpredicted by more than 130,000 entries by the tree and forest.
- **Special events:** October 18, 2025 (a Saturday, 312,000 entries) and, in the full-data residuals, June 19 and July 11, 2026, are far above any prediction. The models have no event information; checking these dates against major events in Boston would be the next step.
- **Unexplained low days:** May 5, 2026 (a Tuesday with no unusual weather) is about 103,000 below the prediction, plausibly a service disruption.

### The holiday terms and the test set

The Christmas-week and near-holiday indicators were added after the first draft's test errors pointed to holidays, so the test set influenced the final model, which the validation design is meant to avoid. To check the improvement isn't just fitted to those test days, the two linear specifications were compared using 5-fold cross-validation on the training days only:

| Specification | CV RMSE, all training days | CV RMSE, 50 holiday-season training days |
|---|---|---|
| Without holiday-season terms | 34.7k | 59.9k |
| With holiday-season terms | 34.4k | 56.9k |

The holiday terms also help within the training data, though less than the test-set comparison suggested (test RMSE on holiday-season days fell from 85k to 64k). The test-set gain should therefore be read as somewhat optimistic.

### Linear regression diagnostics

![Residual diagnostics for the linear regression](figures/fig_diagnostics.png)

- **Residuals vs. fitted:** no strong curve; spread is somewhat larger at low fitted values (holidays, weekends).
- **Residuals over time:** clusters of negative residuals each December–January and positive residuals in summer 2026, so some seasonality is still unmodeled.
- **Autocorrelation:** strong. Lag-1 autocorrelation is 0.63 (Durbin–Watson 0.74) and stays above the noise band for about 10 days: when the model under- or over-predicts one day, it tends to do the same on nearby days. Ordinary standard errors would be too small, which is why Newey–West standard errors are used.
- **Sensitivity of the intervals:** widening the Newey–West window from 7 to 14 or 28 days barely changes them (rain: −30,600 to −12,000 at 7 lags; −31,100 to −11,500 at 14; −30,700 to −11,900 at 28). The conclusions don't depend on this choice.
- **Normality:** the Q-Q plot is close to straight in the middle with a heavier lower tail (holidays and storm days); residual skewness −0.34. With 730 days, interval estimates are not sensitive to modest non-normality.

### Time-based validation

Training on October 1, 2024 to May 7, 2026 and testing on May 8 to September 30, 2026:

| Model | MAE | C-index | RMSE | R² | Mean error |
|---|---|---|---|---|---|
| Baseline | 71.4k | 0.50 | 81.3k | −0.36 | −41.7k |
| Linear regression | 31.3k | 0.77 | 40.2k | 0.67 | −7.3k |
| Decision tree | 45.3k | 0.71 | 55.5k | 0.37 | −32.0k |
| Random forest | 33.9k | 0.79 | 42.3k | 0.63 | −15.5k |

Trees can only predict values seen in training, so they underpredict the later, higher-ridership period (the tree by 32,000 entries a day on average). The forest still orders days slightly better (C-index 0.79 vs. 0.77), but its predictions are biased low. For forecasting future days, the linear model's ability to extend the trend matters.

---

## 6. Spatial analysis: which stations change most?

For each station, a separate regression of log daily entries on the same calendar, season, temperature, snow and trend variables, using that station's own days (up to 730), with Newey–West intervals. The precipitation coefficient becomes a percent change per inch of rain.

![Station estimates, largest and smallest changes](figures/fig_station_rain.png)

![Map of stations sized by ridership and colored by rain sensitivity](figures/fig_station_map.png)

*Each circle is one station; size = median daily entries; color = estimated % change per inch of rain; faded = 95% interval includes zero.* The interactive version is `station_map.html` and the Shiny app.

- **A typical station** has about 10% fewer entries per inch of rain (median −9.7%). 35 of 71 stations have intervals entirely below zero; none is clearly above zero.
- **Snow:** the median station has 7.5% fewer entries per inch, and 65 of 71 have intervals below zero, so the snow effect is more consistent across stations than the rain effect.
- **Clearest large drops:** Assembly (−19.4%, CI −24.6 to −13.9) and Suffolk Downs (−17.8%, CI −25.7 to −9.1). Park Street, Oak Grove, Alewife and Charles/MGH have larger point estimates (−21% to −26%) but wide intervals, some including zero.
- **Smallest changes:** mostly underground Green Line and Silver Line stations in Back Bay and the Seaport (Copley +4.7%, Science Park +4.1%, World Trade Center +2.4%, Kenmore +0.1%, Symphony −0.8%), all with intervals including zero. By line, the median change is −11.0% (Red), −10.1% (Blue), −8.6% (Orange), −5.3% (Green). One untested explanation: Green Line surface riders may shift into underground stations in bad weather.
- **Station size** is only weakly related to sensitivity (correlation −0.17 between log ridership and rain effect).
- **Dependence:** every station shares each day's weather, so the 71 estimates are not independent; one unusual rainy day affects all of them. The ranking should be read as magnitudes with uncertainty, not a definitive order, and many intervals overlap. A pooled model with station-specific rain effects would give more stable estimates.

All 71 stations are in `figures/fig_station_rain_all.png`.

---

## 7. Shiny app

`shiny_app/app.R` lets a user explore the station-level result:

- **Map:** each station sized by ridership and colored by its estimated change per inch of rain or snow (switch between the two), with uncertain stations faded and dashed.
- **Station choice:** pick a station from the list or click it on the map; a summary states its estimate, 95% interval and how it compares with the median station.
- **Ranked plot:** shows where the chosen station sits among all 71 estimates, with intervals, making the overlap between stations visible.
- **Raw-data plot:** the chosen station's actual daily entries on dry, rainy and snowy weekdays (or weekends), with medians and day counts, so the user can see the data behind the model estimate. This comparison is unadjusted, which the app notes.

Run it in RStudio with "Run App", or `shiny::runApp("shiny_app")`. Its two data files are in `shiny_app/data/`.

---

## 8. Conclusions

**What the evidence supports**

- Rain, snow and cold are associated with fewer subway riders, after accounting for day of week, holidays, season and growth: about 21,300 fewer weekday entries per inch of rain (about 7%), 8,300 fewer per inch of snow plus 7,700 fewer the day after, and 4,700 more per 10 °F warmer.
- The calendar and long-run growth matter far more than weather for day-to-day variation; weather adds little to overall prediction because extreme weather is rare.
- Linear regression and a random forest predict daily ridership about equally well (R² about 0.75) and far better than the average; linear regression is more useful here because it is interpretable and extends the growth trend to future dates.
- Most stations lose riders in rain, by about 10% per inch for a typical station; a few (Assembly, Suffolk Downs) show clearly larger drops.

**What it does not support**

- Causal claims about why ridership drops (fewer trips, shifts to other modes, or service problems during storms are not distinguished).
- A definitive ranking of stations: many intervals overlap.
- Conclusions about commuter rail, buses or Green Line surface stops, which are not in the data.
- Precise snow effects for typical snowfalls, since heavy snow is concentrated in a few days.

## 9. Limitations

- Weather is measured at one station (Logan) for the whole system; local conditions vary.
- Only gated subway stations are covered.
- Service disruptions, special events and school calendars are not modeled and appear as large residuals.
- Residuals are strongly autocorrelated; Newey–West intervals address this, but some seasonal structure remains unmodeled.
- The holiday terms were chosen after seeing test-set errors, so test-set performance is slightly optimistic (Section 5).
- Station estimates are not independent and many are imprecise.
- The data cover two years, including two unusually large storms, so the snow estimates may not generalize to typical winters.

## 10. Next steps

1. Add service disruptions (shutdown and slow-zone dates) and major events as predictors; these explain several of the largest residuals.
2. Fit one pooled station-level model with station-specific rain effects and standard errors clustered by date, to stabilize the station estimates and account for shared weather.
3. Model holidays individually and add school-calendar terms to reduce the largest errors.
4. Test whether Green Line surface riders shift underground in bad weather, using stop-level ridership data.
5. Use hourly weather and the 30-minute entry counts to see whether rain during commute hours matters more than daily totals.

---

## Reproducing this supplement

See the README for setup. In brief: `02_models_and_figures.ipynb` reproduces every model result and figure here from the included `station_days.csv`; `01_prepare_data.ipynb` rebuilds that file from the raw MBTA download and NOAA weather; `03_station_map.ipynb` builds the map and the coordinates file used by the Shiny app.
