"""
DRAIN-X GIS & Spatial Analytics API (GIS-3).

Provides:
- Shared bounding-box validation helper for incident and GIS endpoints.
- GET /api/v1/gis/hotspots: Aggregated historical verified/resolved incident
  density cells with strict privacy, role-based authorization, and non-demo
  data-integrity safeguards.
"""

from datetime import datetime, timedelta, timezone
import math
from typing import Any, Dict, List, Optional, Tuple

from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.core.security import require_roles
from app.models.contracts import (
    HistoricalHotspotsResponseContract,
    HotspotCellContract,
    IncidentCategory,
    IncidentSeverity,
    IncidentSource,
    IncidentStatus,
)
from app.services.persistence_repository import persistence_repo
from app.services.state_store import state_store

router = APIRouter(prefix="/gis", tags=["GIS & Spatial Analytics"])

_METERS_PER_DEGREE_LAT = 111320.0
_MAX_HOTSPOT_DATE_RANGE_DAYS = 366


def validate_bounding_box(
    min_lat: Optional[float],
    max_lat: Optional[float],
    min_lng: Optional[float],
    max_lng: Optional[float],
) -> Optional[Tuple[float, float, float, float]]:
    """
    Validates optional geographic bounding-box parameters.
    Requires all 4 bounds when any bound is supplied, enforces WGS84 coordinate
    ranges, and rejects non-finite or inverted bounding boxes.
    """
    bounds = (min_lat, max_lat, min_lng, max_lng)
    if all(v is None for v in bounds):
        return None
    if any(v is None for v in bounds):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Bounding-box filtering requires all four parameters: min_lat, max_lat, min_lng, max_lng.",
        )

    assert min_lat is not None and max_lat is not None and min_lng is not None and max_lng is not None
    if not all(math.isfinite(v) for v in bounds):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Bounding-box coordinates must be finite numbers.",
        )
    if min_lat < -90.0 or max_lat > 90.0 or min_lng < -180.0 or max_lng > 180.0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Bounding-box coordinates are out of valid WGS84 range.",
        )
    if min_lat > max_lat or min_lng > max_lng:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Bounding-box is inverted: min_lat must be <= max_lat and min_lng must be <= max_lng.",
        )
    return (min_lat, max_lat, min_lng, max_lng)


def _is_valid_real_coordinate(lat: Optional[float], lng: Optional[float]) -> bool:
    if lat is None or lng is None:
        return False
    if not (math.isfinite(lat) and math.isfinite(lng)):
        return False
    if lat < -90.0 or lat > 90.0 or lng < -180.0 or lng > 180.0:
        return False
    if abs(lat) < 0.0001 and abs(lng) < 0.0001:
        return False
    return True


def _load_hotspot_records(
    *,
    bbox: Optional[Tuple[float, float, float, float]],
    category: Optional[IncidentCategory],
    severity: Optional[IncidentSeverity],
    start_date: Optional[datetime],
    end_date: Optional[datetime],
) -> List[Dict[str, Any]]:
    min_lat, max_lat, min_lng, max_lng = bbox if bbox else (None, None, None, None)

    if persistence_repo.is_configured:
        cloud_rows = persistence_repo.query_hotspot_source_incidents_sync(
            category=category.value if category else None,
            severity=severity.value if severity else None,
            min_lat=min_lat,
            max_lat=max_lat,
            min_lng=min_lng,
            max_lng=max_lng,
            start_date=start_date,
            end_date=end_date,
        )
        if cloud_rows is not None:
            return cloud_rows

    incidents = state_store.get_incidents(
        category=category,
        severity=severity,
        start_date=start_date,
        end_date=end_date,
        min_lat=min_lat,
        max_lat=max_lat,
        min_lng=min_lng,
        max_lng=max_lng,
    )
    return [
        {
            "id": i.id,
            "category": i.category.value if hasattr(i.category, "value") else str(i.category),
            "severity": i.severity.value if hasattr(i.severity, "value") else str(i.severity),
            "status": i.status.value if hasattr(i.status, "value") else str(i.status),
            "source": i.source.value if hasattr(i.source, "value") else str(i.source),
            "latitude": i.latitude,
            "longitude": i.longitude,
            "created_at": i.created_at,
        }
        for i in incidents
    ]


