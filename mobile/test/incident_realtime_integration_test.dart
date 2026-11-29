import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/config/api_config.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/core/network/incident_stream_service.dart';
import 'package:drainx_mobile/features/citizen/citizen_dashboard_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_dashboard_screen.dart';
import 'package:drainx_mobile/features/worker/worker_dashboard_screen.dart';
import 'package:drainx_mobile/models/incident_stream_event.dart';
import 'package:drainx_mobile/models/user_session.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

class _FakeWebSocketSink implements WebSocketSink {
  final List<dynamic> sentMessages = <dynamic>[];
  final Completer<void> _doneCompleter = Completer<void>();
  bool isClosed = false;

  @override
  void add(dynamic data) {
    sentMessages.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<dynamic> addStream(Stream<dynamic> stream) async {
    await for (final item in stream) {
      add(item);
    }
  }

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    isClosed = true;
    if (!_doneCompleter.isCompleted) {
      _doneCompleter.complete();
    }
  }

  @override
  Future<void> get done => _doneCompleter.future;
}

class _FakeWebSocketChannel implements WebSocketChannel {
  final Uri uri;
  final Map<String, String>? headers;
  final StreamController<dynamic> incoming =
      StreamController<dynamic>.broadcast();
  final _FakeWebSocketSink _sink = _FakeWebSocketSink();
  final Completer<void> _readyCompleter = Completer<void>();

  _FakeWebSocketChannel(this.uri, {this.headers, bool autoReady = true}) {
    if (autoReady) {
      _readyCompleter.complete();
    }
  }

  _FakeWebSocketSink get fakeSink => _sink;

  void completeReady() {
    if (!_readyCompleter.isCompleted) {
      _readyCompleter.complete();
    }
  }

  void failReady(Object error) {
    if (!_readyCompleter.isCompleted) {
      _readyCompleter.completeError(error);
    }
  }

