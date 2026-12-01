# Re-estimates the demand result from the committed panel and tests how easily it changes.
# Writes output/readme_*.csv, which hold the figures in the README. No other data is needed.
#
#   Rscript check_thesis.R
suppressMessages({library(data.table); library(fixest)})
setFixest_notes(FALSE); setFixest_nthreads(1); options(width = 180)
p <- fread("output/city_day_weather_clino_panel_2017.csv")
p[, order_date := as.Date(order_date)]
setorder(p, cd_geocod, order_date)
p[, `:=`(lp = log(population_2017), temp_sq = temp_c^2, city = cd_geocod, day = order_date, month = month(order_date))]
out <- function(x, n) {fwrite(x, paste0("output/readme_", n, ".csv")); cat("\n==", n, "\n"); print(x)}

# orders per city and day, compared with the same city on other days and with other cities on the same day
fit <- function(rhs, d = p, fe = "city + day", v = ~city + day) fepois(as.formula(paste("orders ~", rhs, "+ temp_c + temp_sq |", fe)), d, offset = ~lp, vcov = v)
row <- function(m, label, term = "heavy20") {
  k <- coeftable(m); i <- match(term, rownames(k)); b <- k[i, 1]; s <- k[i, 2]
  data.table(check = label, pct = 100 * (exp(b) - 1), low = 100 * (exp(b - 1.96 * s) - 1), high = 100 * (exp(b + 1.96 * s) - 1), p = k[i, 4], city_days = nobs(m))
}

heavy_orders <- p[heavy20 == 1, sum(orders)]
base <- fit("heavy20")
b <- row(base, "Main estimate")
out(data.table(cities = uniqueN(p$city), city_days = nrow(p), orders = sum(p$orders), days_without_orders = mean(p$orders == 0), heavy_days = sum(p$heavy20), orders_on_heavy_days = heavy_orders,
               orders_lost_if_causal = heavy_orders / (1 + b$pct / 100) - heavy_orders, cities_without_past_rain = p[, first(mean_annual_precip_mm), by = city][, sum(V1 == 0)]), "sample")

top2 <- p[, .(o = sum(orders)), by = city][order(-o)][1:2]
cat("two largest cities hold", sum(top2$o) / sum(p$orders), "of orders\n")
bf <- as.Date("2017-11-24")
checks <- rbind(b, row(fit("heavy20", p[month != 11]), "Without November"), row(fit("heavy20", p[abs(as.numeric(day - bf)) > 3]), "Without Black Friday week"),
                row(fit("heavy20", p[!city %in% top2$city]), "Without the two largest cities"))
for (t in c(15, 20, 25, 30, 40)) {p[, x := as.integer(precip_mm >= t)]; checks <- rbind(checks, row(fit("x"), paste0("Rain of ", t, " mm or more"), "x"))}
for (r in c("Southeast", "South", "Northeast", "Center-West", "North")) checks <- rbind(checks, row(fit("heavy20", p[macro_region == r]), r))
for (v in list(~city, ~day, ~state, ~state + day)) checks <- rbind(checks, row(summary(base, vcov = v), paste("Uncertainty by", paste(all.vars(v), collapse = " and "))))
out(checks, "checks")

# wet spells
p[, spell := factor(iws3_25_bin, levels = c("0", "1", "2-3", "4-7", ">=8"))]
w <- fit("heavy20 + spell")
out(rbindlist(lapply(c("1", "2-3", "4-7", ">=8"), function(s) cbind(row(w, paste("Wet spell of", s, "days"), paste0("spell", s)), orders = p[spell == s, sum(orders)]))), "wet_spells")

# the days before and after the first heavy-rain day
p[, start := as.integer(heavy20 == 1 & shift(heavy20, 1, fill = 0) == 0), by = city]
for (k in 1:7) p[, paste0(c("before", "after"), k) := .(shift(start, -k, fill = 0), shift(start, k, fill = 0)), by = city]
terms <- c(paste0("before", 7:1), "start", paste0("after", 1:7))
e <- fit(paste(terms, collapse = " + "))
ev <- rbindlist(lapply(terms, function(t) row(e, t, t)))[, day := c(-7:7)][]
out(ev, "event_days")
wt <- wald(e, "^before[1-7]$", print = FALSE)
cum <- c("start", paste0("after", 1:7)); cs <- sum(coef(e)[cum]); se <- sqrt(sum(vcov(e)[cum, cum]))
out(data.table(test = c("Days before are all zero (p)", "Rain day plus 7 days after, total % (estimate)", "low", "high", "p"),
               value = c(wt$p, 100 * (exp(cs) - 1), 100 * (exp(cs - 1.96 * se) - 1), 100 * (exp(cs + 1.96 * se) - 1), 2 * pnorm(-abs(cs / se)))), "event_tests")

# adaptation: do rainy cities lose fewer orders? with and without the cities whose rain history is missing
p[, past := as.numeric(scale(mean_annual_precip_mm))]
p[, past_rain := mean_annual_precip_mm]
zero <- p[, first(mean_annual_precip_mm), by = city][V1 == 0, city]
a1 <- fepois(orders ~ heavy20 + heavy20:z_mean_annual_precip + temp_c + temp_sq | city + day, p, offset = ~lp, vcov = ~city + day)
q <- p[!city %in% zero]; q[, zz := (mean_annual_precip_mm - mean(unique(q[, .(city, mean_annual_precip_mm)])$mean_annual_precip_mm)) / sd(unique(q[, .(city, mean_annual_precip_mm)])$mean_annual_precip_mm)]
a2 <- fepois(orders ~ heavy20 + heavy20:zz + temp_c + temp_sq | city + day, q, offset = ~lp, vcov = ~city + day)
ad <- function(m, l) {k <- coeftable(m); i <- grep(":", rownames(k)); data.table(sample = l, interaction = k[i, 1], se = k[i, 2], p = k[i, 4], cities = uniqueN((if (l == "All cities") p else q)$city))}
out(rbind(ad(a1, "All cities"), ad(a2, "Without cities with no rain history")), "adaptation")
out(rbind(row(base, "All 121 cities"), row(fit("heavy20", p[!city %in% zero]), "Without the 16 cities")), "zero_rain_effect")
