"""Verified static infrastructure attributes and training-derived rainfall presets for UrbanFloodBench Model_01.

All static node attributes are extracted directly from Model_01 StaticFiles + Nodes_1D.dbf
via ml.src.data_loader.load_static_network() and ml.src.feature_engineering._extract_static_node_features().
All rainfall presets are extracted from 24-step (120-min) windows of training-partition events ONLY.
"""

from __future__ import annotations

from typing import Any, Dict, List, Tuple

NORMAL_EVALUATION_NODES: Tuple[int, ...] = (2, 9, 10, 11)
ADVISORY_ONLY_NODES: Tuple[int, ...] = (6,)
SUPPORTED_NODE_IDS: Tuple[int, ...] = (2, 6, 9, 10, 11)

# Verified SI static attributes per supported 1D manhole node in Model_01
STATIC_NODE_ATTRIBUTES: Dict[int, Dict[str, float]] = {
    2: {
        "invert_elevation_m": 90.71152800000002,
        "surface_elevation_m": 92.381832,
        "node_depth_m": 1.6703073528,
        "base_area_m2": 1.1668621824,
        "node_has_drop_inlet": 0.0,
        "is_start_node": 0.0,
        "in_pipe_count": 1.0,
        "out_pipe_length_m": 43.87615905761719,
        "out_pipe_diameter_m": 0.6096,
        "out_pipe_slope": 0.017477350309491158,
        "out_pipe_roughness": 0.019999999552965164,
        "in_pipe_diameter_m": 0.6096,
        "in_pipe_slope": 0.05307738855481148,
        "coupled_2d_area_m2": 39.843038765376,
        "coupled_2d_flow_accum": 1.0,
    },
    6: {
        "invert_elevation_m": 90.4076424,
        "surface_elevation_m": 91.20530400000001,
        "node_depth_m": 0.7976628192,
        "base_area_m2": 1.1668621824,
        "node_has_drop_inlet": 1.0,
        "is_start_node": 1.0,
        "in_pipe_count": 0.0,
        "out_pipe_length_m": 13.262633486938478,
        "out_pipe_diameter_m": 0.381,
        "out_pipe_slope": 0.10808929800987244,
        "out_pipe_roughness": 0.019999999552965164,
        "in_pipe_diameter_m": 0.0,
        "in_pipe_slope": 0.0,
        "coupled_2d_area_m2": 58.064400000000006,
        "coupled_2d_flow_accum": 1.0,
    },
    9: {
        "invert_elevation_m": 90.894408,
        "surface_elevation_m": 91.647264,
        "node_depth_m": 0.7528563048,
        "base_area_m2": 1.1668621824,
        "node_has_drop_inlet": 1.0,
        "is_start_node": 1.0,
        "in_pipe_count": 0.0,
        "out_pipe_length_m": 13.014314923095704,
        "out_pipe_diameter_m": 0.45720000000000005,
        "out_pipe_slope": 0.07870998978614807,
        "out_pipe_roughness": 0.019999999552965164,
        "in_pipe_diameter_m": 0.0,
        "in_pipe_slope": 0.0,
        "coupled_2d_area_m2": 36.8809219541376,
        "coupled_2d_flow_accum": 1.0,
    },
    10: {
        "invert_elevation_m": 90.8313144,
        "surface_elevation_m": 91.64116800000001,
        "node_depth_m": 0.8098575624000001,
        "base_area_m2": 1.1668621824,
        "node_has_drop_inlet": 1.0,
        "is_start_node": 1.0,
        "in_pipe_count": 0.0,
        "out_pipe_length_m": 11.880616680908204,
        "out_pipe_diameter_m": 0.45720000000000005,
        "out_pipe_slope": 0.08116172254085541,
        "out_pipe_roughness": 0.019999999552965164,
        "in_pipe_diameter_m": 0.0,
        "in_pipe_slope": 0.0,
        "coupled_2d_area_m2": 44.2450021936896,
        "coupled_2d_flow_accum": 1.0,
    },
    11: {
        "invert_elevation_m": 92.76069840000001,
        "surface_elevation_m": 93.61932,
        "node_depth_m": 0.8586173328000001,
        "base_area_m2": 1.1668621824,
        "node_has_drop_inlet": 1.0,
        "is_start_node": 0.0,
        "in_pipe_count": 1.0,
        "out_pipe_length_m": 39.82623881835938,
        "out_pipe_diameter_m": 0.6096,
        "out_pipe_slope": 0.05307738855481148,
        "out_pipe_roughness": 0.019999999552965164,
        "in_pipe_diameter_m": 0.6096,
        "in_pipe_slope": 0.021485809236764908,
        "coupled_2d_area_m2": 58.064400000000006,
        "coupled_2d_flow_accum": 6.0,
    },
}

