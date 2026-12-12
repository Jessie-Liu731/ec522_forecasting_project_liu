# ####################### raw data processing #######################
# 
# library(tidyverse)
# library(readxl)
# 
# ###### target variable
# target <- read_csv("data/raw/target/CEU9092161101.csv") |>
#   transmute(date=observation_date, emp=CEU9092161101)
# 
# write_csv(target, "data/processed/target.csv")
# 
# ######### target variable vintages
# target_vint <- read_excel("data/raw/target/CEU9092161101_vintages.xlsx", sheet = 2) |>
#   pivot_longer(-observation_date, names_to = "vintage", values_to = "emp") |>
#   filter(!is.na(emp)) |>
#   transmute(vintage = ymd(str_extract(vintage, "[0-9]{8}$")),
#             date = as.Date(observation_date),
#             emp) |>
#   filter(date >= as.Date("2001-01-01")) |>
#   group_by(vintage) |>
#   mutate(origin = max(date)) |>
#   group_by(origin) |>
#   filter(vintage == min(vintage)) |>
#   ungroup() |>
#   select(origin, vintage, date, emp)
# 
# write_csv(target_vint, "data/processed/target_vintages.csv")
# 
# ###### predictors/ features
# 
# ######## state tax
# tax <- read_csv("data/raw/tax/QTAXTOTALQTAXCAT3USNO.csv") |>
#   arrange(date) |>
#   transmute(date = date %m+% months(2),
#             log_tax = log(value)) |>
#   complete(date = seq(min(date), max(date), by = "month")) |>
#   fill(log_tax)
# 
# write_csv(tax, "data/processed/tax.csv")
# 
# 
# ######## state tax vintages
# tax_vint <- read_excel("data/raw/tax/QTAXTOTALQTAXCAT3USNO_vintages.xlsx", sheet = 2) |>
#   pivot_longer(-observation_date, names_to = "vintage", values_to = "value") |>
#   filter(!is.na(value)) |>
#   transmute(vintage = ymd(str_extract(vintage, "[0-9]{8}$")),
#             date = as.Date(observation_date),
#             value) |>
#   arrange(vintage, date) |>
#   group_by(vintage) |>
#   transmute(date = date %m+% months(2),
#             log_tax = log(value)) |>
#   complete(date = seq(min(date), max(date), by = "month")) |>
#   fill(log_tax) |>
#   ungroup()
# 
# write_csv(tax_vint, "data/processed/tax_vintages.csv")
# 
# 
# ######### nih funding
# nih <- read_csv("data/raw/nih/nih_highered_monthly.csv") |>
#   arrange(month) |>
#   transmute(date = month,
#             log_nih_12m = log(as.numeric(stats::filter(nih_awards_musd, rep(1,12), sides=1))))
# 
# write_csv(nih, "data/processed/nih.csv")
# 
# 
# ######### jolts
# jolts <- read_csv("data/raw/jolts/jolts_state_local_education.csv") |>
#   filter(ratelevel == "R",
#          element %in% c("JO","HI","QU","LD")) |>
#   transmute(date,
#             name = paste0("jolts_", tolower(element)),
#             value) |>
#   pivot_wider(names_from = name,
#               values_from = value)
# 
# write_csv(jolts, "data/processed/jolts.csv")
# 
# 
# ######### f-1 student visa issurance
# f1 <- read_csv("data/raw/visa/f1_visas_monthly.csv") |>
#   arrange(date) |>
#   transmute(date,
#             log_f1_12m = log(as.numeric(stats::filter(f1_issuances, rep(1,12), sides = 1))))
# 
# write_csv(f1, "data/processed/f1.csv")
# 
# 
# ######### unemployment rate
# unemprate <- read_csv("data/raw/unemp/UNRATENSA.csv") |>
#   transmute(date, unrate=value)
# 
# write_csv(unemprate, "data/processed/unemprate.csv")
# 
# ######### unemployment rate vintages
# unrate_vint <- read_excel("data/raw/unemp/UNRATENSA_vintages.xlsx", sheet = 2) |>
#   pivot_longer(-observation_date, names_to = "vintage", values_to = "unrate") |>
#   filter(!is.na(unrate)) |>
#   transmute(vintage = ymd(str_extract(vintage, "[0-9]{8}$")),
#             date = as.Date(observation_date),
#             unrate)
# 
# write_csv(unrate_vint, "data/processed/unrate_vintages.csv")
# 
# 
# ######### private higher ed employment
# private <- read_csv("data/raw/private/CEU6561130001.csv") |>
#   transmute(date, private=value)
# 
# write_csv(private, "data/processed/private.csv")
# 
# 
# ######### COVID dummy plotting to see the gap between actual and counterfactual employment
# pre <- target |> filter(year(date) >= 2012, year(date) <= 2019)
# fit <- lm(log(emp) ~ as.numeric(date) + factor(month(date)), data = pre)
# 
# target |>
#   filter(year(date) >= 2018, year(date) <= 2024) |>
#   mutate(no_covid = exp(predict(fit, newdata = pick(everything()))),
#          gap = 100 * (emp / no_covid - 1)) |>
#   ggplot(aes(date, gap)) +
#   geom_hline(yintercept = 0, colour = "grey50") +
#   geom_line() + geom_point(size = 1) +
#   labs(x = NULL, y = "% vs. pre-COVID trend and seasonality",
#        subtitle = "Counterfactual: log employment on trend + month, fitted 2012–2019")
# 
# ######### COVID dummy (remote-campus period)
# covid <- tibble(date = seq(as.Date("2000-01-01"), as.Date("2028-12-01"), by = "month")) |>
#   mutate(covid = as.integer(date >= as.Date("2020-04-01") & date <= as.Date("2021-08-01")))
# 
# write_csv(covid, "data/processed/covid.csv")
# 
# ######### fredmd
# 
# ########## apply the McCracken-Ng transformation codes
# md_raw <- read_csv("data/raw/fredmd/current.csv")
# 
# # the first row holds each series' transformation code
# tcodes <- md_raw[1, -1] |>
#   pivot_longer(everything(), names_to = "series", values_to = "tcode")
# 
# fredmd <- md_raw[-1, ] |>
#   mutate(date = as.Date(sasdate, "%m/%d/%Y")) |>
#   select(-sasdate) |>
#   pivot_longer(-date, names_to = "series", values_to = "x") |>
#   left_join(tcodes, by = "series") |>
#   arrange(series, date) |>
#   group_by(series) |>
#   mutate(
#     dx    = x - lag(x),
#     dlogx = if_else(x > 0, log(x) - lag(log(x)), NA_real_),
#     value = case_when(
#       tcode == 1 ~ x,                                    # level
#       tcode == 2 ~ dx,                                   # first difference
#       tcode == 3 ~ dx - lag(dx),                         # second difference
#       tcode == 4 ~ log(x),                               # log
#       tcode == 5 ~ 100 * dlogx,                          # growth rate
#       tcode == 6 ~ 100 * (dlogx - lag(dlogx)),           # change in growth rate
#       tcode == 7 ~ (x / lag(x) - 1) - lag(x / lag(x) - 1)
#     ),
#     # outliers: more than 10 IQRs from the median -> NA (McCracken and Ng 2016)
#     value = if_else(abs(value - median(value, na.rm = TRUE)) > 10 * IQR(value, na.rm = TRUE),
#                     NA_real_, value)
#   ) |>
#   ungroup() |>
#   filter(date >= as.Date("2000-01-01")) |>
#   select(date, series, value) |>
#   pivot_wider(names_from = series, values_from = value)
# 
# write_csv(fredmd, "data/processed/fredmd_transformed.csv")
# 
# ########## fredmd_vintages - apply the McCracken-Ng transformation codes
# 
# vfiles <- list.files("data/raw/fredmd", pattern = "^[0-9]{4}-[0-9]{2}.*\\.csv$")
# 
# fredmd_vint <- list()
# 
# for (f in vfiles) {
#   md_raw <- read_csv(file.path("data/raw/fredmd", f), show_col_types = FALSE)
# 
#   tcodes <- md_raw[1, -1] |>
#     pivot_longer(everything(), names_to = "series", values_to = "tcode")
# 
#   fredmd_vint[[f]] <- md_raw[-1, ] |>
#     mutate(date = as.Date(sasdate, "%m/%d/%Y")) |>
#     select(-sasdate) |>
#     pivot_longer(-date, names_to = "series", values_to = "x") |>
#     left_join(tcodes, by = "series") |>
#     arrange(series, date) |>
#     group_by(series) |>
#     mutate(
#       dx    = x - lag(x),
#       dlogx = if_else(x > 0, log(x) - lag(log(x)), NA_real_),
#       value = case_when(
#         tcode == 1 ~ x,
#         tcode == 2 ~ dx,
#         tcode == 3 ~ dx - lag(dx),
#         tcode == 4 ~ log(x),
#         tcode == 5 ~ 100 * dlogx,
#         tcode == 6 ~ 100 * (dlogx - lag(dlogx)),
#         tcode == 7 ~ (x / lag(x) - 1) - lag(x / lag(x) - 1)
#       ),
#       value = if_else(abs(value - median(value, na.rm = TRUE)) > 10 * IQR(value, na.rm = TRUE),
#                       NA_real_, value)
#     ) |>
#     ungroup() |>
#     filter(date >= as.Date("2000-01-01"), !is.na(value)) |>
#     transmute(vintage = substr(f, 1, 7), date, series, value)
# 
#   message(f)
# }
# 
# fredmd_vint <- bind_rows(fredmd_vint)
# 
# write_csv(fredmd_vint, "data/processed/fredmd_vintages.csv.gz")


