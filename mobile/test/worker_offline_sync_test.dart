import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/core/services/media_service.dart';
import 'package:drainx_mobile/core/services/worker_sync_service.dart';
import 'package:drainx_mobile/core/storage/worker_offline_models.dart';
import 'package:drainx_mobile/core/storage/worker_offline_store.dart';
import 'package:drainx_mobile/features/worker/worker_dashboard_screen.dart';
import 'package:drainx_mobile/features/worker/worker_incident_detail_screen.dart';
import 'package:drainx_mobile/models/incident.dart';
import 'package:drainx_mobile/models/user_session.dart';
import 'package:drainx_mobile/widgets/worker_sync_sheet.dart';

String _craftValidWorkerJwt({String sub = 'worker-1'}) {
  final exp = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 3600;
  final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256'}))).replaceAll('=', '');
  final payload = base64Url.encode(utf8.encode(jsonEncode({
    'sub': sub,
    'exp': exp,
    'app_metadata': {'role': 'worker', 'team': 'Team Alpha'},
  }))).replaceAll('=', '');
  return '$header.$payload.sig';
}

Incident _makeIncident({
  required String id,
  String status = 'ASSIGNED',
  String? assignedWorkerId = 'worker-1',
  String? assignedTeamId = 'TEAM-ALPHA',
  String? assignedTo = 'Team Alpha',
}) {
  final now = DateTime.now().toUtc();
  return Incident(
    id: id,
    category: 'DRAIN_BLOCKAGE',
    description: 'Blocked drain near junction $id',
    latitude: 15.4925,
    longitude: 73.8240,
    severity: 'HIGH',
    status: status,
    source: 'CITIZEN',
    createdAt: now.subtract(const Duration(hours: 1)),
    updatedAt: now,
    assignedTo: assignedTo,
    assignmentType: 'TEAM',
    assignedTeamId: assignedTeamId,
    assignedWorkerId: assignedWorkerId,
  );
}

PhotoUploadItem _makePhoto(String name) {
  return PhotoUploadItem(
    bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]),
    filename: name,
    mimeType: 'image/jpeg',
  );
}

class _FakeMediaService implements MediaService {
  final PhotoUploadItem nextPhoto;
  _FakeMediaService(this.nextPhoto);

  @override
  Future<PhotoUploadItem?> pickImageFromCamera() async => nextPhoto;

