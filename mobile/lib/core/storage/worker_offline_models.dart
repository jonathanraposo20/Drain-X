import 'dart:convert';

import '../../models/incident.dart';

enum OfflineSyncOpType {
  statusUpdate('STATUS_UPDATE'),
  evidenceUpload('EVIDENCE_UPLOAD');

  final String wireValue;
  const OfflineSyncOpType(this.wireValue);

  static OfflineSyncOpType fromWire(String raw) {
    return OfflineSyncOpType.values.firstWhere(
      (e) => e.wireValue == raw,
      orElse: () => throw ArgumentError('Unsupported offline op_type: $raw'),
    );
  }
}

enum OfflineSyncStatus {
  pending('PENDING'),
  inProgress('IN_PROGRESS'),
  conflict('CONFLICT'),
  failed('FAILED'),
  synced('SYNCED'),
  authRequired('AUTH_REQUIRED');

  final String wireValue;
  const OfflineSyncStatus(this.wireValue);

  static OfflineSyncStatus fromWire(String raw) {
    return OfflineSyncStatus.values.firstWhere(
      (e) => e.wireValue == raw,
      orElse: () => throw ArgumentError('Unsupported offline status: $raw'),
    );
  }
}

class OfflineStoreException implements Exception {
  final String message;

  const OfflineStoreException(this.message);

  @override
  String toString() => 'OfflineStoreException: $message';
}

class CachedWorkerIncident {
  final String incidentId;
  final String workerUserId;
  final String assignedTeam;
  final String payloadJson;
  final DateTime serverUpdatedAt;
  final DateTime syncedAt;

  const CachedWorkerIncident({
    required this.incidentId,
    required this.workerUserId,
    required this.assignedTeam,
    required this.payloadJson,
    required this.serverUpdatedAt,
    required this.syncedAt,
  });

  Incident toIncident() {
    final map = jsonDecode(payloadJson) as Map<String, dynamic>;
    return Incident.fromJson(map);
  }

  Map<String, Object?> toMap() => {
        'incident_id': incidentId,
        'worker_user_id': workerUserId,
        'assigned_team': assignedTeam,
        'payload_json': payloadJson,
        'server_updated_at': serverUpdatedAt.toUtc().toIso8601String(),
        'synced_at': syncedAt.toUtc().toIso8601String(),
      };

  factory CachedWorkerIncident.fromMap(Map<String, Object?> map) {
    return CachedWorkerIncident(
      incidentId: map['incident_id'] as String,
      workerUserId: map['worker_user_id'] as String,
      assignedTeam: map['assigned_team'] as String? ?? '',
      payloadJson: map['payload_json'] as String,
      serverUpdatedAt: DateTime.parse(map['server_updated_at'] as String).toUtc(),
      syncedAt: DateTime.parse(map['synced_at'] as String).toUtc(),
    );
  }
}

class OfflineEvidenceFile {
  final String fileId;
  final String opId;
  final String incidentId;
  final String localPath;
  final String filename;
  final String mimeType;
  final int byteSize;
  final int sortOrder;

  const OfflineEvidenceFile({
    required this.fileId,
    required this.opId,
    required this.incidentId,
    required this.localPath,
    required this.filename,
    required this.mimeType,
    required this.byteSize,
    required this.sortOrder,
  });

  Map<String, Object?> toMap() => {
        'file_id': fileId,
        'op_id': opId,
        'incident_id': incidentId,
        'local_path': localPath,
        'filename': filename,
        'mime_type': mimeType,
        'byte_size': byteSize,
        'sort_order': sortOrder,
      };

  factory OfflineEvidenceFile.fromMap(Map<String, Object?> map) {
    return OfflineEvidenceFile(
      fileId: map['file_id'] as String,
      opId: map['op_id'] as String,
      incidentId: map['incident_id'] as String,
      localPath: map['local_path'] as String,
      filename: map['filename'] as String,
      mimeType: map['mime_type'] as String,
      byteSize: (map['byte_size'] as num).toInt(),
      sortOrder: (map['sort_order'] as num).toInt(),
    );
  }
}

class OfflineSyncOperation {
  final String opId;
  final String workerUserId;
  final String incidentId;
  final OfflineSyncOpType opType;
  final String payloadJson;
  final String idempotencyKey;
  final String? expectedStatus;
  final OfflineSyncStatus status;
  final int attempts;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<OfflineEvidenceFile> evidenceFiles;

  const OfflineSyncOperation({
    required this.opId,
    required this.workerUserId,
    required this.incidentId,
    required this.opType,
    required this.payloadJson,
    required this.idempotencyKey,
    this.expectedStatus,
    required this.status,
    required this.attempts,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
    this.evidenceFiles = const [],
  });

  Map<String, Object?> toMap() => {
        'op_id': opId,
        'worker_user_id': workerUserId,
        'incident_id': incidentId,
        'op_type': opType.wireValue,
        'payload_json': payloadJson,
        'idempotency_key': idempotencyKey,
        'expected_status': expectedStatus,
        'status': status.wireValue,
        'attempts': attempts,
        'last_error': lastError,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory OfflineSyncOperation.fromMap(
    Map<String, Object?> map, {
    List<OfflineEvidenceFile> evidenceFiles = const [],
  }) {
    return OfflineSyncOperation(
      opId: map['op_id'] as String,
      workerUserId: map['worker_user_id'] as String,
      incidentId: map['incident_id'] as String,
      opType: OfflineSyncOpType.fromWire(map['op_type'] as String),
      payloadJson: map['payload_json'] as String,
      idempotencyKey: map['idempotency_key'] as String,
      expectedStatus: map['expected_status'] as String?,
      status: OfflineSyncStatus.fromWire(map['status'] as String),
      attempts: (map['attempts'] as num).toInt(),
      lastError: map['last_error'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toUtc(),
      evidenceFiles: evidenceFiles,
    );
  }
}