################ data exploration and visualization ###############

library(tidyverse)
library(fpp3)
library(knitr)
library(forecast)


### read in data for target variable

target <- read_csv("data/processed/target.csv")  

emp <- target |>
  mutate(Month = yearmonth(date)) |>
  as_tsibble(index = Month) |>
  filter(year(Month) >= 2001)

### time plot
time_plot <- emp |>
  autoplot(emp) +
  labs(title = "State-government education employment (NSA)",
       x = NULL, y = "Thousands of jobs")
time_plot

### seasonal plot and subseries plot 
seasonal_plot <- emp |>
  gg_season(log(emp)) +
  labs(title = "Season plot", 
       x = NULL, 
       y = "log(thousands of jobs)")
seasonal_plot

subseries_plot <- emp |>
  gg_subseries(log(emp)) +
  labs(title = "Subseries plot", 
       x = NULL, 
       y = "log(thousands of jobs)")
subseries_plot

### decomposition

decomposition <-  emp |>
  model(x13 = X_13ARIMA_SEATS(emp)) |>
  components() |>
  autoplot() +
  labs(title = "X-13ARIMA-SEATS decomposition", x = NULL)
decomposition


### ACF

acf_log <- emp |>
  ACF(log(emp), lag_max = 36) |>
  autoplot() +
  labs(title = "ACF of log employment")
