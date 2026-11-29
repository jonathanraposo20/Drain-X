class HotspotCell {
  final String hotspotId;
  final double centerLatitude;
  final double centerLongitude;
  final double cellSizeMeters;
  final int incidentCount;
  final Map<String, int> categoryCounts;
  final Map<String, int> severityCounts;

  const HotspotCell({
    required this.hotspotId,
    required this.centerLatitude,
    required this.centerLongitude,
    required this.cellSizeMeters,
    required this.incidentCount,
    this.categoryCounts = const {},
    this.severityCounts = const {},
  });

  bool get hasValidCoordinates {
    if (centerLatitude.isNaN || centerLongitude.isNaN) return false;
    if (centerLatitude.abs() < 0.0001 && centerLongitude.abs() < 0.0001) {
      return false;
    }
    return centerLatitude >= -90.0 &&
        centerLatitude <= 90.0 &&
        centerLongitude >= -180.0 &&
        centerLongitude <= 180.0;
  }

  factory HotspotCell.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['category_counts'] as Map<String, dynamic>? ?? {};
    final rawSeverities = json['severity_counts'] as Map<String, dynamic>? ?? {};
    return HotspotCell(
      hotspotId: json['hotspot_id'] as String? ?? '',
      centerLatitude: (json['center_latitude'] as num?)?.toDouble() ?? 0.0,
      centerLongitude: (json['center_longitude'] as num?)?.toDouble() ?? 0.0,
      cellSizeMeters: (json['cell_size_meters'] as num?)?.toDouble() ?? 250.0,
      incidentCount: (json['incident_count'] as num?)?.toInt() ?? 0,
      categoryCounts: rawCategories.map(
        (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
      ),
      severityCounts: rawSeverities.map(
        (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
      ),
    );
  }
}

class HistoricalHotspotsResponse {
  final List<HotspotCell> hotspots;
  final int totalMatchingIncidents;
  final double cellSizeMeters;
  final int minCount;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final String aggregationNote;

  const HistoricalHotspotsResponse({
    required this.hotspots,
    required this.totalMatchingIncidents,
    required this.cellSizeMeters,
    required this.minCount,
    this.periodStart,
    this.periodEnd,
    required this.aggregationNote,
  });

  factory HistoricalHotspotsResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['hotspots'] as List<dynamic>? ?? const [];
    return HistoricalHotspotsResponse(
      hotspots: rawList
          .whereType<Map<String, dynamic>>()
          .map(HotspotCell.fromJson)
          .toList(),
      totalMatchingIncidents:
          (json['total_matching_incidents'] as num?)?.toInt() ?? 0,
      cellSizeMeters: (json['cell_size_meters'] as num?)?.toDouble() ?? 250.0,
      minCount: (json['min_count'] as num?)?.toInt() ?? 1,
      periodStart: json['period_start'] != null
          ? DateTime.tryParse(json['period_start'] as String)
          : null,
      periodEnd: json['period_end'] != null
          ? DateTime.tryParse(json['period_end'] as String)
          : null,
      aggregationNote: json['aggregation_note'] as String? ??
          'Aggregated from verified/resolved non-demo historical incidents only; does not represent a flood-risk prediction.',
    );
  }
}
