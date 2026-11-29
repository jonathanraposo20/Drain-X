import 'incident.dart';

enum IncidentStreamEventType {
  init,
  heartbeat,
  pong,
  error,
  resyncRequired,
  incidentReported,
  incidentTriaged,
  incidentAssigned,
  incidentInProgress,
  incidentResolved,
  incidentRejected,
  incidentPhotosAttached,
  duplicateSuspected,
  duplicateReviewed,
  unknown;

  static IncidentStreamEventType fromWire(String? raw) {
    switch (raw?.trim().toUpperCase()) {
      case 'INIT':
        return IncidentStreamEventType.init;
      case 'HEARTBEAT':
        return IncidentStreamEventType.heartbeat;
      case 'PONG':
        return IncidentStreamEventType.pong;
      case 'ERROR':
        return IncidentStreamEventType.error;
      case 'RESYNC_REQUIRED':
        return IncidentStreamEventType.resyncRequired;
      case 'INCIDENT_REPORTED':
        return IncidentStreamEventType.incidentReported;
      case 'INCIDENT_TRIAGED':
        return IncidentStreamEventType.incidentTriaged;
      case 'INCIDENT_ASSIGNED':
        return IncidentStreamEventType.incidentAssigned;
      case 'INCIDENT_IN_PROGRESS':
        return IncidentStreamEventType.incidentInProgress;
      case 'INCIDENT_RESOLVED':
        return IncidentStreamEventType.incidentResolved;
      case 'INCIDENT_REJECTED':
        return IncidentStreamEventType.incidentRejected;
      case 'INCIDENT_PHOTOS_ATTACHED':
        return IncidentStreamEventType.incidentPhotosAttached;
      case 'DUPLICATE_SUSPECTED':
        return IncidentStreamEventType.duplicateSuspected;
      case 'DUPLICATE_REVIEWED':
        return IncidentStreamEventType.duplicateReviewed;
      default:
        return IncidentStreamEventType.unknown;
    }
  }

  bool get isIncidentLifecycle =>
      this == IncidentStreamEventType.incidentReported ||
      this == IncidentStreamEventType.incidentTriaged ||
      this == IncidentStreamEventType.incidentAssigned ||
      this == IncidentStreamEventType.incidentInProgress ||
      this == IncidentStreamEventType.incidentResolved ||
      this == IncidentStreamEventType.incidentRejected ||
      this == IncidentStreamEventType.incidentPhotosAttached;

  bool get isDuplicateEvent =>
      this == IncidentStreamEventType.duplicateSuspected ||
      this == IncidentStreamEventType.duplicateReviewed;
}

class IncidentStreamInitMessage {
  final String eventType;
  final String protocolVersion;
  final String clientId;
  final String instanceId;
  final int currentSeqId;
  final String userId;
  final String role;
  final String? teamId;
  final DateTime? connectionTime;
  final String message;
  final int maxQueueSize;
  final double heartbeatIntervalSec;

  const IncidentStreamInitMessage({
    required this.eventType,
    required this.protocolVersion,
    required this.clientId,
    required this.instanceId,
    required this.currentSeqId,
    required this.userId,
    required this.role,
    this.teamId,
    this.connectionTime,
    required this.message,
    required this.maxQueueSize,
    required this.heartbeatIntervalSec,
  });

  factory IncidentStreamInitMessage.fromJson(Map<String, dynamic> json) {
    final rawTime = json['connection_time'] as String?;
    return IncidentStreamInitMessage(
      eventType: json['event_type'] as String? ?? 'INIT',
      protocolVersion: json['protocol_version'] as String? ?? '1.0',
      clientId: json['client_id'] as String? ?? '',
      instanceId: json['instance_id'] as String? ?? '',
      currentSeqId: (json['current_seq_id'] as num?)?.toInt() ?? 0,
      userId: json['user_id'] as String? ?? '',
      role: json['role'] as String? ?? 'citizen',
      teamId: json['team_id'] as String?,
      connectionTime: rawTime != null ? DateTime.tryParse(rawTime) : null,
      message: json['message'] as String? ?? '',
      maxQueueSize: (json['max_queue_size'] as num?)?.toInt() ?? 100,
      heartbeatIntervalSec:
          (json['heartbeat_interval_sec'] as num?)?.toDouble() ?? 15.0,
    );
  }
}

class IncidentStreamEvent {
  final String eventId;
  final int seqId;
  final String instanceId;
  final DateTime? timestamp;
  final IncidentStreamEventType eventType;
  final String rawEventType;
  final String? incidentId;
  final String? action;
  final String? previousStatus;
  final String? newStatus;
  final String? assignedTeamId;
  final String? assignedWorkerId;
  final String? previousAssignedTeamId;
  final String? previousAssignedWorkerId;
  final Incident? incident;
  final Map<String, dynamic>? duplicateLink;
  final String? reason;
  final String? message;

  const IncidentStreamEvent({
    required this.eventId,
    required this.seqId,
    required this.instanceId,
    this.timestamp,
    required this.eventType,
    required this.rawEventType,
    this.incidentId,
    this.action,
    this.previousStatus,
    this.newStatus,
    this.assignedTeamId,
    this.assignedWorkerId,
    this.previousAssignedTeamId,
    this.previousAssignedWorkerId,
    this.incident,
    this.duplicateLink,
    this.reason,
    this.message,
  });

  factory IncidentStreamEvent.fromJson(Map<String, dynamic> json) {
    final rawType = json['event_type'] as String? ?? 'UNKNOWN';
    final rawTimestamp = json['timestamp'] as String?;
    final rawIncident = json['incident'];
    final rawDuplicateLink = json['duplicate_link'];

    Incident? parsedIncident;
    if (rawIncident is Map<String, dynamic>) {
      try {
        parsedIncident = Incident.fromJson(rawIncident);
      } catch (_) {
        parsedIncident = null;
      }
    }

    return IncidentStreamEvent(
      eventId: json['event_id'] as String? ?? '',
      seqId: (json['seq_id'] as num?)?.toInt() ?? 0,
      instanceId: json['instance_id'] as String? ?? '',
      timestamp: rawTimestamp != null ? DateTime.tryParse(rawTimestamp) : null,
      eventType: IncidentStreamEventType.fromWire(rawType),
      rawEventType: rawType,
      incidentId: json['incident_id'] as String?,
      action: json['action'] as String?,
      previousStatus: json['previous_status'] as String?,
      newStatus: json['new_status'] as String?,
      assignedTeamId: json['assigned_team_id'] as String?,
      assignedWorkerId: json['assigned_worker_id'] as String?,
      previousAssignedTeamId: json['previous_assigned_team_id'] as String?,
      previousAssignedWorkerId: json['previous_assigned_worker_id'] as String?,
      incident: parsedIncident,
      duplicateLink: rawDuplicateLink is Map<String, dynamic>
          ? Map<String, dynamic>.from(rawDuplicateLink)
          : null,
      reason: json['reason'] as String?,
      message: json['message'] as String?,
    );
  }
}