acf_log


emp <- emp |> mutate(yoy = difference(log(emp), 12))

acf_yoy <- emp |>
  ACF(yoy, lag_max = 36) |>
  autoplot() +
  labs(title = "ACF of year-over-year growth of log employment")
acf_yoy


################## model construction ######################

### read in dataset for predictors

covid   <- read_csv("data/processed/covid.csv")     
private <- read_csv("data/processed/private.csv")  
jolts   <- read_csv("data/processed/jolts.csv")    
nih     <- read_csv("data/processed/nih.csv")      
tax     <- read_csv("data/processed/tax.csv")     
unrate  <- read_csv("data/processed/unemprate.csv")  
fredmd_v <- read_csv("data/processed/fredmd_vintages.csv.gz",
                     col_types = cols(vintage = "c"))


### fill in unemployment rate in Oct 2025 due to federal shutdown

unrate <- unrate |>
  complete(date = seq(min(date), max(date), by = "month")) |>
  mutate(unrate = if_else(is.na(unrate), (lag(unrate) + lead(unrate)) / 2, unrate))


### create principle components from FRED-MD

fm <- fredmd_v |>
  filter(vintage == max(vintage), date >= as.Date("2001-01-01")) |>
  select(date, series, value) |>
  pivot_wider(names_from = series, values_from = value) |>
  arrange(date)
fm <- fm[, colMeans(is.na(fm)) < 0.1]
ncol(fm) - 1                                  

std_fill <- function(Z) {                   
  X <- scale(Z)
  X[is.na(X)] <- 0
  X
}

pc <- fm |> select(-date) |> std_fill() |> prcomp()
summary(pc)$importance[, 1:5]             

factors <- tibble(date = fm$date,
                  F1 = pc$x[, 1], F2 = pc$x[, 2], F3 = pc$x[, 3])


### create a tsibble with all varaibles

data <- target |>
  left_join(covid,   by = "date") |>
  left_join(private, by = "date") |>
  left_join(jolts,   by = "date") |>
  left_join(nih,     by = "date") |>
  left_join(tax,     by = "date") |>
  left_join(unrate,  by = "date") |>
  left_join(factors, by = "date") |>
  mutate(Month = yearmonth(date)) |>
  as_tsibble(index = Month)


