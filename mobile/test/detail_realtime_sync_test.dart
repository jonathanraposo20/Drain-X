import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/core/network/incident_stream_service.dart';
import 'package:drainx_mobile/features/citizen/citizen_report_detail_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_incident_detail_screen.dart';
import 'package:drainx_mobile/features/worker/worker_incident_detail_screen.dart';
import 'package:drainx_mobile/models/user_session.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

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

  Future<void> closeFromServer() async {
    await incoming.close();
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

Map<String, dynamic> _incidentJson({
  required String id,
  String status = 'REPORTED',
  String description = 'Drainage blockage',
  String? assignedTo,
  String? assignedTeamId,
}) {
  return <String, dynamic>{
    'id': id,
    'category': 'FLOODING',
    'description': description,
    'latitude': 15.492,
    'longitude': 73.8185,
    'severity': 'HIGH',
    'status': status,
    'source': 'CITIZEN',
    'created_at': '2026-11-27T01:00:00Z',
    'updated_at': '2026-11-27T01:05:00Z',
    'assigned_to': assignedTo,
    'assignment_type': assignedTeamId != null ? 'TEAM' : 'NONE',
    'assigned_team_id': assignedTeamId,
    'photos': <String>[],
  };
}

Map<String, dynamic> _initJson({
  String instanceId = 'inst-1',
  int currentSeqId = 1,
  String role = 'citizen',
}) {
  return <String, dynamic>{
    'event_type': 'INIT',
    'protocol_version': '1.0',
    'client_id': 'c1',
    'instance_id': instanceId,
    'current_seq_id': currentSeqId,
    'user_id': 'u1',
    'role': role,
    'connection_time': '2026-11-27T01:00:00Z',
  };
}

void main() {
  setUp(() {
    AuthService().setSessionForTesting(null);
  });

  tearDown(() {
    AuthService().setSessionForTesting(null);
  });

  group('Detail screen real-time synchronization', () {
    testWidgets('Citizen detail refreshes on matching event, ignores unrelated, coalesces rapid events, and prevents stale overwrites', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'cit-1',
          name: 'Asha',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'cit-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      var getCalls = 0;
      Completer<http.Response>? secondCompleter;
      final api = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          getCalls += 1;
          if (getCalls == 1) {
            return http.Response(
              jsonEncode(_incidentJson(id: 'INC-1', status: 'REPORTED', description: 'Initial report')),
              200,
              headers: _jsonHeaders,
            );
          }
          if (getCalls == 2 && secondCompleter != null) {
            return secondCompleter.future;
          }
          return http.Response(
            jsonEncode(_incidentJson(id: 'INC-1', status: 'VERIFIED', description: 'Latest verified report')),
            200,
            headers: _jsonHeaders,
          );
        }),
      );

      final channels = <_FakeWsChannel>[];
      final streamService = IncidentStreamService(
        authService: auth,
        baseReconnectDelay: const Duration(milliseconds: 20),
        maxReconnectDelay: const Duration(milliseconds: 40),
        channelConnector: (uri, {headers}) {
          final ch = _FakeWsChannel();
          channels.add(ch);
          return ch;
        },
      );
      unawaited(streamService.connect());

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenReportDetailScreen(
            incidentId: 'INC-1',
            apiClient: api,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(getCalls, 1);
      expect(find.text('Initial report'), findsOneWidget);

      channels.first.emitJson(_initJson(currentSeqId: 1));
      await tester.pump();

      // Unrelated incident event is ignored
      channels.first.emitJson(<String, dynamic>{
        'event_id': 'e-other',
        'seq_id': 2,
        'instance_id': 'inst-1',
        'event_type': 'INCIDENT_TRIAGED',
        'incident_id': 'INC-OTHER',
      });
      await tester.pump(const Duration(milliseconds: 20));
      expect(getCalls, 1);

      // Multiple rapid matching events coalesce; stale #2 response cannot overwrite newer #3
      secondCompleter = Completer<http.Response>();
      channels.first.emitJson(<String, dynamic>{
        'event_id': 'e-match-1',
        'seq_id': 3,
        'instance_id': 'inst-1',
        'event_type': 'INCIDENT_TRIAGED',
        'incident_id': 'INC-1',
      });
      channels.first.emitJson(<String, dynamic>{
        'event_id': 'e-match-2',
        'seq_id': 4,
        'instance_id': 'inst-1',
        'event_type': 'INCIDENT_ASSIGNED',
        'incident_id': 'INC-1',
      });
      await tester.pump();
      expect(getCalls, 2);

      // Pull-to-refresh while #2 is pending starts #3 (incrementing generation)
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();
      expect(getCalls, 3);
      expect(find.text('Latest verified report'), findsOneWidget);

      // Stale #2 resolves late with old description -> must NOT overwrite #3
      secondCompleter.complete(
        http.Response(
          jsonEncode(_incidentJson(id: 'INC-1', status: 'REPORTED', description: 'Stale #2 description')),
          200,
          headers: _jsonHeaders,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Stale #2 description'), findsNothing);
      expect(find.text('Latest verified report'), findsOneWidget);

      // Stream disconnect & reconnect does not break screen
      await channels.first.closeFromServer();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Latest verified report'), findsOneWidget);

      // Dispose cleans up subscriptions
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });

    testWidgets('Municipal detail refreshes on matching incident and duplicate-review events', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'muni-1',
          name: 'Officer Rao',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: 'muni-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      var getCalls = 0;
      final api = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          if (req.url.path == '/api/v1/incidents/INC-M1') {
            getCalls += 1;
            return http.Response(
              jsonEncode(
                _incidentJson(
                  id: 'INC-M1',
                  status: getCalls == 1 ? 'REPORTED' : 'INVESTIGATING',
                  description: 'Municipal view $getCalls',
                ),
              ),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.endsWith('/field-teams') || req.url.path.endsWith('/audit')) {
            return http.Response('[]', 200, headers: _jsonHeaders);
          }
          return http.Response('Not found', 404);
        }),
      );

      late _FakeWsChannel ch;
      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          ch = _FakeWsChannel();
          return ch;
        },
      );
      unawaited(streamService.connect());

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalIncidentDetailScreen(
            incidentId: 'INC-M1',
            officerName: 'Officer Rao',
            apiClient: api,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(getCalls, 1);
      expect(find.text('Municipal view 1'), findsOneWidget);

      ch.emitJson(_initJson(currentSeqId: 1, role: 'municipality'));
      await tester.pump();

      ch.emitJson(<String, dynamic>{
        'event_id': 'e-m1',
        'seq_id': 2,
        'instance_id': 'inst-1',
        'event_type': 'DUPLICATE_REVIEWED',
        'incident_id': 'INC-OTHER',
        'duplicate_link': {
          'link_id': 'lnk-1',
          'incident_low_id': 'INC-M1',
          'incident_high_id': 'INC-OTHER',
        },
      });
      await tester.pumpAndSettle();
      expect(getCalls, 2);
      expect(find.text('Municipal view 2'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });

    testWidgets('Worker detail refreshes on matching event and disables controls on assignment removal', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'worker-1',
          name: 'Ravi',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: 'wkr-jwt',
          assignedTeam: 'Team Alpha',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      var getCalls = 0;
      var return403 = false;
      final api = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          getCalls += 1;
          if (return403) {
            return http.Response('Forbidden', 403);
          }
          return http.Response(
            jsonEncode(
              _incidentJson(
                id: 'INC-W1',
                status: 'ASSIGNED',
                description: 'Worker view $getCalls',
                assignedTo: 'Team Alpha',
                assignedTeamId: 'Team Alpha',
              ),
            ),
            200,
            headers: _jsonHeaders,
          );
        }),
      );

      late _FakeWsChannel ch;
      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          ch = _FakeWsChannel();
          return ch;
        },
      );
      unawaited(streamService.connect());

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerIncidentDetailScreen(
            incidentId: 'INC-W1',
            workerName: 'Ravi',
            assignedTeam: 'Team Alpha',
            apiClient: api,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(getCalls, 1);
      expect(find.text('Start Investigation'), findsOneWidget);

      ch.emitJson(_initJson(currentSeqId: 1, role: 'worker'));
      await tester.pump();

      // Matching photo event refreshes detail
      ch.emitJson(<String, dynamic>{
        'event_id': 'e-w1',
        'seq_id': 2,
        'instance_id': 'inst-1',
        'event_type': 'INCIDENT_PHOTOS_ATTACHED',
        'incident_id': 'INC-W1',
      });
      await tester.pumpAndSettle();
      expect(getCalls, 2);
      expect(find.text('Worker view 2'), findsOneWidget);

      // Unassignment removes controls immediately without logging out
      return403 = true;
      ch.emitJson(<String, dynamic>{
        'event_id': 'e-w-unassign',
        'seq_id': 3,
        'instance_id': 'inst-1',
        'event_type': 'INCIDENT_ASSIGNED',
        'action': 'UNASSIGN',
        'incident_id': 'INC-W1',
        'incident': null,
      });
      await tester.pumpAndSettle();
      expect(find.text('Start Investigation'), findsNothing);
      expect(find.text('Assignment Removed'), findsAtLeastNWidgets(1));
      expect(auth.isLoggedIn, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });
  });
}
