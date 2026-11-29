enum AlertSeverityLevel {
  info,
  warning,
  high,
  critical,
  unknown;

  static AlertSeverityLevel fromWire(String? raw) {
    switch (raw?.trim().toUpperCase()) {
      case 'INFO':
        return AlertSeverityLevel.info;
      case 'WARNING':
        return AlertSeverityLevel.warning;
      case 'HIGH':
        return AlertSeverityLevel.high;
      case 'CRITICAL':
        return AlertSeverityLevel.critical;
      default:
        return AlertSeverityLevel.unknown;
    }
  }

  String get wireValue {
    switch (this) {
      case AlertSeverityLevel.info:
        return 'INFO';
      case AlertSeverityLevel.warning:
        return 'WARNING';
      case AlertSeverityLevel.high:
        return 'HIGH';
      case AlertSeverityLevel.critical:
        return 'CRITICAL';
      case AlertSeverityLevel.unknown:
        return 'UNKNOWN';
    }
  }

  static const List<AlertSeverityLevel> creatableValues = [
    AlertSeverityLevel.info,
    AlertSeverityLevel.warning,
    AlertSeverityLevel.high,
    AlertSeverityLevel.critical,
  ];
}

class AlertItem {
  final String alertId;
  final String sectionId;
  final String alertType;
  final AlertSeverityLevel severity;
  final String rawSeverity;
  final DateTime timestamp;
  final String message;
  final bool resolved;
  final DateTime? resolvedAt;
  final Map<String, dynamic> contextData;

  const AlertItem({
    required this.alertId,
    required this.sectionId,
    required this.alertType,
    required this.severity,
    required this.rawSeverity,
    required this.timestamp,
    required this.message,
    required this.resolved,
    this.resolvedAt,
    this.contextData = const <String, dynamic>{},
  });

  factory AlertItem.fromJson(Map<String, dynamic> json) {
    final rawSev = json['severity']?.toString() ?? 'WARNING';
    final rawTs = json['timestamp']?.toString();
    final rawResolvedAt = json['resolved_at']?.toString();
    final rawContext = json['context_data'];

    return AlertItem(
      alertId: json['alert_id']?.toString() ?? '',
      sectionId: json['section_id']?.toString() ?? '',
      alertType: json['alert_type']?.toString() ?? '',
      severity: AlertSeverityLevel.fromWire(rawSev),
      rawSeverity: rawSev,
      timestamp: (rawTs != null ? DateTime.tryParse(rawTs) : null) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      message: json['message']?.toString() ?? '',
      resolved: json['resolved'] == true,
      resolvedAt:
          rawResolvedAt != null ? DateTime.tryParse(rawResolvedAt) : null,
      contextData: rawContext is Map
          ? Map<String, dynamic>.from(
              rawContext.map((k, v) => MapEntry(k.toString(), v)),
            )
          : const <String, dynamic>{},
    );
  }
}
