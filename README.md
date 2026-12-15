# Rain, Snow and the T: how weather shapes MBTA subway ridership

Senior Data Science Capstone, Fall 2026 · Tiffany Lin

## Question

After accounting for the calendar and ridership growth, how much does weather change daily entries at MBTA gated stations (October 2024 to September 2026), and which stations lose the most riders in bad weather?

## Main findings

- **Rain:** each inch of rain on a weekday is associated with about 21,300 fewer system-wide entries (95% CI 12,000 to 30,600), roughly 7% of a typical 299,000-entry weekday.
- **Snow:** about 8,300 fewer entries per inch that day (95% CI 2,600 to 14,000) and 7,700 fewer per inch the day after (4,500 to 10,900).
- **Stations:** a typical station has about 10% fewer entries per inch of rain; 35 of 71 stations have 95% intervals entirely below zero.
- **Models:** linear regression (test R² 0.75) and a random forest (0.74) predict about equally well and both beat the baseline; a depth-3 decision tree is weaker (0.56). On a later time period, linear regression does best.

These are associations, not causal effects. Day of week, holidays and long-run growth explain far more of the variation than weather does. The full account, including diagnostics and limitations, is in **[SUPPLEMENT.md](SUPPLEMENT.md)**.

## What's here

| File or folder | Contents |
|---|---|
| [`SUPPLEMENT.md`](SUPPLEMENT.md) | Full write-up: question, data organization, scatterplot matrices, models, error analysis, diagnostics, spatial analysis, conclusions, limitations |
| `poster/Capstone_Poster_Tiffany_Lin.pdf` | The poster |
| `01_prepare_data.ipynb` | Raw MBTA counts → `station_days.csv`, with NOAA weather joined |
| `02_models_and_figures.ipynb` | Day-level dataset, scatterplot-matrix data, baseline, linear regression, decision tree and random forest, diagnostics, station estimates and all figures |
| `03_station_map.ipynb` | Station coordinates and the interactive map (`station_map.html`) |
| `shiny_app/` | Shiny app (R) for exploring each station's weather sensitivity |
| `station_days.csv` | Analytic dataset: 51,106 station-days, 17 columns |
| `showmydata_export.csv` | The eight variables used in the scatterplot matrices (730 days) |
| `station_weather_sensitivity.csv` | Each station's estimated % change per inch of rain and snow, with 95% CIs |
| `station_weather_sensitivity_geo.csv` | The same, with station coordinates |
| `station_map.html` | Interactive station map (open in a browser) |
| `figures/` | Every figure on the poster and in the supplement, including both ShowMyData matrices |

## Data

