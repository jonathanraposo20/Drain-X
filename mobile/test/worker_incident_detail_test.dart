import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/features/worker/worker_incident_detail_screen.dart';
import 'package:drainx_mobile/models/user_session.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

Map<String, dynamic> _sampleIncidentJson({
  String id = 'INC-WKR-101',
  String status = 'ASSIGNED',
  String? assignedTo = 'Team Alpha — St. Inez Drainage Crew',
}) {
  return {
    'id': id,
    'category': 'CLOGGED_DRAIN',
    'description': 'Heavy silt buildup near St. Inez culvert.',
    'latitude': 15.492,
    'longitude': 73.8185,
    'severity': 'HIGH',
    'status': status,
    'source': 'CITIZEN',
    'created_at': '2026-11-26T09:00:00Z',
    'updated_at': '2026-11-26T10:30:00Z',
    'assigned_to': assignedTo,
    'assignment_type': 'TEAM',
    'assigned_team_id': 'TEAM-ALPHA',
    'photos': <String>[],
  };
}

String _craftFutureJwt() {
  final exp = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 3600;
  final h = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'}))).replaceAll('=', '');
  final p = base64Url.encode(utf8.encode(jsonEncode({
    'sub': 'worker-01',
    'exp': exp,
    'app_metadata': {'role': 'worker', 'team': 'TEAM-ALPHA'},
  }))).replaceAll('=', '');
  return '$h.$p.sig';
}

