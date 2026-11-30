"""Unit tests for Phase 4 ML training, clipping, preprocessing, and two-stage prediction."""

from __future__ import annotations

import numpy as np
import pandas as pd
from sklearn.dummy import DummyClassifier, DummyRegressor

from ml.src.evaluate_models import two_stage_predict
from ml.src.model_comparison import build_model_pipeline, clip_ttf_predictions


def test_clip_ttf_predictions_enforces_bounds() -> None:
    raw = np.array([-10.0, 0.0, 5.0, 45.2, 120.0, 185.0])
    clipped = clip_ttf_predictions(raw, min_minutes=5.0, max_minutes=120.0)
    assert np.all(clipped >= 5.0)
    assert np.all(clipped <= 120.0)
    assert clipped[0] == 5.0
    assert clipped[3] == 45.2
    assert clipped[-1] == 120.0


def test_pipeline_preserves_feature_names_and_handles_nans() -> None:
    X_train = pd.DataFrame({"a": [1.0, 2.0, np.nan, 4.0], "b": [10.0, 20.0, 30.0, 40.0]})
    y_train = np.array([0, 0, 1, 1])
    pipe = build_model_pipeline(DummyClassifier(strategy="prior"), scale_features=True)
    pipe.fit(X_train, y_train)

    X_test = pd.DataFrame({"a": [np.nan, 3.0], "b": [15.0, np.nan]})
    probs = pipe.predict_proba(X_test)
    assert probs.shape == (2, 2)
    assert np.all(np.isfinite(probs))


def test_two_stage_predict_handles_unavailable_and_threshold() -> None:
    X_train = pd.DataFrame(
        {
            "water_level_m": [1.0, 2.0, 3.0, 4.0],
            "surface_elevation_m": [5.0, 5.0, 5.0, 5.0],
            "freeboard_m": [4.0, 3.0, 2.0, 1.0],
        }
    )
    y_cls = np.array([0, 0, 1, 1])
    y_reg = np.array([60.0, 30.0, 20.0, 10.0])

    cls_pipe = build_model_pipeline(DummyClassifier(strategy="prior"), scale_features=False).fit(X_train, y_cls)
    reg_pipe = build_model_pipeline(DummyRegressor(strategy="constant", constant=150.0), scale_features=False).fit(
        X_train, y_reg
    )

    X_eval = pd.DataFrame(
        {
            "water_level_m": [2.0, np.nan],
            "surface_elevation_m": [5.0, 5.0],
            "freeboard_m": [3.0, np.nan],
        }
    )

    # With threshold 0.40, prior prob=0.50 triggers row 0, and row 1 is unavailable
    out = two_stage_predict(cls_pipe, reg_pipe, X_eval, threshold=0.40, clip_min=5.0, clip_max=120.0)
    assert out.loc[0, "status"] == "ok"
    assert out.loc[0, "pred_cross"] == 1
    assert out.loc[0, "pred_ttf_minutes"] == 120.0  # clipped from 150.0
    assert out.loc[1, "status"] == "unavailable"
    assert np.isnan(out.loc[1, "pred_ttf_minutes"])

    # With threshold 0.80, prior prob=0.50 does not trigger row 0
    out_no = two_stage_predict(cls_pipe, reg_pipe, X_eval, threshold=0.80, clip_min=5.0, clip_max=120.0)
    assert out_no.loc[0, "pred_cross"] == 0
    assert np.isnan(out_no.loc[0, "pred_ttf_minutes"])
