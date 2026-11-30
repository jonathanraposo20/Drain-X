# Phase 3 — Automated Dataset Validation Report

| Check Name | Passed | Details |
|---|---|---|
| `no_duplicate_sample_ids` | PASS | Duplicate sample_id count=0 |
| `valid_classification_targets` | PASS | missing=0, values_subset_of_0_1=True |
| `valid_ttf_regression_targets` | PASS | pos_missing=0, pos_out_of_range=0, neg_nonnull=0 |
| `freeboard_and_pre_surcharge_only` | PASS | max_freeboard_diff=0.00e+00, surcharged_rows=0 |
| `fill_ratio_consistency` | PASS | max_fill_ratio_diff=0.00e+00 |
| `unit_conversion_rainfall_intensity` | PASS | max_rain_intensity_diff=0.00e+00 |
| `timestamp_monotonic_ordering` | PASS | out_of_order_groups=0 |
| `valid_node_ids_only` | PASS | observed=[2, 6, 9, 10, 11], allowed=[2, 6, 9, 10, 11] |
| `zero_event_overlap_across_partitions` | PASS | none |
| `no_future_leakage_sanity` | PASS | leaky_feature_names=[], causal_rain_monotonic=True |

## Missing Values in Usable Classification Dataset (Expected only for causal lookback warm-up)

| index | missing_count |
| --- | --- |
| wl_change_5m_m | 485 |
| wl_change_15m_m | 1455 |
| wl_change_30m_m | 2910 |
| wl_rate_15m_m_per_min | 1455 |
| wl_accel_15m_m_per_min2 | 2910 |
| rain_cum_15m_mm | 970 |
| rain_cum_30m_mm | 2425 |
| rain_cum_60m_mm | 5335 |
| rain_cum_120m_mm | 11155 |
| outgoing_flow_change_15m_lps | 1455 |
| outgoing_flow_change_30m_lps | 2910 |
| outgoing_flow_trend_15m_lps_per_min | 1455 |
| outgoing_flow_trend_30m_lps_per_min | 2910 |
| incoming_flow_change_15m_lps | 1455 |
| incoming_flow_change_30m_lps | 2910 |