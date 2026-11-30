import { MLNodeMetadata, MLRainfallPreset } from '../../types/mlPrediction';

export const EXPERIMENTAL_DISCLAIMER_TEXT =
  'Experimental ML prediction based on synthetic drainage simulation data. This result is advisory only and is not a real-world flood warning.';

export const DEFAULT_LIMITATIONS: string[] = [
  'Trained on one synthetic drainage network (UrbanFloodBench Model_01).',
  'Not validated on real-world drainage networks.',
  'Not validated on physical DRAIN-X hardware.',
  'Not approved for safety-critical decisions.',
  'Not connected to automatic pump or actuator control.',
];

// Fallback node metadata matching UrbanFloodBench Model_01 static network
// (synchronized with backend/app/services/ml_static_nodes.py).
export const DEFAULT_SUPPORTED_NODES: MLNodeMetadata[] = [
  {
    node_id: 2,
    node_role: 'JUNCTION',
    is_start_node: false,
    invert_elevation_m: 90.7115,
    surface_elevation_m: 92.3818,
    node_depth_m: 1.6703,
    reliability_status: 'NORMAL_EVALUATION',
    reliability_note: 'Normal evaluation node in Phase 6 locked test.',
  },
  {
    node_id: 6,
    node_role: 'START_NODE',
    is_start_node: true,
    invert_elevation_m: 90.4076,
    surface_elevation_m: 91.2053,
    node_depth_m: 0.7977,
    reliability_status: 'ADVISORY_ONLY',
    reliability_note:
      'Advisory-only node: missed the single Phase 6 locked test crossing event at thr=0.30.',
  },
  {
    node_id: 9,
    node_role: 'START_NODE',
    is_start_node: true,
    invert_elevation_m: 90.8944,
    surface_elevation_m: 91.6473,
    node_depth_m: 0.7529,
    reliability_status: 'NORMAL_EVALUATION',
    reliability_note: 'Normal evaluation node in Phase 6 locked test.',
  },
  {
    node_id: 10,
    node_role: 'START_NODE',
    is_start_node: true,
    invert_elevation_m: 90.8313,
    surface_elevation_m: 91.6412,
    node_depth_m: 0.8099,
    reliability_status: 'NORMAL_EVALUATION',
    reliability_note: 'Normal evaluation node in Phase 6 locked test.',
  },
  {
    node_id: 11,
    node_role: 'JUNCTION',
    is_start_node: false,
    invert_elevation_m: 92.7607,
    surface_elevation_m: 93.6193,
    node_depth_m: 0.8586,
    reliability_status: 'NORMAL_EVALUATION',
    reliability_note: 'Normal evaluation node in Phase 6 locked test.',
  },
];

