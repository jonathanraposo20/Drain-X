import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/localization/domain_l10n.dart';
import 'package:drainx_mobile/core/localization/kok_material_localizations.dart';
import 'package:drainx_mobile/core/localization/locale_controller.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/core/services/media_service.dart';
import 'package:drainx_mobile/core/services/worker_sync_service.dart';
import 'package:drainx_mobile/core/storage/worker_offline_store.dart';
import 'package:drainx_mobile/features/worker/worker_dashboard_screen.dart';
import 'package:drainx_mobile/features/worker/worker_incident_detail_screen.dart';
import 'package:drainx_mobile/l10n/app_localizations.dart';
import 'package:drainx_mobile/models/incident.dart';
import 'package:drainx_mobile/models/user_session.dart';
import 'package:drainx_mobile/widgets/language_selector_button.dart';
import 'package:drainx_mobile/widgets/worker_sync_sheet.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

Map<String, dynamic> _workerIncidentJson({
  String id = 'INC-WRK-1',
  String status = 'ASSIGNED',
  String category = 'DRAIN_BLOCKAGE',
  String severity = 'HIGH',
  String description = 'Citizen raw drainage report stays untranslated',
  String? assignedTo = 'Team Alpha',
  String? assignedTeamId = 'TEAM-ALPHA',
  String? assignedWorkerId = 'wrk-1',
  double latitude = 0.0,
  double longitude = 0.0,
}) {
  return {
    'id': id,
    'category': category,
    'description': description,
    'latitude': latitude,
    'longitude': longitude,
    'severity': severity,
    'status': status,
    'source': 'CITIZEN',
    'assigned_to': assignedTo,
    'assigned_team_id': assignedTeamId,
    'assigned_worker_id': assignedWorkerId,
    'photos': <String>[],
    'created_at': '2026-11-27T08:00:00Z',
    'updated_at': '2026-11-27T09:00:00Z',
  };
}

class _FakeMediaService implements MediaService {
  @override
  Future<PhotoUploadItem?> pickImageFromCamera() async => null;

  @override
  Future<PhotoUploadItem?> pickImageFromGallery() async => null;
}

Widget _wrapWithController(LocaleController controller, Widget child) {
  return ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      return MaterialApp(
        locale: controller.locale,
        supportedLocales: LocaleController.supportedLocales,
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          KokMaterialLocalizationsDelegate(),
          KokCupertinoLocalizationsDelegate(),
          KokWidgetsLocalizationsDelegate(),
        ],
        home: child,
      );
    },
  );
}

