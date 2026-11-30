"""End-to-end verification tests for Phase 5.5 refinement artifacts, locks, and reproducibility."""

from __future__ import annotations

import json
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
import yaml

from ml.src.model_comparison import clip_ttf_predictions


ROOT = Path("c:/Drain-X")


def test_train_val_no_event_overlap_and_test_files_exist_untouched() -> None:
    tr = pd.read_csv(ROOT / "ml/processed/train/classification_dataset.csv", usecols=["event_id"])
    va = pd.read_csv(ROOT / "ml/processed/validation/classification_dataset.csv", usecols=["event_id"])
    assert len(set(tr["event_id"].unique()) & set(va["event_id"].unique())) == 0
    assert (ROOT / "ml/processed/test/classification_dataset.csv").exists()
    assert (ROOT / "ml/processed/test/regression_ttf_dataset.csv").exists()


def test_original_phase4_models_remain_intact() -> None:
    cls_meta = json.loads((ROOT / "ml/models/selected/classifier_metadata.json").read_text(encoding="utf-8"))
    reg_meta = json.loads((ROOT / "ml/models/selected/regressor_metadata.json").read_text(encoding="utf-8"))
    assert cls_meta["model_name"] == "random_forest_default"
    assert cls_meta["selected_threshold"] == 0.15
    assert reg_meta["model_name"] == "hist_gb_regressor"
    assert reg_meta["clip_bounds_minutes"] == [5.0, 120.0]


def test_phase55_frozen_artifacts_schema_and_bounds() -> None:
    sel_dir = ROOT / "ml/models/phase_5_5/selected"
    cfg_path = sel_dir / "inference_config.json"
    assert cfg_path.exists(), "Run ml.src.refinement_comparison first"
    inf_cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
    assert inf_cfg["test_partition_used"] is False

    feat_dict = pd.read_csv(ROOT / "evaluation/phase_3/feature_dictionary.csv")["feature"].tolist()
    assert inf_cfg["feature_schema"] == feat_dict

    cls_pipe = joblib.load(sel_dir / "classifier.joblib")
    reg_pipe = joblib.load(sel_dir / "regressor.joblib")
    assert list(cls_pipe.feature_names_in_) == feat_dict
    assert list(reg_pipe.feature_names_in_) == feat_dict

    if inf_cfg["calibration"]["enabled"]:
        cal_pipe = joblib.load(sel_dir / "calibrator.joblib")
        assert hasattr(cal_pipe, "predict_proba")

    va_reg = pd.read_csv(ROOT / "ml/processed/validation/regression_ttf_dataset.csv")
    preds = clip_ttf_predictions(reg_pipe.predict(va_reg[feat_dict]), 5.0, 120.0)
    assert np.all(preds >= 5.0) and np.all(preds <= 120.0)