### seasonal differences to remove trend and seasonality for ARIMA and ARDL model

data <- data |>
  mutate(y         = difference(log(emp), 12),
         private_g = difference(log(private), 12),
         hire_d    = difference(jolts_hi, 12),
         open_d    = difference(jolts_jo, 12),
         quit_d    = difference(jolts_qu, 12),
         layoff_d  = difference(jolts_ld, 12),
         nih_g     = difference(log_nih_12m, 12),
         tax_g     = difference(log_tax, 12),
         unrate_d  = difference(unrate, 12))


### publication lags

pub_lags <- data |>
  as_tibble() |>
  summarise(across(c(emp, unrate, private, jolts_hi, F1, log_nih_12m, log_tax),
                   ~ max(Month[!is.na(.x)]))) |>
  pivot_longer(everything(), names_to = "series", values_to = "last_month") |>
  mutate(pub_lag = as.numeric(last_month[series == "emp"]) - as.numeric(last_month))
pub_lags


### lag the predictors for ARDL model

lag0 <- c("y", "unrate_d")
lag1 <- c("private_g", "hire_d", "open_d", "quit_d", "layoff_d", "F1", "F2", "F3")
lag4 <- c("nih_g", "tax_g")

data <- data |>
  mutate(across(all_of(lag0), ~ lag(.x, 1),  .names = "{.col}_h1"),
         across(all_of(lag1), ~ lag(.x, 2),  .names = "{.col}_h1"),
         across(all_of(lag4), ~ lag(.x, 5),  .names = "{.col}_h1"),
         across(all_of(lag0), ~ lag(.x, 12), .names = "{.col}_h12"),
         across(all_of(lag1), ~ lag(.x, 13), .names = "{.col}_h12"),
         across(all_of(lag4), ~ lag(.x, 16), .names = "{.col}_h12"))


### estimate models using full sample

full <- data |> filter(year(Month) >= 2002)

fit_uni <- full |>
  model(
    snaive = SNAIVE(log(emp)),
    arima  = ARIMA(log(emp))
  )

fit_dir <- full |>
  model(
    ardl_h1  = TSLM(y ~ y_h1 + private_g_h1 + hire_d_h1 + open_d_h1 + quit_d_h1 +
                      layoff_d_h1 + nih_g_h1 + tax_g_h1 + unrate_d_h1 + covid),
    ardl_h12 = TSLM(y ~ y_h12 + private_g_h12 + hire_d_h12 + open_d_h12 + quit_d_h12 +
                      layoff_d_h12 + nih_g_h12 + tax_g_h12 + unrate_d_h12 + covid),
    
    fa_h1  = TSLM(y ~ y_h1 + F1_h1 + F2_h1 + F3_h1 + covid),
    fa_h12 = TSLM(y ~ y_h12 + F1_h12 + F2_h12 + F3_h12 + covid)
  )

### check estimates

fit_uni |> select(arima)    |> report()
fit_dir |> select(ardl_h1)  |> report()
fit_dir |> select(ardl_h12) |> report()
fit_dir |> select(fa_h1)    |> report()
fit_dir |> select(fa_h12)   |> report()

glance(fit_dir) |> select(.model, adj_r_squared, AICc)


################## TS-CV evaluation ######################

### define the evaluation period

eval_start <- yearmonth("2021 Sep")

### SNAIVE and ARIMA: stretched tsibble with 1-month step and 12-month initial training period

init <- which(full$Month == eval_start) - 12

if (file.exists("results/cv_uni.rds")) {
  cv_uni <- readRDS("results/cv_uni.rds")
} else {
  cv_uni <- full |>
    select(Month, emp) |>
    stretch_tsibble(.init = init, .step = 1) |>
    filter(.id < max(.id)) |>
    model(snaive = SNAIVE(log(emp)),
          arima  = ARIMA(log(emp))) |>
    forecast(h = 12) |>
    group_by(.id, .model) |> mutate(h = row_number()) |> ungroup() |>
    as_fable(response = "emp", distribution = emp)
  saveRDS(cv_uni, "results/cv_uni.rds")
}

uni_fc <- cv_uni |>
  as_tibble() |>
  filter(h %in% c(1, 12), Month >= eval_start, Month <= max(full$Month)) |>
  transmute(Month, h, model = .model, fc = .mean,
            lo80 = quantile(emp, 0.10),  hi80 = quantile(emp, 0.90),
            lo95 = quantile(emp, 0.025), hi95 = quantile(emp, 0.975))

