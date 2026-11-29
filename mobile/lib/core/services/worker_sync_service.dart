import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../../models/user_session.dart';
import '../auth/auth_service.dart';
import '../network/api_client.dart';
import '../network/incident_stream_service.dart';
import '../storage/worker_offline_models.dart';
import '../storage/worker_offline_store.dart';

class WorkerSyncService with ChangeNotifier, WidgetsBindingObserver {
  static WorkerSyncService? _shared;
  static WorkerSyncService get shared =>
      _shared ??= WorkerSyncService(store: WorkerOfflineStore.shared);

  static const int maxAutoRetries = 5;
  static const Duration baseBackoff = Duration(seconds: 5);
  static const Duration maxBackoff = Duration(seconds: 300);

  final WorkerOfflineStore _store;
  final ApiClient _apiClient;
  final AuthService _authService;
  final IncidentStreamService? _streamService;
  final Connectivity _connectivity;
  final bool _observeLifecycleAndConnectivity;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  StreamSubscription<String?>? _resyncSub;
  Timer? _retryTimer;

  bool _isDisposed = false;
  bool _isSyncing = false;
  bool _isOnline = true;
  int _pendingOperationCount = 0;
  int _pendingEvidenceCount = 0;
  List<OfflineSyncOperation> _unresolvedConflicts = const [];
  DateTime? _lastSyncAt;
  String? _lastSyncError;

  WorkerSyncService({
    required WorkerOfflineStore store,
    ApiClient? apiClient,
    AuthService? authService,
    IncidentStreamService? streamService,
    Connectivity? connectivity,
    bool observeLifecycleAndConnectivity = true,
  })  : _store = store,
        _authService = authService ?? AuthService(),
        _apiClient = apiClient ?? ApiClient(authService: authService ?? AuthService()),
        _streamService = streamService,
        _connectivity = connectivity ?? Connectivity(),
        _observeLifecycleAndConnectivity = observeLifecycleAndConnectivity {
    _authService.addListener(_handleAuthChanged);
    final stream = _streamService;
    if (stream != null) {
      _resyncSub = stream.resyncRequired.listen((_) {
        unawaited(syncNow());
      });
    }
    if (_observeLifecycleAndConnectivity) {
      WidgetsBinding.instance.addObserver(this);
      _connectivitySub = _connectivity.onConnectivityChanged.listen(
        _handleConnectivityChanged,
      );
      unawaited(_checkInitialConnectivity());
    }
    unawaited(refreshSummary());
  }

  bool get isSyncing => _isSyncing;
  bool get isOnline => _isOnline;
  int get pendingOperationCount => _pendingOperationCount;
  int get pendingEvidenceCount => _pendingEvidenceCount;
  List<OfflineSyncOperation> get unresolvedConflicts => _unresolvedConflicts;
  DateTime? get lastSyncAt => _lastSyncAt;
  String? get lastSyncError => _lastSyncError;

  String? get _activeWorkerId {
    final session = _authService.currentSession;
    if (session == null || session.isDemo || !session.isAuthenticated) {
      return null;
    }
    if (session.role != UserRole.fieldWorker) {
      return null;
    }
    return session.userId;
  }

