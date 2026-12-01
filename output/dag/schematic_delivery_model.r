draw_delivery_schematic <- function(file, width, height, device = c("png", "pdf")) {
  device <- match.arg(device)

  if (device == "png") {
    png(file, width = width, height = height, res = 220, bg = "white")
  } else {
    pdf(file, width = width, height = height, bg = "white", useDingbats = FALSE)
  }

  on.exit(dev.off(), add = TRUE)

  par(mar = c(0, 0, 0, 0), xpd = NA, family = "sans")
  plot.new()
  plot.window(xlim = c(0, 1), ylim = c(-0.12, 1))

  draw_box <- function(x, y, w, h, fill, border, text, cex = 0.92, lty = 1) {
    rect(x - w / 2, y - h / 2, x + w / 2, y + h / 2,
         col = fill, border = border, lwd = 1.5, lty = lty)
    text(x, y, labels = text, cex = cex)
  }

  draw_arrow <- function(x0, y0, x1, y1, col = "#475569", lty = 1, lwd = 1.4) {
    arrows(x0, y0, x1, y1, length = 0.08, angle = 18, code = 2,
           col = col, lty = lty, lwd = lwd)
  }

  draw_ellipse <- function(x, y, rx, ry, fill, border) {
    theta <- seq(0, 2 * pi, length.out = 200)
    polygon(x + rx * cos(theta), y + ry * sin(theta),
            col = fill, border = border, lwd = 1.5)
  }

  left_x <- 0.22
  outcome_x <- 0.66
  note_x <- 0.81

  draw_box(left_x, 0.88, 0.26, 0.10, "#dbeafe", "#2563eb",
           "Calendar + product-mix block (M3)\nyear, season, weekday, macro category")
  draw_box(left_x, 0.72, 0.22, 0.09, "#fef3c7", "#b45309",
           "Seller random intercept\npartial pooling across 2,932 sellers")
  draw_box(left_x, 0.56, 0.20, 0.09, "#fef3c7", "#b45309",
           "Customer-state random intercept\n27 destination states")
  draw_box(left_x, 0.40, 0.24, 0.09, "#dbeafe", "#2563eb",
           "Routing block (M1, M5)\nis_same_state, same-region contrasts")
  draw_box(left_x, 0.25, 0.24, 0.09, "#dbeafe", "#2563eb",
           "Shipment-profile block (M2, M8)\nweight, volume, freight, value, items")
  draw_box(left_x, 0.11, 0.26, 0.09, "#dbeafe", "#2563eb",
           "Shipment-regime block (M4-M7)\nprecluster main effects + descriptive interactions")
  draw_box(left_x, -0.03, 0.24, 0.09, "#dcfce7", "#15803d",
           "Weather block (M6-M8)\nheavy20, IWS bins, temperature\nseller-city purchase-date weather")

  draw_ellipse(outcome_x, 0.41, 0.13, 0.08, "#0f766e", "#115e59")
  text(outcome_x, 0.41, "Outcome\nlog(delivery lead time)", col = "white", cex = 1.0)

  draw_box(note_x, 0.13, 0.30, 0.15, "#f8fafc", "#64748b",
           "Interpretation guide\nM0-M5: structural variance decomposition\nM6: preferred weather-association model\nM7-M8: descriptive heterogeneity only",
           cex = 0.88)

  for (y in c(0.88, 0.72, 0.56, 0.40, 0.25, 0.11, -0.03)) {
    draw_arrow(left_x + 0.13, y, outcome_x - 0.13, 0.41,
               col = if (y == -0.03) "#15803d" else "#475569")
  }

  draw_arrow(left_x + 0.12, 0.25, note_x - 0.15, 0.17, lty = 2, col = "#64748b")
  draw_arrow(left_x + 0.13, 0.11, note_x - 0.15, 0.13, lty = 2, col = "#64748b")
  draw_arrow(left_x + 0.12, -0.03, note_x - 0.15, 0.09, lty = 2, col = "#64748b")
}

draw_delivery_schematic(
  "00-final-output/flow-charts/fig_x5_multilevel_delivery_structure.png",
  width = 3200,
  height = 1800,
  device = "png"
)

draw_delivery_schematic(
  "00-final-output/flow-charts/fig_x5_multilevel_delivery_structure.pdf",
  width = 14,
  height = 7.5,
  device = "pdf"
)

message("Saved delivery schematic to 00-final-output/flow-charts/fig_x5_multilevel_delivery_structure.{png,pdf}")
