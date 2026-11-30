# Phase 3 — Target Node Validation Report

All 5 candidate nodes from Phase 2 (`2, 6, 9, 10, 11`) were validated against `1d_nodes_static.csv`, `Nodes_1D.dbf`, `1d_edge_index.csv`, `1d2d_connections.csv`, and all 97 dynamic event files.

| Node ID | Name | Type | Status | Invert (m) | Surface (m) | Depth (m) | Incoming Edges | Outgoing Edges | Coupled 2D Cell | Crossings (/97) | Flatlines (/97) | Valid |
|---:|---|---|---|---:|---:|---:|---|---|---:|---:|---:|---|
| 2 | DMH-3 | Junction | Junction w/o drop inlet | 90.712 | 92.382 | 1.670 | [14] | [13] | 2952 | 31 | 0 | True |
| 6 | INLET-1 | Start | US Junction, with drop inlet | 90.408 | 91.205 | 0.798 | [] | [8] | 551 | 4 | 0 | True |
| 9 | INLET-3 | Start | US Junction, with drop inlet | 90.894 | 91.647 | 0.753 | [] | [11] | 2939 | 34 | 0 | True |
| 10 | INLET-4 | Start | US Junction, with drop inlet | 90.831 | 91.641 | 0.810 | [] | [12] | 2958 | 35 | 0 | True |
| 11 | INLET-5 | Junction | Junction with drop inlet | 92.761 | 93.619 | 0.859 | [15] | [14] | 1503 | 25 | 0 | True |

**Result:** All 5 candidate nodes passed validation; 0 nodes excluded. Note that nodes `6, 9, 10` are `Start` headwater nodes with 0 incoming 1D pipes, whereas nodes `2, 11` are intermediate `Junction` nodes with 1 incoming and 1 outgoing 1D pipe.