void main() {
  setUp(() {
    AuthService().setSessionForTesting(
      UserSession(
        userId: 'worker-01',
        name: 'Crew Lead',
        email: 'worker@drainx.test',
        role: UserRole.fieldWorker,
        authType: AuthType.authenticated,
        token: _craftFutureJwt(),
        assignedTeam: 'TEAM-ALPHA',
      ),
    );
  });

  tearDown(() {
    AuthService().setSessionForTesting(null);
  });

  Widget buildScreen(ApiClient client, {String id = 'INC-WKR-101'}) {
    return MaterialApp(
      home: WorkerIncidentDetailScreen(
        incidentId: id,
        workerName: 'Crew Lead',
        assignedTeam: 'TEAM-ALPHA',
        apiClient: client,
      ),
    );
  }

  testWidgets('ASSIGNED shows Start Investigation and hides municipal controls', (tester) async {
    final mockClient = MockClient((req) async {
      return http.Response(jsonEncode(_sampleIncidentJson(status: 'ASSIGNED')), 200, headers: _jsonHeaders);
    });

    await tester.pumpWidget(buildScreen(ApiClient(httpClient: mockClient)));
    await tester.pumpAndSettle();

    expect(find.text('INC-WKR-101'), findsOneWidget);
    expect(find.text('Start Investigation'), findsOneWidget);
    expect(find.text('Return to Assigned'), findsNothing);
    expect(find.textContaining('Verify'), findsNothing);
    expect(find.textContaining('Reject'), findsNothing);
    expect(find.textContaining('Resolve'), findsNothing);
  });

  testWidgets('INVESTIGATING shows Return to Assigned and hides Start Investigation', (tester) async {
    final mockClient = MockClient((req) async {
      return http.Response(jsonEncode(_sampleIncidentJson(status: 'INVESTIGATING')), 200, headers: _jsonHeaders);
    });

    await tester.pumpWidget(buildScreen(ApiClient(httpClient: mockClient)));
    await tester.pumpAndSettle();

    expect(find.text('Return to Assigned'), findsOneWidget);
    expect(find.text('Start Investigation'), findsNothing);
  });

  for (final terminalStatus in ['VERIFIED', 'RESOLVED', 'REJECTED']) {
    testWidgets('$terminalStatus displays no worker status action button', (tester) async {
      final mockClient = MockClient((req) async {
        return http.Response(jsonEncode(_sampleIncidentJson(status: terminalStatus)), 200, headers: _jsonHeaders);
      });

      await tester.pumpWidget(buildScreen(ApiClient(httpClient: mockClient)));
      await tester.pumpAndSettle();

      final expectedLabel = terminalStatus == 'VERIFIED'
          ? 'Verified'
          : (terminalStatus == 'RESOLVED' ? 'Resolved' : 'Rejected');
      expect(find.text('Start Investigation'), findsNothing);
      expect(find.text('Return to Assigned'), findsNothing);
      expect(find.textContaining(expectedLabel), findsWidgets);
    });
  }

  testWidgets('Start Investigation sends only status field and refreshes incident', (tester) async {
    String currentStatus = 'ASSIGNED';
    Map<String, dynamic>? capturedPatchBody;
    int getCount = 0;

    final mockClient = MockClient((req) async {
      if (req.method == 'GET') {
        getCount++;
        return http.Response(jsonEncode(_sampleIncidentJson(status: currentStatus)), 200, headers: _jsonHeaders);
      }
      if (req.method == 'PATCH') {
        capturedPatchBody = jsonDecode(req.body) as Map<String, dynamic>;
        currentStatus = capturedPatchBody!['status'] as String;
        return http.Response(jsonEncode(_sampleIncidentJson(status: currentStatus)), 200, headers: _jsonHeaders);
      }
      return http.Response('Not Found', 404);
    });

    await tester.pumpWidget(buildScreen(ApiClient(httpClient: mockClient)));
    await tester.pumpAndSettle();

    expect(getCount, 1);
    await tester.tap(find.text('Start Investigation'));
    await tester.pumpAndSettle();

    expect(capturedPatchBody, {
      'status': 'INVESTIGATING',
      'expected_status': 'ASSIGNED',
    });
    expect(getCount, 2);
    expect(find.text('Return to Assigned'), findsOneWidget);
  });

  testWidgets('Handles 403 Forbidden without logging out user', (tester) async {
    final mockClient = MockClient((req) async {
      if (req.method == 'GET') {
        return http.Response(jsonEncode(_sampleIncidentJson(status: 'ASSIGNED')), 200, headers: _jsonHeaders);
      }
      return http.Response(jsonEncode({'detail': 'Forbidden'}), 403, headers: _jsonHeaders);
    });

    await tester.pumpWidget(buildScreen(ApiClient(httpClient: mockClient)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Investigation'));
    await tester.pumpAndSettle();

    expect(find.textContaining('do not have permission to access or update this incident'), findsOneWidget);
    expect(AuthService().isLoggedIn, isTrue);
  });

  testWidgets('Handles 409 Conflict without logging out user', (tester) async {
    final mockClient = MockClient((req) async {
      if (req.method == 'GET') {
        return http.Response(jsonEncode(_sampleIncidentJson(status: 'ASSIGNED')), 200, headers: _jsonHeaders);
      }
      return http.Response(jsonEncode({'detail': 'Conflict'}), 409, headers: _jsonHeaders);
    });

    await tester.pumpWidget(buildScreen(ApiClient(httpClient: mockClient)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Investigation'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Status conflict'), findsOneWidget);
    expect(AuthService().isLoggedIn, isTrue);
  });

  testWidgets('PATCH success followed by failed GET refresh shows partial-success notice and Retry', (tester) async {
    int getCount = 0;
    final mockClient = MockClient((req) async {
      if (req.method == 'GET') {
        getCount++;
        if (getCount == 1) {
          return http.Response(jsonEncode(_sampleIncidentJson(status: 'ASSIGNED')), 200, headers: _jsonHeaders);
        }
        return http.Response(jsonEncode({'detail': 'Temporary server error'}), 500, headers: _jsonHeaders);
      }
      if (req.method == 'PATCH') {
        return http.Response(jsonEncode(_sampleIncidentJson(status: 'INVESTIGATING')), 200, headers: _jsonHeaders);
      }
      return http.Response('Not Found', 404);
    });

    await tester.pumpWidget(buildScreen(ApiClient(httpClient: mockClient)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Investigation'));
    await tester.pumpAndSettle();

    expect(find.text('Incident status updated to INVESTIGATING.'), findsNothing);
    expect(
      find.text('Status updated to Investigating, but latest incident details could not be refreshed.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Demo Mode views incident read-only, never sends PATCH, and stays logged in', (tester) async {
    AuthService().loginDemo(
      role: UserRole.fieldWorker,
      displayName: 'Demo Crew Lead',
      assignedTeam: 'Team Alpha — St. Inez Drainage Crew',
    );

    int patchCount = 0;
    final mockClient = MockClient((req) async {
      if (req.method == 'PATCH') patchCount++;
      return http.Response(jsonEncode(_sampleIncidentJson(status: 'ASSIGNED')), 200, headers: _jsonHeaders);
    });

    await tester.pumpWidget(buildScreen(ApiClient(httpClient: mockClient)));
    await tester.pumpAndSettle();

    expect(find.text('INC-WKR-101'), findsOneWidget);
    expect(find.text('Start Investigation'), findsNothing);
    expect(find.text('Return to Assigned'), findsNothing);
    expect(
      find.text('Live incident updates require an authenticated DRAIN-X worker account. Demo Mode is read-only.'),
      findsOneWidget,
    );
    expect(patchCount, 0);
    expect(AuthService().isLoggedIn, isTrue);
  });
}
