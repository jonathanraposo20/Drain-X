"""Target node validation against static metadata and dynamic usability."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Iterable, List, Tuple

import pandas as pd

from ml.src.data_loader import StaticNetwork, list_event_ids

EXCLUDED_NODE_TYPES = {"Boundary", "External"}
FLATLINE_EPSILON_FT = 1e-5


@dataclass(frozen=True)
class NodeValidationRecord:
    """Audit record for a single candidate 1D node."""

    node_idx: int
    node_name: str
    node_type: str
    node_status: str
    invert_elevation_ft: float
    surface_elevation_ft: float
    depth_ft: float
    invert_elevation_m: float
    surface_elevation_m: float
    depth_m: float
    base_area_m2: float
    incoming_edges: List[int]
    outgoing_edges: List[int]
    coupled_node_2d: int | None
    events_checked: int
    flatline_events: int
    crossing_events: int
    is_valid: bool
    exclusion_reason: str


def validate_candidate_nodes(
    candidate_ids: Iterable[int],
    static_network: StaticNetwork,
    dataset_root: Path,
    event_ids: List[str] | None = None,
) -> Tuple[List[int], List[NodeValidationRecord]]:
    """Validate candidate 1D nodes using static metadata and dynamic series.

    Checks:
    - Present in 1d_nodes_static.csv and Nodes_1D.dbf
    - Internal 1D drainage node (not Boundary or External outfall)
    - Valid surface_elevation > invert_elevation and depth > 0
    - Present in dynamic 1d_nodes_dynamic_all.csv across all events
    - Not flatlined/inactive across events
    """
    candidates = list(candidate_ids)
    ev_list = event_ids if event_ids is not None else list_event_ids(dataset_root)

    nodes_df = static_network.nodes_1d_si.set_index("node_idx")
    flatline_counts: Dict[int, int] = {nid: 0 for nid in candidates}
    crossing_counts: Dict[int, int] = {nid: 0 for nid in candidates}
    present_counts: Dict[int, int] = {nid: 0 for nid in candidates}

    for ev_id in ev_list:
        dyn_path = dataset_root / "DynamicFiles" / "train" / ev_id / "1d_nodes_dynamic_all.csv"
        dyn = pd.read_csv(dyn_path, usecols=["node_idx", "water_level"])
        for nid in candidates:
            if nid not in nodes_df.index:
                continue
            sub = dyn.loc[dyn["node_idx"] == nid, "water_level"]
            if sub.empty:
                continue
            present_counts[nid] += 1
            if float(sub.max() - sub.min()) < FLATLINE_EPSILON_FT:
                flatline_counts[nid] += 1
            surf_ft = float(nodes_df.loc[nid, "surface_elevation"])
            if bool((sub >= surf_ft).any()):
                crossing_counts[nid] += 1

    records: List[NodeValidationRecord] = []
    valid_ids: List[int] = []

    for nid in candidates:
        if nid not in nodes_df.index:
            records.append(
                NodeValidationRecord(
                    node_idx=nid,
                    node_name="UNKNOWN",
                    node_type="UNKNOWN",
                    node_status="UNKNOWN",
                    invert_elevation_ft=float("nan"),
                    surface_elevation_ft=float("nan"),
                    depth_ft=float("nan"),
                    invert_elevation_m=float("nan"),
                    surface_elevation_m=float("nan"),
                    depth_m=float("nan"),
                    base_area_m2=float("nan"),
                    incoming_edges=[],
                    outgoing_edges=[],
                    coupled_node_2d=None,
                    events_checked=len(ev_list),
                    flatline_events=0,
                    crossing_events=0,
                    is_valid=False,
                    exclusion_reason="Node ID not found in 1d_nodes_static.csv",
                )
            )
            continue

        row = nodes_df.loc[nid]
        edge_info = static_network.node_edge_map.get(nid, {})
        inc_edges = list(edge_info.get("incoming_edges", []))
        out_edges = list(edge_info.get("outgoing_edges", []))
        node_2d = edge_info.get("node_2d")

        reasons: List[str] = []
        node_type = str(row["node_type"])
        if node_type in EXCLUDED_NODE_TYPES:
            reasons.append(f"Excluded node_type='{node_type}' (boundary/outfall)")

        surf_m = float(row["surface_elevation_m"])
        inv_m = float(row["invert_elevation_m"])
        depth_m = float(row["depth_m"])
        if pd.isna(surf_m) or pd.isna(inv_m) or depth_m <= 0 or surf_m <= inv_m:
            reasons.append("Invalid surface_elevation / invert_elevation / depth")

        if present_counts[nid] != len(ev_list):
            reasons.append(f"Missing from dynamic files in {len(ev_list) - present_counts[nid]} events")

        if flatline_counts[nid] == len(ev_list) and len(ev_list) > 0:
            reasons.append(f"Flatlined/inactive in {flatline_counts[nid]}/{len(ev_list)} events")

        is_valid = len(reasons) == 0
        if is_valid:
            valid_ids.append(nid)

        records.append(
            NodeValidationRecord(
                node_idx=nid,
                node_name=str(row["node_name"]),
                node_type=node_type,
                node_status=str(row["node_status"]),
                invert_elevation_ft=float(row["invert_elevation"]),
                surface_elevation_ft=float(row["surface_elevation"]),
                depth_ft=float(row["depth"]),
                invert_elevation_m=inv_m,
                surface_elevation_m=surf_m,
                depth_m=depth_m,
                base_area_m2=float(row["base_area_m2"]),
                incoming_edges=inc_edges,
                outgoing_edges=out_edges,
                coupled_node_2d=node_2d,
                events_checked=len(ev_list),
                flatline_events=flatline_counts[nid],
                crossing_events=crossing_counts[nid],
                is_valid=is_valid,
                exclusion_reason="; ".join(reasons) if reasons else "NONE",
            )
        )

    return valid_ids, records
