####################### raw data processing #######################

library(tidyverse)
library(readxl)

###### target variable
target <- read_csv("data/raw/target/CEU9092161101.csv") |>
  transmute(date=observation_date, emp=CEU9092161101)

write_csv(target, "data/processed/target.csv")

######### target variable vintages
target_vint <- read_excel("data/raw/target/CEU9092161101_vintages.xlsx", sheet = 2) |>
  pivot_longer(-observation_date, names_to = "vintage", values_to = "emp") |>
  filter(!is.na(emp)) |>
  transmute(vintage = ymd(str_extract(vintage, "[0-9]{8}$")),
            date = as.Date(observation_date),
            emp) |>
  filter(date >= as.Date("2001-01-01")) |>
  group_by(vintage) |>
  mutate(origin = max(date)) |>
  group_by(origin) |>
  filter(vintage == min(vintage)) |>
  ungroup() |>
  select(origin, vintage, date, emp)

write_csv(target_vint, "data/processed/target_vintages.csv")

###### predictors/ features

######## state tax
tax <- read_csv("data/raw/tax/QTAXTOTALQTAXCAT3USNO.csv") |>
  arrange(date) |>
  transmute(date = date %m+% months(2),
            log_tax = log(value)) |>
  complete(date = seq(min(date), max(date), by = "month")) |>
  fill(log_tax)

write_csv(tax, "data/processed/tax.csv")


######## state tax vintages
tax_vint <- read_excel("data/raw/tax/QTAXTOTALQTAXCAT3USNO_vintages.xlsx", sheet = 2) |>
  pivot_longer(-observation_date, names_to = "vintage", values_to = "value") |>
  filter(!is.na(value)) |>
  transmute(vintage = ymd(str_extract(vintage, "[0-9]{8}$")),
            date = as.Date(observation_date),
            value) |>
  arrange(vintage, date) |>
  group_by(vintage) |>
  transmute(date = date %m+% months(2),
            log_tax = log(value)) |>
  complete(date = seq(min(date), max(date), by = "month")) |>
  fill(log_tax) |>
  ungroup()

write_csv(tax_vint, "data/processed/tax_vintages.csv")


######### nih funding
nih <- read_csv("data/raw/nih/nih_highered_monthly.csv") |>
  arrange(month) |>
  transmute(date = month,
            log_nih_12m = log(as.numeric(stats::filter(nih_awards_musd, rep(1,12), sides=1))))

write_csv(nih, "data/processed/nih.csv")


######### jolts
jolts <- read_csv("data/raw/jolts/jolts_state_local_education.csv") |>
  filter(ratelevel == "R",
         element %in% c("JO","HI","QU","LD")) |>
  transmute(date,
            name = paste0("jolts_", tolower(element)),
            value) |>
  pivot_wider(names_from = name,
              values_from = value)

write_csv(jolts, "data/processed/jolts.csv")


######### f-1 student visa issurance
f1 <- read_csv("data/raw/visa/f1_visas_monthly.csv") |>
  arrange(date) |>
  transmute(date,
            log_f1_12m = log(as.numeric(stats::filter(f1_issuances, rep(1,12), sides = 1))))

write_csv(f1, "data/processed/f1.csv")


######### unemployment rate
unemprate <- read_csv("data/raw/unemp/UNRATENSA.csv") |>
  transmute(date, unrate=value)

write_csv(unemprate, "data/processed/unemprate.csv")

######### unemployment rate vintages
unrate_vint <- read_excel("data/raw/unemp/UNRATENSA_vintages.xlsx", sheet = 2) |>
  pivot_longer(-observation_date, names_to = "vintage", values_to = "unrate") |>
  filter(!is.na(unrate)) |>
  transmute(vintage = ymd(str_extract(vintage, "[0-9]{8}$")),
            date = as.Date(observation_date),
            unrate)

write_csv(unrate_vint, "data/processed/unrate_vintages.csv")


######### private higher ed employment
private <- read_csv("data/raw/private/CEU6561130001.csv") |>
  transmute(date, private=value)

write_csv(private, "data/processed/private.csv")


######### COVID dummy plotting to see the gap between actual and counterfactual employment
pre <- target |> filter(year(date) >= 2012, year(date) <= 2019)
fit <- lm(log(emp) ~ as.numeric(date) + factor(month(date)), data = pre)