@router.get("/hotspots", response_model=HistoricalHotspotsResponseContract)
def get_historical_incident_hotspots(
    min_lat: Optional[float] = Query(None, description="Minimum latitude of bounding box"),
    max_lat: Optional[float] = Query(None, description="Maximum latitude of bounding box"),
    min_lng: Optional[float] = Query(None, description="Minimum longitude of bounding box"),
    max_lng: Optional[float] = Query(None, description="Maximum longitude of bounding box"),
    cell_size_meters: float = Query(250.0, ge=50.0, le=5000.0, description="Grid cell size in meters"),
    min_count: int = Query(1, ge=1, le=100, description="Minimum incident count per hotspot cell"),
    category: Optional[IncidentCategory] = Query(None, description="Filter by incident category"),
    severity: Optional[IncidentSeverity] = Query(None, description="Filter by incident severity"),
    start_date: Optional[datetime] = Query(None, description="Filter created on or after UTC datetime"),
    end_date: Optional[datetime] = Query(None, description="Filter created on or before UTC datetime"),
    limit: int = Query(100, ge=1, le=500, description="Maximum number of hotspot cells to return"),
    claims: Dict[str, Any] = Depends(require_roles(["municipality", "admin", "service_role"])),
) -> HistoricalHotspotsResponseContract:
    """
    Aggregate verified/resolved non-demo historical incidents into spatial grid cells.
    Returns approximate grid cell centers without personal data or exact residential locations.
    Restricted to municipality, admin, and service_role.
    """
    bbox = validate_bounding_box(min_lat, max_lat, min_lng, max_lng)

    norm_start = (
        start_date if (start_date is None or start_date.tzinfo) else start_date.replace(tzinfo=timezone.utc)
    )
    norm_end = (
        end_date if (end_date is None or end_date.tzinfo) else end_date.replace(tzinfo=timezone.utc)
    )
    if norm_start and norm_end:
        if norm_start > norm_end:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid date range: start_date must be <= end_date.",
            )
        if (norm_end - norm_start) > timedelta(days=_MAX_HOTSPOT_DATE_RANGE_DAYS):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Date range cannot exceed {_MAX_HOTSPOT_DATE_RANGE_DAYS} days.",
            )

    raw_rows = _load_hotspot_records(
        bbox=bbox,
        category=category,
        severity=severity,
        start_date=norm_start,
        end_date=norm_end,
    )

    allowed_statuses = {IncidentStatus.VERIFIED.value, IncidentStatus.RESOLVED.value}
    lat_step = cell_size_meters / _METERS_PER_DEGREE_LAT
    ref_lat = ((bbox[0] + bbox[1]) / 2.0) if bbox else 15.4925
    lng_step = cell_size_meters / (_METERS_PER_DEGREE_LAT * max(math.cos(math.radians(ref_lat)), 0.1))

    cells: Dict[Tuple[int, int], Dict[str, Any]] = {}
    matching_count = 0

    for row in raw_rows:
        row_status = str(row.get("status", "")).upper()
        row_source = str(row.get("source", "")).upper()
        if row_status not in allowed_statuses:
            continue
        if row_source in (IncidentSource.DEMO.value, "SIMULATION"):
            continue

        lat = row.get("latitude")
        lng = row.get("longitude")
        if not isinstance(lat, (int, float)) or not isinstance(lng, (int, float)):
            continue
        if not _is_valid_real_coordinate(float(lat), float(lng)):
            continue

        matching_count += 1
        lat_idx = math.floor(float(lat) / lat_step)
        lng_idx = math.floor(float(lng) / lng_step)
        key = (lat_idx, lng_idx)

        bucket = cells.get(key)
        if bucket is None:
            bucket = {
                "count": 0,
                "categories": {},
                "severities": {},
            }
            cells[key] = bucket

        bucket["count"] += 1
        cat_key = str(row.get("category", "OTHER"))
        sev_key = str(row.get("severity", "MEDIUM"))
        bucket["categories"][cat_key] = bucket["categories"].get(cat_key, 0) + 1
        bucket["severities"][sev_key] = bucket["severities"].get(sev_key, 0) + 1

    hotspots: List[HotspotCellContract] = []
    for (lat_idx, lng_idx), bucket in cells.items():
        if bucket["count"] < min_count:
            continue
        center_lat = max(-90.0, min(90.0, round((lat_idx + 0.5) * lat_step, 5)))
        center_lng = max(-180.0, min(180.0, round((lng_idx + 0.5) * lng_step, 5)))
        hotspots.append(
            HotspotCellContract(
                hotspot_id=f"HS-{int(round(cell_size_meters))}M-{lat_idx}:{lng_idx}",
                center_latitude=center_lat,
                center_longitude=center_lng,
                cell_size_meters=cell_size_meters,
                incident_count=bucket["count"],
                category_counts=bucket["categories"],
                severity_counts=bucket["severities"],
            )
        )

    hotspots.sort(key=lambda h: (-h.incident_count, h.hotspot_id))
    return HistoricalHotspotsResponseContract(
        hotspots=hotspots[:limit],
        total_matching_incidents=matching_count,
        cell_size_meters=cell_size_meters,
        min_count=min_count,
        period_start=norm_start,
        period_end=norm_end,
    )
