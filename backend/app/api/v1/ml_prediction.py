"""Isolated FastAPI router for the experimental Phase 5.5 ML Flood Predictor."""

from __future__ import annotations

import logging
from fastapi import APIRouter, HTTPException, status

from app.schemas.ml_prediction import MLMetadataResponse, MLPredictRequest, MLPredictResponse
from app.services.ml_feature_builder import MLFeatureEngineeringError
from app.services.ml_model_loader import MLModelLoadError
from app.services.ml_prediction_service import ml_prediction_service

logger = logging.getLogger("drainx.ml_prediction")

router = APIRouter(
    prefix="/ml",
    tags=["Experimental ML Predictor"],
)


@router.get(
    "/metadata",
    response_model=MLMetadataResponse,
    summary="Get frozen Phase 5.5 ML model metadata, supported nodes, and training-derived rainfall presets",
)
def get_ml_metadata() -> MLMetadataResponse:
    try:
        return ml_prediction_service.get_metadata()
    except MLModelLoadError as exc:
        logger.error("ML metadata unavailable: %s", exc)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Experimental ML model artifacts are currently unavailable.",
        ) from None
    except Exception:
        logger.exception("Unexpected error retrieving ML metadata.")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to retrieve experimental ML metadata.",
        ) from None


@router.post(
    "/predict",
    response_model=MLPredictResponse,
    summary="Run isolated Phase 5.5 experimental ML time-to-threshold prediction",
)
def predict_ml_flood_ttf(payload: MLPredictRequest) -> MLPredictResponse:
    try:
        return ml_prediction_service.predict(payload)
    except MLFeatureEngineeringError as exc:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail=str(exc),
        ) from None
    except MLModelLoadError as exc:
        logger.error("ML inference unavailable due to model load failure: %s", exc)
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Experimental ML model artifacts are currently unavailable.",
        ) from None
    except Exception:
        logger.exception("Unexpected error during experimental ML inference.")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Experimental ML inference failed due to an internal error.",
        ) from None
