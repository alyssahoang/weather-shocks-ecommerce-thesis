
# ══════════════════════════════════════════════════════════════════
# DIAGRAM 4: Identification Assumptions Checklist (ggplot2)
# ══════════════════════════════════════════════════════════════════
# Purpose: Visual summary of 5 key assumptions + validation tests
# File: diagram_assumptions.R
# ══════════════════════════════════════════════════════════════════

library(tidyverse)

# ── 1. Create assumptions data ────────────────────────────────────
assumptions_df <- tribble(
  ~assumption,                  ~short_name,         ~status,    ~validation_test,
  "Conditional Exchangeability", "Unconfoundedness",  "Plausible", "Pre-trend test (§4.3)\nHonestDiD (§8.1.4)",
  "Positivity (Common Support)", "Overlap",           "Satisfied", "All cities have variation\n(§4.1.1)",
  "Consistency",                 "Well-defined Trt",  "Satisfied", "Uniform weather source\n(Open-Meteo)",
  "No Interference (SUTVA)",     "No Spillovers",     "Plausible", "Geographic exclusion (§8.1.5)",
  "Limited Anticipation",        "No Pre-Treatment",  "Plausible", "Lead placebo (t=-3,-2,-1)\n(§4.3)"
) %>%
  mutate(
    assumption = fct_inorder(assumption),
    status_color = case_when(
      status == "Satisfied" ~ "#059669",
      status == "Plausible" ~ "#d97706",
      TRUE ~ "#dc2626"
    )
  )

# ── 2. Generate assumption flow diagram ───────────────────────────
p_assumptions <- ggplot(assumptions_df, aes(x = 1, y = fct_rev(assumption))) +
  # Background boxes
  geom_tile(aes(fill = status_color), alpha = 0.2, width = 0.9, height = 0.8) +

  # Assumption labels (left)
  geom_text(aes(label = assumption, x = 0.5),
            hjust = 1, fontface = "bold", size = 4, colour = "#0f172a") +

  # Short name (center)
  geom_text(aes(label = short_name, x = 1),
            hjust = 0.5, size = 3.5, colour = "#475569") +

  # Validation test (right)
  geom_text(aes(label = validation_test, x = 1.5),
            hjust = 0, size = 3, colour = "#64748b", lineheight = 0.9) +

  # Status badge
  geom_label(aes(label = status, x = 2, fill = status_color),
             colour = "white", fontface = "bold", size = 3,
             label.size = 0, label.padding = unit(0.3, "lines")) +

  scale_fill_identity() +
  scale_x_continuous(limits = c(0.3, 2.2), expand = c(0, 0)) +
  labs(
    title = "Causal Identification Assumptions — Demand Model (PPML)",
    subtitle = "All assumptions satisfied or plausible under stated validation tests",
    caption = "Green = Verified | Orange = Plausible | Red = Violated"
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 14, colour = "#0f172a", 
                              margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, colour = "#334155", margin = margin(b = 15)),
    plot.caption = element_text(size = 9, colour = "#64748b", hjust = 0,
                                margin = margin(t = 10)),
    plot.margin = margin(20, 20, 20, 20)
  )

# ── 3. Save ───────────────────────────────────────────────────────
ggsave("diagram_assumptions.png", p_assumptions, 
       width = 10, height = 5, dpi = 300, bg = "white")

ggsave("diagram_assumptions.pdf", p_assumptions,
       width = 10, height = 5, device = cairo_pdf)

print("✅ Assumptions diagram saved: diagram_assumptions.png / .pdf")