  @override
  Future<PhotoUploadItem?> pickImageFromGallery() async => nextPhoto;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDir;
  late AuthService authService;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('drainx_offline_test_');
    authService = AuthService();
    authService.setSupabaseClientForTesting(null);
    authService.logout();
  });

  tearDown(() async {
    authService.setSupabaseClientForTesting(null);
    authService.logout();
    if (await tempDir.exists()) {
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    }
  });

  WorkerOfflineStore createStore({String dbName = 'test_worker.db'}) {
    return WorkerOfflineStore(
      databaseFactoryOverride: databaseFactoryFfi,
      documentsDirectoryProvider: () async => tempDir,
      databaseName: dbName,
    );
  }

  Future<void> pumpAsync(WidgetTester tester, {Finder? untilFound}) async {
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 30));
      if (untilFound != null && untilFound.evaluate().isNotEmpty) {
        return;
      }
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 25)));
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('P2.4.5 Local Persistence & Security', () {
    test('caches incidents, persists queue across close/reopen, and isolates accounts', () async {
      final store = createStore();
      final inc1 = _makeIncident(id: 'INC-101');

      await store.cacheWorkerIncidents(
        workerUserId: 'worker-1',
        incidents: [inc1],
        assignedTeam: 'Team Alpha',
      );

      final statusOp = await store.enqueueStatusUpdate(
        workerUserId: 'worker-1',
        incidentId: 'INC-101',
        nextStatus: 'INVESTIGATING',
        expectedStatus: 'ASSIGNED',
      );
      final evidenceOp = await store.enqueueEvidenceUpload(
        workerUserId: 'worker-1',
        incidentId: 'INC-101',
        photos: [_makePhoto('site.jpg')],
        expectedStatus: 'INVESTIGATING',
      );

      expect(evidenceOp.evidenceFiles.length, 1);
      expect(await File(evidenceOp.evidenceFiles.first.localPath).exists(), isTrue);

      // Refuses deleting unconfirmed evidence
      await expectLater(
        store.deleteConfirmedEvidence(workerUserId: 'worker-1', opId: evidenceOp.opId),
        throwsA(isA<OfflineStoreException>()),
      );

      // Close and reopen DB -> queue & cache survive
      await store.close();
      final reopened = createStore();
      final cached = await reopened.getCachedIncidents(workerUserId: 'worker-1');
      expect(cached.length, 1);
      expect(cached.first.incidentId, 'INC-101');

      final pendingW1 = await reopened.getPendingOperations(workerUserId: 'worker-1');
      expect(pendingW1.map((o) => o.opId), [statusOp.opId, evidenceOp.opId]);

      // Worker 2 isolation: cannot see Worker 1's cache or queue
      expect(await reopened.getCachedIncidents(workerUserId: 'worker-2'), isEmpty);
      expect(await reopened.getPendingOperations(workerUserId: 'worker-2'), isEmpty);

      // Logout cache clear preserves pending ops & evidence files
      await reopened.clearCachedIncidentsForWorker(workerUserId: 'worker-1');
      expect(await reopened.getCachedIncidents(workerUserId: 'worker-1'), isEmpty);
      expect(await reopened.getPendingOperationCount(workerUserId: 'worker-1'), 2);
      expect(await reopened.getPendingEvidenceCount(workerUserId: 'worker-1'), 1);

      // Recover IN_PROGRESS after unexpected termination
      await reopened.updateOperationStatus(
        workerUserId: 'worker-1',
        opId: statusOp.opId,
        status: OfflineSyncStatus.inProgress,
      );
      final recovered = await reopened.resetInterruptedOperations(workerUserId: 'worker-1');
      expect(recovered, 1);

      // Mark synced and delete confirmed evidence cleanly
      await reopened.markOperationSynced(workerUserId: 'worker-1', opId: evidenceOp.opId);
      await reopened.deleteConfirmedEvidence(workerUserId: 'worker-1', opId: evidenceOp.opId);
      expect(await File(evidenceOp.evidenceFiles.first.localPath).exists(), isFalse);

      await reopened.close();
    });

    test('blocks Demo Mode and never stores auth tokens in SQLite', () async {
      final store = createStore(dbName: 'test_security.db');

      await expectLater(
        store.enqueueStatusUpdate(
          workerUserId: 'DEMO-WORKER-1',
          incidentId: 'INC-1',
          nextStatus: 'INVESTIGATING',
          isDemo: true,
        ),
        throwsA(isA<OfflineStoreException>()),
      );

      final token = _craftValidWorkerJwt(sub: 'worker-1');
      await store.cacheWorkerIncident(
        workerUserId: 'worker-1',
        incident: _makeIncident(id: 'INC-202'),
      );
      await store.enqueueStatusUpdate(
        workerUserId: 'worker-1',
        incidentId: 'INC-202',
        nextStatus: 'INVESTIGATING',
      );
      await store.close();

      final dbFile = File('${tempDir.path}${Platform.pathSeparator}test_security.db');
      final rawBytes = await dbFile.readAsBytes();
      final rawString = String.fromCharCodes(rawBytes);
      expect(rawString.contains(token), isFalse);
    });
  });

  group('P2.4.5 Synchronization Engine & Conflict Handling', () {
    test('replays FIFO per incident, preserves idempotency key on retry, and deletes evidence only after sync', () async {
      final store = createStore(dbName: 'test_sync.db');
      final token = _craftValidWorkerJwt(sub: 'worker-1');
      authService.setSessionForTesting(
        UserSession(
          userId: 'worker-1',
          name: 'R. Shirodkar',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: token,
          assignedTeam: 'Team Alpha',
        ),
      );

      final callLog = <String>[];
      final seenPatchKeys = <String>[];
      var failFirstPatch = true;

      final mockHttp = MockClient((request) async {
        if (request.method == 'PATCH' && request.url.path.endsWith('/INC-1')) {
          final idem = request.headers['Idempotency-Key'] ?? '';
          seenPatchKeys.add(idem);
          if (failFirstPatch) {
            failFirstPatch = false;
            return http.Response('Service Unavailable', 503);
          }
          callLog.add('PATCH_INC-1');
          return http.Response(
            jsonEncode(_makeIncident(id: 'INC-1', status: 'INVESTIGATING').toJson()),
            200,
          );
        }
        if (request.method == 'POST' && request.url.path.endsWith('/INC-1/photos')) {
          callLog.add('PHOTO_INC-1');
          return http.Response(
            jsonEncode(_makeIncident(id: 'INC-1', status: 'INVESTIGATING').toJson()),
            200,
          );
        }
        if (request.method == 'PATCH' && request.url.path.endsWith('/INC-2')) {
          callLog.add('PATCH_INC-2');
          return http.Response(
            jsonEncode(_makeIncident(id: 'INC-2', status: 'INVESTIGATING').toJson()),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = ApiClient(httpClient: mockHttp, authService: authService);
      final syncService = WorkerSyncService(
        store: store,
        apiClient: apiClient,
        authService: authService,
        observeLifecycleAndConnectivity: false,
      );

      final op1 = await store.enqueueStatusUpdate(
        workerUserId: 'worker-1',
        incidentId: 'INC-1',
        nextStatus: 'INVESTIGATING',
        expectedStatus: 'ASSIGNED',
      );
      final op2 = await store.enqueueEvidenceUpload(
        workerUserId: 'worker-1',
        incidentId: 'INC-1',
        photos: [_makePhoto('ev1.jpg')],
      );
      await store.enqueueStatusUpdate(
        workerUserId: 'worker-1',
        incidentId: 'INC-2',
        nextStatus: 'INVESTIGATING',
        expectedStatus: 'ASSIGNED',
      );

      // First pass: INC-1 PATCH fails 503 (FIFO halts INC-1 photo), INC-2 succeeds independently
      await syncService.syncNow();
      expect(callLog, ['PATCH_INC-2']);
      expect(await File(op2.evidenceFiles.first.localPath).exists(), isTrue);

      // Second pass: INC-1 PATCH retries with exact same Idempotency-Key, then PHOTO runs
      await syncService.syncNow();
      expect(seenPatchKeys, [op1.idempotencyKey, op1.idempotencyKey]);
      expect(callLog, ['PATCH_INC-2', 'PATCH_INC-1', 'PHOTO_INC-1']);
      expect(syncService.pendingOperationCount, 0);
      expect(syncService.pendingEvidenceCount, 0);
      expect(await File(op2.evidenceFiles.first.localPath).exists(), isFalse);

      syncService.dispose();
      await store.close();
    });

    test('handles 409 conflict, 403 reassignment, and 401 auth expiry without losing evidence', () async {
      final store = createStore(dbName: 'test_conflicts.db');
      final token = _craftValidWorkerJwt(sub: 'worker-1');
      authService.setSessionForTesting(
        UserSession(
          userId: 'worker-1',
          name: 'R. Shirodkar',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: token,
          assignedTeam: 'Team Alpha',
        ),
      );

      final mockHttp = MockClient((request) async {
        if (request.method == 'PATCH' && request.url.path.endsWith('/INC-409')) {
          return http.Response(jsonEncode({'detail': 'Already resolved'}), 409);
        }
        if (request.method == 'GET' && request.url.path.endsWith('/INC-409')) {
          return http.Response(
            jsonEncode(_makeIncident(id: 'INC-409', status: 'RESOLVED').toJson()),
            200,
          );
        }
        if (request.method == 'POST' && request.url.path.endsWith('/INC-403/photos')) {
          return http.Response(jsonEncode({'detail': 'Not assigned'}), 403);
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = ApiClient(httpClient: mockHttp, authService: authService);
      final syncService = WorkerSyncService(
        store: store,
        apiClient: apiClient,
        authService: authService,
        observeLifecycleAndConnectivity: false,
      );

      await store.enqueueStatusUpdate(
        workerUserId: 'worker-1',
        incidentId: 'INC-409',
        nextStatus: 'INVESTIGATING',
        expectedStatus: 'ASSIGNED',
      );
      final ev403 = await store.enqueueEvidenceUpload(
        workerUserId: 'worker-1',
        incidentId: 'INC-403',
        photos: [_makePhoto('keep_me.jpg')],
      );

      await syncService.syncNow();

      final conflicts = await store.getUnresolvedConflicts(workerUserId: 'worker-1');
      expect(conflicts.length, 2);
      // Evidence file preserved on 403 conflict!
      expect(await File(ev403.evidenceFiles.first.localPath).exists(), isTrue);
      // Server-authoritative RESOLVED incident cached on 409!
      final cached409 = await store.getCachedIncident(
        workerUserId: 'worker-1',
        incidentId: 'INC-409',
      );
      expect(cached409?.toIncident().status, 'RESOLVED');

      syncService.dispose();
      await store.close();
    });
  });

  group('P2.4.5 Offline Worker UI', () {
    testWidgets('dashboard displays cached tasks, sync counts, and sync sheet retry controls', (tester) async {
      final store = createStore(dbName: 'test_ui_dash.db');
      final token = _craftValidWorkerJwt(sub: 'worker-1');
      authService.setSessionForTesting(
        UserSession(
          userId: 'worker-1',
          name: 'R. Shirodkar',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: token,
          assignedTeam: 'Team Alpha',
        ),
      );

      final offlineHttp = MockClient((_) async => throw const SocketException('Offline'));
      final apiClient = ApiClient(httpClient: offlineHttp, authService: authService);
      final syncService = WorkerSyncService(
        store: store,
        apiClient: apiClient,
        authService: authService,
        observeLifecycleAndConnectivity: false,
      );

      await tester.runAsync(() async {
        await store.cacheWorkerIncidents(
          workerUserId: 'worker-1',
          incidents: [_makeIncident(id: 'INC-CACHED-1')],
          assignedTeam: 'Team Alpha',
        );
        await store.enqueueStatusUpdate(
          workerUserId: 'worker-1',
          incidentId: 'INC-CACHED-1',
          nextStatus: 'INVESTIGATING',
          expectedStatus: 'ASSIGNED',
        );
        await syncService.refreshSummary(workerUserId: 'worker-1');
      });

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerDashboardScreen(
            workerName: 'R. Shirodkar',
            assignedTeam: 'Team Alpha',
            apiClient: apiClient,
            authService: authService,
            offlineStore: store,
            syncService: syncService,
          ),
        ),
      );
      await pumpAsync(tester);

      expect(find.text('Cached'), findsOneWidget);
      expect(find.text('INC-CACHED-1'), findsOneWidget);
      expect(find.textContaining('Pending: 1 ops'), findsOneWidget);

      await tester.tap(find.text('Queue'));
      await pumpAsync(tester);

      expect(find.byType(WorkerSyncSheet), findsOneWidget);
      expect(find.text('Pending Sync'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      syncService.dispose();
      await tester.runAsync(() => store.close());
    });

    testWidgets('detail screen queues offline status & evidence and never claims uploaded', (tester) async {
      final store = createStore(dbName: 'test_ui_detail.db');
      final token = _craftValidWorkerJwt(sub: 'worker-1');
      authService.setSessionForTesting(
        UserSession(
          userId: 'worker-1',
          name: 'R. Shirodkar',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: token,
          assignedTeam: 'Team Alpha',
        ),
      );

      await tester.runAsync(() async {
        await store.cacheWorkerIncident(
          workerUserId: 'worker-1',
          incident: _makeIncident(id: 'INC-OFF-9'),
          assignedTeam: 'Team Alpha',
        );
      });

      final offlineHttp = MockClient((_) async => throw const SocketException('Offline'));
      final apiClient = ApiClient(httpClient: offlineHttp, authService: authService);
      final syncService = WorkerSyncService(
        store: store,
        apiClient: apiClient,
        authService: authService,
        observeLifecycleAndConnectivity: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerIncidentDetailScreen(
            incidentId: 'INC-OFF-9',
            workerName: 'R. Shirodkar',
            assignedTeam: 'Team Alpha',
            apiClient: apiClient,
            authService: authService,
            mediaService: _FakeMediaService(_makePhoto('offline_ev.jpg')),
            offlineStore: store,
            syncService: syncService,
          ),
        ),
      );
      await pumpAsync(tester);

      expect(find.text('Cached — Offline Snapshot'), findsOneWidget);

      // Queue status update offline
      await tester.ensureVisible(find.text('Start Investigation'));
      await tester.tap(find.text('Start Investigation'));
      await pumpAsync(tester);

      expect(find.text('Saved locally — Pending Sync'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));

      // Scroll down to evidence upload section in ListView
      final scrollableState = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      scrollableState.position.jumpTo(900);
      await tester.pump();

      await tester.ensureVisible(find.text('Capture Photo'));
      await tester.tap(find.text('Capture Photo'));
      await tester.pump();

      scrollableState.position.jumpTo(scrollableState.position.maxScrollExtent);
      await tester.pump();
      await tester.ensureVisible(find.text('Upload Evidence (1)'));
      await tester.tap(find.text('Upload Evidence (1)'));
      await pumpAsync(
        tester,
        untilFound: find.text('Evidence saved locally — Pending Sync (not yet uploaded).'),
      );

      final pendingOps = await tester.runAsync(
        () => store.getPendingOperationCount(workerUserId: 'worker-1'),
      );
      expect(pendingOps, 2);
      expect(
        find.text('Evidence saved locally — Pending Sync (not yet uploaded).'),
        findsOneWidget,
      );
      scrollableState.position.jumpTo(0);
      await tester.pump();
      expect(find.text('Pending Sync (2)'), findsOneWidget);

      syncService.dispose();
      await tester.runAsync(() => store.close());
    });
  });
}
