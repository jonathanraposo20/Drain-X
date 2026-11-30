"""Train, tune, and select regression models for ttf_minutes (Phase 4)."""

from __future__ import annotations

import itertools
import json
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Tuple

import numpy as np
import pandas as pd
from sklearn.dummy import DummyRegressor
from sklearn.ensemble import HistGradientBoostingRegressor, RandomForestRegressor
from sklearn.linear_model import Ridge

from ml.src.model_comparison import (
    build_model_pipeline,
    clip_ttf_predictions,
    compute_regression_metrics,
    load_partition_datasets,
    load_training_config,
    save_model_artifact,
)


def _tune_regressor_family(
    family_name: str,
    estimator_fn: Any,
    param_grid: Dict[str, List[Any]],
    scale_features: bool,
    X_train: pd.DataFrame,
    y_train: np.ndarray,
    X_val: pd.DataFrame,
    y_val: np.ndarray,
    clip_min: float,
    clip_max: float,
) -> Tuple[Any, Dict[str, Any], float]:
    """Run controlled grid search on validation MAE (with clipping) for one model family."""
    keys = list(param_grid.keys())
    combos = list(itertools.product(*(param_grid[k] for k in keys))) if keys else [()]

    best_pipe = None
    best_params: Dict[str, Any] = {}
    best_mae = float("inf")

    for vals in combos:
        params = dict(zip(keys, vals))
        est = estimator_fn(params)
        pipe = build_model_pipeline(est, scale_features=scale_features)
        pipe.fit(X_train, y_train)
        preds = clip_ttf_predictions(pipe.predict(X_val), clip_min, clip_max)
        mae = float(np.mean(np.abs(preds - y_val)))
        if mae < best_mae:
            best_mae = mae
            best_pipe = pipe
            best_params = params

    assert best_pipe is not None
    print(f"  [{family_name}] best val MAE={best_mae:.4f} min params={best_params}")
    return best_pipe, best_params, best_mae


def train_all_regressors(config_path: str | Path = "ml/configs/training_config.yaml") -> Dict[str, Any]:
    """Train all candidate regressors on positive TTF rows, tune on validation, and save selected."""
    cfg = load_training_config(config_path)
    seed = int(cfg["random_seed"])
    target_col = cfg["regression"]["target_column"]
    clip_min = float(cfg["ttf_clip_min_minutes"])
    clip_max = float(cfg["ttf_clip_max_minutes"])
    grids = cfg["regression"]["hyperparameter_grids"]

    tr_df, va_df, _te_df, feat_cols = load_partition_datasets(cfg, task="regression")
    X_train, y_train = tr_df[feat_cols], tr_df[target_col].to_numpy(dtype=float)
    X_val, y_val = va_df[feat_cols], va_df[target_col].to_numpy(dtype=float)

    candidates_spec = [
        ("dummy_median", lambda _p: DummyRegressor(strategy="median"), {}, False),
        (
            "ridge_regression",
            lambda p: Ridge(random_state=seed, **p),
            grids["ridge"],
            True,
        ),
        (
            "random_forest_regressor",
            lambda p: RandomForestRegressor(random_state=seed, n_jobs=-1, **p),
            grids["random_forest"],
            False,
        ),
        (
            "hist_gb_regressor",
            lambda p: HistGradientBoostingRegressor(random_state=seed, **p),
            grids["hist_gradient_boosting"],
            False,
        ),
    ]

    cand_dir = Path(cfg["paths"]["candidate_models_dir"])
    summary_rows: List[Dict[str, Any]] = []
    fitted_candidates: Dict[str, Tuple[Any, Dict[str, Any]]] = {}

    print("Training candidate regressors (positive TTF samples only, validation-only tuning)...")
    for name, fn, grid, scale in candidates_spec:
        pipe, best_params, _ = _tune_regressor_family(
            name, fn, grid, scale, X_train, y_train, X_val, y_val, clip_min, clip_max
        )
        preds_val = clip_ttf_predictions(pipe.predict(X_val), clip_min, clip_max)
        m_val = compute_regression_metrics(y_val, preds_val)

        meta = {
            "model_name": name,
            "task": "regression",
            "version": cfg["model_version"],
            "feature_schema": feat_cols,
            "num_features": len(feat_cols),
            "target_column": target_col,
            "clip_bounds_minutes": [clip_min, clip_max],
            "best_params": best_params,
            "scale_features": scale,
            "train_samples": int(len(X_train)),
            "validation_metrics": m_val,
            "training_timestamp_utc": datetime.now(timezone.utc).isoformat(),
            "random_seed": seed,
        }
        save_model_artifact(
            pipe,
            cand_dir / f"reg_{name}.joblib",
            cand_dir / f"reg_{name}_metadata.json",
            meta,
        )
        fitted_candidates[name] = (pipe, meta)
        summary_rows.append({"model_name": name, **m_val})

    non_dummy = [r for r in summary_rows if r["model_name"] != "dummy_median"]
    best_row = min(non_dummy, key=lambda r: r["mae_minutes"])
    best_name = str(best_row["model_name"])
    best_pipe, best_meta = fitted_candidates[best_name]

    sel_dir = Path(cfg["paths"]["selected_models_dir"])
    save_model_artifact(
        best_pipe,
        sel_dir / "regressor.joblib",
        sel_dir / "regressor_metadata.json",
        best_meta,
    )
    print(f"Selected regressor: {best_name} (val MAE={best_row['mae_minutes']:.4f} min, R2={best_row['r2']:.4f})")
    return {"selected_model": best_name, "validation_summary": summary_rows}


if __name__ == "__main__":
    result = train_all_regressors()
    print(json.dumps(result["selected_model"]))