### ARDL and FA-AR: loop over origins with lm()

f_ardl <- list(
  h1  = y ~ y_h1 + private_g_h1 + hire_d_h1 + open_d_h1 + quit_d_h1 +
    layoff_d_h1 + nih_g_h1 + tax_g_h1 + unrate_d_h1 + covid,
  h12 = y ~ y_h12 + private_g_h12 + hire_d_h12 + open_d_h12 + quit_d_h12 +
    layoff_d_h12 + nih_g_h12 + tax_g_h12 + unrate_d_h12 + covid)

f_fa <- list(
  h1  = y ~ y_h1 + F1_h1 + F2_h1 + F3_h1 + covid,
  h12 = y ~ y_h12 + F1_h12 + F2_h12 + F3_h12 + covid)

d <- as_tibble(full)
Z <- fm |> select(-date) |> as.matrix()
origins <- which(d$Month == eval_start - 12):(nrow(d) - 1)

dir_fc <- NULL
for (t0 in origins) {
  
  # factors with FRED-MD data through the month before the origin
  keep <- fm$date < d$date[t0]
  pc_T <- prcomp(std_fill(Z[keep, ]))$x[, 1:3]
  F_T  <- tibble(date = fm$date[keep], F1 = pc_T[, 1], F2 = pc_T[, 2], F3 = pc_T[, 3])
  
  d_T <- d |>
    select(-starts_with("F")) |>
    left_join(F_T, by = "date") |>
    mutate(across(c(F1, F2, F3), ~ lag(.x, 2),  .names = "{.col}_h1"),
           across(c(F1, F2, F3), ~ lag(.x, 13), .names = "{.col}_h12"))
  
  for (h in c(1, 12)) {
    tgt <- t0 + h
    if (tgt > nrow(d) || d$Month[tgt] < eval_start) next
    
    for (m in c("ardl", "fa")) {
      fml   <- if (m == "ardl") f_ardl[[paste0("h", h)]] else f_fa[[paste0("h", h)]]
      fit_m <- lm(fml, data = d_T[1:t0, ])
      y_hat <- predict(fit_m, d_T[tgt, ])
      s     <- sigma(fit_m)
      base  <- d$emp[tgt - 12]            # same month last year, known at t0
      
      dir_fc <- bind_rows(dir_fc, tibble(
        Month = d$Month[tgt], h = h, model = m,
        fc   = base * exp(y_hat),
        lo80 = base * exp(y_hat - 1.28 * s), hi80 = base * exp(y_hat + 1.28 * s),
        lo95 = base * exp(y_hat - 1.96 * s), hi95 = base * exp(y_hat + 1.96 * s)))
    }
  }
}

### forecasts and errors

cv <- bind_rows(uni_fc, dir_fc) |>
  left_join(d |> select(Month, actual = emp), by = "Month") |>
  mutate(e = actual - fc)

cv |> count(h, model)

### RMSE and MAE

cv |>
  group_by(h, model) |>
  summarise(RMSE = sqrt(mean(e^2)), MAE = mean(abs(e)), .groups = "drop") |>
  arrange(h, RMSE) |>
  kable(digits = 1)

### DM-test

errs <- cv |>
  select(Month, h, model, e) |>
  pivot_wider(names_from = model, values_from = e)

dm <- NULL
for (hh in c(1, 12)) {
  eh <- errs |> filter(h == hh)
  for (m in c("arima", "ardl", "fa")) {
    test <- dm.test(eh[[m]], eh$snaive, h = hh, power = 2,
                              varestimator = "bartlett")
    dm <- bind_rows(dm, tibble(h = hh, model = m,
                               DM = test$statistic, p_value = test$p.value))
  }
}
dm |> kable(digits = 3)


### plot forecast errors

cv |>
  mutate(h = paste0("h = ", h)) |>
  ggplot(aes(x = Month, y = e, colour = model)) +
  geom_line() +
  geom_hline(yintercept = 0, linetype = "dashed") +
  facet_wrap(~ h, ncol = 1) +
  labs(title = "Forecast errors over the evaluation period",
       x = NULL, y = "Actual minus forecast (thousands of jobs)")

