# Forecasting Employment at U.S. State-Government Education Institutions

EC 522 Forecasting Project, University of Oregon, Fall 2026.

This repository forecasts monthly employment at state-government educational institutions in the United States (BLS CES series CEU9092161101, thousands of jobs, not seasonally adjusted) one month and twelve months ahead. It compares a seasonal random walk, a seasonal ARIMA model, an autoregressive distributed lag (ARDL) model with university-related predictors, and a factor-augmented AR model with FRED-MD factors, using time-series cross-validation.

The final report is `ec522_project_writeup.pdf`.

## How to reproduce the results

1.  Clone the repository and open it as an RStudio project (or set the working directory to the repository folder). All paths in the code are relative to this folder.

2.  Install the R packages listed below.

3.  Render the report:

    ```         
    quarto render ec522_project_writeup.qmd
    ```

    or open `ec522_project_writeup.qmd` in RStudio and click **Render**. The report runs `ec522_project_scripts.R`, which reads the files in `data/processed/` and produces every number, table and figure in the report.

No step downloads data from the internet; everything is read from the files saved in `data/`.

### Optional: rebuild the processed data from the raw files

The processed files in `data/processed/` are included, so this step is not needed to reproduce the report. To rebuild them from the raw files in `data/raw/`, run `ec522_project_data.R` first, then render the report as above.

### Run time and cached results

Two cross-validation steps re-select an ARIMA model at every forecast origin and take about 10 minutes each. Their results are saved in `results/`:

- `results/cv_uni.rds`: SNAIVE and ARIMA cross-validation (main evaluation)
- `results/cv_rt.rds`: SNAIVE and ARIMA cross-validation with real-time data (robustness check)

If these files exist, the script reads them instead of re-running the cross-validation. Delete them to recompute everything from scratch.

## Repository structure

```         
.
├── README.md
├── ec522_project_writeup.qmd     # report source (Quarto)
├── ec522_project_writeup.pdf     # rendered report
├── ec522_project_data.R          # processing: data/raw -> data/processed
├── ec522_project_scripts.R       # all analysis: EDA, models, TS-CV, final forecast
├── data/
│   ├── raw/                      # raw data files, as downloaded
│   │   ├── target/               # CEU9092161101 (FRED) and its ALFRED vintages
│   │   ├── private/              # private-college employment, CEU6561130001
│   │   ├── jolts/                # JOLTS, state and local government education
│   │   ├── nih/                  # NIH awards to higher education, monthly totals
│   │   ├── tax/                  # Census QTAX state tax revenue and ALFRED vintages
│   │   ├── unemp/                # unemployment rate (UNRATENSA) and ALFRED vintages
│   │   ├── visa/                 # F-1 visa issuances (State Department)
│   │   └── fredmd/               # FRED-MD monthly vintages
│   └── processed/                # cleaned and transformed data used by the analysis
└── results/                      # cached cross-validation results (.rds)
```

## Data sources

| Series | Source |
|:-----------------------------------|:-----------------------------------|
| Target: all employees, state government educational services (CEU9092161101) | BLS CES via FRED; archived vintages from ALFRED |
| Private-college employment (CEU6561130001) | BLS CES |
| JOLTS openings, hires, quits and layoffs rates, state and local government education | BLS JOLTS |
| NIH awards to higher-education institutions | NIH ExPORTER project files, aggregated to monthly totals |
| State tax revenue (QTAXTOTALQTAXCAT3USNO) | Census QTAX via FRED; archived vintages from ALFRED |
| Unemployment rate, not seasonally adjusted (UNRATENSA) | BLS via FRED; archived vintages from ALFRED |
| F-1 student-visa issuances | U.S. State Department monthly visa statistics |
| FRED-MD monthly macroeconomic database | McCracken and Ng, Federal Reserve Bank of St. Louis |

All data were downloaded before November 29, 2026; the sample ends in October 2026. The November 2026 first release used for the out-of-sample check in the report (2,785.2 thousand, BLS Employment Situation, released December 4, 2026) is entered directly in `ec522_project_scripts.R`, with its source noted in a comment.
