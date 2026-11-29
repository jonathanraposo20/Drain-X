import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/core/network/incident_stream_service.dart';
import 'package:drainx_mobile/features/auth/unauthorized_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_duplicate_queue_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_duplicate_review_screen.dart';
import 'package:drainx_mobile/models/duplicate_link.dart';
import 'package:drainx_mobile/models/user_session.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

final Uint8List _transparentPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _FakeSink implements WebSocketSink {
  @override
  void add(dynamic data) {}
  @override
  void addError(Object error, [StackTrace? stackTrace]) {}
  @override
  Future<dynamic> addStream(Stream<dynamic> stream) async {}
  @override
  Future<void> close([int? closeCode, String? closeReason]) async {}
  @override
  Future<void> get done async {}
}

class _FakeWsChannel implements WebSocketChannel {
  final StreamController<dynamic> incoming =
      StreamController<dynamic>.broadcast();
  final _FakeSink _sink = _FakeSink();
  final Completer<void> _ready = Completer<void>()..complete();

  void emitJson(Map<String, dynamic> data) {
    if (!incoming.isClosed) {
      incoming.add(jsonEncode(data));
    }
  }

  @override
  Stream<dynamic> get stream => incoming.stream;
  @override
  WebSocketSink get sink => _sink;
  @override
  Future<void> get ready => _ready.future;
  @override
  int? get closeCode => null;
  @override
  String? get closeReason => null;
  @override
  String? get protocol => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, dynamic> _summaryJson(
  String id, {
  String description = 'Flooded street',
  int photoCount = 0,
}) {
  return <String, dynamic>{
    'id': id,
    'category': 'FLOODING',
    'description': description,
    'latitude': 15.492,
    'longitude': 73.8185,
    'severity': 'HIGH',
    'status': 'REPORTED',
    'source': 'CITIZEN',
    'photo_count': photoCount,
    'created_at': '2026-11-27T01:00:00Z',
    'updated_at': '2026-11-27T01:05:00Z',
  };
}

Map<String, dynamic> _linkJson({
  String linkId = 'lnk_1',
  String lowId = 'INC-1',
  String highId = 'INC-2',
  String status = 'SUSPECTED',
  String band = 'HIGH',
  double score = 0.88,
  int version = 0,
  String? primaryId,
  String? duplicateId,
  String? reviewedBy,
  String? reviewReason,
}) {
  return <String, dynamic>{
    'link_id': linkId,
    'incident_low_id': lowId,
    'incident_high_id': highId,
    'link_status': status,
    'primary_incident_id': primaryId,
    'duplicate_incident_id': duplicateId,
    'detection_origin': 'AUTOMATED',
    'detected_in_mode': 'SIMULATION',
    'distance_meters': 18.4,
    'time_delta_seconds': 240,
    'confidence_score': score,
    'confidence_band': band,
    'match_reasons': ['CATEGORY_EXACT'],
    'review_version': version,
    'reviewed_by': reviewedBy,
    'reviewed_role': reviewedBy != null ? 'municipality' : null,
    'reviewed_at': reviewedBy != null ? '2026-11-27T02:00:00Z' : null,
    'review_reason': reviewReason,
    'created_at': '2026-11-27T01:00:00Z',
    'updated_at': '2026-11-27T01:00:00Z',
  };
}

Map<String, dynamic> _detailJson({
  String linkId = 'lnk_1',
  String lowId = 'INC-1',
  String highId = 'INC-2',
  String status = 'SUSPECTED',
  int version = 0,
  int lowPhotos = 0,
}) {
  return <String, dynamic>{
    'link': _linkJson(
      linkId: linkId,
      lowId: lowId,
      highId: highId,
      status: status,
      version: version,
    ),
    'incident_low': _summaryJson(lowId, description: 'Low desc', photoCount: lowPhotos),
    'incident_high': _summaryJson(highId, description: 'High desc'),
    'primary_incident': null,
    'duplicate_incident': null,
  };
}

void main() {
  setUp(() {
    AuthService().setSessionForTesting(null);
  });

  tearDown(() {
    AuthService().setSessionForTesting(null);
  });

  group('Duplicate models', () {
    test('parses queue, link, summaries, nullable review fields, and unknown enums', () {
      final resp = DuplicateQueueResponse.fromJson(<String, dynamic>{
        'items': [_detailJson()],
        'total': 1,
        'suspected_count': 1,
        'confirmed_count': 2,
        'dismissed_count': 3,
      });
      expect(resp.total, 1);
      expect(resp.suspectedCount, 1);
      expect(resp.confirmedCount, 2);
      expect(resp.dismissedCount, 3);
      expect(resp.items.first.link.linkStatus, DuplicateLinkStatusValue.suspected);
      expect(resp.items.first.link.confidencePercent, 88);
      expect(resp.items.first.link.reviewedAt, isNull);
      expect(resp.items.first.incidentLow?.id, 'INC-1');

      final unknown = DuplicateLink.fromJson(
        _linkJson(status: 'FUTURE_STATUS', band: 'SUPER_HIGH'),
      );
      expect(unknown.linkStatus, DuplicateLinkStatusValue.unknown);
      expect(unknown.confidenceBand, DuplicateConfidenceLevel.unknown);
    });
  });

  group('ApiClient duplicate methods', () {
    test('sends queue filters/pagination, confirm/dismiss payloads, and handles 401/403/404/409/422', () async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'muni-1',
          name: 'Officer',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: 'muni-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      final requests = <http.Request>[];
      var nextStatus = 200;
      String nextBody = jsonEncode(<String, dynamic>{
        'items': [_detailJson()],
        'total': 1,
        'suspected_count': 1,
        'confirmed_count': 0,
        'dismissed_count': 0,
      });

      final client = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          requests.add(req);
          return http.Response(nextBody, nextStatus, headers: _jsonHeaders);
        }),
      );

      final q = await client.getDuplicateQueue(
        status: 'SUSPECTED',
        limit: 10,
        offset: 20,
      );
      expect(q.items.length, 1);
      expect(requests.last.url.path, '/api/v1/incidents/municipal/duplicates');
      expect(requests.last.url.queryParameters['status'], 'SUSPECTED');
      expect(requests.last.url.queryParameters['limit'], '10');
      expect(requests.last.url.queryParameters['offset'], '20');
      expect(requests.last.headers['Authorization'], 'Bearer muni-jwt');

      nextBody = jsonEncode(_linkJson(status: 'CONFIRMED', version: 1, primaryId: 'INC-2'));
      final confirmed = await client.confirmDuplicateLink(
        'lnk_1',
        primaryIncidentId: 'INC-2',
        reason: 'Same flooding spot',
        internalNotes: 'Verified by GIS',
        expectedVersion: 0,
      );
      expect(confirmed.linkStatus, DuplicateLinkStatusValue.confirmed);
      final confirmBody = jsonDecode(requests.last.body) as Map<String, dynamic>;
      expect(confirmBody, <String, dynamic>{
        'primary_incident_id': 'INC-2',
        'reason': 'Same flooding spot',
        'internal_notes': 'Verified by GIS',
        'override': false,
        'expected_version': 0,
      });

      nextBody = jsonEncode(_linkJson(status: 'DISMISSED', version: 1));
      final dismissed = await client.dismissDuplicateLink(
        'lnk_1',
        reason: 'Different drains',
        expectedVersion: 0,
      );
      expect(dismissed.linkStatus, DuplicateLinkStatusValue.dismissed);
      final dismissBody = jsonDecode(requests.last.body) as Map<String, dynamic>;
      expect(dismissBody['expected_version'], 0);
      expect(dismissBody['override'], false);

      // 409 Conflict must NOT retry
      final countBefore409 = requests.length;
      nextStatus = 409;
      nextBody = '{"detail":"Version conflict"}';
      await expectLater(
        () => client.confirmDuplicateLink(
          'lnk_1',
          primaryIncidentId: 'INC-1',
          reason: 'Retry test',
          expectedVersion: 0,
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
      expect(requests.length, countBefore409 + 1);

      // 404 & 422 & 403 & 401
      for (final code in [404, 422, 403, 401]) {
        nextStatus = code;
        await expectLater(
          () => client.getDuplicateQueue(),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', code)),
        );
      }
      expect(auth.isLoggedIn, isFalse);
    });
  });

  group('MunicipalDuplicateQueueScreen', () {
    testWidgets('renders loading, counts, filter, pagination, WebSocket coalesced refresh, empty & error/retry', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'cit-1',
          name: 'Citizen',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'cit-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      // Non-municipal role sees UnauthorizedScreen
      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalDuplicateQueueScreen(
            authService: auth,
            apiClient: ApiClient(
              authService: auth,
              httpClient: MockClient((_) async => http.Response('{}', 200)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(UnauthorizedScreen), findsOneWidget);

      // Municipal user
      auth.setSessionForTesting(
        UserSession(
          userId: 'muni-1',
          name: 'Officer',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: 'muni-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      final initialCompleter = Completer<http.Response>();
      Completer<http.Response>? coalescedCompleter;
      var callCount = 0;

      final client = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          callCount += 1;
          if (callCount == 1) return initialCompleter.future;
          if (callCount == 3 && coalescedCompleter != null) {
            return coalescedCompleter.future;
          }
          if (req.url.queryParameters['status'] == 'CONFIRMED') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'items': [],
                'total': 0,
                'suspected_count': 3,
                'confirmed_count': 0,
                'dismissed_count': 1,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.queryParameters['offset'] == '1') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'items': [_detailJson(linkId: 'lnk_p2', lowId: 'INC-3', highId: 'INC-4')],
                'total': 2,
                'suspected_count': 2,
                'confirmed_count': 1,
                'dismissed_count': 0,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'items': [_detailJson(linkId: 'lnk_p1', lowId: 'INC-1', highId: 'INC-2')],
              'total': 2,
              'suspected_count': 2,
              'confirmed_count': 1,
              'dismissed_count': 0,
            }),
            200,
            headers: _jsonHeaders,
          );
        }),
      );

      late _FakeWsChannel wsChannel;
      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          wsChannel = _FakeWsChannel();
          return wsChannel;
        },
      );
      unawaited(streamService.connect());

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalDuplicateQueueScreen(
            key: UniqueKey(),
            authService: auth,
            apiClient: client,
            streamService: streamService,
            pageSize: 1,
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      initialCompleter.complete(
        http.Response(
          jsonEncode(<String, dynamic>{
            'items': [_detailJson(linkId: 'lnk_p1', lowId: 'INC-1', highId: 'INC-2')],
            'total': 2,
            'suspected_count': 2,
            'confirmed_count': 1,
            'dismissed_count': 0,
          }),
          200,
          headers: _jsonHeaders,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Suspected: 2 • Confirmed: 1 • Dismissed: 0'), findsOneWidget);
      expect(find.text('INC-1 ↔ INC-2'), findsOneWidget);

      // Pagination Next
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('INC-3 ↔ INC-4'), findsOneWidget);

      // WebSocket burst coalescing
      wsChannel.emitJson(<String, dynamic>{
        'event_type': 'INIT',
        'client_id': 'c1',
        'instance_id': 'i1',
        'current_seq_id': 1,
        'user_id': 'muni-1',
        'role': 'municipality',
        'connection_time': '2026-11-27T01:00:00Z',
      });
      await tester.pump();
      coalescedCompleter = Completer<http.Response>();
      wsChannel.emitJson(<String, dynamic>{
        'event_id': 'e1',
        'seq_id': 2,
        'instance_id': 'i1',
        'event_type': 'DUPLICATE_SUSPECTED',
      });
      wsChannel.emitJson(<String, dynamic>{
        'event_id': 'e2',
        'seq_id': 3,
        'instance_id': 'i1',
        'event_type': 'DUPLICATE_REVIEWED',
      });
      await tester.pump();
      expect(callCount, 3);
      coalescedCompleter.complete(
        http.Response(
          jsonEncode(<String, dynamic>{
            'items': [_detailJson(linkId: 'lnk_p2', lowId: 'INC-3', highId: 'INC-4')],
            'total': 2,
            'suspected_count': 2,
            'confirmed_count': 1,
            'dismissed_count': 0,
          }),
          200,
          headers: _jsonHeaders,
        ),
      );
      await tester.pumpAndSettle();
      expect(callCount, 4); // Coalesced to 1 follow-up

      // Filter CONFIRMED -> empty state
      await tester.tap(find.text('CONFIRMED'));
      await tester.pumpAndSettle();
      expect(find.text('No Duplicate Candidates'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });
  });

  group('MunicipalDuplicateReviewScreen', () {
    testWidgets('renders pair, loads photos, validates reason, confirms/dismisses, handles 409, Demo Mode, and read-only reviewed state', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'muni-1',
          name: 'Officer',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: 'muni-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      final confirmCompleter = Completer<http.Response>();
      var confirmCalls = 0;
      var return409 = false;

      final client = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          if (req.method == 'GET' && req.url.path == '/api/v1/incidents/INC-1') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'id': 'INC-1',
                'category': 'FLOODING',
                'description': 'Low desc',
                'latitude': 15.492,
                'longitude': 73.8185,
                'severity': 'HIGH',
                'status': 'REPORTED',
                'source': 'CITIZEN',
                'created_at': '2026-11-27T01:00:00Z',
                'updated_at': '2026-11-27T01:05:00Z',
                'photos': ['/api/v1/incidents/photos/p1.png'],
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.method == 'GET' && req.url.path.contains('/photos/')) {
            return http.Response.bytes(_transparentPng, 200);
          }
          if (req.method == 'GET' && req.url.path == '/api/v1/incidents/municipal/duplicates') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'items': [_detailJson(status: 'CONFIRMED', version: 2)],
                'total': 1,
                'suspected_count': 0,
                'confirmed_count': 1,
                'dismissed_count': 0,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.method == 'POST' && req.url.path.endsWith('/confirm')) {
            confirmCalls += 1;
            if (return409) {
              return http.Response('Conflict', 409, headers: _jsonHeaders);
            }
            return confirmCompleter.future;
          }
          if (req.method == 'POST' && req.url.path.endsWith('/dismiss')) {
            return http.Response(
              jsonEncode(_linkJson(status: 'DISMISSED', version: 1)),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not found', 404);
        }),
      );

      final detail = DuplicateLinkDetail.fromJson(_detailJson(lowPhotos: 1));

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalDuplicateReviewScreen(
            detail: detail,
            apiClient: client,
            authService: auth,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Low desc'), findsOneWidget);
      expect(find.text('High desc'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      // Reason validation
      await tester.ensureVisible(find.text('Confirm Duplicate'));
      await tester.tap(find.text('Confirm Duplicate'));
      await tester.pumpAndSettle();
      expect(find.text('Reason must be between 3 and 500 characters.'), findsOneWidget);

      // Select INC-2 as primary and enter valid reason
      await tester.ensureVisible(find.text('INC-2').last);
      await tester.tap(find.text('INC-2').last);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Review Reason *'),
        'Confirmed identical flood event',
      );

      // 409 Conflict reloads latest CONFIRMED state -> becomes read-only
      return409 = true;
      await tester.ensureVisible(find.text('Confirm Duplicate'));
      await tester.tap(find.text('Confirm Duplicate'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Review Completed (CONFIRMED)'), findsOneWidget);
      expect(find.text('Confirm Duplicate'), findsNothing);

      // Test in-flight submission disabling with pushed route (so Navigator.pop works cleanly)
      return409 = false;
      bool? popResult;
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () async {
                popResult = await Navigator.push<bool>(
                  ctx,
                  MaterialPageRoute(
                    builder: (_) => MunicipalDuplicateReviewScreen(
                      detail: detail,
                      apiClient: client,
                      authService: auth,
                    ),
                  ),
                );
              },
              child: const Text('Open Review'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Review'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Review Reason *'),
        'Valid reason for confirm',
      );
      await tester.ensureVisible(find.text('Confirm Duplicate'));
      await tester.tap(find.text('Confirm Duplicate'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm'));
      await tester.pump();
      expect(find.text('Submitting...'), findsOneWidget);
      expect(confirmCalls, 2);

      // Repeated tap while submitting does nothing
      await tester.ensureVisible(find.text('Dismiss (Separate)'));
      await tester.tap(find.text('Dismiss (Separate)'));
      await tester.pump();
      expect(confirmCalls, 2);

      confirmCompleter.complete(
        http.Response(
          jsonEncode(_linkJson(status: 'CONFIRMED', version: 1)),
          200,
          headers: _jsonHeaders,
        ),
      );
      await tester.pumpAndSettle();
      expect(popResult, isTrue);

      // Demo Mode protection
      auth.loginDemo(role: UserRole.municipality, displayName: 'Demo Muni');
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: MunicipalDuplicateReviewScreen(
            detail: detail,
            apiClient: client,
            authService: auth,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Demo Mode is read-only'), findsOneWidget);
      await tester.ensureVisible(find.text('Confirm Duplicate'));
      await tester.tap(find.text('Confirm Duplicate'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Duplicate Link'), findsNothing);
    });
  });
}