# RMSE by calendar year, to back up the figure
cv |>
  mutate(year = year(Month)) |>
  group_by(h, model, year) |>
  summarise(RMSE = sqrt(mean(e^2)), .groups = "drop") |>
  pivot_wider(names_from = year, values_from = RMSE) |>
  kable(digits = 1)


# evaluation of interval forecasts

cv |>
  group_by(h, model) |>
  summarise(coverage_80 = mean(actual >= lo80 & actual <= hi80),
            coverage_95 = mean(actual >= lo95 & actual <= hi95),
            .groups = "drop") |>
  kable(digits = 2)


# forecast combination

errs |> filter(h == 1)  |> select(arima, ardl, fa) |> cor()
errs |> filter(h == 12) |> select(arima, ardl, fa) |> cor()

errs <- errs |> mutate(combo = (arima + ardl + fa) / 3)

errs |>
  group_by(h) |>
  summarise(across(c(snaive, arima, ardl, fa, combo), ~ sqrt(mean(.x^2)))) |>
  kable(digits = 1)                       # RMSE, including the combination

for (hh in c(1, 12)) {
  eh <- errs |> filter(h == hh)
  print(dm.test(eh$combo, eh$snaive, h = hh, power = 2,
                          varestimator = "bartlett")$p.value)   # combo vs benchmark
  print(dm.test(eh$combo, eh$arima, h = hh, power = 2,
                          varestimator = "bartlett")$p.value)   # combo vs ARIMA
}


################# TS-CV evaluation with vintages ######################


vint <- read_csv("data/processed/target_vintages.csv")   # origin, vintage, date, emp

rt_origins <- vint |>
  distinct(origin) |>
  filter(yearmonth(origin) >= eval_start - 12,
         yearmonth(origin) <  max(full$Month)) |>
  arrange(origin) |>
  pull(origin)
length(rt_origins)          # Oct 2025 is missing: no release during the shutdown


# forecasts from real-time vintages (origin = release date) using SNAIVE and ARIMA

if (file.exists("results/cv_rt.rds")) {
  cv_rt <- readRDS("results/cv_rt.rds")
} else {
  cv_rt <- NULL
  for (i in seq_along(rt_origins)) {
    train_o <- vint |>
      filter(origin == rt_origins[i]) |>
      transmute(Month = yearmonth(date), emp) |>
      filter(year(Month) >= 2002) |>
      as_tsibble(index = Month)
    
    fc_o <- train_o |>
      model(snaive = SNAIVE(log(emp)),
            arima  = ARIMA(log(emp))) |>
      forecast(h = 12) |>
      group_by(.model) |> mutate(h = row_number()) |> ungroup() |>
      as_tibble() |>
      filter(h %in% c(1, 12)) |>
      transmute(Month, h, model = .model, fc = .mean,
                lo80 = quantile(emp, 0.10), hi80 = quantile(emp, 0.90))
    
    cv_rt <- bind_rows(cv_rt, fc_o)
  }
  saveRDS(cv_rt, "results/cv_rt.rds")
}


# actual values: latest and first release

first_release <- vint |>
  filter(date == origin) |>
  transmute(Month = yearmonth(date), first = emp)

cv_rt <- cv_rt |>
  filter(Month >= eval_start, Month <= max(full$Month)) |>
  left_join(d |> select(Month, latest = emp), by = "Month") |>
  left_join(first_release, by = "Month") |>
  mutate(e_latest = latest - fc, e_first = first - fc)

cv_rt |> count(h, model)


# accuracy: real-time vs. latest

cv_rt |>
  group_by(h, model) |>
  summarise(RMSE_vs_latest = sqrt(mean(e_latest^2, na.rm = TRUE)),
            RMSE_vs_first  = sqrt(mean(e_first^2,  na.rm = TRUE)),
            MAE_vs_latest  = mean(abs(e_latest), na.rm = TRUE),
            coverage_80    = mean(latest >= lo80 & latest <= hi80, na.rm = TRUE),
            .groups = "drop") |>
  left_join(cv |> filter(model %in% c("snaive", "arima")) |>
              group_by(h, model) |>
              summarise(RMSE_main = sqrt(mean(e^2)), .groups = "drop"),
            by = c("h", "model")) |>
  kable(digits = 2)



# DM-test: ARIMA vs. SNAIVE

errs_rt <- cv_rt |>
  select(Month, h, model, e_latest) |>
  pivot_wider(names_from = model, values_from = e_latest) |>
  filter(!is.na(arima), !is.na(snaive))

