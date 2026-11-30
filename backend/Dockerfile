# Multi-stage production Dockerfile for DRAIN-X FastAPI backend
# Build context MUST be the repository root:
#   docker build -f backend/Dockerfile -t drainx-backend .
FROM python:3.12-slim AS builder

WORKDIR /build

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    curl \
    && rm -rf /var/lib/apt/lists/*

COPY backend/requirements.txt ./requirements.txt
RUN pip install --no-cache-dir --user -r requirements.txt

# Final runner stage
FROM python:3.12-slim AS runner

WORKDIR /app/backend

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/home/drainx/.local/bin:$PATH" \
    PORT=8000 \
    HOST=0.0.0.0

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Run as non-privileged user for security
RUN groupadd -g 1001 drainx && useradd -u 1001 -g drainx -m -s /bin/bash drainx

COPY --from=builder /root/.local /home/drainx/.local

# Backend application
COPY --chown=drainx:drainx backend/app /app/backend/app

# Minimal frozen Phase 5.5 ML artifacts and required unpickling module
COPY --chown=drainx:drainx ml/src/__init__.py /app/ml/src/__init__.py
COPY --chown=drainx:drainx ml/src/refine_regressor.py /app/ml/src/refine_regressor.py
COPY --chown=drainx:drainx ml/src/model_comparison.py /app/ml/src/model_comparison.py
COPY --chown=drainx:drainx ml/models/phase_5_5/selected/classifier.joblib /app/ml/models/phase_5_5/selected/classifier.joblib
COPY --chown=drainx:drainx ml/models/phase_5_5/selected/regressor.joblib /app/ml/models/phase_5_5/selected/regressor.joblib
COPY --chown=drainx:drainx ml/models/phase_5_5/selected/inference_config.json /app/ml/models/phase_5_5/selected/inference_config.json

USER drainx

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD curl -f http://127.0.0.1:${PORT}/api/v1/health/liveness || exit 1

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000} --workers 1"]