target |>
  filter(year(date) >= 2018, year(date) <= 2024) |>
  mutate(no_covid = exp(predict(fit, newdata = pick(everything()))),
         gap = 100 * (emp / no_covid - 1)) |>
  ggplot(aes(date, gap)) +
  geom_hline(yintercept = 0, colour = "grey50") +
  geom_line() + geom_point(size = 1) +
  labs(x = NULL, y = "% vs. pre-COVID trend and seasonality",
       subtitle = "Counterfactual: log employment on trend + month, fitted 2012–2019")

######### COVID dummy (remote-campus period)
covid <- tibble(date = seq(as.Date("2000-01-01"), as.Date("2028-12-01"), by = "month")) |>
  mutate(covid = as.integer(date >= as.Date("2020-04-01") & date <= as.Date("2021-08-01")))

write_csv(covid, "data/processed/covid.csv")

######### fredmd

########## apply the McCracken-Ng transformation codes
md_raw <- read_csv("data/raw/fredmd/current.csv")

# the first row holds each series' transformation code
tcodes <- md_raw[1, -1] |>
  pivot_longer(everything(), names_to = "series", values_to = "tcode")

fredmd <- md_raw[-1, ] |>
  mutate(date = as.Date(sasdate, "%m/%d/%Y")) |>
  select(-sasdate) |>
  pivot_longer(-date, names_to = "series", values_to = "x") |>
  left_join(tcodes, by = "series") |>
  arrange(series, date) |>
  group_by(series) |>
  mutate(
    dx    = x - lag(x),
    dlogx = if_else(x > 0, log(x) - lag(log(x)), NA_real_),
    value = case_when(
      tcode == 1 ~ x,                                    # level
      tcode == 2 ~ dx,                                   # first difference
      tcode == 3 ~ dx - lag(dx),                         # second difference
      tcode == 4 ~ log(x),                               # log
      tcode == 5 ~ 100 * dlogx,                          # growth rate
      tcode == 6 ~ 100 * (dlogx - lag(dlogx)),           # change in growth rate
      tcode == 7 ~ (x / lag(x) - 1) - lag(x / lag(x) - 1)
    ),
    # outliers: more than 10 IQRs from the median -> NA (McCracken and Ng 2016)
    value = if_else(abs(value - median(value, na.rm = TRUE)) > 10 * IQR(value, na.rm = TRUE),
                    NA_real_, value)
  ) |>
  ungroup() |>
  filter(date >= as.Date("2000-01-01")) |>
  select(date, series, value) |>
  pivot_wider(names_from = series, values_from = value)

write_csv(fredmd, "data/processed/fredmd_transformed.csv")

########## fredmd_vintages - apply the McCracken-Ng transformation codes

vfiles <- list.files("data/raw/fredmd", pattern = "^[0-9]{4}-[0-9]{2}.*\\.csv$")

fredmd_vint <- list()

for (f in vfiles) {
  md_raw <- read_csv(file.path("data/raw/fredmd", f), show_col_types = FALSE)

  tcodes <- md_raw[1, -1] |>
    pivot_longer(everything(), names_to = "series", values_to = "tcode")

  fredmd_vint[[f]] <- md_raw[-1, ] |>
    mutate(date = as.Date(sasdate, "%m/%d/%Y")) |>
    select(-sasdate) |>
    pivot_longer(-date, names_to = "series", values_to = "x") |>
    left_join(tcodes, by = "series") |>
    arrange(series, date) |>
    group_by(series) |>
    mutate(
      dx    = x - lag(x),
      dlogx = if_else(x > 0, log(x) - lag(log(x)), NA_real_),
      value = case_when(
        tcode == 1 ~ x,
        tcode == 2 ~ dx,
        tcode == 3 ~ dx - lag(dx),
        tcode == 4 ~ log(x),
        tcode == 5 ~ 100 * dlogx,
        tcode == 6 ~ 100 * (dlogx - lag(dlogx)),
        tcode == 7 ~ (x / lag(x) - 1) - lag(x / lag(x) - 1)
      ),
      value = if_else(abs(value - median(value, na.rm = TRUE)) > 10 * IQR(value, na.rm = TRUE),
                      NA_real_, value)
    ) |>
    ungroup() |>
    filter(date >= as.Date("2000-01-01"), !is.na(value)) |>
    transmute(vintage = substr(f, 1, 7), date, series, value)

  message(f)
}

fredmd_vint <- bind_rows(fredmd_vint)

write_csv(fredmd_vint, "data/processed/fredmd_vintages.csv.gz")