  Future<void> _checkInitialConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _isOnline = results.any((r) => r != ConnectivityResult.none);
      if (!_isDisposed) notifyListeners();
    } catch (_) {}
  }

  void _handleConnectivityChanged(List<ConnectivityResult> results) {
    final nextOnline = results.any((r) => r != ConnectivityResult.none);
    final restored = !_isOnline && nextOnline;
    _isOnline = nextOnline;
    if (!_isDisposed) notifyListeners();
    if (restored) {
      unawaited(syncNow());
    }
  }

  void _handleAuthChanged() {
    if (_isDisposed) return;
    final workerId = _activeWorkerId;
    if (workerId == null) {
      _retryTimer?.cancel();
      _retryTimer = null;
      _pendingOperationCount = 0;
      _pendingEvidenceCount = 0;
      _unresolvedConflicts = const [];
      _lastSyncAt = null;
      notifyListeners();
      return;
    }
    unawaited(refreshSummary().then((_) => syncNow(workerUserId: workerId)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(syncNow());
    }
  }

  Future<void> refreshSummary({String? workerUserId}) async {
    final workerId = workerUserId ?? _activeWorkerId;
    if (workerId == null) return;
    try {
      _pendingOperationCount =
          await _store.getPendingOperationCount(workerUserId: workerId);
      _pendingEvidenceCount =
          await _store.getPendingEvidenceCount(workerUserId: workerId);
      _unresolvedConflicts =
          await _store.getUnresolvedConflicts(workerUserId: workerId);
      _lastSyncAt = await _store.getLastSyncTimestamp(workerUserId: workerId);
      if (!_isDisposed) notifyListeners();
    } catch (_) {}
  }

  Future<void> retryOperation(String opId) async {
    final activeWorker = _activeWorkerId;
    if (activeWorker == null || _isSyncing) return;
    await _store.updateOperationStatus(
      workerUserId: activeWorker,
      opId: opId,
      status: OfflineSyncStatus.pending,
      lastError: null,
    );
    await syncNow(workerUserId: activeWorker);
  }

  Future<void> syncNow({String? workerUserId}) async {
    if (_isDisposed || _isSyncing) return;
    final activeWorker = _activeWorkerId;
    if (activeWorker == null) return;
    if (workerUserId != null && workerUserId != activeWorker) {
      // Never replay another worker's operations under the current session.
      return;
    }

    _retryTimer?.cancel();
    _retryTimer = null;
    _isSyncing = true;
    _lastSyncError = null;
    notifyListeners();

    var anyTransientFailure = false;
    var maxAttemptsSeen = 0;

    try {
      await _store.resetInterruptedOperations(workerUserId: activeWorker);
      final pending = await _store.getPendingOperations(
        workerUserId: activeWorker,
      );
      if (pending.isEmpty) {
        await refreshSummary(workerUserId: activeWorker);
        return;
      }

      try {
        await _authService.ensureValidSession();
      } on AuthException catch (e) {
        for (final op in pending) {
          await _store.updateOperationStatus(
            workerUserId: activeWorker,
            opId: op.opId,
            status: OfflineSyncStatus.authRequired,
            lastError: e.message,
          );
        }
        _lastSyncError = e.message;
        await refreshSummary(workerUserId: activeWorker);
        return;
      }

      // Group operations by incidentId to preserve FIFO ordering per incident
      // while allowing independent incidents to sync without blocking one another.
      final grouped = <String, List<OfflineSyncOperation>>{};
      for (final op in pending) {
        grouped.putIfAbsent(op.incidentId, () => []).add(op);
      }

      await Future.wait(
        grouped.values.map((opsForIncident) async {
          for (final op in opsForIncident) {
            if (_isDisposed || _activeWorkerId != activeWorker) break;
            final outcome = await _replaySingleOperation(activeWorker, op);
            if (outcome == _ReplayOutcome.transientFailure) {
              anyTransientFailure = true;
              maxAttemptsSeen = math.max(maxAttemptsSeen, op.attempts + 1);
              break; // Preserve FIFO ordering for this incident.
            }
            if (outcome == _ReplayOutcome.authRequired ||
                outcome == _ReplayOutcome.halted) {
              break; // Preserve FIFO ordering for this incident.
            }
          }
        }),
      );

      await refreshSummary(workerUserId: activeWorker);
    } on OfflineStoreException catch (e) {
      _lastSyncError = e.message;
    } finally {
      _isSyncing = false;
      if (!_isDisposed) notifyListeners();
      if (anyTransientFailure && !_isDisposed && _activeWorkerId == activeWorker) {
        _scheduleRetry(maxAttemptsSeen);
      }
    }
  }

  void _scheduleRetry(int attempts) {
    if (_isDisposed || attempts >= maxAutoRetries) return;
    final multiplier = math.pow(2, math.max(0, attempts - 1)).toInt();
    final delaySec = math.min(baseBackoff.inSeconds * multiplier, maxBackoff.inSeconds);
    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: delaySec), () {
      if (!_isDisposed) {
        unawaited(syncNow());
      }
    });
  }

  Future<_ReplayOutcome> _replaySingleOperation(
    String workerId,
    OfflineSyncOperation op,
  ) async {
    await _store.updateOperationStatus(
      workerUserId: workerId,
      opId: op.opId,
      status: OfflineSyncStatus.inProgress,
      attempts: op.attempts,
      lastError: null,
    );

    try {
      if (op.opType == OfflineSyncOpType.statusUpdate) {
        final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;
        final nextStatus = payload['status'] as String;
        final notes = payload['notes'] as String?;

        final updated = await _apiClient.updateIncident(
          op.incidentId,
          status: nextStatus,
          municipalNotes: notes,
          expectedStatus: op.expectedStatus,
          idempotencyKey: op.idempotencyKey,
        );
        await _store.cacheWorkerIncident(
          workerUserId: workerId,
          incident: updated,
        );
        await _store.markOperationSynced(
          workerUserId: workerId,
          opId: op.opId,
        );
        return _ReplayOutcome.synced;
      } else {
        if (op.evidenceFiles.isEmpty) {
          await _store.updateOperationStatus(
            workerUserId: workerId,
            opId: op.opId,
            status: OfflineSyncStatus.failed,
            attempts: op.attempts + 1,
            lastError: 'No evidence files registered for upload.',
          );
          return _ReplayOutcome.halted;
        }

        final items = <PhotoUploadItem>[];
        for (final f in op.evidenceFiles) {
          final file = File(f.localPath);
          if (!await file.exists()) {
            await _store.updateOperationStatus(
              workerUserId: workerId,
              opId: op.opId,
              status: OfflineSyncStatus.failed,
              attempts: op.attempts + 1,
              lastError: 'Local evidence file missing: ${f.filename}',
            );
            return _ReplayOutcome.halted;
          }
          final bytes = await file.readAsBytes();
          items.add(
            PhotoUploadItem(
              bytes: bytes,
              filename: f.filename,
              mimeType: f.mimeType,
            ),
          );
        }

        final updated = await _apiClient.uploadIncidentPhotos(
          op.incidentId,
          items,
          idempotencyKey: op.idempotencyKey,
        );
        await _store.cacheWorkerIncident(
          workerUserId: workerId,
          incident: updated,
        );
        await _store.markOperationSynced(
          workerUserId: workerId,
          opId: op.opId,
        );
        await _store.deleteConfirmedEvidence(
          workerUserId: workerId,
          opId: op.opId,
        );
        return _ReplayOutcome.synced;
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _store.updateOperationStatus(
          workerUserId: workerId,
          opId: op.opId,
          status: OfflineSyncStatus.authRequired,
          attempts: op.attempts + 1,
          lastError: e.message,
        );
        _lastSyncError = e.message;
        return _ReplayOutcome.authRequired;
      }
      if (e.statusCode == 403) {
        await _store.updateOperationStatus(
          workerUserId: workerId,
          opId: op.opId,
          status: OfflineSyncStatus.conflict,
          attempts: op.attempts + 1,
          lastError:
              'Assignment changed or access denied while offline: ${e.message}',
        );
        return _ReplayOutcome.halted;
      }
      if (e.statusCode == 409) {
        try {
          final latest = await _apiClient.getIncident(op.incidentId);
          await _store.cacheWorkerIncident(
            workerUserId: workerId,
            incident: latest,
          );
        } catch (_) {}
        await _store.updateOperationStatus(
          workerUserId: workerId,
          opId: op.opId,
          status: OfflineSyncStatus.conflict,
          attempts: op.attempts + 1,
          lastError:
              'Incident was updated or resolved elsewhere while offline: ${e.message}',
        );
        return _ReplayOutcome.halted;
      }
      if (e.statusCode == 0 || e.statusCode >= 500) {
        final nextAttempts = op.attempts + 1;
        await _store.updateOperationStatus(
          workerUserId: workerId,
          opId: op.opId,
          status: nextAttempts >= maxAutoRetries
              ? OfflineSyncStatus.failed
              : OfflineSyncStatus.pending,
          attempts: nextAttempts,
          lastError: e.message,
        );
        _lastSyncError = e.message;
        return _ReplayOutcome.transientFailure;
      }

      await _store.updateOperationStatus(
        workerUserId: workerId,
        opId: op.opId,
        status: OfflineSyncStatus.failed,
        attempts: op.attempts + 1,
        lastError: e.message,
      );
      return _ReplayOutcome.halted;
    } catch (e) {
      final nextAttempts = op.attempts + 1;
      await _store.updateOperationStatus(
        workerUserId: workerId,
        opId: op.opId,
        status: nextAttempts >= maxAutoRetries
            ? OfflineSyncStatus.failed
            : OfflineSyncStatus.pending,
        attempts: nextAttempts,
        lastError: e.toString(),
      );
      _lastSyncError = e.toString();
      return _ReplayOutcome.transientFailure;
    }
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _retryTimer?.cancel();
    _connectivitySub?.cancel();
    _resyncSub?.cancel();
    _authService.removeListener(_handleAuthChanged);
    if (_observeLifecycleAndConnectivity) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }
}

enum _ReplayOutcome {
  synced,
  transientFailure,
  authRequired,
  halted,
}