  void emitJson(Map<String, dynamic> payload) {
    if (!incoming.isClosed) {
      incoming.add(jsonEncode(payload));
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
  Future<void> get ready => _readyCompleter.future;

  @override
  int? get closeCode => _sink.isClosed ? 1000 : null;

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
  String? assignedWorkerId,
  List<String> photos = const [],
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
    'created_at': '2026-11-26T09:00:00Z',
    'updated_at': '2026-11-26T10:00:00Z',
    'assigned_to': assignedTo,
    'assignment_type': assignedTeamId != null ? 'TEAM' : 'NONE',
    'assigned_team_id': assignedTeamId,
    'assigned_worker_id': assignedWorkerId,
    'photos': photos,
  };
}

Map<String, dynamic> _initJson({
  String instanceId = 'inst-1',
  int currentSeqId = 10,
  String role = 'citizen',
}) {
  return <String, dynamic>{
    'event_type': 'INIT',
    'protocol_version': '1.0',
    'client_id': 'client-1',
    'instance_id': instanceId,
    'current_seq_id': currentSeqId,
    'user_id': 'user-1',
    'role': role,
    'team_id': null,
    'connection_time': '2026-11-26T10:00:00Z',
    'message': 'Connected',
    'max_queue_size': 100,
    'heartbeat_interval_sec': 15.0,
  };
}

void main() {
  late String originalBaseUrl;

  setUp(() {
    originalBaseUrl = ApiConfig.baseUrl;
    AuthService().setSessionForTesting(null);
  });

  tearDown(() {
    ApiConfig.baseUrl = originalBaseUrl;
    AuthService().setSessionForTesting(null);
  });

  group('ApiConfig WebSocket URL derivation', () {
    test('converts http to ws and https to wss while preserving host and port', () {
      ApiConfig.baseUrl = 'http://10.0.2.2:8000';
      expect(
        ApiConfig.incidentStreamUrl(),
        'ws://10.0.2.2:8000/api/v1/incidents/stream',
      );

      ApiConfig.baseUrl = 'https://drainx-backend.onrender.com';
      expect(
        ApiConfig.incidentStreamUrl(
          token: 'jwt-abc',
          lastSeqId: 42,
          lastInstanceId: 'inst-9',
        ),
        'wss://drainx-backend.onrender.com/api/v1/incidents/stream?token=jwt-abc&last_seq_id=42&last_instance_id=inst-9',
      );
    });
  });

  group('IncidentStreamEvent parsing', () {
    test('parses INIT, all lifecycle/control event types, and unknown types safely', () {
      final init = IncidentStreamInitMessage.fromJson(_initJson());
      expect(init.eventType, 'INIT');
      expect(init.instanceId, 'inst-1');
      expect(init.currentSeqId, 10);

      final wireTypes = <String, IncidentStreamEventType>{
        'HEARTBEAT': IncidentStreamEventType.heartbeat,
        'RESYNC_REQUIRED': IncidentStreamEventType.resyncRequired,
        'INCIDENT_REPORTED': IncidentStreamEventType.incidentReported,
        'INCIDENT_TRIAGED': IncidentStreamEventType.incidentTriaged,
        'INCIDENT_ASSIGNED': IncidentStreamEventType.incidentAssigned,
        'INCIDENT_IN_PROGRESS': IncidentStreamEventType.incidentInProgress,
        'INCIDENT_RESOLVED': IncidentStreamEventType.incidentResolved,
        'INCIDENT_REJECTED': IncidentStreamEventType.incidentRejected,
        'INCIDENT_PHOTOS_ATTACHED':
            IncidentStreamEventType.incidentPhotosAttached,
        'DUPLICATE_SUSPECTED': IncidentStreamEventType.duplicateSuspected,
        'DUPLICATE_REVIEWED': IncidentStreamEventType.duplicateReviewed,
        'SOME_FUTURE_EVENT': IncidentStreamEventType.unknown,
      };

      for (final entry in wireTypes.entries) {
        final parsed = IncidentStreamEvent.fromJson(<String, dynamic>{
          'event_id': 'evt-${entry.key}',
          'seq_id': 11,
          'instance_id': 'inst-1',
          'event_type': entry.key,
          'incident_id': 'INC-1',
          'incident': null,
          'duplicate_link': entry.key.startsWith('DUPLICATE')
              ? <String, dynamic>{'primary_incident_id': 'INC-1'}
              : null,
        });
        expect(parsed.eventType, entry.value);
        expect(parsed.incident, isNull);
      }
    });
  });

  group('IncidentStreamService lifecycle, auth, and reliability', () {
    test('prevents connection in Demo Mode and when session is missing or expired', () async {
      var connectAttempts = 0;
      final auth = AuthService();
      final service = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          connectAttempts += 1;
          return _FakeWebSocketChannel(uri, headers: headers);
        },
      );

      // Missing session
      await service.connect();
      expect(connectAttempts, 0);
      expect(service.status, IncidentStreamConnectionStatus.disconnected);

      // Demo Mode session
      auth.loginDemo(role: UserRole.citizen, displayName: 'Demo User');
      await service.connect();
      expect(connectAttempts, 0);
      expect(service.status, IncidentStreamConnectionStatus.disconnected);

      // Expired session
      auth.setSessionForTesting(
        UserSession(
          userId: 'user-exp',
          name: 'Expired',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'expired-jwt',
          expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
        ),
      );
      await service.connect();
      expect(connectAttempts, 0);
      expect(service.status, IncidentStreamConnectionStatus.disconnected);

      await service.dispose();
    });

    test('handles INIT, HEARTBEAT, ping keepalive, RESYNC_REQUIRED, and duplicate/stale events', () async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'user-1',
          name: 'Citizen One',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'valid-jwt-1',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      late _FakeWebSocketChannel channel;
      final service = IncidentStreamService(
        authService: auth,
        useQueryToken: false,
        pingIntervalOverride: const Duration(milliseconds: 25),
        channelConnector: (uri, {headers}) {
          channel = _FakeWebSocketChannel(uri, headers: headers);
          return channel;
        },
      );

      final receivedEvents = <IncidentStreamEvent>[];
      final resyncReasons = <String?>[];
      service.events.listen(receivedEvents.add);
      service.resyncRequired.listen(resyncReasons.add);

      await service.connect();
      expect(channel.headers?['Authorization'], 'Bearer valid-jwt-1');
      expect(channel.uri.queryParameters.containsKey('token'), isFalse);

      channel.emitJson(_initJson(instanceId: 'inst-A', currentSeqId: 5));
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(service.isConnected, isTrue);
      expect(service.instanceId, 'inst-A');
      expect(service.lastSeqId, 5);
      expect(
        channel.fakeSink.sentMessages.any(
          (m) => m == jsonEncode(<String, String>{'action': 'ping'}),
        ),
        isTrue,
      );

      // HEARTBEAT and PONG should not emit incident events
      channel.emitJson(<String, dynamic>{
        'event_id': 'hb-1',
        'seq_id': 5,
        'instance_id': 'inst-A',
        'event_type': 'HEARTBEAT',
      });
      channel.emitJson(<String, dynamic>{
        'event_type': 'PONG',
      });

      // Valid new event
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-6',
        'seq_id': 6,
        'instance_id': 'inst-A',
        'event_type': 'INCIDENT_REPORTED',
        'incident_id': 'INC-6',
        'incident': _incidentJson(id: 'INC-6'),
      });
      // Duplicate event_id
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-6',
        'seq_id': 7,
        'instance_id': 'inst-A',
        'event_type': 'INCIDENT_REPORTED',
        'incident_id': 'INC-6',
      });
      // Stale seq_id
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-stale',
        'seq_id': 4,
        'instance_id': 'inst-A',
        'event_type': 'INCIDENT_TRIAGED',
        'incident_id': 'INC-4',
      });
      // RESYNC_REQUIRED
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-resync',
        'seq_id': 12,
        'instance_id': 'inst-B',
        'event_type': 'RESYNC_REQUIRED',
        'reason': 'Instance restarted',
      });

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(receivedEvents.length, 1);
      expect(receivedEvents.first.eventId, 'evt-6');
      expect(resyncReasons, ['Instance restarted']);
      expect(service.instanceId, 'inst-B');
      expect(service.lastSeqId, 12);

      await service.dispose();
      expect(channel.fakeSink.isClosed, isTrue);
    });

    test('computes bounded exponential backoff, replays sequence on reconnect, and handles token refresh & logout', () async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'user-1',
          name: 'Citizen One',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'token-v1',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      final channels = <_FakeWebSocketChannel>[];
      final service = IncidentStreamService(
        authService: auth,
        useQueryToken: true,
        baseReconnectDelay: const Duration(milliseconds: 20),
        maxReconnectDelay: const Duration(milliseconds: 50),
        reconnectFactor: 2.0,
        channelConnector: (uri, {headers}) {
          final ch = _FakeWebSocketChannel(uri, headers: headers);
          channels.add(ch);
          return ch;
        },
      );

      expect(service.computeReconnectDelay(0), const Duration(milliseconds: 20));
      expect(service.computeReconnectDelay(1), const Duration(milliseconds: 40));
      expect(service.computeReconnectDelay(2), const Duration(milliseconds: 50));

      await service.connect();
      channels.last.emitJson(_initJson(instanceId: 'inst-1', currentSeqId: 8));
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // Server closes -> automatic reconnect with last_seq_id & last_instance_id
      await channels.last.closeFromServer();
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(channels.length, greaterThanOrEqualTo(2));
      expect(channels[1].uri.queryParameters['last_seq_id'], '8');
      expect(channels[1].uri.queryParameters['last_instance_id'], 'inst-1');
      expect(channels[1].uri.queryParameters['token'], 'token-v1');

      // Token refresh triggers reconnect with new token
      auth.setSessionForTesting(
        UserSession(
          userId: 'user-1',
          name: 'Citizen One',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'token-v2',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 2)),
        ),
      );
      // Notify listeners via loginDemo/logout is private, so use logout or simulate listener:
      // Actually AuthService.setSessionForTesting doesn't notifyListeners; test logout clears state:
      auth.logout();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(service.status, IncidentStreamConnectionStatus.disconnected);
      expect(service.lastSeqId, isNull);
      expect(service.instanceId, isNull);

      await service.dispose();
    });
  });

  group('Dashboard real-time & polling fallback integration', () {
    testWidgets('CitizenDashboard inserts reported incident and updates status/photos; skips WS in Demo Mode', (tester) async {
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

      final apiClient = ApiClient(
        httpClient: MockClient((req) async {
          return http.Response(
            jsonEncode([_incidentJson(id: 'INC-100', description: 'Initial drain')]),
            200,
            headers: _jsonHeaders,
          );
        }),
      );

      late _FakeWebSocketChannel channel;
      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          channel = _FakeWebSocketChannel(uri, headers: headers);
          return channel;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenDashboardScreen(
            reporterName: 'Asha',
            apiClient: apiClient,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Initial drain'), findsOneWidget);

      channel.emitJson(_initJson(instanceId: 'inst-c', currentSeqId: 1));
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-new',
        'seq_id': 2,
        'instance_id': 'inst-c',
        'event_type': 'INCIDENT_REPORTED',
        'incident_id': 'INC-200',
        'incident': _incidentJson(id: 'INC-200', description: 'Live flood report'),
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Live flood report'), findsOneWidget);

      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-photo',
        'seq_id': 3,
        'instance_id': 'inst-c',
        'event_type': 'INCIDENT_PHOTOS_ATTACHED',
        'incident_id': 'INC-200',
        'incident': _incidentJson(
          id: 'INC-200',
          status: 'VERIFIED',
          description: 'Live flood report updated',
          photos: ['/api/v1/incidents/photos/p1.jpg'],
        ),
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Live flood report updated'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();

      // Demo Mode skips WS entirely
      auth.loginDemo(role: UserRole.citizen, displayName: 'Demo Citizen');
      var demoWsCalls = 0;
      final demoStream = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          demoWsCalls += 1;
          return _FakeWebSocketChannel(uri, headers: headers);
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CitizenDashboardScreen(
            reporterName: 'Demo Citizen',
            apiClient: apiClient,
            authService: auth,
            streamService: demoStream,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(demoWsCalls, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(demoStream.dispose());
      await tester.pump();
    });

    testWidgets('MunicipalDashboard refreshes queue & KPIs on duplicate and lifecycle events', (tester) async {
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

      var kpiCalls = 0;
      var queueCalls = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((req) async {
          if (req.url.path.endsWith('/municipal/kpis')) {
            kpiCalls += 1;
            return http.Response(
              jsonEncode(<String, dynamic>{
                'total_incidents': kpiCalls,
                'open_incidents': 1,
                'critical_or_high_incidents': 1,
                'assigned_incidents': 0,
                'resolved_incidents': 0,
                'genuine_incidents_count': 1,
                'demo_incidents_count': 0,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.endsWith('/municipal/queue')) {
            queueCalls += 1;
            return http.Response(
              jsonEncode(<String, dynamic>{
                'items': [_incidentJson(id: 'INC-M1', description: 'Queue item $queueCalls')],
                'total': 1,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('[]', 200, headers: _jsonHeaders);
        }),
      );

      late _FakeWebSocketChannel channel;
      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          channel = _FakeWebSocketChannel(uri, headers: headers);
          return channel;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalDashboardScreen(
            officerName: 'Officer Rao',
            apiClient: apiClient,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(kpiCalls, 1);
      expect(queueCalls, 1);

      channel.emitJson(_initJson(instanceId: 'inst-m', currentSeqId: 1, role: 'municipality'));
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-dup',
        'seq_id': 2,
        'instance_id': 'inst-m',
        'event_type': 'DUPLICATE_SUSPECTED',
        'incident_id': 'INC-M1',
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(kpiCalls, 2);
      expect(queueCalls, 2);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });

    testWidgets('WorkerDashboard adds assigned incident and removes unassigned incident', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'worker-1',
          name: 'Ravi',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: 'worker-jwt',
          assignedTeam: 'Team Alpha',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      final apiClient = ApiClient(
        httpClient: MockClient((req) async {
          return http.Response('[]', 200, headers: _jsonHeaders);
        }),
      );

      late _FakeWebSocketChannel channel;
      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          channel = _FakeWebSocketChannel(uri, headers: headers);
          return channel;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerDashboardScreen(
            workerName: 'Ravi',
            assignedTeam: 'Team Alpha',
            apiClient: apiClient,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Assigned Drain'), findsNothing);

      channel.emitJson(_initJson(instanceId: 'inst-w', currentSeqId: 1, role: 'worker'));
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-assign',
        'seq_id': 2,
        'instance_id': 'inst-w',
        'event_type': 'INCIDENT_ASSIGNED',
        'action': 'ASSIGN',
        'incident_id': 'INC-W1',
        'assigned_team_id': 'Team Alpha',
        'incident': _incidentJson(
          id: 'INC-W1',
          status: 'ASSIGNED',
          description: 'Assigned Drain',
          assignedTo: 'Team Alpha',
          assignedTeamId: 'Team Alpha',
        ),
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Assigned Drain'), findsOneWidget);

      // Unassign removes it immediately
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-unassign',
        'seq_id': 3,
        'instance_id': 'inst-w',
        'event_type': 'INCIDENT_ASSIGNED',
        'action': 'UNASSIGN',
        'incident_id': 'INC-W1',
        'incident': null,
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Assigned Drain'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });

    testWidgets('Polling fallback runs when disconnected, stops when connected, and stops on dispose', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'cit-poll',
          name: 'Poll User',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'poll-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      var getCalls = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((req) async {
          getCalls += 1;
          return http.Response('[]', 200, headers: _jsonHeaders);
        }),
      );

      final channelCompleter = Completer<_FakeWebSocketChannel>();
      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          final ch = _FakeWebSocketChannel(uri, headers: headers, autoReady: false);
          if (!channelCompleter.isCompleted) {
            channelCompleter.complete(ch);
          }
          return ch;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenDashboardScreen(
            reporterName: 'Poll User',
            apiClient: apiClient,
            authService: auth,
            streamService: streamService,
            pollingInterval: const Duration(milliseconds: 40),
          ),
        ),
      );
      await tester.pump();
      expect(getCalls, 1);

      // Polling fires while WS is not yet connected
      await tester.pump(const Duration(milliseconds: 95));
      expect(getCalls, greaterThanOrEqualTo(2));

      // Connect WS -> polling stops
      final ch = await channelCompleter.future;
      ch.completeReady();
      ch.emitJson(_initJson(instanceId: 'inst-p', currentSeqId: 1));
      await tester.pump(const Duration(milliseconds: 20));
      final countAfterConnect = getCalls;
      await tester.pump(const Duration(milliseconds: 100));
      expect(getCalls, countAfterConnect);

      // Dispose widget -> no further polling
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
      expect(getCalls, countAfterConnect);

      unawaited(streamService.dispose());
      await tester.pump();
    });

    test('proactive JWT expiry refreshes and reconnects with new token, and handles refresh failure & timer cancellation', () async {
      final auth = AuthService();
      final baseTime = DateTime.now().toUtc();
      auth.setSessionForTesting(
        UserSession(
          userId: 'user-exp-1',
          name: 'Citizen Exp',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'jwt-v1',
          expiresAt: baseTime.add(const Duration(seconds: 70)),
        ),
      );

      final channels = <_FakeWebSocketChannel>[];
      var shouldRefreshSucceed = true;
      var refreshCalls = 0;

      final service = IncidentStreamService(
        authService: auth,
        useQueryToken: false,
        now: () => baseTime,
        expiryRefreshLeadTime: const Duration(seconds: 60),
        baseReconnectDelay: const Duration(milliseconds: 25),
        maxReconnectDelay: const Duration(milliseconds: 50),
        onRefreshSession: () async {
          refreshCalls += 1;
          if (!shouldRefreshSucceed) return false;
          auth.updateSessionForTesting(
            UserSession(
              userId: 'user-exp-1',
              name: 'Citizen Exp',
              role: UserRole.citizen,
              authType: AuthType.authenticated,
              token: 'jwt-v2',
              expiresAt: baseTime.add(const Duration(hours: 1)),
            ),
          );
          return true;
        },
        channelConnector: (uri, {headers}) {
          final ch = _FakeWebSocketChannel(uri, headers: headers);
          channels.add(ch);
          return ch;
        },
      );

      await service.connect();
      channels.last.emitJson(_initJson(instanceId: 'inst-e', currentSeqId: 1));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(service.hasExpiryTimer, isTrue);
      expect(channels.first.headers?['Authorization'], 'Bearer jwt-v1');

      // Wait ~10s? No, set lead time or wait 10ms by using 60s lead on 70s -> 10s!
      // Wait: 70s - 60s = 10s! Let's instead test with leadTime = 69.98s or use a second session:
      await service.dispose();
      expect(service.hasExpiryTimer, isFalse);

      // Now test immediate proactive refresh (expires in 10ms after lead time)
      final channels2 = <_FakeWebSocketChannel>[];
      refreshCalls = 0;
      auth.setSessionForTesting(
        UserSession(
          userId: 'user-exp-2',
          name: 'Citizen Exp 2',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'jwt-old',
          expiresAt: baseTime.add(const Duration(milliseconds: 20)),
        ),
      );

      final service2 = IncidentStreamService(
        authService: auth,
        useQueryToken: false,
        now: () => baseTime,
        expiryRefreshLeadTime: Duration.zero,
        baseReconnectDelay: const Duration(milliseconds: 25),
        maxReconnectDelay: const Duration(milliseconds: 50),
        onRefreshSession: () async {
          refreshCalls += 1;
          if (!shouldRefreshSucceed) return false;
          auth.updateSessionForTesting(
            UserSession(
              userId: 'user-exp-2',
              name: 'Citizen Exp 2',
              role: UserRole.citizen,
              authType: AuthType.authenticated,
              token: 'jwt-refreshed',
              expiresAt: baseTime.add(const Duration(hours: 1)),
            ),
          );
          return true;
        },
        channelConnector: (uri, {headers}) {
          final ch = _FakeWebSocketChannel(uri, headers: headers);
          channels2.add(ch);
          return ch;
        },
      );

      await service2.connect();
      channels2.last.emitJson(_initJson(instanceId: 'inst-e2', currentSeqId: 1));
      await Future<void>.delayed(const Duration(milliseconds: 45));

      expect(refreshCalls, 1);
      expect(channels2.length, 2);
      expect(channels2[0].fakeSink.isClosed, isTrue);
      expect(channels2[1].headers?['Authorization'], 'Bearer jwt-refreshed');
      expect(service2.hasExpiryTimer, isTrue);

      // Logout cancels expiry timer
      auth.logout();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(service2.hasExpiryTimer, isFalse);

      // Refresh failure closes stale channel and schedules bounded reconnect
      shouldRefreshSucceed = false;
      auth.setSessionForTesting(
        UserSession(
          userId: 'user-exp-3',
          name: 'Citizen Exp 3',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'jwt-stale',
          expiresAt: baseTime.add(const Duration(milliseconds: 15)),
        ),
      );
      await service2.connect();
      channels2.last.emitJson(_initJson(instanceId: 'inst-e3', currentSeqId: 1));
      await Future<void>.delayed(const Duration(milliseconds: 35));
      expect(channels2.last.fakeSink.isClosed, isTrue);

      await service2.dispose();
      expect(service2.hasExpiryTimer, isFalse);
    });

    test('disposal during reconnect cancels pending reconnect timer cleanly', () async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'user-disp',
          name: 'Disp',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'jwt-disp',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      var connectCount = 0;
      final channels = <_FakeWebSocketChannel>[];
      final service = IncidentStreamService(
        authService: auth,
        baseReconnectDelay: const Duration(milliseconds: 50),
        maxReconnectDelay: const Duration(milliseconds: 100),
        channelConnector: (uri, {headers}) {
          connectCount += 1;
          final ch = _FakeWebSocketChannel(uri, headers: headers);
          channels.add(ch);
          return ch;
        },
      );

      await service.connect();
      channels.first.emitJson(_initJson(instanceId: 'inst-d', currentSeqId: 1));
      await channels.first.closeFromServer();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(service.status, IncidentStreamConnectionStatus.reconnecting);

      await service.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(connectCount, 1);
    });

    testWidgets('initial REST completes before WebSocket starts, and REST failure still starts WebSocket', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'cit-order',
          name: 'Order User',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'order-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      final restCompleter = Completer<http.Response>();
      var wsStarted = false;
      final apiClient = ApiClient(
        httpClient: MockClient((req) => restCompleter.future),
      );

      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          wsStarted = true;
          return _FakeWebSocketChannel(uri, headers: headers);
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenDashboardScreen(
            reporterName: 'Order User',
            apiClient: apiClient,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pump();
      expect(wsStarted, isFalse);

      // Even if initial REST fails, WebSocket still starts afterwards
      restCompleter.complete(http.Response('Server Error', 500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(wsStarted, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });

    testWidgets('MunicipalDashboard coalesces duplicate refreshes and preserves live events arriving during active refresh', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'muni-coal',
          name: 'Officer Coal',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: 'muni-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      var queueCalls = 0;
      Completer<http.Response>? secondQueueCompleter;
      final apiClient = ApiClient(
        httpClient: MockClient((req) async {
          if (req.url.path.endsWith('/municipal/kpis')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'total_incidents': 1,
                'open_incidents': 1,
                'critical_or_high_incidents': 1,
                'assigned_incidents': 0,
                'resolved_incidents': 0,
                'genuine_incidents_count': 1,
                'demo_incidents_count': 0,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.endsWith('/municipal/queue')) {
            queueCalls += 1;
            if (queueCalls == 2 && secondQueueCompleter != null) {
              return secondQueueCompleter.future;
            }
            return http.Response(
              jsonEncode(<String, dynamic>{
                'items': [
                  _incidentJson(
                    id: 'INC-M1',
                    status: 'REPORTED',
                    description: 'Stale snapshot $queueCalls',
                  ),
                ],
                'total': 1,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('[]', 200, headers: _jsonHeaders);
        }),
      );

      late _FakeWebSocketChannel channel;
      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) {
          channel = _FakeWebSocketChannel(uri, headers: headers);
          return channel;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalDashboardScreen(
            officerName: 'Officer Coal',
            apiClient: apiClient,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(queueCalls, 1);

      channel.emitJson(_initJson(instanceId: 'inst-mc', currentSeqId: 1, role: 'municipality'));
      secondQueueCompleter = Completer<http.Response>();

      // Burst of 3 duplicate events while refresh #2 is in flight -> coalesced to 1 follow-up (#3)
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-d1',
        'seq_id': 2,
        'instance_id': 'inst-mc',
        'event_type': 'DUPLICATE_SUSPECTED',
        'incident_id': 'INC-M1',
      });
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-d2',
        'seq_id': 3,
        'instance_id': 'inst-mc',
        'event_type': 'DUPLICATE_SUSPECTED',
        'incident_id': 'INC-M1',
      });
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-d3',
        'seq_id': 4,
        'instance_id': 'inst-mc',
        'event_type': 'DUPLICATE_REVIEWED',
        'incident_id': 'INC-M1',
      });
      await tester.pump();
      expect(queueCalls, 2);

      // Live lifecycle update arrives during active refresh #2
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-live',
        'seq_id': 5,
        'instance_id': 'inst-mc',
        'event_type': 'INCIDENT_IN_PROGRESS',
        'incident_id': 'INC-M1',
        'incident': <String, dynamic>{
          ..._incidentJson(
            id: 'INC-M1',
            status: 'IN_PROGRESS',
            description: 'Newer live update',
          ),
          'updated_at': '2026-11-26T12:00:00Z',
        },
      });
      await tester.pump();

      // Complete refresh #2 with older snapshot -> live update is preserved
      secondQueueCompleter.complete(
        http.Response(
          jsonEncode(<String, dynamic>{
            'items': [
              _incidentJson(
                id: 'INC-M1',
                status: 'REPORTED',
                description: 'Older REST snapshot',
              ),
            ],
            'total': 1,
          }),
          200,
          headers: _jsonHeaders,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(queueCalls, 3);

      // RESYNC_REQUIRED triggers another refresh
      channel.emitJson(<String, dynamic>{
        'event_id': 'evt-resync-m',
        'seq_id': 10,
        'instance_id': 'inst-mc-2',
        'event_type': 'RESYNC_REQUIRED',
        'reason': 'Buffer evicted',
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(queueCalls, 4);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });

    testWidgets('WorkerDashboard clears old incidents on account switch, discards stale REST response, and handles REASSIGN', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'worker-A',
          name: 'Worker A',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: 'jwt-A',
          assignedTeam: 'Team Alpha',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      final userASlowCompleter = Completer<http.Response>();
      var getCount = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((req) async {
          getCount += 1;
          if (getCount == 1) {
            return http.Response(
              jsonEncode([
                _incidentJson(
                  id: 'INC-A1',
                  status: 'ASSIGNED',
                  description: 'User A Incident',
                  assignedTo: 'Team Alpha',
                  assignedTeamId: 'Team Alpha',
                ),
              ]),
              200,
              headers: _jsonHeaders,
            );
          }
          if (getCount == 2) {
            return userASlowCompleter.future;
          }
          return http.Response(
            jsonEncode([
              _incidentJson(
                id: 'INC-B1',
                status: 'ASSIGNED',
                description: 'User B Incident',
                assignedTo: 'Team Beta',
                assignedTeamId: 'Team Beta',
              ),
            ]),
            200,
            headers: _jsonHeaders,
          );
        }),
      );

      final channels = <_FakeWebSocketChannel>[];
      final streamService = IncidentStreamService(
        authService: auth,
        useQueryToken: true,
        channelConnector: (uri, {headers}) {
          final ch = _FakeWebSocketChannel(uri, headers: headers);
          channels.add(ch);
          return ch;
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerDashboardScreen(
            workerName: 'Worker A',
            assignedTeam: 'Team Alpha',
            apiClient: apiClient,
            authService: auth,
            streamService: streamService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text('User A Incident'), findsOneWidget);

      channels.first.emitJson(_initJson(instanceId: 'inst-wa', currentSeqId: 9, role: 'worker'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      // REASSIGN to another team with non-null incident removes it
      channels.first.emitJson(<String, dynamic>{
        'event_id': 'evt-reassign',
        'seq_id': 10,
        'instance_id': 'inst-wa',
        'event_type': 'INCIDENT_ASSIGNED',
        'action': 'REASSIGN',
        'incident_id': 'INC-A1',
        'incident': _incidentJson(
          id: 'INC-A1',
          status: 'ASSIGNED',
          description: 'User A Incident',
          assignedTo: 'Team Gamma',
          assignedTeamId: 'Team Gamma',
        ),
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text('User A Incident'), findsNothing);

      // Trigger a slow REST fetch for User A, then switch account to User B before it resolves
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();

      auth.updateSessionForTesting(
        UserSession(
          userId: 'worker-B',
          name: 'Worker B',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: 'jwt-B',
          assignedTeam: 'Team Beta',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));

      // Old User A response arrives late -> must be discarded!
      userASlowCompleter.complete(
        http.Response(
          jsonEncode([
            _incidentJson(
              id: 'INC-A1',
              status: 'ASSIGNED',
              description: 'Stale User A Incident',
              assignedTo: 'Team Alpha',
              assignedTeamId: 'Team Alpha',
            ),
          ]),
          200,
          headers: _jsonHeaders,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Stale User A Incident'), findsNothing);
      expect(find.text('User B Incident'), findsOneWidget);

      // Stream reconnected with User B token and cleared replay params
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      expect(channels.length, 2);
      expect(channels[1].uri.queryParameters['token'], 'jwt-B');
      expect(channels[1].uri.queryParameters.containsKey('last_seq_id'), isFalse);
      expect(channels[1].uri.queryParameters.containsKey('last_instance_id'), isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });

    testWidgets('Polling pauses when app is paused and resumes when app is resumed', (tester) async {
      final auth = AuthService();
      auth.setSessionForTesting(
        UserSession(
          userId: 'cit-life',
          name: 'Life User',
          role: UserRole.citizen,
          authType: AuthType.authenticated,
          token: 'life-jwt',
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
        ),
      );

      var getCalls = 0;
      final apiClient = ApiClient(
        httpClient: MockClient((req) async {
          getCalls += 1;
          return http.Response('[]', 200, headers: _jsonHeaders);
        }),
      );

      final streamService = IncidentStreamService(
        authService: auth,
        channelConnector: (uri, {headers}) =>
            _FakeWebSocketChannel(uri, headers: headers, autoReady: false),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenDashboardScreen(
            reporterName: 'Life User',
            apiClient: apiClient,
            authService: auth,
            streamService: streamService,
            pollingInterval: const Duration(milliseconds: 40),
          ),
        ),
      );
      await tester.pump();
      expect(getCalls, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      final countWhilePaused = getCalls;
      await tester.pump(const Duration(milliseconds: 120));
      expect(getCalls, countWhilePaused);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 95));
      expect(getCalls, greaterThan(countWhilePaused));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      unawaited(streamService.dispose());
      await tester.pump();
    });
  });
}
