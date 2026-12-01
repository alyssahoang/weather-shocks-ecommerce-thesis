
# ══════════════════════════════════════════════════════════════════
# DIAGRAM 1: Causal DAG — Weather → Demand (ggdag)
# ══════════════════════════════════════════════════════════════════
# Purpose: Show backdoor paths blocked by City FE + Date FE
# File: dag_weather_demand.R
# ══════════════════════════════════════════════════════════════════

library(tidyverse)
library(dagitty)
library(ggdag)

# ── 1. Define node coordinates ────────────────────────────────────
coords <- tribble(
  ~name,             ~x,   ~y,
  "Weather",          1,    2,
  "Delivery_Delay",   2,    2,
  "Demand",           3,    2,
  "City_FE",          2,  3.2,
  "Date_FE",          2,  0.8,
  "Temperature",      1,    1,
  "Platform_Growth",  3,  3.2,
  "Unobs_Shock",      3,    1
)

# ── 2. Build DAG structure ────────────────────────────────────────
dag <- dagify(
  # Main causal paths
  Demand         ~ Weather + Delivery_Delay + City_FE + Date_FE + Platform_Growth + Unobs_Shock,
  Delivery_Delay ~ Weather + City_FE,

  # Confounding paths (backdoor)
  Weather        ~ City_FE + Date_FE + Temperature,
  Platform_Growth ~ City_FE + Date_FE,

  # DAG metadata
  coords   = coords,
  exposure = "Weather",
  outcome  = "Demand",

  # Node labels (for display)
  labels = list(
    Weather         = "Weather\n(heavy20, IWS, HDS)",
    Delivery_Delay  = "Delivery\nFriction",
    Demand          = "E-Commerce\nDemand (Y)",
    City_FE         = "City FE\n(infrastructure,\nincome, adoption)",
    Date_FE         = "Date FE\n(holidays,\nmacro shocks)",
    Temperature     = "Temperature\n(controlled)",
    Platform_Growth = "Platform\nGrowth",
    Unobs_Shock     = "Unobserved\nShock (ε)"
  )
)

# ── 3. Define color palette ───────────────────────────────────────
brand_colors <- c(
  exposure    = "#2563eb",  # Blue for treatment
  outcome     = "#0f766e",  # Teal for outcome
  adjusted    = "#94a3b8",  # Gray for controlled
  unadjusted  = "#be123c"   # Rose for uncontrolled
)

# ── 4. Generate plot ──────────────────────────────────────────────
p_dag <- ggdag_status(dag, 
                      use_labels = "label", 
                      text = FALSE,           # Don't show text inside nodes
                      node_size = 14) +
  theme_dag() +
  scale_color_manual(values = brand_colors) +
  labs(
    title    = "Causal DAG: Weather → E-Commerce Demand",
    subtitle = "City and Date FE block all backdoor paths; Temperature controlled directly",
    caption  = "Green = Treatment | Blue = Outcome | Gray = Controlled | Red = Uncontrolled"
  ) +
  theme(
    plot.title    = element_text(face = "bold", size = 14, colour = "#0f172a"),
    plot.subtitle = element_text(size = 11, colour = "#334155"),
    legend.position = "none"  # Status encoded by color already
  )

# ── 5. Save outputs ───────────────────────────────────────────────
ggsave("dag_weather_demand.png", p_dag, width = 11, height = 6, dpi = 300)
ggsave("dag_weather_demand.pdf", p_dag, width = 11, height = 6, device = cairo_pdf)

print("✅ DAG saved: dag_weather_demand.png / .pdf")

# ── 6. Optional: Print adjustment sets ───────────────────────────
adj_sets <- adjustmentSets(dag, exposure = "Weather", outcome = "Demand")
print("Sufficient adjustment sets to identify causal effect:")
print(adj_sets)

# Expected output: { City_FE, Date_FE, Temperature }