Future<void> _pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 30));
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 25)));
  }
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory tempDir;

  WorkerOfflineStore createStore({String dbName = 'test_worker_l10n.db'}) {
    return WorkerOfflineStore(
      databaseFactoryOverride: databaseFactoryFfi,
      documentsDirectoryProvider: () async => tempDir,
      databaseName: dbName,
    );
  }

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('hi');
    await initializeDateFormatting('mr');
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('drainx_worker_l10n_');
    SharedPreferences.setMockInitialValues({});
    AuthService().setSessionForTesting(
      UserSession(
        userId: 'wrk-1',
        name: 'Suresh Sawant',
        role: UserRole.fieldWorker,
        authType: AuthType.authenticated,
        token: 'wrk-jwt',
        assignedTeam: 'Team Alpha',
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
      ),
    );
    LocaleController().resetForTesting();
  });

  tearDown(() async {
    AuthService().setSessionForTesting(null);
    if (await tempDir.exists()) {
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    }
  });

  group('P3.1.6 Field Worker Interface Localization', () {
    testWidgets(
      'WorkerDashboardScreen renders in all 4 locales and switches at runtime',
      (tester) async {
        final controller = LocaleController();
        await controller.initialize();

        final store = createStore(dbName: 'dash.db');
        final syncService = WorkerSyncService(
          store: store,
          apiClient: ApiClient(
            httpClient: MockClient((_) async => http.Response('[]', 200)),
          ),
          authService: AuthService(),
          observeLifecycleAndConnectivity: false,
        );

        final mockClient = MockClient((req) async {
          if (req.url.path.contains('/incidents')) {
            return http.Response(
              jsonEncode([_workerIncidentJson()]),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            WorkerDashboardScreen(
              workerName: 'Suresh Sawant',
              assignedTeam: 'Team Alpha',
              apiClient: ApiClient(httpClient: mockClient),
              offlineStore: store,
              syncService: syncService,
            ),
          ),
        );
        await _pumpUntil(
          tester,
          find.text('Citizen raw drainage report stays untranslated'),
        );

        // English
        var l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.workerConsoleTitle), findsOneWidget);
        expect(find.text(l10n.workerKpiMyTasks.toUpperCase()), findsOneWidget);
        expect(find.text(l10n.workerFilterMyCrew(1)), findsOneWidget);
        expect(
          find.text('Citizen raw drainage report stays untranslated'),
          findsOneWidget,
        );

        // Runtime switch via LanguageSelectorButton -> Konkani
        await tester.tap(find.byType(LanguageSelectorButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.text('कोंकणी'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        l10n = lookupAppLocalizations(const Locale('kok'));
        expect(find.text(l10n.workerConsoleTitle), findsOneWidget);
        expect(find.text(l10n.workerKpiMyTasks.toUpperCase()), findsOneWidget);
        expect(find.text(l10n.workerFilterAllActive), findsOneWidget);

        // Hindi
        await controller.setLocale(const Locale('hi'));
        await tester.pump();
        l10n = lookupAppLocalizations(const Locale('hi'));
        expect(find.text(l10n.workerConsoleTitle), findsOneWidget);
        expect(find.text(l10n.workerKpiInvestigating.toUpperCase()), findsOneWidget);

        // Marathi
        await controller.setLocale(const Locale('mr'));
        await tester.pump();
        l10n = lookupAppLocalizations(const Locale('mr'));
        expect(find.text(l10n.workerConsoleTitle), findsOneWidget);
        expect(find.text(l10n.workerKpiResolved.toUpperCase()), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
        syncService.dispose();
        await tester.runAsync(
          () => store.close().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          ),
        );
      },
    );

    testWidgets(
      'WorkerIncidentDetailScreen localizes in all 4 locales and sends raw wire status transitions',
      (tester) async {
        final patchBodies = <Map<String, dynamic>>[];
        var currentStatus = 'ASSIGNED';

        final store = createStore(dbName: 'detail.db');
        final mockClient = MockClient((req) async {
          if (req.method == 'PATCH' &&
              req.url.path.endsWith('/incidents/INC-WRK-1')) {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            patchBodies.add(body);
            currentStatus = body['status'] as String;
            return http.Response(
              jsonEncode(_workerIncidentJson(status: currentStatus)),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.endsWith('/incidents/INC-WRK-1')) {
            return http.Response(
              jsonEncode(_workerIncidentJson(status: currentStatus)),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not Found', 404);
        });
        final apiClient = ApiClient(httpClient: mockClient);
        final syncService = WorkerSyncService(
          store: store,
          apiClient: apiClient,
          authService: AuthService(),
          observeLifecycleAndConnectivity: false,
        );

        final controller = LocaleController.forTesting(
          initialLocale: const Locale('hi'),
        );

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            WorkerIncidentDetailScreen(
              incidentId: 'INC-WRK-1',
              workerName: 'Suresh Sawant',
              assignedTeam: 'Team Alpha',
              apiClient: apiClient,
              mediaService: _FakeMediaService(),
              offlineStore: store,
              syncService: syncService,
            ),
          ),
        );

        var l10n = lookupAppLocalizations(const Locale('hi'));
        await _pumpUntil(tester, find.text(l10n.workerStartInvestigationBtn));

        expect(find.text(l10n.workerTaskTitle('INC-WRK-1')), findsOneWidget);
        expect(
          find.text(DomainL10n.incidentCategoryLabel('DRAIN_BLOCKAGE', l10n)),
          findsOneWidget,
        );
        expect(find.text(l10n.workerStartInvestigationBtn), findsOneWidget);
        expect(
          find.text('Citizen raw drainage report stays untranslated'),
          findsOneWidget,
        );

        // Trigger status transition in Hindi and verify raw wire values
        await tester.tap(find.text(l10n.workerStartInvestigationBtn));
        await _pumpUntil(tester, find.text(l10n.workerReturnToAssignedBtn));
        expect(patchBodies.length, 1);
        expect(patchBodies.first['status'], 'INVESTIGATING');
        expect(patchBodies.first['expected_status'], 'ASSIGNED');

        // Verify Return to Assigned label in Marathi
        await controller.setLocale(const Locale('mr'));
        await tester.pump();
        l10n = lookupAppLocalizations(const Locale('mr'));
        expect(find.text(l10n.workerReturnToAssignedBtn), findsOneWidget);

        // Verify Konkani & English titles
        await controller.setLocale(const Locale('kok'));
        await tester.pump();
        l10n = lookupAppLocalizations(const Locale('kok'));
        expect(find.text(l10n.workerTaskTitle('INC-WRK-1')), findsOneWidget);

        await controller.setLocale(const Locale('en'));
        await tester.pump();
        l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.workerReturnToAssignedBtn), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 11));
        syncService.dispose();
        await tester.runAsync(
          () => store.close().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          ),
        );
      },
    );

    testWidgets(
      'WorkerIncidentDetailScreen shows cached snapshot & pending sync banner and WorkerSyncSheet localizes queue states',
      (tester) async {
        final store = createStore(dbName: 'offline_sheet.db');

        final cachedIncident = Incident.fromJson(_workerIncidentJson());
        await tester.runAsync(() async {
          await store.cacheWorkerIncidents(
            workerUserId: 'wrk-1',
            assignedTeam: 'Team Alpha',
            incidents: [cachedIncident],
          );
          await store.enqueueStatusUpdate(
            workerUserId: 'wrk-1',
            incidentId: 'INC-WRK-1',
            nextStatus: 'INVESTIGATING',
            expectedStatus: 'ASSIGNED',
          );
          await store.enqueueEvidenceUpload(
            workerUserId: 'wrk-1',
            incidentId: 'INC-WRK-1',
            photos: [
              PhotoUploadItem(
                filename: 'drain_photo.jpg',
                mimeType: 'image/jpeg',
                bytes: Uint8List.fromList([1, 2, 3, 4]),
              ),
            ],
            expectedStatus: 'ASSIGNED',
          );
        });

        final offlineApiClient = ApiClient(
          httpClient: MockClient(
            (_) async => throw ApiException(0, 'Offline'),
          ),
        );
        final syncService = WorkerSyncService(
          store: store,
          apiClient: offlineApiClient,
          authService: AuthService(),
          observeLifecycleAndConnectivity: false,
        );
        await tester.runAsync(
          () => syncService.refreshSummary(workerUserId: 'wrk-1'),
        );

        final controller = LocaleController.forTesting(
          initialLocale: const Locale('hi'),
        );
        final l10n = lookupAppLocalizations(const Locale('hi'));

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            WorkerIncidentDetailScreen(
              incidentId: 'INC-WRK-1',
              workerName: 'Suresh Sawant',
              assignedTeam: 'Team Alpha',
              apiClient: offlineApiClient,
              mediaService: _FakeMediaService(),
              offlineStore: store,
              syncService: syncService,
            ),
          ),
        );
        await _pumpUntil(tester, find.text(l10n.workerCachedSnapshotTitle));

        expect(find.text(l10n.workerCachedSnapshotTitle), findsOneWidget);
        expect(find.text('${l10n.syncStatusPending} (2)'), findsOneWidget);
        expect(find.text(l10n.workerPendingSyncTapHint), findsOneWidget);

        // Open WorkerSyncSheet
        await tester.tap(find.text('${l10n.syncStatusPending} (2)'));
        await _pumpUntil(
          tester,
          find.text('INC-WRK-1 • ${l10n.syncOpStatusUpdate}'),
        );

        expect(find.byType(WorkerSyncSheet), findsOneWidget);
        expect(
          find.text(l10n.syncQueueIncidentTitle('INC-WRK-1')),
          findsOneWidget,
        );
        expect(
          find.text('INC-WRK-1 • ${l10n.syncOpStatusUpdate}'),
          findsOneWidget,
        );
        expect(
          find.text('INC-WRK-1 • ${l10n.syncOpEvidenceUpload}'),
          findsOneWidget,
        );

        syncService.dispose();
        await tester.runAsync(
          () => store.close().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          ),
        );
      },
    );

    testWidgets(
      'WorkerIncidentDetailScreen localizes Demo Mode read-only restrictions',
      (tester) async {
        AuthService().loginDemo(
          role: UserRole.fieldWorker,
          displayName: 'Demo Worker',
          assignedTeam: 'Team Alpha',
        );

        final store = createStore(dbName: 'demo.db');
        final mockClient = MockClient((req) async {
          if (req.url.path.endsWith('/incidents/INC-WRK-1')) {
            return http.Response(
              jsonEncode(_workerIncidentJson()),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not Found', 404);
        });
        final apiClient = ApiClient(httpClient: mockClient);
        final syncService = WorkerSyncService(
          store: store,
          apiClient: apiClient,
          authService: AuthService(),
          observeLifecycleAndConnectivity: false,
        );

        final controller = LocaleController.forTesting(
          initialLocale: const Locale('kok'),
        );
        final l10n = lookupAppLocalizations(const Locale('kok'));

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            WorkerIncidentDetailScreen(
              incidentId: 'INC-WRK-1',
              workerName: 'Demo Worker',
              assignedTeam: 'Team Alpha',
              apiClient: apiClient,
              mediaService: _FakeMediaService(),
              offlineStore: store,
              syncService: syncService,
            ),
          ),
        );
        await _pumpUntil(tester, find.text(l10n.workerDemoReadOnlyTitle));

        expect(find.text(l10n.workerDemoReadOnlyTitle), findsOneWidget);
        expect(find.text(l10n.workerDemoReadOnlyMessage), findsOneWidget);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await tester.pump();
        expect(find.text(l10n.workerUploadDemoReadOnly), findsOneWidget);

        syncService.dispose();
        await tester.runAsync(
          () => store.close().timeout(
            const Duration(seconds: 2),
            onTimeout: () {},
          ),
        );
      },
    );
  });
}
