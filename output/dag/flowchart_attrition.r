library(DiagrammeR)
library(DiagrammeRsvg)
library(dplyr)
library(janitor)
library(lubridate)
library(readr)
library(rsvg)

orders <- read_csv("data/olist_orders_dataset.csv", show_col_types = FALSE) %>%
  clean_names()
order_items <- read_csv("data/olist_order_items_dataset.csv", show_col_types = FALSE) %>%
  clean_names()
delivery_panel <- read_csv(
  "00-final-output/df_clean_analysis.csv",
  show_col_types = FALSE
)

delivered_orders <- orders %>%
  filter(order_status == "delivered")

valid_positive <- delivered_orders %>%
  filter(
    !is.na(order_purchase_timestamp),
    !is.na(order_delivered_customer_date)
  ) %>%
  mutate(
    purchase_ts = ymd_hms(order_purchase_timestamp, quiet = TRUE),
    delivered_ts = ymd_hms(order_delivered_customer_date, quiet = TRUE),
    lead_time_days = as.numeric(difftime(delivered_ts, purchase_ts, units = "days"))
  ) %>%
  filter(!is.na(lead_time_days), lead_time_days > 0)

sellers_per_order <- order_items %>%
  distinct(order_id, seller_id) %>%
  count(order_id, name = "n_sellers")

single_seller <- valid_positive %>%
  inner_join(sellers_per_order, by = "order_id") %>%
  filter(n_sellers == 1)

n_raw <- nrow(orders)
n_delivered <- nrow(delivered_orders)
n_valid_positive <- nrow(valid_positive)
n_single_seller <- nrow(single_seller)
n_final <- nrow(delivery_panel)

n_not_delivered <- n_raw - n_delivered
n_invalid_lead <- n_delivered - n_valid_positive
n_multi_seller <- n_valid_positive - n_single_seller
n_final_freeze_drop <- n_single_seller - n_final

p_not_delivered <- 100 * n_not_delivered / n_raw
p_invalid_lead <- 100 * n_invalid_lead / n_delivered
p_multi_seller <- 100 * n_multi_seller / n_valid_positive
p_final_freeze <- 100 * n_final_freeze_drop / n_single_seller

flowchart <- grViz(sprintf("
digraph delivery_sample_flow {

  graph [rankdir=TB, fontname='Arial', fontsize=12, splines=ortho, nodesep=0.45, ranksep=0.80]
  node  [shape=box, style='rounded,filled', fontname='Arial', fontsize=10, margin='0.18,0.12']
  edge  [fontname='Arial', fontsize=9, color='#475569', arrowsize=0.8]

  raw [label='Start: raw marketplace orders\\nn = %s',
       shape=oval, fillcolor='#dbeafe', color='#1d4ed8']

  d_status [label='Status == delivered?',
            shape=diamond, fillcolor='#fff2cc', color='#d6b656']

  ex_status [label='Exclude: not delivered\\nn = %s (%.1f%%)',
             fillcolor='#fee2e2', color='#b91c1c']

  keep_status [label='Retained delivered orders\\nn = %s',
               fillcolor='#e0f2fe', color='#0369a1']

  d_lead [label='Lead time usable and > 0?',
          shape=diamond, fillcolor='#fff2cc', color='#d6b656']

  ex_lead [label='Exclude: missing or non-positive lead time\\nn = %s (%.1f%%)',
           fillcolor='#fee2e2', color='#b91c1c']

  keep_lead [label='Retained valid lead-time orders\\nn = %s',
             fillcolor='#ecfccb', color='#4d7c0f']

  d_seller [label='Exactly one seller per order?',
            shape=diamond, fillcolor='#fff2cc', color='#d6b656']

  ex_multi [label='Exclude: multi-seller orders\\nn = %s (%.1f%%)',
            fillcolor='#fee2e2', color='#b91c1c']

  keep_seller [label='Retained single-seller orders\\nn = %s',
               fillcolor='#fef3c7', color='#b45309']

  d_freeze [label='Pass final modelling freeze?\\nfeature-complete shipment + product fields',
            shape=diamond, fillcolor='#fff2cc', color='#d6b656']

  ex_freeze [label='Exclude: residual rows failing final modelling freeze\\nn = %s (%.1f%%)',
             fillcolor='#fee2e2', color='#b91c1c']

  final [label='Retained final delivery panel\\nn = %s\\n2,932 sellers | 27 destination states',
         shape=oval, fillcolor='#bbf7d0', color='#15803d']

  raw -> d_status
  d_status -> keep_status [label='Yes']
  d_status -> ex_status [label='No']

  keep_status -> d_lead
  d_lead -> keep_lead [label='Yes']
  d_lead -> ex_lead [label='No']

  keep_lead -> d_seller
  d_seller -> keep_seller [label='Yes']
  d_seller -> ex_multi [label='No']

  keep_seller -> d_freeze
  d_freeze -> final [label='Yes']
  d_freeze -> ex_freeze [label='No']
}
", format(n_raw, big.mark = ","),
   format(n_not_delivered, big.mark = ","), p_not_delivered,
   format(n_delivered, big.mark = ","),
   format(n_invalid_lead, big.mark = ","), p_invalid_lead,
   format(n_valid_positive, big.mark = ","),
   format(n_multi_seller, big.mark = ","), p_multi_seller,
   format(n_single_seller, big.mark = ","),
   format(n_final_freeze_drop, big.mark = ","), p_final_freeze,
   format(n_final, big.mark = ",")))

flowchart_svg <- export_svg(flowchart)

rsvg_png(
  charToRaw(flowchart_svg),
  file = "00-final-output/flow-charts/fig_x9_sample_attrition_flow.png",
  width = 3200,
  height = 2200
)

rsvg_pdf(
  charToRaw(flowchart_svg),
  file = "00-final-output/flow-charts/fig_x9_sample_attrition_flow.pdf",
  width = 13,
  height = 8.8
)

message("Saved flowchart to 00-final-output/flow-charts/fig_x9_sample_attrition_flow.{png,pdf}")
