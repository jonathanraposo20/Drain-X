import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/features/worker/worker_dashboard_screen.dart';
import 'package:drainx_mobile/models/incident.dart';
import 'package:drainx_mobile/models/user_session.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

Incident _makeIncident({
  required String id,
  String status = 'ASSIGNED',
  String? assignedTo,
  String? assignedTeamId,
  String? assignedWorkerId,
}) {
  return Incident(
    id: id,
    category: 'FLOODING',
    description: 'Test incident $id',
    latitude: 15.492,
    longitude: 73.8185,
    severity: 'HIGH',
    status: status,
    source: 'CITIZEN',
    createdAt: DateTime.utc(2026, 11, 26, 9),
    updatedAt: DateTime.utc(2026, 11, 26, 10),
    assignedTo: assignedTo,
    assignedTeamId: assignedTeamId,
    assignedWorkerId: assignedWorkerId,
  );
}

void main() {
  tearDown(() {
    AuthService().setSessionForTesting(null);
  });

  group('Worker Assignment Matching Helper', () {
    test('matches assigned_team_id, assigned_to display name, and individual worker ID', () {
      final byTeamId = _makeIncident(
        id: 'INC-1',
        assignedTo: 'Team Alpha — St. Inez Drainage Crew',
        assignedTeamId: 'TEAM-ALPHA',
      );
      final byDisplayName = _makeIncident(
        id: 'INC-2',
        assignedTo: 'Team Alpha — St. Inez Drainage Crew',
      );
      final byWorkerId = _makeIncident(
        id: 'INC-3',
        assignedTo: 'Individual Crew',
        assignedWorkerId: 'worker-uuid-123',
      );
      final otherTeam = _makeIncident(
        id: 'INC-4',
        assignedTo: 'Team Beta — Patto Rapid Response',
        assignedTeamId: 'TEAM-BETA',
        assignedWorkerId: 'worker-uuid-999',
      );
      final emptyFields = _makeIncident(
        id: 'INC-5',
        assignedTo: null,
        assignedTeamId: '',
        assignedWorkerId: null,
      );

      expect(
        isIncidentAssignedToWorker(byTeamId, workerUserId: 'worker-uuid-123', assignedTeam: 'TEAM-ALPHA'),
        isTrue,
      );
      expect(
        isIncidentAssignedToWorker(byDisplayName, workerUserId: 'worker-uuid-123', assignedTeam: 'TEAM-ALPHA'),
        isTrue,
      );
      expect(
        isIncidentAssignedToWorker(byDisplayName, workerUserId: 'worker-uuid-123', assignedTeam: 'Team Alpha — St. Inez Drainage Crew'),
        isTrue,
      );
      expect(
        isIncidentAssignedToWorker(byWorkerId, workerUserId: 'worker-uuid-123', assignedTeam: ''),
        isTrue,
      );
      expect(
        isIncidentAssignedToWorker(otherTeam, workerUserId: 'worker-uuid-123', assignedTeam: 'TEAM-ALPHA'),
        isFalse,
      );
      expect(
        isIncidentAssignedToWorker(emptyFields, workerUserId: null, assignedTeam: ''),
        isFalse,
      );
    });
  });

  group('WorkerDashboardScreen Crew Filtering & KPI Consistency', () {
    testWidgets('MY CREW list and KPIs match team ID, display name, and worker ID', (tester) async {
      AuthService().setSessionForTesting(
        UserSession(
          userId: 'worker-uuid-123',
          name: 'Crew Lead',
          email: 'worker@drainx.test',
          role: UserRole.fieldWorker,
          authType: AuthType.demo,
          assignedTeam: 'TEAM-ALPHA',
        ),
      );

      final payload = [
        _makeIncident(
          id: 'INC-MY-1',
          status: 'ASSIGNED',
          assignedTo: 'Team Alpha — St. Inez Drainage Crew',
          assignedTeamId: 'TEAM-ALPHA',
        ).toJson(),
        _makeIncident(
          id: 'INC-MY-2',
          status: 'INVESTIGATING',
          assignedTo: 'Individual Assignment',
          assignedWorkerId: 'worker-uuid-123',
        ).toJson(),
        _makeIncident(
          id: 'INC-MY-3',
          status: 'RESOLVED',
          assignedTo: 'Team Alpha — St. Inez Drainage Crew',
          assignedTeamId: 'TEAM-ALPHA',
        ).toJson(),
        _makeIncident(
          id: 'INC-OTHER-4',
          status: 'ASSIGNED',
          assignedTo: 'Team Beta — Patto Rapid Response',
          assignedTeamId: 'TEAM-BETA',
        ).toJson(),
      ];

      final mockClient = MockClient((req) async {
        return http.Response(jsonEncode(payload), 200, headers: _jsonHeaders);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerDashboardScreen(
            workerName: 'Crew Lead',
            assignedTeam: 'TEAM-ALPHA',
            apiClient: ApiClient(httpClient: mockClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MY CREW (3)'), findsOneWidget);
      expect(find.text('INC-MY-1'), findsOneWidget);
      expect(find.text('INC-MY-2'), findsOneWidget);
      expect(find.text('INC-MY-3'), findsOneWidget);
      expect(find.text('INC-OTHER-4'), findsNothing);
    });

    testWidgets('Empty assignedTeam displays explicit unassigned banner without crashing', (tester) async {
      AuthService().setSessionForTesting(
        UserSession(
          userId: 'worker-uuid-123',
          name: 'Solo Worker',
          email: 'solo@drainx.test',
          role: UserRole.fieldWorker,
          authType: AuthType.demo,
          assignedTeam: null,
        ),
      );

      final mockClient = MockClient((req) async {
        return http.Response(jsonEncode([]), 200, headers: _jsonHeaders);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerDashboardScreen(
            workerName: 'Solo Worker',
            assignedTeam: '',
            apiClient: ApiClient(httpClient: mockClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Crew Assigned (Individual Access)'), findsOneWidget);
      expect(find.text('MY CREW (0)'), findsOneWidget);
    });
  });
}