for (hh in c(1, 12)) {
  eh <- errs_rt |> filter(h == hh)
  print(dm.test(eh$arima, eh$snaive, h = hh, power = 2,
                          varestimator = "bartlett"))
}


# With and without the outlier period

cv_rt |>
  mutate(period = if_else(Month >= yearmonth("2023 Jan"),
                          "2023 on", "Sep 2021 - Dec 2022")) |>
  group_by(h, model, period) |>
  summarise(RMSE_vs_latest = sqrt(mean(e_latest^2, na.rm = TRUE)),
            RMSE_vs_first  = sqrt(mean(e_first^2,  na.rm = TRUE)),
            .groups = "drop") |>
  arrange(h, period, model) |>
  kable(digits = 1)

for (hh in c(1, 12)) {
  eh <- errs_rt |> filter(h == hh, Month >= yearmonth("2023 Jan"))
  print(dm.test(eh$arima, eh$snaive, h = hh, power = 2,
                          varestimator = "bartlett"))
}

# number of factors to use in the FA-AR model

summary(pc)$importance[, 1:6]        

fa_r <- NULL
for (r in 1:5) {
  g <- paste0("G", 1:r)
  for (t0 in origins) {
    keep <- fm$date < d$date[t0]
    pcs  <- prcomp(std_fill(Z[keep, ]))$x[, 1:r, drop = FALSE]
    colnames(pcs) <- g
    F_T  <- as_tibble(pcs) |> mutate(date = fm$date[keep])
    
    d_T <- d |>
      left_join(F_T, by = "date") |>
      mutate(across(all_of(g), ~ lag(.x, 2),  .names = "{.col}_h1"),
             across(all_of(g), ~ lag(.x, 13), .names = "{.col}_h12"))
    
    for (h in c(1, 12)) {
      tgt <- t0 + h
      if (tgt > nrow(d) || d$Month[tgt] < eval_start) next
      fml   <- reformulate(c(paste0("y_h", h), paste0(g, "_h", h), "covid"),
                           response = "y")
      fit_r <- lm(fml, data = d_T[1:t0, ])
      fc    <- d$emp[tgt - 12] * exp(predict(fit_r, d_T[tgt, ]))
      fa_r  <- bind_rows(fa_r, tibble(r = r, h = h, Month = d$Month[tgt],
                                      e = d$emp[tgt] - fc))
    }
  }
}

fa_r |>
  group_by(h, r) |>
  summarise(RMSE = sqrt(mean(e^2)), MAE = mean(abs(e)), .groups = "drop") |>
  pivot_wider(names_from = h, values_from = c(RMSE, MAE)) |>
  kable(digits = 1)


##################### final forecats #####################

### point and interval forecasts from ARIMA model using the full sample

fc_final <- fit_uni |>
  select(arima) |>
  forecast(h = 12)

final_tbl <- fc_final |>
  as_tibble() |>
  mutate(h = row_number()) |>
  transmute(Month, h, fc = .mean,
            lo80 = quantile(emp, 0.10),  hi80 = quantile(emp, 0.90),
            lo95 = quantile(emp, 0.025), hi95 = quantile(emp, 0.975))

final_tbl |> 
  kable(digits = 1)


### intervals from bootstrapping errors (h = 1 and h = 12)

cv_rmse <- cv |>
  filter(model == "arima") |>
  group_by(h) |>
  summarise(rmse = sqrt(mean(e^2)))
cv_rmse

final_tbl |>
  filter(h %in% c(1, 12)) |>
  left_join(cv_rmse, by = "h") |>
  transmute(Month, h, fc,
            cv_lo80 = fc - 1.28 * rmse, cv_hi80 = fc + 1.28 * rmse,
            cv_lo95 = fc - 1.96 * rmse, cv_hi95 = fc + 1.96 * rmse) |>
  kable(digits = 1)


### plot the final forecasts

fc_final |>
  autoplot(full |> filter(year(Month) >= 2019), level = c(80, 95)) +
  labs(title = "Forecast of state-government education employment (NSA)",
       subtitle = "Seasonal ARIMA, Nov 2026 - Oct 2027",
       x = NULL, y = "Thousands of jobs")


### a real out-of-sample check: the November 2026 data (not available at the time of the forecast analysis)

nov <- tibble(Month = yearmonth("2026 Nov"), emp = 2785.2)