# Training-partition rainfall presets (24 consecutive 5-min increments in mm, 120-min window).
# Strictly derived from ml/processed/train/classification_dataset.csv (never validation or test).
RAINFALL_PRESETS: List[Dict[str, Any]] = [
    {
        "id": "LIGHT_RAIN",
        "label": "Light Rain",
        "source_event_id": "event_35",
        "source_partition": "train",
        "rationale": "Representative ~20th percentile 120-min peak rainfall accumulation among 67 training events.",
        "duration_minutes": 120,
        "timestep_minutes": 5.0,
        "unit": "mm",
        "total_120m_mm": 27.686,
        "peak_intensity_mm_hr": 14.73,
        "rainfall_history_mm": [
            1.0795, 1.0795, 1.0795, 1.0795, 1.0795, 1.0795,
            1.0795, 1.0795, 1.0795, 1.0795, 1.0795, 1.0795,
            1.2277, 1.2277, 1.2277, 1.2277, 1.2277, 1.2277,
            1.2277, 1.2277, 1.2277, 1.2277, 1.2277, 1.2277,
        ],
        "node_hydraulics": {
            2: {
                "water_level_history_m": [90.9553, 90.956, 90.9565, 90.9567, 90.9569, 90.957, 90.9571],
                "outgoing_flow_history_lps": [238.4208, 239.3226, 239.8631, 240.2535, 240.6055, 240.9056, 241.1126],
                "incoming_flow_history_lps": [238.5078, 239.4602, 240.0422, 240.4083, 240.6539, 240.8274, 240.9555],
            },
            6: {
                "water_level_history_m": [90.2213, 90.2213, 90.2213, 90.2213, 90.2213, 90.2213, 90.2213],
                "outgoing_flow_history_lps": [19.1221, 19.1576, 19.1781, 19.1814, 19.1696, 19.1529, 19.1416],
                "incoming_flow_history_lps": None,
            },
            9: {
                "water_level_history_m": [90.8448, 90.8457, 90.8463, 90.8463, 90.8459, 90.8455, 90.8453],
                "outgoing_flow_history_lps": [56.8131, 57.4558, 57.983, 58.1501, 57.9624, 57.6267, 57.3441],
                "incoming_flow_history_lps": None,
            },
            10: {
                "water_level_history_m": [90.7397, 90.7411, 90.7412, 90.74, 90.7382, 90.7372, 90.7374],
                "outgoing_flow_history_lps": [62.4612, 63.6583, 63.9407, 63.1368, 61.7642, 60.7174, 60.5837],
                "incoming_flow_history_lps": None,
            },
            11: {
                "water_level_history_m": [92.9365, 92.9372, 92.9376, 92.9378, 92.938, 92.9381, 92.9382],
                "outgoing_flow_history_lps": [238.5078, 239.4602, 240.0422, 240.4083, 240.6539, 240.8274, 240.9555],
                "incoming_flow_history_lps": [203.5485, 204.2842, 204.7289, 205.0125, 205.2071, 205.3484, 205.4556],
            },
        },
    },
    {
        "id": "MODERATE_RAIN",
        "label": "Moderate Rain",
        "source_event_id": "event_23",
        "source_partition": "train",
        "rationale": "Representative ~50th percentile (median) 120-min peak rainfall accumulation among 67 training events.",
        "duration_minutes": 120,
        "timestep_minutes": 5.0,
        "unit": "mm",
        "total_120m_mm": 44.958,
        "peak_intensity_mm_hr": 38.61,
        "rainfall_history_mm": [
            2.0743, 2.0743, 2.0743, 2.0743, 2.0743, 2.0743,
            1.1853, 1.1853, 1.1853, 1.1853, 1.1853, 1.1853,
            3.2173, 3.2173, 3.2173, 3.2173, 3.2173, 3.2173,
            1.016, 1.016, 1.016, 1.016, 1.016, 1.016,
        ],
        "node_hydraulics": {
            2: {
                "water_level_history_m": [91.9417, 91.727, 91.0676, 90.9933, 90.9662, 90.9504, 90.9401],
                "outgoing_flow_history_lps": [494.7702, 485.6108, 395.6692, 294.2394, 254.7578, 231.9957, 217.6634],
                "incoming_flow_history_lps": [496.9432, 477.0353, 375.3488, 291.2713, 253.1735, 231.0629, 217.0106],
            },
            6: {
                "water_level_history_m": [90.271, 90.2391, 90.2272, 90.222, 90.2192, 90.2175, 90.2165],
                "outgoing_flow_history_lps": [47.9619, 28.5712, 22.4047, 19.6414, 18.1801, 17.279, 16.7578],
                "incoming_flow_history_lps": None,
            },
            9: {
                "water_level_history_m": [91.4271, 91.1971, 90.9336, 90.8886, 90.8636, 90.8505, 90.8416],
                "outgoing_flow_history_lps": [188.8444, 170.8137, 125.6992, 90.3379, 70.8964, 61.1159, 54.9274],
                "incoming_flow_history_lps": None,
            },
            10: {
                "water_level_history_m": [91.4314, 91.1999, 90.8401, 90.7831, 90.7568, 90.7438, 90.7341],
                "outgoing_flow_history_lps": [195.8677, 177.0846, 132.0536, 95.797, 75.7279, 65.8032, 58.7578],
                "incoming_flow_history_lps": None,
            },
            11: {
                "water_level_history_m": [93.1096, 93.0896, 93.0253, 92.9719, 92.9466, 92.9314, 92.9217],
                "outgoing_flow_history_lps": [496.9432, 477.0353, 375.3488, 291.2713, 253.1735, 231.0629, 217.0106],
                "incoming_flow_history_lps": [395.6363, 381.0405, 302.5726, 239.4537, 210.8625, 194.9837, 184.3329],
            },
        },
    },
    {
        "id": "HEAVY_RAIN",
        "label": "Heavy Rain",
        "source_event_id": "event_59",
        "source_partition": "train",
        "rationale": "Representative ~88th percentile 120-min peak rainfall accumulation among 67 training events.",
        "duration_minutes": 120,
        "timestep_minutes": 5.0,
        "unit": "mm",
        "total_120m_mm": 76.708,
        "peak_intensity_mm_hr": 69.09,
        "rainfall_history_mm": [
            3.048, 3.048, 3.048, 1.6933, 1.6933, 1.6933,
            4.1487, 4.1487, 4.1487, 5.7573, 5.7573, 5.7573,
            2.3707, 2.3707, 2.3707, 2.794, 2.794, 2.794,
            2.794, 2.794, 2.794, 2.9633, 2.9633, 2.9633,
        ],
        "node_hydraulics": {
            2: {
                "water_level_history_m": [92.2094, 92.0066, 91.8991, 91.8351, 91.8107, 91.8229, 91.8387],
                "outgoing_flow_history_lps": [526.8963, 520.7748, 512.5131, 505.1157, 499.8382, 497.1069, 495.4939],
                "incoming_flow_history_lps": [524.4824, 518.179, 511.1369, 504.3732, 499.7771, 497.2843, 495.6769],
            },
            6: {
                "water_level_history_m": [90.2622, 90.261, 90.2607, 90.2606, 90.2631, 90.264, 90.2645],
                "outgoing_flow_history_lps": [41.9485, 41.6388, 41.6186, 41.6477, 43.2535, 43.7872, 44.0575],
                "incoming_flow_history_lps": None,
            },
            9: {
                "water_level_history_m": [91.598, 91.3705, 91.277, 91.2338, 91.23, 91.2601, 91.2891],
                "outgoing_flow_history_lps": [191.2658, 172.8511, 167.4145, 166.2866, 168.0622, 172.1235, 175.5934],
                "incoming_flow_history_lps": None,
            },
            10: {
                "water_level_history_m": [91.6023, 91.3749, 91.2813, 91.238, 91.2345, 91.2646, 91.2934],
                "outgoing_flow_history_lps": [198.2913, 179.5842, 174.011, 172.8539, 174.7672, 178.8841, 182.3411],
                "incoming_flow_history_lps": None,
            },
            11: {
                "water_level_history_m": [93.1347, 93.1204, 93.1158, 93.1116, 93.109, 93.1076, 93.1067],
                "outgoing_flow_history_lps": [524.4824, 518.179, 511.1369, 504.3732, 499.7771, 497.2843, 495.6769],
                "incoming_flow_history_lps": [430.5107, 423.9287, 417.2529, 410.8329, 405.3206, 401.1407, 398.4779],
            },
        },
    },
]
