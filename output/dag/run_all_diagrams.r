
# ══════════════════════════════════════════════════════════════════
# MASTER SCRIPT: Generate All Thesis Diagrams
# ══════════════════════════════════════════════════════════════════
# Run this script to generate all 4 core diagrams at once
# File: run_all_diagrams.R
# ══════════════════════════════════════════════════════════════════

# ── 1. Check/install required packages ───────────────────────────
required_pkgs <- c("tidyverse", "dagitty", "ggdag", "DiagrammeR",
                   "DiagrammeRsvg", "rsvg")

for (pkg in required_pkgs) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    install.packages(pkg, repos = "https://cloud.r-project.org/")
    library(pkg, character.only = TRUE)
  }
}

# ── 2. Create output directory ────────────────────────────────────
dir.create("output/figures", recursive = TRUE, showWarnings = FALSE)
setwd("output/figures")

# ── 3. Run all diagram scripts ────────────────────────────────────
cat("\n📊 Generating Diagram 1: Causal DAG...\n")
source("../../dag_weather_demand.R")

cat("\n📊 Generating Diagram 2: Sample Attrition Flowchart...\n")
source("../../flowchart_attrition.R")

cat("\n📊 Generating Diagram 3: Delivery Model Schematic...\n")
source("../../schematic_delivery_model.R")

cat("\n📊 Generating Diagram 4: Assumptions Checklist...\n")
source("../../diagram_assumptions.R")

# ── 4. Summary ────────────────────────────────────────────────────
cat("\n✅ All diagrams generated successfully!\n")
cat("📁 Output location: output/figures/\n")
list.files(pattern = "\\.(png|pdf)$")
