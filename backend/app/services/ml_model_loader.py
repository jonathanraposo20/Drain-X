"""Singleton loader and integrity verifier for frozen Phase 5.5 ML artifacts."""

from __future__ import annotations

import json
import sys
import threading
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import joblib


class MLModelLoadError(RuntimeError):
    """Raised when frozen Phase 5.5 artifacts are missing or fail consistency checks."""


@dataclass(frozen=True)
class LoadedMLArtifacts:
    """Immutable container for verified Phase 5.5 models and frozen configuration."""

    classifier: Any
    regressor: Any
    config: Dict[str, Any]
    feature_schema: Tuple[str, ...]
    model_version: str
    selected_classifier: str
    selected_regressor: str
    classifier_threshold: float
    min_consecutive: int
    timestep_minutes: float
    clip_min_minutes: float
    clip_max_minutes: float
    eligible_normal_nodes: Tuple[int, ...]
    advisory_only_nodes: Tuple[int, ...]


def _resolve_repo_root() -> Path:
    """Resolve the DRAIN-X repository root containing `ml/`."""
    return Path(__file__).resolve().parents[3]


def _ensure_repo_root_on_sys_path(repo_root: Path) -> None:
    """Ensure `ml.src.refine_regressor` is importable when unpickling regressor.joblib."""
    root_str = str(repo_root)
    if root_str not in sys.path:
        sys.path.insert(0, root_str)


class Phase55ModelLoader:
    """Thread-safe singleton loader for frozen Phase 5.5 ML artifacts.

    Never retrains, never recalibrates, never falls back to Phase 4 models,
    and never loads calibrator.joblib for user-facing probability output.
    """

    def __init__(self, artifacts_dir: Optional[Path] = None) -> None:
        self._lock = threading.Lock()
        self._repo_root = _resolve_repo_root()
        self._artifacts_dir = artifacts_dir or (
            self._repo_root / "ml" / "models" / "phase_5_5" / "selected"
        )
        self._loaded: Optional[LoadedMLArtifacts] = None

    @property
    def is_loaded(self) -> bool:
        return self._loaded is not None

    def reset(self) -> None:
        """Reset cached artifacts (intended for isolated unit tests only)."""
        with self._lock:
            self._loaded = None

    def get_artifacts(self) -> LoadedMLArtifacts:
        """Return cached frozen artifacts, loading and verifying them once if needed."""
        if self._loaded is not None:
            return self._loaded

        with self._lock:
            if self._loaded is not None:
                return self._loaded
            self._loaded = self._load_and_verify()
            return self._loaded

    def _load_and_verify(self) -> LoadedMLArtifacts:
        cfg_path = self._artifacts_dir / "inference_config.json"
        cls_path = self._artifacts_dir / "classifier.joblib"
        reg_path = self._artifacts_dir / "regressor.joblib"

        for label, path in [
            ("inference_config", cfg_path),
            ("classifier", cls_path),
            ("regressor", reg_path),
        ]:
            if not path.is_file():
                raise MLModelLoadError(f"Required Phase 5.5 artifact '{label}' is unavailable.")

        try:
            cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
        except Exception as exc:
            raise MLModelLoadError("Failed to parse Phase 5.5 inference configuration.") from exc

        feature_schema: List[str] = list(cfg.get("feature_schema", []))
        if len(feature_schema) != 38:
            raise MLModelLoadError(
                f"Expected 38 features in inference_config, found {len(feature_schema)}."
            )

        selected_cls = str(cfg.get("selected_classifier", ""))
        selected_reg = str(cfg.get("selected_regressor", ""))
        if selected_cls != "rf_d8_l10":
            raise MLModelLoadError(f"Unexpected classifier configuration: {selected_cls}")
        if selected_reg != "hist_gb_log1p_target":
            raise MLModelLoadError(f"Unexpected regressor configuration: {selected_reg}")

        threshold = float(cfg.get("selected_threshold", -1.0))
        if abs(threshold - 0.30) > 1e-9:
            raise MLModelLoadError(f"Frozen classifier threshold must be 0.30, got {threshold}")

        tp = cfg.get("temporal_persistence", {})
        min_consecutive = int(tp.get("min_consecutive", -1))
        timestep_minutes = float(tp.get("timestep_minutes", -1.0))
        if min_consecutive != 1:
            raise MLModelLoadError(f"Frozen temporal persistence k must be 1, got {min_consecutive}")
        if abs(timestep_minutes - 5.0) > 1e-9:
            raise MLModelLoadError(f"Frozen timestep must be 5.0 min, got {timestep_minutes}")

        bounds = cfg.get("regression_clip_bounds_minutes", [])
        if len(bounds) != 2 or abs(float(bounds[0]) - 5.0) > 1e-9 or abs(float(bounds[1]) - 120.0) > 1e-9:
            raise MLModelLoadError(f"Frozen regression clip bounds must be [5.0, 120.0], got {bounds}")

        node_policy = cfg.get("node_policy", {})
        eligible_normal = tuple(int(n) for n in node_policy.get("eligible_normal", []))
        advisory_only = tuple(int(n) for n in node_policy.get("advisory_only", []))
        if set(eligible_normal) != {2, 9, 10, 11} or set(advisory_only) != {6}:
            raise MLModelLoadError("Frozen node_policy mismatch.")

        _ensure_repo_root_on_sys_path(self._repo_root)

        try:
            classifier = joblib.load(cls_path)
            regressor = joblib.load(reg_path)
        except Exception as exc:
            raise MLModelLoadError("Failed to deserialize frozen Phase 5.5 model artifacts.") from exc

        for name, model in [("classifier", classifier), ("regressor", regressor)]:
            n_in = getattr(model, "n_features_in_", None)
            names_in = list(getattr(model, "feature_names_in_", []))
            if n_in != 38:
                raise MLModelLoadError(f"{name} expects {n_in} features, expected 38.")
            if names_in != feature_schema:
                raise MLModelLoadError(f"{name} feature_names_in_ does not match frozen 38-feature schema.")

        return LoadedMLArtifacts(
            classifier=classifier,
            regressor=regressor,
            config=cfg,
            feature_schema=tuple(feature_schema),
            model_version=str(cfg.get("model_version", "1.1.0-phase5.5")),
            selected_classifier=selected_cls,
            selected_regressor=selected_reg,
            classifier_threshold=threshold,
            min_consecutive=min_consecutive,
            timestep_minutes=timestep_minutes,
            clip_min_minutes=float(bounds[0]),
            clip_max_minutes=float(bounds[1]),
            eligible_normal_nodes=eligible_normal,
            advisory_only_nodes=advisory_only,
        )


ml_model_loader = Phase55ModelLoader()
