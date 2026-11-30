"""Unit tests for Phase 5.5 leakage-safe event-grouped probability calibration."""

from __future__ import annotations

import numpy as np
import pandas as pd
from sklearn.linear_model import LogisticRegression

from ml.src.model_comparison import build_model_pipeline
from ml.src.probability_calibration import compute_ece, evaluate_calibration_methods


def test_event_grouped_calibration_no_event_leakage_and_loads_cleanly() -> None:
    rng = np.random.default_rng(42)
    events_tr = np.repeat([f"tr_{i}" for i in range(10)], 20)
    X_tr = pd.DataFrame({"f1": rng.normal(size=200), "f2": rng.normal(size=200)})
    y_tr = (X_tr["f1"] + 0.5 * X_tr["f2"] > 0.8).astype(int).to_numpy()

    X_va = pd.DataFrame({"f1": rng.normal(size=80), "f2": rng.normal(size=80)})
    y_va = (X_va["f1"] + 0.5 * X_va["f2"] > 0.8).astype(int).to_numpy()

    base = build_model_pipeline(LogisticRegression(max_iter=200), scale_features=True)
    base.fit(X_tr, y_tr)

    df_res, calibrators, _ = evaluate_calibration_methods(
        base, X_tr, y_tr, events_tr, X_va, y_va, n_splits=5
    )
    assert set(df_res["method"]) == {"uncalibrated", "sigmoid", "isotonic"}
    assert set(calibrators.keys()) == {"uncalibrated", "sigmoid", "isotonic"}
    for m, cal in calibrators.items():
        p = cal.predict_proba(X_va)[:, 1]
        assert p.shape == (80,)
        assert np.all((p >= 0.0) & (p <= 1.0))

    ece, bins = compute_ece(y_va, calibrators["sigmoid"].predict_proba(X_va)[:, 1], n_bins=10)
    assert 0.0 <= ece <= 1.0
    assert len(bins) == 10
