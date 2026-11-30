export type RiskBand =
  | 'URGENT'
  | 'HIGH'
  | 'MODERATE'
  | 'LOW'
  | 'NO_VALID_WARNING'
  | 'ALREADY_SURCHARGED';

export type ThresholdStatus =
  | 'WARNING_ACTIVE'
  | 'BELOW_THRESHOLD'
  | 'ALREADY_SURCHARGED';

export type NodeReliabilityStatus = 'NORMAL_EVALUATION' | 'ADVISORY_ONLY';

export type ScenarioPresetId = 'MANUAL' | 'LIGHT_RAIN' | 'MODERATE_RAIN' | 'HEAVY_RAIN';

export interface MLPredictRequest {
  node_id: number;
  scenario_label: string;
  reference_timestamp_utc?: string;
  timestep_minutes: number;
  rainfall_history_mm: number[];
  water_level_history_m: number[];
  outgoing_flow_history_lps: number[];
  incoming_flow_history_lps: number[] | null;
}

export interface MLPredictResponse {
  prediction_id: string;
  node_id: number;
  scenario_label: string;
  generated_at_utc: string;
  experimental_status: 'CONDITIONAL_EXPERIMENTAL_INTEGRATION';
  threshold_status: ThresholdStatus;
  warning_triggered: boolean;
  ttf_minutes: number | null;
  risk_band: RiskBand;
  advisory_classifier_score: number;
  classifier_threshold: number;
  prediction_horizon_minutes: number;
  model_version: string;
  classifier_config: string;
  regressor_config: string;
  temporal_persistence_k: number;
  node_reliability_status: NodeReliabilityStatus;
  node_reliability_note: string;
  disclaimer: string;
  limitations: string[];
}

export interface MLNodeMetadata {
  node_id: number;
  node_role: 'JUNCTION' | 'START_NODE';
  is_start_node: boolean;
  invert_elevation_m: number;
  surface_elevation_m: number;
  node_depth_m: number;
  reliability_status: NodeReliabilityStatus;
  reliability_note: string;
}

export interface MLNodeHydraulicProfile {
  water_level_history_m: number[];
  outgoing_flow_history_lps: number[];
  incoming_flow_history_lps: number[] | null;
}

export interface MLRainfallPreset {
  id: 'LIGHT_RAIN' | 'MODERATE_RAIN' | 'HEAVY_RAIN';
  label: string;
  source_event_id: string;
  source_partition: string;
  rationale: string;
  duration_minutes: number;
  timestep_minutes: number;
  unit: string;
  total_120m_mm: number;
  peak_intensity_mm_hr: number;
  rainfall_history_mm: number[];
  node_hydraulics: Record<number, MLNodeHydraulicProfile>;
}

export interface MLMetadataResponse {
  model_name: string;
  model_version: string;
  experimental_status: 'CONDITIONAL_EXPERIMENTAL_INTEGRATION';
  dataset: string;
  prediction_horizon_minutes: number;
  timestep_minutes: number;
  classifier_config: string;
  regressor_config: string;
  classifier_threshold: number;
  temporal_persistence_k: number;
  regression_clip_bounds_minutes: number[];
  supported_nodes: MLNodeMetadata[];
  rainfall_presets: MLRainfallPreset[];
  disclaimer: string;
  limitations: string[];
}

export interface MLPredictionHistoryEntry {
  id: string;
  scenario_label: string;
  node_id: number;
  node_reliability_status: NodeReliabilityStatus;
  ttf_minutes: number | null;
  risk_band: RiskBand;
  threshold_status: ThresholdStatus;
  advisory_classifier_score: number;
  generated_at_utc: string;
}