// Training-partition rainfall presets (never from validation or locked Phase 6 test).
export const DEFAULT_RAINFALL_PRESETS: MLRainfallPreset[] = [
  {
    id: 'LIGHT_RAIN',
    label: 'Light Rain',
    source_event_id: 'event_35',
    source_partition: 'train',
    rationale:
      'Representative ~20th percentile 120-min peak rainfall accumulation among 67 training events.',
    duration_minutes: 120,
    timestep_minutes: 5.0,
    unit: 'mm',
    total_120m_mm: 27.686,
    peak_intensity_mm_hr: 14.73,
    rainfall_history_mm: [
      1.0795, 1.0795, 1.0795, 1.0795, 1.0795, 1.0795,
      1.0795, 1.0795, 1.0795, 1.0795, 1.0795, 1.0795,
      1.2277, 1.2277, 1.2277, 1.2277, 1.2277, 1.2277,
      1.2277, 1.2277, 1.2277, 1.2277, 1.2277, 1.2277,
    ],
    node_hydraulics: {
      2: {
        water_level_history_m: [90.9553, 90.956, 90.9565, 90.9567, 90.9569, 90.957, 90.9571],
        outgoing_flow_history_lps: [238.4208, 239.3226, 239.8631, 240.2535, 240.6055, 240.9056, 241.1126],
        incoming_flow_history_lps: [238.5078, 239.4602, 240.0422, 240.4083, 240.6539, 240.8274, 240.9555],
      },
      6: {
        water_level_history_m: [90.2213, 90.2213, 90.2213, 90.2213, 90.2213, 90.2213, 90.2213],
        outgoing_flow_history_lps: [19.1221, 19.1576, 19.1781, 19.1814, 19.1696, 19.1529, 19.1416],
        incoming_flow_history_lps: null,
      },
      9: {
        water_level_history_m: [90.8448, 90.8457, 90.8463, 90.8463, 90.8459, 90.8455, 90.8453],
        outgoing_flow_history_lps: [56.8131, 57.4558, 57.983, 58.1501, 57.9624, 57.6267, 57.3441],
        incoming_flow_history_lps: null,
      },
      10: {
        water_level_history_m: [90.7397, 90.7411, 90.7412, 90.74, 90.7382, 90.7372, 90.7374],
        outgoing_flow_history_lps: [62.4612, 63.6583, 63.9407, 63.1368, 61.7642, 60.7174, 60.5837],
        incoming_flow_history_lps: null,
      },
      11: {
        water_level_history_m: [92.9365, 92.9372, 92.9376, 92.9378, 92.938, 92.9381, 92.9382],
        outgoing_flow_history_lps: [238.5078, 239.4602, 240.0422, 240.4083, 240.6539, 240.8274, 240.9555],
        incoming_flow_history_lps: [203.5485, 204.2842, 204.7289, 205.0125, 205.2071, 205.3484, 205.4556],
      },
    },
  },
  {
    id: 'MODERATE_RAIN',
    label: 'Moderate Rain',
    source_event_id: 'event_23',
    source_partition: 'train',
    rationale:
      'Representative ~50th percentile (median) 120-min peak rainfall accumulation among 67 training events.',
    duration_minutes: 120,
    timestep_minutes: 5.0,
    unit: 'mm',
    total_120m_mm: 44.958,
    peak_intensity_mm_hr: 38.61,
    rainfall_history_mm: [
      2.0743, 2.0743, 2.0743, 2.0743, 2.0743, 2.0743,
      1.1853, 1.1853, 1.1853, 1.1853, 1.1853, 1.1853,
      3.2173, 3.2173, 3.2173, 3.2173, 3.2173, 3.2173,
      1.016, 1.016, 1.016, 1.016, 1.016, 1.016,
    ],
    node_hydraulics: {
      2: {
        water_level_history_m: [91.9417, 91.727, 91.0676, 90.9933, 90.9662, 90.9504, 90.9401],
        outgoing_flow_history_lps: [494.7702, 485.6108, 395.6692, 294.2394, 254.7578, 231.9957, 217.6634],
        incoming_flow_history_lps: [496.9432, 477.0353, 375.3488, 291.2713, 253.1735, 231.0629, 217.0106],
      },
      6: {
        water_level_history_m: [90.271, 90.2391, 90.2272, 90.222, 90.2192, 90.2175, 90.2165],
        outgoing_flow_history_lps: [47.9619, 28.5712, 22.4047, 19.6414, 18.1801, 17.279, 16.7578],
        incoming_flow_history_lps: null,
      },
      9: {
        water_level_history_m: [91.4271, 91.1971, 90.9336, 90.8886, 90.8636, 90.8505, 90.8416],
        outgoing_flow_history_lps: [188.8444, 170.8137, 125.6992, 90.3379, 70.8964, 61.1159, 54.9274],
        incoming_flow_history_lps: null,
      },
      10: {
        water_level_history_m: [91.4314, 91.1999, 90.8401, 90.7831, 90.7568, 90.7438, 90.7341],
        outgoing_flow_history_lps: [195.8677, 177.0846, 132.0536, 95.797, 75.7279, 65.8032, 58.7578],
        incoming_flow_history_lps: null,
      },
      11: {
        water_level_history_m: [93.1096, 93.0896, 93.0253, 92.9719, 92.9466, 92.9314, 92.9217],
        outgoing_flow_history_lps: [496.9432, 477.0353, 375.3488, 291.2713, 253.1735, 231.0629, 217.0106],
        incoming_flow_history_lps: [395.6363, 381.0405, 302.5726, 239.4537, 210.8625, 194.9837, 184.3329],
      },
    },
  },
  {
    id: 'HEAVY_RAIN',
    label: 'Heavy Rain',
    source_event_id: 'event_59',
    source_partition: 'train',
    rationale:
      'Representative ~88th percentile 120-min peak rainfall accumulation among 67 training events.',
    duration_minutes: 120,
    timestep_minutes: 5.0,
    unit: 'mm',
    total_120m_mm: 76.708,
    peak_intensity_mm_hr: 69.09,
    rainfall_history_mm: [
      3.048, 3.048, 3.048, 1.6933, 1.6933, 1.6933,
      4.1487, 4.1487, 4.1487, 5.7573, 5.7573, 5.7573,
      2.3707, 2.3707, 2.3707, 2.794, 2.794, 2.794,
      2.794, 2.794, 2.794, 2.9633, 2.9633, 2.9633,
    ],
    node_hydraulics: {
      2: {
        water_level_history_m: [92.2094, 92.0066, 91.8991, 91.8351, 91.8107, 91.8229, 91.8387],
        outgoing_flow_history_lps: [526.8963, 520.7748, 512.5131, 505.1157, 499.8382, 497.1069, 495.4939],
        incoming_flow_history_lps: [524.4824, 518.179, 511.1369, 504.3732, 499.7771, 497.2843, 495.6769],
      },
      6: {
        water_level_history_m: [90.2622, 90.261, 90.2607, 90.2606, 90.2631, 90.264, 90.2645],
        outgoing_flow_history_lps: [41.9485, 41.6388, 41.6186, 41.6477, 43.2535, 43.7872, 44.0575],
        incoming_flow_history_lps: null,
      },
      9: {
        water_level_history_m: [91.598, 91.3705, 91.277, 91.2338, 91.23, 91.2601, 91.2891],
        outgoing_flow_history_lps: [191.2658, 172.8511, 167.4145, 166.2866, 168.0622, 172.1235, 175.5934],
        incoming_flow_history_lps: null,
      },
      10: {
        water_level_history_m: [91.6023, 91.3749, 91.2813, 91.238, 91.2345, 91.2646, 91.2934],
        outgoing_flow_history_lps: [198.2913, 179.5842, 174.011, 172.8539, 174.7672, 178.8841, 182.3411],
        incoming_flow_history_lps: null,
      },
      11: {
        water_level_history_m: [93.1347, 93.1204, 93.1158, 93.1116, 93.109, 93.1076, 93.1067],
        outgoing_flow_history_lps: [524.4824, 518.179, 511.1369, 504.3732, 499.7771, 497.2843, 495.6769],
        incoming_flow_history_lps: [430.5107, 423.9287, 417.2529, 410.8329, 405.3206, 401.1407, 398.4779],
      },
    },
  },
];
