import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/features/auth/unauthorized_screen.dart';
import 'package:drainx_mobile/features/citizen/citizen_alerts_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_alerts_screen.dart';
import 'package:drainx_mobile/models/alert_item.dart';
import 'package:drainx_mobile/models/user_session.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

Map<String, dynamic> _alertJson({
  String alertId = 'alt-1',
  String sectionId = 'SEC_INFLOW',
  String alertType = 'HIGH_SURGE',
  String severity = 'HIGH',
  String message = 'Abnormal sudden surge in inflow',
  bool resolved = false,
  String? resolvedAt,
  Map<String, dynamic>? contextData,
}) {
  return <String, dynamic>{
    'alert_id': alertId,
    'section_id': sectionId,
    'alert_type': alertType,
    'severity': severity,
    'timestamp': '2026-11-27T01:00:00Z',
    'message': message,
    'resolved': resolved,
    'resolved_at': resolvedAt,
    'context_data': contextData ?? <String, dynamic>{'inflow_lpm': 18.5},
  };
}

void main() {
  setUp(() {
    AuthService().setSessionForTesting(null);
  });

  tearDown(() {
    AuthService().setSessionForTesting(null);
  });

  group('AlertItem model', () {
    test('parses INFO, WARNING, HIGH, CRITICAL, nullable resolved_at, context_data, and unknown values', () {
      for (final level in ['INFO', 'WARNING', 'HIGH', 'CRITICAL']) {
        final item = AlertItem.fromJson(
          _alertJson(
            severity: level,
            resolved: level == 'INFO',
            resolvedAt: level == 'INFO' ? '2026-11-27T02:00:00Z' : null,
            contextData: {'level': level},
          ),
        );
        expect(item.severity.wireValue, level);
        expect(item.contextData['level'], level);
        if (level == 'INFO') {
          expect(item.resolved, isTrue);
          expect(item.resolvedAt, isNotNull);
        } else {
          expect(item.resolved, isFalse);
          expect(item.resolvedAt, isNull);
        }
      }

      final malformed = AlertItem.fromJson(<String, dynamic>{
        'alert_id': 'alt-x',
        'section_id': 'SEC_0',
        'alert_type': 'CUSTOM',
        'severity': 'EXTREME_UNKNOWN',
        'timestamp': 'not-a-date',
        'message': 'Fallback check',
        'resolved': false,
        'resolved_at': null,
        'context_data': 'invalid-type',
      });
      expect(malformed.severity, AlertSeverityLevel.unknown);
      expect(malformed.rawSeverity, 'EXTREME_UNKNOWN');
      expect(malformed.contextData, isEmpty);
      expect(malformed.resolvedAt, isNull);
    });
  });

  group('ApiClient alert methods', () {
    test('getAlerts sends active_only query parameter and auth header', () async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'muni-1',
          name: 'Officer',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: 'jwt-muni',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      final capturedUris = <Uri>[];
      final capturedAuth = <String?>[];
      final client = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          capturedUris.add(req.url);
          capturedAuth.add(req.headers['Authorization']);
          return http.Response(
            jsonEncode([_alertJson()]),
            200,
            headers: _jsonHeaders,
          );
        }),
      );

      final active = await client.getAlerts(activeOnly: true);
      final all = await client.getAlerts(activeOnly: false);

      expect(active.length, 1);
      expect(all.length, 1);
      expect(capturedUris[0].path, '/api/v1/alerts');
      expect(capturedUris[0].queryParameters['active_only'], 'true');
      expect(capturedUris[1].queryParameters['active_only'], 'false');
      expect(capturedAuth, ['Bearer jwt-muni', 'Bearer jwt-muni']);
    });

    test('createAlert and resolveAlert send expected payloads, paths, and handle 401/403/404/422', () async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'muni-1',
          name: 'Officer',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: 'jwt-muni',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      Map<String, dynamic>? sentBody;
      Uri? resolveUri;
      var nextStatus = 201;
      String nextBody = jsonEncode(_alertJson(alertId: 'alt-new'));

      final client = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          if (req.method == 'GET' && req.url.path == '/api/v1/alerts') {
            return http.Response(nextBody, nextStatus, headers: _jsonHeaders);
          }
          if (req.method == 'POST' && req.url.path == '/api/v1/alerts') {
            sentBody = jsonDecode(req.body) as Map<String, dynamic>;
            return http.Response(nextBody, nextStatus, headers: _jsonHeaders);
          }
          if (req.method == 'POST' && req.url.path.endsWith('/resolve')) {
            resolveUri = req.url;
            return http.Response(nextBody, nextStatus, headers: _jsonHeaders);
          }
          return http.Response('Not found', 404);
        }),
      );

      final created = await client.createAlert(
        sectionId: 'SEC_OUTFLOW',
        alertType: 'BLOCKAGE_RISK',
        message: 'Rapid level rise',
        severity: AlertSeverityLevel.critical,
        contextData: {'depth_cm': 42},
      );
      expect(created.alertId, 'alt-new');
      expect(sentBody, <String, dynamic>{
        'section_id': 'SEC_OUTFLOW',
        'alert_type': 'BLOCKAGE_RISK',
        'message': 'Rapid level rise',
        'severity': 'CRITICAL',
        'context_data': {'depth_cm': 42},
      });

      nextStatus = 200;
      nextBody = jsonEncode(
        _alertJson(
          alertId: 'alt-new',
          resolved: true,
          resolvedAt: '2026-11-27T02:00:00Z',
        ),
      );
      final resolved = await client.resolveAlert('alt-new');
      expect(resolveUri?.path, '/api/v1/alerts/alt-new/resolve');
      expect(resolved.resolved, isTrue);

      // 422 validation error
      nextStatus = 422;
      nextBody = '{"detail":"Validation error"}';
      await expectLater(
        () => client.createAlert(
          sectionId: 'S',
          alertType: 'A',
          message: 'M',
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422)),
      );

      // 404 on resolve
      nextStatus = 404;
      nextBody = '{"detail":"Not found"}';
      await expectLater(
        () => client.resolveAlert('missing-id'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
      );

      // 403 preserves session
      nextStatus = 403;
      nextBody = '{"detail":"Forbidden"}';
      await expectLater(
        () => client.resolveAlert('alt-new'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403)),
      );
      expect(auth.isLoggedIn, isTrue);

      // 401 clears session
      nextStatus = 401;
      nextBody = '{"detail":"Unauthorized"}';
      await expectLater(
        () => client.getAlerts(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(auth.isLoggedIn, isFalse);
    });
  });

  group('CitizenAlertsScreen', () {
    testWidgets('shows loading, active/all alerts, empty state, and error/retry recovery', (tester) async {
      final completer = Completer<http.Response>();
      var callCount = 0;
      final requestedActiveOnly = <String?>[];

      final client = ApiClient(
        httpClient: MockClient((req) async {
          callCount += 1;
          requestedActiveOnly.add(req.url.queryParameters['active_only']);
          if (callCount == 1) {
            return completer.future;
          }
          if (callCount == 2) {
            return http.Response('Server Error', 500);
          }
          if (req.url.queryParameters['active_only'] == 'false') {
            return http.Response(
              jsonEncode([
                _alertJson(
                  alertId: 'alt-res',
                  alertType: 'RESOLVED_SURGE',
                  severity: 'INFO',
                  resolved: true,
                  resolvedAt: '2026-11-27T02:00:00Z',
                  message: 'Water levels normalized',
                ),
              ]),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('[]', 200, headers: _jsonHeaders);
        }),
      );

      await tester.pumpWidget(
        MaterialApp(home: CitizenAlertsScreen(apiClient: client)),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Complete initial load with 1 active alert
      completer.complete(
        http.Response(
          jsonEncode([
            _alertJson(
              alertId: 'alt-act',
              alertType: 'FLASH_FLOOD_WARNING',
              severity: 'CRITICAL',
              message: 'Severe waterlogging near Panaji market',
            ),
          ]),
          200,
          headers: _jsonHeaders,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FLASH_FLOOD_WARNING'), findsOneWidget);
      expect(find.text('CRITICAL'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.text('Severe waterlogging near Panaji market'), findsOneWidget);

      // Refresh triggers error -> Retry recovers with empty active state
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(find.text('Unable to Load Alerts'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('No Active Alerts'), findsOneWidget);

      // Switch to All Alerts
      await tester.tap(find.text('All Alerts'));
      await tester.pumpAndSettle();
      expect(requestedActiveOnly.last, 'false');
      expect(find.text('RESOLVED_SURGE'), findsOneWidget);
      expect(find.text('RESOLVED'), findsOneWidget);
      expect(find.text('INFO'), findsOneWidget);
    });
  });

  group('MunicipalAlertsScreen', () {
    testWidgets('validates & creates alerts, confirms & resolves alerts, blocks Demo Mode, and shows 403/role guard', (tester) async {
      final auth = AuthService();

      // Unauthorized role sees UnauthorizedScreen
      auth.setSessionForTesting(
        UserSession(
          userId: 'cit-1',
          name: 'Citizen',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'jwt-cit',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalAlertsScreen(
            authService: auth,
            apiClient: ApiClient(
              authService: auth,
              httpClient: MockClient((_) async => http.Response('[]', 200)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(UnauthorizedScreen), findsOneWidget);

      // Demo Mode prevents create/resolve mutations
      auth.loginDemo(role: UserRole.municipality, displayName: 'Demo Officer');
      var mutationCalls = 0;
      final demoClient = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          if (req.method == 'POST') mutationCalls += 1;
          return http.Response(
            jsonEncode([_alertJson(alertId: 'alt-demo')]),
            200,
            headers: _jsonHeaders,
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalAlertsScreen(
            key: UniqueKey(),
            authService: auth,
            apiClient: demoClient,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Demo Mode is read-only'), findsOneWidget);

      await tester.tap(find.text('Create Alert'));
      await tester.pumpAndSettle();
      expect(find.text('Issue System Alert'), findsNothing);
      expect(mutationCalls, 0);

      await tester.tap(find.text('Resolve'));
      await tester.pumpAndSettle();
      expect(mutationCalls, 0);

      // Authenticated Municipality workflow: create + resolve + 403 error
      auth.setSessionForTesting(
        UserSession(
          userId: 'muni-1',
          name: 'Officer Rao',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: 'jwt-muni',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      var failResolveWith403 = false;
      final liveClient = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          if (req.method == 'GET') {
            return http.Response(
              jsonEncode([
                _alertJson(alertId: 'alt-1', alertType: 'EXISTING_ALERT'),
              ]),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.method == 'POST' && req.url.path == '/api/v1/alerts') {
            return http.Response(
              jsonEncode(
                _alertJson(
                  alertId: 'alt-2',
                  sectionId: 'SEC_B',
                  alertType: 'CONDUIT_SURGE',
                  severity: 'CRITICAL',
                  message: 'Conduit at 95% capacity',
                ),
              ),
              201,
              headers: _jsonHeaders,
            );
          }
          if (req.method == 'POST' && req.url.path.endsWith('/resolve')) {
            if (failResolveWith403) {
              return http.Response('Forbidden', 403);
            }
            return http.Response(
              jsonEncode(
                _alertJson(
                  alertId: 'alt-2',
                  sectionId: 'SEC_B',
                  alertType: 'CONDUIT_SURGE',
                  resolved: true,
                  resolvedAt: '2026-11-27T03:00:00Z',
                ),
              ),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not found', 404);
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalAlertsScreen(
            key: UniqueKey(),
            authService: auth,
            apiClient: liveClient,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('EXISTING_ALERT'), findsOneWidget);

      // Open Create Alert dialog & check validation
      await tester.tap(find.text('Create Alert'));
      await tester.pumpAndSettle();
      expect(find.text('Issue System Alert'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Alert'));
      await tester.pumpAndSettle();
      expect(find.text('Section ID is required.'), findsOneWidget);
      expect(find.text('Alert type must be 2 to 64 characters.'), findsOneWidget);
      expect(find.text('Alert message is required.'), findsOneWidget);

      // Fill valid fields and submit
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Section ID *'),
        'SEC_B',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Alert Type *'),
        'CONDUIT_SURGE',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Message *'),
        'Conduit at 95% capacity',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Alert'));
      await tester.pumpAndSettle();

      expect(find.text('CONDUIT_SURGE'), findsOneWidget);

      // Resolve with 403 displays authorization error
      failResolveWith403 = true;
      await tester.tap(find.text('Resolve').first);
      await tester.pumpAndSettle();
      expect(find.text('Resolve Alert'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Resolve'));
      await tester.pumpAndSettle();
      expect(
        find.text('Permission denied: municipal or admin authorization required.'),
        findsOneWidget,
      );

      // Resolve succeeds and removes from Active view
      failResolveWith403 = false;
      await tester.tap(find.text('Resolve').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Resolve'));
      await tester.pumpAndSettle();
      expect(find.text('CONDUIT_SURGE'), findsNothing);
    });
  });
}
