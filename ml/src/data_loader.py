"""Data loading utilities for UrbanFloodBench Model_01 (read-only on raw/extracted data)."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
import struct
from typing import Dict, List, Optional

import pandas as pd

from ml.src.unit_conversion import (
    TIMESTEP_MINUTES,
    convert_1d_edges_dynamic_to_si,
    convert_1d_edges_static_to_si,
    convert_1d_nodes_dynamic_to_si,
    convert_1d_nodes_static_to_si,
    convert_rainfall_to_si,
    sqft_to_sqm,
)

DEFAULT_DATASET_ROOT = Path(r"c:\Drain-X\datasets\processed\model_01")


@dataclass(frozen=True)
class StaticNetwork:
    """Container for Model_01 static network tables in SI units."""

    nodes_1d_si: pd.DataFrame
    edges_1d_si: pd.DataFrame
    edge_index_1d: pd.DataFrame
    connections_1d2d: pd.DataFrame
    nodes_2d_static: pd.DataFrame
    node_edge_map: Dict[int, Dict[str, object]]


@dataclass(frozen=True)
class EventDynamicData:
    """Container for a single event's dynamic time series in SI units."""

    event_id: str
    timesteps: pd.DataFrame
    nodes_1d_si: pd.DataFrame
    edges_1d_si: pd.DataFrame
    rainfall_si: pd.DataFrame


def read_nodes_1d_dbf(dbf_path: Path) -> pd.DataFrame:
    """Parse Nodes_1D.dbf to extract node names, types, and status."""
    with open(dbf_path, "rb") as f:
        hdr = f.read(32)
        num_rec = struct.unpack("<I", hdr[4:8])[0]
        hdr_len = struct.unpack("<H", hdr[8:10])[0]
        rec_len = struct.unpack("<H", hdr[10:12])[0]
        fields = []
        while f.tell() < hdr_len - 1:
            desc = f.read(32)
            if desc[0] == 0x0D:
                break
            name = desc[:11].split(b"\x00")[0].decode("ascii")
            ftype = chr(desc[11])
            flen = desc[16]
            fields.append((name, ftype, flen))

        f.seek(hdr_len)
        rows = []
        for _ in range(num_rec):
            rec = f.read(rec_len)
            if not rec or rec[0] == 0x2A:
                continue
            pos = 1
            row = {}
            for name, _, flen in fields:
                row[name] = rec[pos : pos + flen].decode("ascii", errors="replace").strip()
                pos += flen
            rows.append(row)

    dbf_df = pd.DataFrame(rows)
    out = pd.DataFrame(
        {
            "node_idx": dbf_df["FID"].astype(int),
            "node_name": dbf_df["Name"].astype(str),
            "node_type": dbf_df["NodeType"].astype(str),
            "node_status": dbf_df["NodeStatus"].astype(str),
        }
    )
    return out


def build_node_edge_map(
    nodes_1d: pd.DataFrame,
    edge_index_1d: pd.DataFrame,
    connections_1d2d: pd.DataFrame,
) -> Dict[int, Dict[str, object]]:
    """Map each 1D node_idx to its incoming edges, outgoing edges, and 2D cell."""
    mapping: Dict[int, Dict[str, object]] = {}
    conn_map = dict(zip(connections_1d2d["node_1d"].astype(int), connections_1d2d["node_2d"].astype(int)))
    for node_id in nodes_1d["node_idx"].astype(int):
        inc = edge_index_1d.loc[edge_index_1d["to_node"] == node_id, "edge_idx"].astype(int).tolist()
        out = edge_index_1d.loc[edge_index_1d["from_node"] == node_id, "edge_idx"].astype(int).tolist()
        mapping[node_id] = {
            "incoming_edges": sorted(inc),
            "outgoing_edges": sorted(out),
            "node_2d": conn_map.get(node_id),
        }
    return mapping