final_tbl |>
  filter(h == 1) |>
  left_join(nov |> select(Month, actual = emp), by = "Month") |>
  transmute(Month, forecast = fc, actual, error = actual - fc,
            lo80, hi80, inside_80 = actual >= lo80 & actual <= hi80) |>
  kable(digits = 1)



####################### visuals in the report ######################

# Small summary tables used in the text
acc <- cv |>
  group_by(h, model) |>
  summarise(RMSE = sqrt(mean(e^2)), MAE = mean(abs(e)), .groups = "drop")

cover <- cv |>
  group_by(h, model) |>
  summarise(cov80 = mean(actual >= lo80 & actual <= hi80),
            cov95 = mean(actual >= lo95 & actual <= hi95), .groups = "drop")

# pick one number out of a table: pick(acc, 1, "arima", "RMSE")
pick <- function(tbl, hh, mm, col) tbl[[col]][tbl$h == hh & tbl$model == mm]
r1  <- function(x) format(round(x, 1), nsmall = 1, big.mark = ",")
pct <- function(x) paste0(round(100 * x), "%")

arima_order <- gsub("[<>]", "", format(fit_uni$arima))
last_actual <- full |> filter(Month == max(Month)) |> pull(emp)
last_month  <- format(max(full$Month), "%B %Y")
n_test      <- sum(full$Month >= eval_start)

# Final forecast: model interval at h = 1, CV-RMSE interval at h = 12
rmse12 <- cv_rmse$rmse[cv_rmse$h == 12]
final_report <- final_tbl |>
  filter(h %in% c(1, 12)) |>
  mutate(lo80 = if_else(h == 12, fc - 1.28 * rmse12, lo80),
         hi80 = if_else(h == 12, fc + 1.28 * rmse12, hi80),
         lo95 = if_else(h == 12, fc - 1.96 * rmse12, lo95),
         hi95 = if_else(h == 12, fc + 1.96 * rmse12, hi95))
f1  <- final_report |> filter(h == 1)
f12 <- final_report |> filter(h == 12)
yoy <- function(x) paste0(ifelse(x >= last_actual, "+", ""),
                          round(100 * (x / last_actual - 1), 1), "%")

# Real-time robustness check (Part E)
rt_acc <- cv_rt |>
  group_by(h, model) |>
  summarise(RMSE_latest = sqrt(mean(e_latest^2, na.rm = TRUE)),
            RMSE_first  = sqrt(mean(e_first^2,  na.rm = TRUE)),
            MAE_latest  = mean(abs(e_latest), na.rm = TRUE),
            cov80       = mean(latest >= lo80 & latest <= hi80, na.rm = TRUE),
            .groups = "drop") |>
  left_join(acc |> select(h, model, RMSE_main = RMSE), by = c("h", "model"))

rt_period <- cv_rt |>
  mutate(period = if_else(Month >= yearmonth("2023 Jan"),
                          "2023 on", "Sep 2021 - Dec 2022")) |>
  group_by(h, model, period) |>
  summarise(RMSE_latest = sqrt(mean(e_latest^2, na.rm = TRUE)),
            RMSE_first  = sqrt(mean(e_first^2,  na.rm = TRUE)),
            .groups = "drop")

dm_rt <- function(hh, from = yearmonth("2021 Sep")) {
  eh <- errs_rt |> filter(h == hh, Month >= from)
  forecast::dm.test(eh$arima, eh$snaive, h = hh, power = 2,
                    varestimator = "bartlett")$p.value
}
p_rt1  <- dm_rt(1);  p_rt12  <- dm_rt(12)
p_post1 <- dm_rt(1, yearmonth("2023 Jan"))
p_post12 <- dm_rt(12, yearmonth("2023 Jan"))

rp <- function(hh, mm, per, col)
  rt_period[[col]][rt_period$h == hh & rt_period$model == mm & rt_period$period == per]
ra <- function(hh, mm, col) rt_acc[[col]][rt_acc$h == hh & rt_acc$model == mm]

max_rev_2022 <- first_release |>
  filter(year(Month) == 2022) |>
  left_join(d |> select(Month, latest = emp), by = "Month") |>
  summarise(max(first - latest)) |>
  pull()

big12 <- cv_rt |>
  filter(h == 12, model == "arima", Month >= yearmonth("2021 Sep"),
         Month <= yearmonth("2021 Dec")) |>
  pull(e_latest)
fp <- function(p) ifelse(p < 0.001, "< 0.001", paste("=", round(p, 2)))









