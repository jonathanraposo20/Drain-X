enum DuplicateLinkStatusValue {
  suspected,
  confirmed,
  dismissed,
  unknown;

  static DuplicateLinkStatusValue fromWire(String? raw) {
    switch (raw?.trim().toUpperCase()) {
      case 'SUSPECTED':
        return DuplicateLinkStatusValue.suspected;
      case 'CONFIRMED':
        return DuplicateLinkStatusValue.confirmed;
      case 'DISMISSED':
        return DuplicateLinkStatusValue.dismissed;
      default:
        return DuplicateLinkStatusValue.unknown;
    }
  }

  String get wireValue {
    switch (this) {
      case DuplicateLinkStatusValue.suspected:
        return 'SUSPECTED';
      case DuplicateLinkStatusValue.confirmed:
        return 'CONFIRMED';
      case DuplicateLinkStatusValue.dismissed:
        return 'DISMISSED';
      case DuplicateLinkStatusValue.unknown:
        return 'UNKNOWN';
    }
  }

  bool get isPendingReview => this == DuplicateLinkStatusValue.suspected;
  bool get isReviewed =>
      this == DuplicateLinkStatusValue.confirmed ||
      this == DuplicateLinkStatusValue.dismissed;
}

enum DuplicateConfidenceLevel {
  high,
  medium,
  low,
  unknown;

  static DuplicateConfidenceLevel fromWire(String? raw) {
    switch (raw?.trim().toUpperCase()) {
      case 'HIGH':
        return DuplicateConfidenceLevel.high;
      case 'MEDIUM':
        return DuplicateConfidenceLevel.medium;
      case 'LOW':
        return DuplicateConfidenceLevel.low;
      default:
        return DuplicateConfidenceLevel.unknown;
    }
  }

  String get wireValue {
    switch (this) {
      case DuplicateConfidenceLevel.high:
        return 'HIGH';
      case DuplicateConfidenceLevel.medium:
        return 'MEDIUM';
      case DuplicateConfidenceLevel.low:
        return 'LOW';
      case DuplicateConfidenceLevel.unknown:
        return 'UNKNOWN';
    }
  }
}

class DuplicateIncidentSummary {
  final String id;
  final String category;
  final String description;
  final double latitude;
  final double longitude;
  final String severity;
  final String status;
  final String source;
  final String? originOperationalMode;
  final String? assignedTo;
  final String assignmentType;
  final String? assignedTeamId;
  final String? municipalNotes;
  final int photoCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DuplicateIncidentSummary({
    required this.id,
    required this.category,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.severity,
    required this.status,
    required this.source,
    this.originOperationalMode,
    this.assignedTo,
    this.assignmentType = 'NONE',
    this.assignedTeamId,
    this.municipalNotes,
    this.photoCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get hasValidCoordinates {
    if (latitude.isNaN || longitude.isNaN) return false;
    if (latitude.abs() < 0.0001 && longitude.abs() < 0.0001) return false;
    if (latitude < -90.0 ||
        latitude > 90.0 ||
        longitude < -180.0 ||
        longitude > 180.0) {
      return false;
    }
    return true;
  }

  factory DuplicateIncidentSummary.fromJson(Map<String, dynamic> json) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final rawCreated = json['created_at']?.toString();
    final rawUpdated = json['updated_at']?.toString();

    return DuplicateIncidentSummary(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? 'OTHER',
      description: json['description']?.toString() ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      severity: json['severity']?.toString() ?? 'LOW',
      status: json['status']?.toString() ?? 'REPORTED',
      source: json['source']?.toString() ?? 'CITIZEN',
      originOperationalMode: json['origin_operational_mode']?.toString(),
      assignedTo: json['assigned_to']?.toString(),
      assignmentType: json['assignment_type']?.toString() ?? 'NONE',
      assignedTeamId: json['assigned_team_id']?.toString(),
      municipalNotes: json['municipal_notes']?.toString(),
      photoCount: (json['photo_count'] as num?)?.toInt() ?? 0,
      createdAt: (rawCreated != null ? DateTime.tryParse(rawCreated) : null) ??
          epoch,
      updatedAt: (rawUpdated != null ? DateTime.tryParse(rawUpdated) : null) ??
          epoch,
    );
  }
}

class DuplicateLink {
  final String linkId;
  final String incidentLowId;
  final String incidentHighId;
  final DuplicateLinkStatusValue linkStatus;
  final String rawLinkStatus;
  final String? primaryIncidentId;
  final String? duplicateIncidentId;
  final String detectionOrigin;
  final String detectedInMode;
  final double distanceMeters;
  final int timeDeltaSeconds;
  final double confidenceScore;
  final DuplicateConfidenceLevel confidenceBand;
  final String rawConfidenceBand;
  final List<String> matchReasons;
  final int reviewVersion;
  final String? reviewedBy;
  final String? reviewedRole;
  final DateTime? reviewedAt;
  final String? reviewReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DuplicateLink({
    required this.linkId,
    required this.incidentLowId,
    required this.incidentHighId,
    required this.linkStatus,
    required this.rawLinkStatus,
    this.primaryIncidentId,
    this.duplicateIncidentId,
    this.detectionOrigin = 'AUTOMATED',
    this.detectedInMode = 'SIMULATION',
    required this.distanceMeters,
    required this.timeDeltaSeconds,
    required this.confidenceScore,
    required this.confidenceBand,
    required this.rawConfidenceBand,
    this.matchReasons = const <String>[],
    this.reviewVersion = 0,
    this.reviewedBy,
    this.reviewedRole,
    this.reviewedAt,
    this.reviewReason,
    required this.createdAt,
    required this.updatedAt,
  });