def load_static_network(dataset_root: Path = DEFAULT_DATASET_ROOT) -> StaticNetwork:
    """Load and convert Model_01 static network tables to SI units."""
    static_dir = dataset_root / "StaticFiles"
    shp_dir = dataset_root / "Shapefiles" / "Shapefiles"

    nodes_1d_raw = pd.read_csv(static_dir / "1d_nodes_static.csv")
    dbf_meta = read_nodes_1d_dbf(shp_dir / "Nodes_1D.dbf")
    nodes_1d_merged = nodes_1d_raw.merge(dbf_meta, on="node_idx", how="left", validate="one_to_one")
    nodes_1d_si = convert_1d_nodes_static_to_si(nodes_1d_merged)

    edges_1d_raw = pd.read_csv(static_dir / "1d_edges_static.csv")
    edges_1d_si = convert_1d_edges_static_to_si(edges_1d_raw)

    edge_index_1d = pd.read_csv(static_dir / "1d_edge_index.csv")
    connections_1d2d = pd.read_csv(static_dir / "1d2d_connections.csv")

    nodes_2d_static = pd.read_csv(static_dir / "2d_nodes_static.csv")
    nodes_2d_static["area_m2"] = sqft_to_sqm(nodes_2d_static["area"])

    node_edge_map = build_node_edge_map(nodes_1d_si, edge_index_1d, connections_1d2d)
    return StaticNetwork(
        nodes_1d_si=nodes_1d_si,
        edges_1d_si=edges_1d_si,
        edge_index_1d=edge_index_1d,
        connections_1d2d=connections_1d2d,
        nodes_2d_static=nodes_2d_static,
        node_edge_map=node_edge_map,
    )


def list_event_ids(dataset_root: Path = DEFAULT_DATASET_ROOT) -> List[str]:
    """Return sorted list of event directory names (event_1 .. event_97)."""
    train_dir = dataset_root / "DynamicFiles" / "train"
    events = [p.name for p in train_dir.iterdir() if p.is_dir() and p.name.startswith("event_")]
    return sorted(events, key=lambda name: int(name.split("_")[1]))


def load_event_data(
    dataset_root: Path,
    event_id: str,
    check_rainfall_nodes: Optional[List[int]] = None,
    step_minutes: float = TIMESTEP_MINUTES,
) -> EventDynamicData:
    """Load one event's dynamic CSVs and convert measurements to SI units."""
    ev_dir = dataset_root / "DynamicFiles" / "train" / event_id

    timesteps = pd.read_csv(ev_dir / "timesteps.csv").sort_values("timestep_idx").reset_index(drop=True)
    nodes_1d_raw = pd.read_csv(ev_dir / "1d_nodes_dynamic_all.csv")
    edges_1d_raw = pd.read_csv(ev_dir / "1d_edges_dynamic_all.csv")

    nodes_1d_si = convert_1d_nodes_dynamic_to_si(nodes_1d_raw)
    edges_1d_si = convert_1d_edges_dynamic_to_si(edges_1d_raw)

    # Read only needed columns from 2d_nodes_dynamic_all.csv and extract event-level rainfall
    target_2d = sorted(set([0] + (check_rainfall_nodes or [])))
    df_2d = pd.read_csv(
        ev_dir / "2d_nodes_dynamic_all.csv",
        usecols=["timestep", "node_idx", "rainfall"],
        dtype={"timestep": "int32", "node_idx": "int32", "rainfall": "float64"},
    )
    sub_2d = df_2d[df_2d["node_idx"].isin(target_2d)]

    if len(target_2d) > 1:
        spread = sub_2d.groupby("timestep")["rainfall"].agg(lambda s: float(s.max() - s.min())).max()
        if spread > 1e-7:
            raise ValueError(
                f"{event_id}: Non-uniform rainfall detected across checked 2D cells {target_2d} (max diff={spread})"
            )

    rain_raw = (
        sub_2d[sub_2d["node_idx"] == 0][["timestep", "rainfall"]]
        .sort_values("timestep")
        .reset_index(drop=True)
    )
    rainfall_si = convert_rainfall_to_si(rain_raw, rain_col="rainfall", step_minutes=step_minutes)

    return EventDynamicData(
        event_id=event_id,
        timesteps=timesteps,
        nodes_1d_si=nodes_1d_si,
        edges_1d_si=edges_1d_si,
        rainfall_si=rainfall_si,
    )
