import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/incident.dart';
import '../network/api_client.dart';
import 'worker_offline_models.dart';

class WorkerOfflineStore {
  static final WorkerOfflineStore shared = WorkerOfflineStore();

  static const int schemaVersion = 1;
  static const String defaultDatabaseName = 'drainx_worker_offline.db';
  static const String evidenceFolderName = 'offline_evidence';

  final DatabaseFactory? _databaseFactoryOverride;
  final Future<Directory> Function()? _documentsDirProvider;
  final String _databaseName;
  final Random _random = Random.secure();

  Database? _db;
  Future<Database>? _openFuture;

  WorkerOfflineStore({
    DatabaseFactory? databaseFactoryOverride,
    Future<Directory> Function()? documentsDirectoryProvider,
    String databaseName = defaultDatabaseName,
  })  : _databaseFactoryOverride = databaseFactoryOverride,
        _documentsDirProvider = documentsDirectoryProvider,
        _databaseName = databaseName;

  Future<Database> _getDatabase() async {
    if (_db != null && _db!.isOpen) return _db!;
    return _openFuture ??= _openDatabase().whenComplete(() {
      _openFuture = null;
    });
  }

  Future<Database> _openDatabase() async {
    try {
      final factory = _databaseFactoryOverride ?? databaseFactory;
      final String dbPath;
      if (_databaseName == inMemoryDatabasePath) {
        dbPath = inMemoryDatabasePath;
      } else {
        final baseDir = await (_documentsDirProvider?.call() ??
            getApplicationDocumentsDirectory());
        dbPath = '${baseDir.path}${Platform.pathSeparator}$_databaseName';
      }

      _db = await factory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: (db, version) async {
            await _createSchema(db);
          },
        ),
      );
      return _db!;
    } catch (e) {
      throw OfflineStoreException(
        'Failed to initialize offline worker database: $e',
      );
    }
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE cached_worker_incidents (
        incident_id TEXT PRIMARY KEY,
        worker_user_id TEXT NOT NULL,
        assigned_team TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        server_updated_at TEXT NOT NULL,
        synced_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE offline_sync_queue (
        op_id TEXT PRIMARY KEY,
        worker_user_id TEXT NOT NULL,
        incident_id TEXT NOT NULL,
        op_type TEXT NOT NULL CHECK (op_type IN ('STATUS_UPDATE', 'EVIDENCE_UPLOAD')),
        payload_json TEXT NOT NULL,
        idempotency_key TEXT NOT NULL,
        expected_status TEXT,
        status TEXT NOT NULL CHECK (status IN ('PENDING', 'IN_PROGRESS', 'CONFLICT', 'FAILED', 'SYNCED', 'AUTH_REQUIRED')),
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE offline_evidence_files (
        file_id TEXT PRIMARY KEY,
        op_id TEXT NOT NULL,
        incident_id TEXT NOT NULL,
        local_path TEXT NOT NULL,
        filename TEXT NOT NULL,
        mime_type TEXT NOT NULL,
        byte_size INTEGER NOT NULL,
        sort_order INTEGER NOT NULL,
        FOREIGN KEY (op_id) REFERENCES offline_sync_queue (op_id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_cached_incidents_worker
      ON cached_worker_incidents (worker_user_id, synced_at DESC)
    ''');

    await db.execute('''
      CREATE INDEX idx_sync_queue_worker_status_created
      ON offline_sync_queue (worker_user_id, status, created_at ASC)
    ''');

    await db.execute('''
      CREATE INDEX idx_sync_queue_incident_created
      ON offline_sync_queue (worker_user_id, incident_id, created_at ASC)
    ''');

    await db.execute('''
      CREATE INDEX idx_evidence_files_op
      ON offline_evidence_files (op_id, sort_order ASC)
    ''');

    await db.execute('''
      CREATE INDEX idx_evidence_files_incident
      ON offline_evidence_files (incident_id)
    ''');
  }

  void _assertLiveWorkerScope(String workerUserId, {bool isDemo = false}) {
    final trimmed = workerUserId.trim();
    if (trimmed.isEmpty) {
      throw const OfflineStoreException('Authenticated worker user ID is required.');
    }
    if (isDemo || trimmed.startsWith('DEMO-')) {
      throw const OfflineStoreException(
        'Offline synchronization storage is disabled in Demo Mode.',
      );
    }
  }

  String _generateUuidLikeId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  String _sanitizeSegment(String input, {String fallback = 'item'}) {
    final cleaned = input.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return cleaned.isEmpty ? fallback : cleaned;
  }

  Map<String, dynamic> _incidentToCacheMap(Incident incident) {
    final map = incident.toJson();
    map['is_demo'] = incident.isDemo;
    return map;
  }

  Future<void> cacheWorkerIncidents({
    required String workerUserId,
    required List<Incident> incidents,
    String? assignedTeam,
    DateTime? syncedAt,
    bool replaceForWorker = false,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final syncTime = (syncedAt ?? DateTime.now()).toUtc().toIso8601String();

    await db.transaction((txn) async {
      if (replaceForWorker) {
        await txn.delete(
          'cached_worker_incidents',
          where: 'worker_user_id = ?',
          whereArgs: [workerUserId],
        );
      }

      for (final incident in incidents) {
        if (incident.isDemo) continue;
        final cached = CachedWorkerIncident(
          incidentId: incident.id,
          workerUserId: workerUserId,
          assignedTeam: assignedTeam ?? incident.assignedTeamId ?? incident.assignedTo ?? '',
          payloadJson: jsonEncode(_incidentToCacheMap(incident)),
          serverUpdatedAt: incident.updatedAt.toUtc(),
          syncedAt: DateTime.parse(syncTime).toUtc(),
        );
        await txn.insert(
          'cached_worker_incidents',
          cached.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> cacheWorkerIncident({
    required String workerUserId,
    required Incident incident,
    String? assignedTeam,
    DateTime? syncedAt,
  }) {
    return cacheWorkerIncidents(
      workerUserId: workerUserId,
      incidents: [incident],
      assignedTeam: assignedTeam,
      syncedAt: syncedAt,
      replaceForWorker: false,
    );
  }

  Future<List<CachedWorkerIncident>> getCachedIncidents({
    required String workerUserId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final rows = await db.query(
      'cached_worker_incidents',
      where: 'worker_user_id = ?',
      whereArgs: [workerUserId],
      orderBy: 'server_updated_at DESC',
    );
    return rows.map(CachedWorkerIncident.fromMap).toList();
  }

  Future<CachedWorkerIncident?> getCachedIncident({
    required String workerUserId,
    required String incidentId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final rows = await db.query(
      'cached_worker_incidents',
      where: 'worker_user_id = ? AND incident_id = ?',
      whereArgs: [workerUserId, incidentId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CachedWorkerIncident.fromMap(rows.first);
  }

  Future<DateTime?> getLastSyncTimestamp({required String workerUserId}) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final rows = await db.rawQuery(
      'SELECT MAX(synced_at) AS last_sync FROM cached_worker_incidents WHERE worker_user_id = ?',
      [workerUserId],
    );
    final raw = rows.firstOrNull?['last_sync'] as String?;
    return raw == null ? null : DateTime.tryParse(raw)?.toUtc();
  }

  Future<OfflineSyncOperation> enqueueStatusUpdate({
    required String workerUserId,
    required String incidentId,
    required String nextStatus,
    String? expectedStatus,
    String? notes,
    bool isDemo = false,
  }) async {
    _assertLiveWorkerScope(workerUserId, isDemo: isDemo);
    final cleanIncidentId = incidentId.trim();
    if (cleanIncidentId.isEmpty) {
      throw const OfflineStoreException('Incident ID is required.');
    }

    final db = await _getDatabase();
    final now = DateTime.now().toUtc();
    final opId = _generateUuidLikeId();
    final op = OfflineSyncOperation(
      opId: opId,
      workerUserId: workerUserId,
      incidentId: cleanIncidentId,
      opType: OfflineSyncOpType.statusUpdate,
      payloadJson: jsonEncode({
        'status': nextStatus,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      }),
      idempotencyKey: ApiClient.generateIdempotencyKey(),
      expectedStatus: expectedStatus,
      status: OfflineSyncStatus.pending,
      attempts: 0,
      createdAt: now,
      updatedAt: now,
    );

    await db.insert(
      'offline_sync_queue',
      op.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return op;
  }

  Future<OfflineSyncOperation> enqueueEvidenceUpload({
    required String workerUserId,
    required String incidentId,
    required List<PhotoUploadItem> photos,
    String? expectedStatus,
    bool isDemo = false,
  }) async {
    _assertLiveWorkerScope(workerUserId, isDemo: isDemo);
    final cleanIncidentId = incidentId.trim();
    if (cleanIncidentId.isEmpty) {
      throw const OfflineStoreException('Incident ID is required.');
    }
    if (photos.isEmpty) {
      throw const OfflineStoreException('At least one photo is required.');
    }
    if (photos.length > ApiClient.maxPhotosPerIncident) {
      throw const OfflineStoreException(
        'Maximum ${ApiClient.maxPhotosPerIncident} photos allowed per upload.',
      );
    }

    for (final photo in photos) {
      final mime = photo.mimeType.trim().toLowerCase();
      if (!ApiClient.allowedPhotoMimeTypes.contains(mime)) {
        throw OfflineStoreException(
          'Unsupported image type "${photo.mimeType}". Allowed: JPEG, PNG, WebP.',
        );
      }
      if (photo.bytes.isEmpty) {
        throw OfflineStoreException('Image "${photo.filename}" is empty.');
      }
      if (photo.bytes.length > ApiClient.maxPhotoSizeBytes) {
        throw OfflineStoreException(
          'Image "${photo.filename}" exceeds the 5 MB per-file limit.',
        );
      }
    }

    final db = await _getDatabase();
    final now = DateTime.now().toUtc();
    final opId = _generateUuidLikeId();
    final docsDir = await (_documentsDirProvider?.call() ??
        getApplicationDocumentsDirectory());
    final opDir = Directory(
      '${docsDir.path}${Platform.pathSeparator}$evidenceFolderName'
      '${Platform.pathSeparator}${_sanitizeSegment(cleanIncidentId)}'
      '${Platform.pathSeparator}$opId',
    );
    await opDir.create(recursive: true);

    final writtenFiles = <File>[];
    final evidenceRecords = <OfflineEvidenceFile>[];

    try {
      for (var i = 0; i < photos.length; i++) {
        final photo = photos[i];
        final fileId = _generateUuidLikeId();
        final safeName = '${i + 1}_${_sanitizeSegment(photo.filename, fallback: 'photo.jpg')}';
        final targetFile = File('${opDir.path}${Platform.pathSeparator}$safeName');
        if (await targetFile.exists()) {
          throw OfflineStoreException(
            'Refusing to overwrite existing evidence file: ${targetFile.path}',
          );
        }

        await targetFile.writeAsBytes(photo.bytes, flush: true);
        writtenFiles.add(targetFile);

        if (!await targetFile.exists() ||
            await targetFile.length() != photo.bytes.length) {
          throw OfflineStoreException(
            'Evidence file verification failed after writing ${targetFile.path}',
          );
        }

        evidenceRecords.add(
          OfflineEvidenceFile(
            fileId: fileId,
            opId: opId,
            incidentId: cleanIncidentId,
            localPath: targetFile.path,
            filename: safeName,
            mimeType: photo.mimeType.trim().toLowerCase(),
            byteSize: photo.bytes.length,
            sortOrder: i,
          ),
        );
      }

      final op = OfflineSyncOperation(
        opId: opId,
        workerUserId: workerUserId,
        incidentId: cleanIncidentId,
        opType: OfflineSyncOpType.evidenceUpload,
        payloadJson: jsonEncode({'file_count': evidenceRecords.length}),
        idempotencyKey: ApiClient.generateIdempotencyKey(),
        expectedStatus: expectedStatus,
        status: OfflineSyncStatus.pending,
        attempts: 0,
        createdAt: now,
        updatedAt: now,
        evidenceFiles: evidenceRecords,
      );

      await db.transaction((txn) async {
        await txn.insert(
          'offline_sync_queue',
          op.toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
        for (final fileRecord in evidenceRecords) {
          await txn.insert(
            'offline_evidence_files',
            fileRecord.toMap(),
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      });

      return op;
    } catch (e) {
      for (final f in writtenFiles) {
        try {
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }
      if (e is OfflineStoreException) rethrow;
      throw OfflineStoreException('Failed to persist offline evidence: $e');
    }
  }

  Future<List<OfflineEvidenceFile>> _getEvidenceFilesForOp(
    DatabaseExecutor executor,
    String opId,
  ) async {
    final rows = await executor.query(
      'offline_evidence_files',
      where: 'op_id = ?',
      whereArgs: [opId],
      orderBy: 'sort_order ASC',
    );
    return rows.map(OfflineEvidenceFile.fromMap).toList();
  }

  Future<List<OfflineSyncOperation>> getPendingOperations({
    required String workerUserId,
    String? incidentId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final statuses = [
      OfflineSyncStatus.pending.wireValue,
      OfflineSyncStatus.failed.wireValue,
      OfflineSyncStatus.authRequired.wireValue,
    ];
    final placeholders = List.filled(statuses.length, '?').join(', ');
    final where = incidentId == null
        ? 'worker_user_id = ? AND status IN ($placeholders)'
        : 'worker_user_id = ? AND incident_id = ? AND status IN ($placeholders)';
    final args = <Object?>[
      workerUserId,
      if (incidentId != null) incidentId,
      ...statuses,
    ];

    final rows = await db.query(
      'offline_sync_queue',
      where: where,
      whereArgs: args,
      orderBy: 'incident_id ASC, created_at ASC, op_id ASC',
    );

    final result = <OfflineSyncOperation>[];
    for (final row in rows) {
      final opId = row['op_id'] as String;
      final files = await _getEvidenceFilesForOp(db, opId);
      result.add(OfflineSyncOperation.fromMap(row, evidenceFiles: files));
    }
    return result;
  }

  Future<void> updateOperationStatus({
    required String workerUserId,
    required String opId,
    required OfflineSyncStatus status,
    int? attempts,
    String? lastError,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      'status': status.wireValue,
      'updated_at': now,
      if (attempts != null) 'attempts': attempts,
      'last_error': lastError,
    };

    final updated = await db.update(
      'offline_sync_queue',
      values,
      where: 'op_id = ? AND worker_user_id = ?',
      whereArgs: [opId, workerUserId],
    );
    if (updated == 0) {
      throw OfflineStoreException(
        'Offline operation "$opId" not found for current worker.',
      );
    }
  }

  Future<void> markOperationSynced({
    required String workerUserId,
    required String opId,
  }) {
    return updateOperationStatus(
      workerUserId: workerUserId,
      opId: opId,
      status: OfflineSyncStatus.synced,
      lastError: null,
    );
  }

  Future<int> getPendingOperationCount({
    required String workerUserId,
    String? incidentId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final where = incidentId == null
        ? 'worker_user_id = ? AND status != ?'
        : 'worker_user_id = ? AND incident_id = ? AND status != ?';
    final args = <Object?>[
      workerUserId,
      if (incidentId != null) incidentId,
      OfflineSyncStatus.synced.wireValue,
    ];
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM offline_sync_queue WHERE $where',
      args,
    );
    return (rows.firstOrNull?['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<int> getPendingEvidenceCount({
    required String workerUserId,
    String? incidentId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final where = incidentId == null
        ? 'q.worker_user_id = ? AND q.status != ?'
        : 'q.worker_user_id = ? AND q.incident_id = ? AND q.status != ?';
    final args = <Object?>[
      workerUserId,
      if (incidentId != null) incidentId,
      OfflineSyncStatus.synced.wireValue,
    ];
    final rows = await db.rawQuery(
      '''
      SELECT COUNT(f.file_id) AS cnt
      FROM offline_evidence_files f
      INNER JOIN offline_sync_queue q ON q.op_id = f.op_id
      WHERE $where
      ''',
      args,
    );
    return (rows.firstOrNull?['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<List<OfflineSyncOperation>> getUnresolvedConflicts({
    required String workerUserId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final rows = await db.query(
      'offline_sync_queue',
      where: 'worker_user_id = ? AND status = ?',
      whereArgs: [workerUserId, OfflineSyncStatus.conflict.wireValue],
      orderBy: 'updated_at DESC',
    );
    final result = <OfflineSyncOperation>[];
    for (final row in rows) {
      final opId = row['op_id'] as String;
      final files = await _getEvidenceFilesForOp(db, opId);
      result.add(OfflineSyncOperation.fromMap(row, evidenceFiles: files));
    }
    return result;
  }

  /// Returns all non-synced operations (PENDING, IN_PROGRESS, FAILED,
  /// AUTH_REQUIRED, CONFLICT) for UI inspection and manual retry.
  Future<List<OfflineSyncOperation>> getAllUnresolvedOperations({
    required String workerUserId,
    String? incidentId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final where = incidentId == null
        ? 'worker_user_id = ? AND status != ?'
        : 'worker_user_id = ? AND incident_id = ? AND status != ?';
    final args = <Object?>[
      workerUserId,
      if (incidentId != null) incidentId,
      OfflineSyncStatus.synced.wireValue,
    ];
    final rows = await db.query(
      'offline_sync_queue',
      where: where,
      whereArgs: args,
      orderBy: 'created_at DESC',
    );
    final result = <OfflineSyncOperation>[];
    for (final row in rows) {
      final opId = row['op_id'] as String;
      final files = await _getEvidenceFilesForOp(db, opId);
      result.add(OfflineSyncOperation.fromMap(row, evidenceFiles: files));
    }
    return result;
  }

  /// Explicitly deletes confirmed evidence files and their database records
  /// only after the parent operation has been marked SYNCED.
  Future<void> deleteConfirmedEvidence({
    required String workerUserId,
    required String opId,
    bool force = false,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    final filesToDelete = <String>[];

    await db.transaction((txn) async {
      final opRows = await txn.query(
        'offline_sync_queue',
        where: 'op_id = ? AND worker_user_id = ?',
        whereArgs: [opId, workerUserId],
        limit: 1,
      );
      if (opRows.isEmpty) {
        throw OfflineStoreException('Operation "$opId" not found for worker.');
      }
      final opStatus = OfflineSyncStatus.fromWire(opRows.first['status'] as String);
      if (!force && opStatus != OfflineSyncStatus.synced) {
        throw const OfflineStoreException(
          'Refusing to delete unconfirmed evidence before server sync confirmation.',
        );
      }

      final fileRows = await txn.query(
        'offline_evidence_files',
        where: 'op_id = ?',
        whereArgs: [opId],
      );
      for (final r in fileRows) {
        filesToDelete.add(r['local_path'] as String);
      }
      await txn.delete(
        'offline_evidence_files',
        where: 'op_id = ?',
        whereArgs: [opId],
      );
    });

    for (final path in filesToDelete) {
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {
        // File cleanup failure after DB record removal is non-fatal.
      }
    }
  }

  /// Clears cached incident snapshots for the worker on logout/account switch
  /// while preserving any pending operations and evidence files safely in their
  /// isolated worker_user_id scope.
  Future<void> clearCachedIncidentsForWorker({
    required String workerUserId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    await db.delete(
      'cached_worker_incidents',
      where: 'worker_user_id = ?',
      whereArgs: [workerUserId],
    );
  }

  /// Recovers operations left IN_PROGRESS after an unexpected app termination
  /// back to PENDING so they can be retried safely with their idempotency key.
  Future<int> resetInterruptedOperations({
    required String workerUserId,
  }) async {
    _assertLiveWorkerScope(workerUserId);
    final db = await _getDatabase();
    return db.update(
      'offline_sync_queue',
      {
        'status': OfflineSyncStatus.pending.wireValue,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'worker_user_id = ? AND status = ?',
      whereArgs: [workerUserId, OfflineSyncStatus.inProgress.wireValue],
    );
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