  int get confidencePercent => (confidenceScore.clamp(0.0, 1.0) * 100).round();

  factory DuplicateLink.fromJson(Map<String, dynamic> json) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final rawStatus = json['link_status']?.toString() ?? 'SUSPECTED';
    final rawBand = json['confidence_band']?.toString() ?? 'LOW';
    final rawReviewedAt = json['reviewed_at']?.toString();
    final rawCreated = json['created_at']?.toString();
    final rawUpdated = json['updated_at']?.toString();
    final rawReasons = json['match_reasons'];

    return DuplicateLink(
      linkId: json['link_id']?.toString() ?? '',
      incidentLowId: json['incident_low_id']?.toString() ?? '',
      incidentHighId: json['incident_high_id']?.toString() ?? '',
      linkStatus: DuplicateLinkStatusValue.fromWire(rawStatus),
      rawLinkStatus: rawStatus,
      primaryIncidentId: json['primary_incident_id']?.toString(),
      duplicateIncidentId: json['duplicate_incident_id']?.toString(),
      detectionOrigin: json['detection_origin']?.toString() ?? 'AUTOMATED',
      detectedInMode: json['detected_in_mode']?.toString() ?? 'SIMULATION',
      distanceMeters: (json['distance_meters'] as num?)?.toDouble() ?? 0.0,
      timeDeltaSeconds: (json['time_delta_seconds'] as num?)?.toInt() ?? 0,
      confidenceScore: (json['confidence_score'] as num?)?.toDouble() ?? 0.0,
      confidenceBand: DuplicateConfidenceLevel.fromWire(rawBand),
      rawConfidenceBand: rawBand,
      matchReasons: rawReasons is List
          ? rawReasons.map((e) => e.toString()).toList()
          : const <String>[],
      reviewVersion: (json['review_version'] as num?)?.toInt() ?? 0,
      reviewedBy: json['reviewed_by']?.toString(),
      reviewedRole: json['reviewed_role']?.toString(),
      reviewedAt:
          rawReviewedAt != null ? DateTime.tryParse(rawReviewedAt) : null,
      reviewReason: json['review_reason']?.toString(),
      createdAt: (rawCreated != null ? DateTime.tryParse(rawCreated) : null) ??
          epoch,
      updatedAt: (rawUpdated != null ? DateTime.tryParse(rawUpdated) : null) ??
          epoch,
    );
  }
}

class DuplicateLinkDetail {
  final DuplicateLink link;
  final DuplicateIncidentSummary? incidentLow;
  final DuplicateIncidentSummary? incidentHigh;
  final DuplicateIncidentSummary? primaryIncident;
  final DuplicateIncidentSummary? duplicateIncident;

  const DuplicateLinkDetail({
    required this.link,
    this.incidentLow,
    this.incidentHigh,
    this.primaryIncident,
    this.duplicateIncident,
  });

  factory DuplicateLinkDetail.fromJson(Map<String, dynamic> json) {
    final rawLink = json['link'];
    final rawLow = json['incident_low'];
    final rawHigh = json['incident_high'];
    final rawPrimary = json['primary_incident'];
    final rawDuplicate = json['duplicate_incident'];

    return DuplicateLinkDetail(
      link: DuplicateLink.fromJson(
        rawLink is Map<String, dynamic> ? rawLink : const <String, dynamic>{},
      ),
      incidentLow: rawLow is Map<String, dynamic>
          ? DuplicateIncidentSummary.fromJson(rawLow)
          : null,
      incidentHigh: rawHigh is Map<String, dynamic>
          ? DuplicateIncidentSummary.fromJson(rawHigh)
          : null,
      primaryIncident: rawPrimary is Map<String, dynamic>
          ? DuplicateIncidentSummary.fromJson(rawPrimary)
          : null,
      duplicateIncident: rawDuplicate is Map<String, dynamic>
          ? DuplicateIncidentSummary.fromJson(rawDuplicate)
          : null,
    );
  }
}

class DuplicateQueueResponse {
  final List<DuplicateLinkDetail> items;
  final int total;
  final int suspectedCount;
  final int confirmedCount;
  final int dismissedCount;

  const DuplicateQueueResponse({
    required this.items,
    required this.total,
    required this.suspectedCount,
    required this.confirmedCount,
    required this.dismissedCount,
  });

  factory DuplicateQueueResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return DuplicateQueueResponse(
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(DuplicateLinkDetail.fromJson)
              .toList()
          : const <DuplicateLinkDetail>[],
      total: (json['total'] as num?)?.toInt() ?? 0,
      suspectedCount: (json['suspected_count'] as num?)?.toInt() ?? 0,
      confirmedCount: (json['confirmed_count'] as num?)?.toInt() ?? 0,
      dismissedCount: (json['dismissed_count'] as num?)?.toInt() ?? 0,
    );
  }
}
