"""Shared data loading, preprocessing, artifact persistence, and metric utilities for Phase 4."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import joblib
import numpy as np
import pandas as pd
import yaml
from sklearn.impute import SimpleImputer
from sklearn.metrics import (
    accuracy_score,
    average_precision_score,
    brier_score_loss,
    confusion_matrix,
    f1_score,
    fbeta_score,
    mean_absolute_error,
    median_absolute_error,
    precision_score,
    r2_score,
    recall_score,
    roc_auc_score,
    root_mean_squared_error,
)
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler


def load_training_config(config_path: str | Path = "ml/configs/training_config.yaml") -> Dict[str, Any]:
    """Load Phase 4 YAML configuration."""
    with open(config_path, "r", encoding="utf-8") as f:
        return yaml.safe_load(f)


def load_feature_schema(
    feature_config_path: str | Path = "ml/configs/feature_config.yaml",
    feature_dict_path: str | Path = "evaluation/phase_3/feature_dictionary.csv",
) -> Tuple[List[str], List[str], List[str]]:
    """Return (feature_columns, identifier_columns, target_columns) verified against Phase 3."""
    with open(feature_config_path, "r", encoding="utf-8") as f:
        fc = yaml.safe_load(f)
    id_cols = list(fc["identifier_columns"])
    tgt_cols = list(fc["target_columns"])
    dict_df = pd.read_csv(feature_dict_path)
    feat_cols = dict_df["feature"].tolist()
    if len(feat_cols) != 38:
        raise ValueError(f"Expected 38 features in feature dictionary, found {len(feat_cols)}")
    return feat_cols, id_cols, tgt_cols


def load_partition_datasets(
    cfg: Dict[str, Any],
    task: str,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame, List[str]]:
    """Load train, validation, and test DataFrames for 'classification' or 'regression'."""
    feat_cols, id_cols, tgt_cols = load_feature_schema(
        cfg["paths"]["feature_config"],
        cfg["paths"]["feature_dictionary"],
    )
    if task == "classification":
        tr = pd.read_csv(cfg["paths"]["train_classification"])
        va = pd.read_csv(cfg["paths"]["val_classification"])
        te = pd.read_csv(cfg["paths"]["test_classification"])
    elif task == "regression":
        tr = pd.read_csv(cfg["paths"]["train_regression"])
        va = pd.read_csv(cfg["paths"]["val_regression"])
        te = pd.read_csv(cfg["paths"]["test_regression"])
    else:
        raise ValueError(f"Unknown task: {task}")

    expected_cols = set(id_cols + feat_cols + tgt_cols)
    for name, df in [("train", tr), ("validation", va), ("test", te)]:
        missing = expected_cols - set(df.columns)
        if missing:
            raise ValueError(f"{task}/{name} missing columns: {sorted(missing)}")

    # Verify zero event overlap
    tr_ev = set(tr["event_id"].unique())
    va_ev = set(va["event_id"].unique())
    te_ev = set(te["event_id"].unique())
    if (tr_ev & va_ev) or (tr_ev & te_ev) or (va_ev & te_ev):
        raise AssertionError("Event overlap detected across partitions!")

    return tr, va, te, feat_cols


def build_preprocessor(scale_features: bool) -> Pipeline:
    """Build causal, train-only preprocessing pipeline preserving feature names."""
    steps: List[Tuple[str, Any]] = [("imputer", SimpleImputer(strategy="median"))]
    if scale_features:
        steps.append(("scaler", StandardScaler()))
    pipe = Pipeline(steps=steps)
    pipe.set_output(transform="pandas")
    return pipe


def build_model_pipeline(estimator: Any, scale_features: bool) -> Pipeline:
    """Wrap preprocessing and estimator into a single reproducible sklearn Pipeline."""
    pre = build_preprocessor(scale_features=scale_features)
    return Pipeline(steps=[("preprocess", pre), ("model", estimator)])


def clip_ttf_predictions(
    preds: np.ndarray,
    min_minutes: float = 5.0,
    max_minutes: float = 120.0,
) -> np.ndarray:
    """Constrain predicted TTF values to the valid physical horizon [5, 120] minutes."""
    return np.clip(np.asarray(preds, dtype=float), min_minutes, max_minutes)


def compute_classification_metrics(
    y_true: np.ndarray,
    y_prob: Optional[np.ndarray],
    y_pred: np.ndarray,
) -> Dict[str, Any]:
    """Compute comprehensive classification metrics including confusion matrix counts."""
    tn, fp, fn, tp = confusion_matrix(y_true, y_pred, labels=[0, 1]).ravel()
    metrics: Dict[str, Any] = {
        "n_samples": int(len(y_true)),
        "n_positives": int(np.sum(y_true == 1)),
        "n_negatives": int(np.sum(y_true == 0)),
        "accuracy": float(accuracy_score(y_true, y_pred)),
        "precision": float(precision_score(y_true, y_pred, zero_division=0)),
        "recall": float(recall_score(y_true, y_pred, zero_division=0)),
        "f1": float(f1_score(y_true, y_pred, zero_division=0)),
        "f2": float(fbeta_score(y_true, y_pred, beta=2.0, zero_division=0)),
        "tp": int(tp),
        "fp": int(fp),
        "tn": int(tn),
        "fn": int(fn),
    }
    if y_prob is not None and len(np.unique(y_true)) > 1:
        metrics["pr_auc"] = float(average_precision_score(y_true, y_prob))
        metrics["roc_auc"] = float(roc_auc_score(y_true, y_prob))
        metrics["brier_score"] = float(brier_score_loss(y_true, y_prob))
    else:
        metrics["pr_auc"] = np.nan
        metrics["roc_auc"] = np.nan
        metrics["brier_score"] = np.nan
    return metrics


def compute_regression_metrics(
    y_true: np.ndarray,
    y_pred: np.ndarray,
) -> Dict[str, Any]:
    """Compute regression metrics on clipped TTF predictions."""
    y_true_arr = np.asarray(y_true, dtype=float)
    y_pred_arr = np.asarray(y_pred, dtype=float)
    residuals = y_pred_arr - y_true_arr  # >0 means predicted too late (overestimated TTF)
    return {
        "n_samples": int(len(y_true_arr)),
        "mae_minutes": float(mean_absolute_error(y_true_arr, y_pred_arr)),
        "rmse_minutes": float(root_mean_squared_error(y_true_arr, y_pred_arr)),
        "median_ae_minutes": float(median_absolute_error(y_true_arr, y_pred_arr)),
        "r2": float(r2_score(y_true_arr, y_pred_arr)) if len(y_true_arr) > 1 else np.nan,
        "bias_mean_error_min": float(np.mean(residuals)),
        "error_p10_min": float(np.percentile(residuals, 10)),
        "error_p50_min": float(np.percentile(residuals, 50)),
        "error_p90_min": float(np.percentile(residuals, 90)),
    }


def save_model_artifact(
    pipeline: Pipeline,
    model_path: Path,
    metadata_path: Path,
    metadata: Dict[str, Any],
) -> None:
    """Save fitted sklearn Pipeline and structured JSON metadata sidecar."""
    model_path.parent.mkdir(parents=True, exist_ok=True)
    metadata_path.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(pipeline, model_path)
    with open(metadata_path, "w", encoding="utf-8") as f:
        json.dump(metadata, f, indent=2)