| Source | What it provides | How it is obtained |
|---|---|---|
| [MBTA Gated Station Entries](https://mbta-massdot.opendata.arcgis.com/datasets/mbta-gated-station-entries), MBTA Open Data Portal | Fare-gate entries per station, line and 30-minute window | Manual download (Download → CSV), about 180 MB |
| NOAA NCEI Daily Summaries, Boston Logan (station USW00014739) | Daily high temperature, precipitation and snowfall | Downloaded in code from the NCEI Access Data Service |
| MBTA V3 API | Station coordinates | Downloaded in code |

The raw MBTA file is not in this repository because it exceeds GitHub's 100 MB file limit. The portal keeps a rolling two-year window, so a new download will cover later dates than this analysis; `station_days.csv` preserves the exact data used.

**Individuals:** 730 service days for the models (system-wide entries summed across stations); station-days (one station on one date) for the station analysis.

## How to reproduce

**Python notebooks** (Python 3.10 or later; Google Colab works without installing anything):

1. Install packages: `pip install -r requirements.txt`
2. *Optional, to rebuild the data from scratch:* download `MBTA_Gated_Station_Entries.csv` (link above), put it in this folder, and run `01_prepare_data.ipynb`. It aggregates the raw counts to station-days, adds calendar variables, downloads NOAA weather and saves `station_days.csv`.
3. Run `02_models_and_figures.ipynb`. It uses the included `station_days.csv`, so step 2 can be skipped, and reproduces every model result and figure (saved to `figures/`).
4. Run `03_station_map.ipynb` for station coordinates and `station_map.html`. It needs internet access for the MBTA API.

**Shiny app** (R):

```r
install.packages(c("shiny", "leaflet", "dplyr", "ggplot2", "readr", "scales"))
shiny::runApp("shiny_app")
```

Or open `shiny_app/app.R` in RStudio and click "Run App". The app's data files are in `shiny_app/data/` (copies of `station_weather_sensitivity_geo.csv` and a daily file derived from `station_days.csv`).

**Scatterplot matrices (ShowMyData):** made in ShowMyData's *Correlation: Multiple Measures* app.

- Pearson (original scale) dashboard: [link](https://showmydata.shinyapps.io/multiplecorrelations/?color1=purple&color2=haash47E342&options=dotvisibility&dotsize=17&jitter_perc=35&dotopacity=50&cats=2&maxtintcorr=0.5&digits=2&stattextsize=1&lw=25&smoothness=80&cushion=10&variablenamesize=1&ticklabelsize=30&plotsize=100&dottype=16&upper=data&lower=stats&fit=both&filetype=png&spearman=FALSE&poly=FALSE&tint=TRUE&tint2=TRUE&setmaxtintcorr=FALSE&showp=FALSE&equateaxes=FALSE&datalink=https://goosheet/d/1wyPqKxqmLg7vLF6dIWPfy_MgF_tXr7r0sk4qbhK-1yE/edit?gid=319640088#gid=319640088)
- Spearman (percentile ranks) dashboard: [link](https://showmydata.shinyapps.io/multiplecorrelations/?color1=purple&color2=haash47E342&options=perc&dotsize=17&jitter_perc=35&dotopacity=50&cats=2&maxtintcorr=0.5&digits=2&stattextsize=1&lw=25&smoothness=80&cushion=10&variablenamesize=1&ticklabelsize=30&plotsize=100&dottype=16&upper=data&lower=stats&fit=both&filetype=png&spearman=TRUE&poly=FALSE&tint=TRUE&tint2=TRUE&setmaxtintcorr=FALSE&showp=FALSE&equateaxes=FALSE&datalink=https://goosheet/d/1wyPqKxqmLg7vLF6dIWPfy_MgF_tXr7r0sk4qbhK-1yE/edit?gid=319640088#gid=319640088)
- Data used for both: [showmydata_export.csv](showmydata_export.csv) (730 days, 8 variables), also as a [Google Sheet](https://docs.google.com/spreadsheets/d/1wyPqKxqmLg7vLF6dIWPfy_MgF_tXr7r0sk4qbhK-1yE/edit?usp=sharing)

Settings: colored by strength of correlation, statistics in the lower panels, straight lines and splines (smoothness 80), filled points with jitter.

## Methods in brief

- **Outcome:** system-wide gated entries per day, in thousands.
- **Predictors (same 14 in every model):** Saturday, Sunday, Monday, Friday, federal holiday, Christmas-to-New-Year week, weekday next to a holiday, summer, December, high temperature, precipitation, snowfall, previous-day snowfall, years since October 2024. The linear model adds a weekend × precipitation interaction.
- **Validation:** 80/20 random split of days (seed 42), plus a time-based check (train through May 7, 2026; test May 8 to September 30, 2026). Metrics: MAE, C-index, RMSE and R², with bootstrap 95% intervals over test days.
- **Uncertainty:** regression coefficients use Newey–West standard errors (7 lags; results are unchanged at 14 or 28 lags), which allow for correlation between nearby days. Station estimates come from a separate regression of log daily entries for each station, with the same controls and Newey–West intervals.

## Limitations

- Weather comes from a single station (Logan) for the whole system.
- Gated stations only: no commuter rail, buses or Green Line surface stops.
- Service disruptions and special events are not modeled.
- All stations share each day's weather, so the station estimates are not independent.
- The holiday-season predictors were added after seeing test-set errors, so test performance is slightly optimistic (see the supplement).
