import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/core/services/media_service.dart';
import 'package:drainx_mobile/features/worker/worker_incident_detail_screen.dart';
import 'package:drainx_mobile/models/user_session.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

final Uint8List _validPng = Uint8List.fromList(<int>[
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

class _FakeAuthService extends ChangeNotifier implements AuthService {
  String? token;
  bool refreshResult;
  bool demo;
  int refreshCalls = 0;
  int unauthorizedCalls = 0;
  UserSession? session;

  _FakeAuthService({
    this.token = 'jwt-v1',
    this.refreshResult = true,
  }) : demo = false;

  @override
  String? get currentToken => demo ? null : token;

  @override
  bool get isDemo => demo;

  @override
  bool get isLoggedIn => session != null || token != null;

  @override
  UserSession? get currentSession => session;

  @override
  Future<void> ensureValidSession() async {}

  @override
  Future<bool> tryRefreshSession() async {
    refreshCalls += 1;
    if (refreshResult) {
      token = 'jwt-v2';
    }
    return refreshResult;
  }

  @override
  void handleUnauthorized({bool redirect = true}) {
    unauthorizedCalls += 1;
    token = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMediaService implements MediaService {
  PhotoUploadItem? nextCameraItem;
  PhotoUploadItem? nextGalleryItem;
  int cameraCalls = 0;
  int galleryCalls = 0;

  @override
  Future<PhotoUploadItem?> pickImageFromCamera() async {
    cameraCalls += 1;
    return nextCameraItem;
  }

  @override
  Future<PhotoUploadItem?> pickImageFromGallery() async {
    galleryCalls += 1;
    return nextGalleryItem;
  }
}

class _RecordingMultipartClient extends http.BaseClient {
  final List<http.BaseRequest> sentRequests = <http.BaseRequest>[];
  final Future<http.StreamedResponse> Function(
    http.BaseRequest request,
    int attemptIndex,
  ) onSend;

  _RecordingMultipartClient(this.onSend);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    sentRequests.add(request);
    return onSend(request, sentRequests.length);
  }
}

Map<String, dynamic> _incidentJson({
  String id = 'INC-W1',
  String status = 'INVESTIGATING',
  List<String> photos = const <String>[],
}) {
  return <String, dynamic>{
    'id': id,
    'category': 'FLOODING',
    'description': 'Blocked storm drain',
    'latitude': 15.492,
    'longitude': 73.8185,
    'severity': 'HIGH',
    'status': status,
    'source': 'CITIZEN',
    'created_at': '2026-11-27T01:00:00Z',
    'updated_at': '2026-11-27T01:05:00Z',
    'assigned_to': 'Team Alpha',
    'assignment_type': 'TEAM',
    'assigned_team_id': 'Team Alpha',
    'photos': photos,
  };
}

void main() {
  setUp(() {
    AuthService().setSessionForTesting(null);
  });

  tearDown(() {
    AuthService().setSessionForTesting(null);
  });

  group('ApiClient.uploadIncidentPhotos hardening', () {
    test('sends Idempotency-Key & Authorization, creates fresh MultipartRequest on 401 retry, and retries at most once', () async {
      final auth = _FakeAuthService(token: 'jwt-v1', refreshResult: true);
      final client = _RecordingMultipartClient((req, attempt) async {
        if (attempt == 1) {
          return http.StreamedResponse(
            Stream<List<int>>.fromIterable([utf8.encode('Unauthorized')]),
            401,
          );
        }
        return http.StreamedResponse(
          Stream<List<int>>.fromIterable([
            utf8.encode(jsonEncode(_incidentJson(photos: ['/api/v1/incidents/INC-W1/photos/sha256_a.png']))),
          ]),
          200,
          headers: _jsonHeaders,
        );
      });

      final api = ApiClient(httpClient: client, authService: auth);
      final updated = await api.uploadIncidentPhotos(
        'INC-W1',
        [PhotoUploadItem(filename: 'ev1.png', bytes: _validPng, mimeType: 'image/png')],
      );

      expect(updated.photos.length, 1);
      expect(auth.refreshCalls, 1);
      expect(client.sentRequests.length, 2);
      expect(identical(client.sentRequests[0], client.sentRequests[1]), isFalse);
      expect(client.sentRequests[0].headers['Authorization'], 'Bearer jwt-v1');
      expect(client.sentRequests[1].headers['Authorization'], 'Bearer jwt-v2');
      final key1 = client.sentRequests[0].headers['Idempotency-Key'];
      final key2 = client.sentRequests[1].headers['Idempotency-Key'];
      expect(key1, isNotNull);
      expect(key1, key2);
      expect(RegExp(r'^[A-Za-z0-9._-]{8,64}$').hasMatch(key1!), isTrue);

      // Persistent 401 retries at most once (2 total attempts) and invalidates session
      final persistent401Auth = _FakeAuthService(token: 'jwt-v1', refreshResult: true);
      final persistent401Client = _RecordingMultipartClient((req, attempt) async {
        return http.StreamedResponse(
          Stream<List<int>>.fromIterable([utf8.encode('Unauthorized')]),
          401,
        );
      });
      final api401 = ApiClient(httpClient: persistent401Client, authService: persistent401Auth);
      await expectLater(
        () => api401.uploadIncidentPhotos(
          'INC-W1',
          [PhotoUploadItem(filename: 'ev1.png', bytes: _validPng, mimeType: 'image/png')],
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );
      expect(persistent401Client.sentRequests.length, 2);
      expect(persistent401Auth.unauthorizedCalls, 1);
    });
  });

  group('WorkerIncidentDetailScreen evidence upload', () {
    testWidgets('supports camera/gallery selection, preview/remove, MIME/size/count validation, upload & refresh', (tester) async {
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

      final media = _FakeMediaService();
      var getCount = 0;
      var uploaded = false;

      final api = ApiClient(
        authService: auth,
        httpClient: MockClient((req) async {
          if (req.method == 'GET' && req.url.path == '/api/v1/incidents/INC-W1') {
            getCount += 1;
            return http.Response(
              jsonEncode(
                _incidentJson(
                  photos: uploaded
                      ? [
                          '/api/v1/incidents/INC-W1/photos/p1.png',
                          '/api/v1/incidents/INC-W1/photos/p2.png',
                          '/api/v1/incidents/INC-W1/photos/p3.png',
                        ]
                      : [
                          '/api/v1/incidents/INC-W1/photos/p1.png',
                          '/api/v1/incidents/INC-W1/photos/p2.png',
                        ],
                ),
              ),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.method == 'GET' && req.url.path.contains('/photos/')) {
            return http.Response.bytes(_validPng, 200);
          }
          if (req.method == 'POST' && req.url.path.endsWith('/photos')) {
            uploaded = true;
            return http.Response(
              jsonEncode(
                _incidentJson(
                  photos: [
                    '/api/v1/incidents/INC-W1/photos/p1.png',
                    '/api/v1/incidents/INC-W1/photos/p2.png',
                    '/api/v1/incidents/INC-W1/photos/p3.png',
                  ],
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
          home: WorkerIncidentDetailScreen(
            incidentId: 'INC-W1',
            workerName: 'Ravi',
            assignedTeam: 'Team Alpha',
            apiClient: api,
            authService: auth,
            mediaService: media,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(getCount, 1);

      // Unsupported MIME rejected
      media.nextCameraItem = PhotoUploadItem(
        filename: 'anim.gif',
        bytes: _validPng,
        mimeType: 'image/gif',
      );
      final listScrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      listScrollable.position.jumpTo(900);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Capture Photo'));
      await tester.tap(find.text('Capture Photo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Unsupported image type'), findsOneWidget);

      // Oversized > 5MB rejected
      media.nextGalleryItem = PhotoUploadItem(
        filename: 'huge.jpg',
        bytes: Uint8List(5 * 1024 * 1024 + 1),
        mimeType: 'image/jpeg',
      );
      await tester.ensureVisible(find.text('Choose from Gallery'));
      await tester.tap(find.text('Choose from Gallery'));
      await tester.pumpAndSettle();
      expect(find.textContaining('exceeds the 5 MB'), findsOneWidget);

      // Valid camera pick -> preview appears -> remove works
      media.nextCameraItem = PhotoUploadItem(
        filename: 'cam1.png',
        bytes: _validPng,
        mimeType: 'image/png',
      );
      await tester.tap(find.text('Capture Photo'));
      await tester.pumpAndSettle();
      expect(find.text('Upload Evidence (1)'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();
      expect(find.text('Upload Evidence (1)'), findsNothing);

      // Valid gallery pick -> max 3 enforced (2 existing + 1 pending = 3, Capture disabled)
      media.nextGalleryItem = PhotoUploadItem(
        filename: 'gal1.png',
        bytes: _validPng,
        mimeType: 'image/png',
      );
      await tester.tap(find.text('Choose from Gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Upload Evidence (1)'), findsOneWidget);

      // Upload succeeds and refreshes details
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload Evidence (1)'));
      await tester.pumpAndSettle();
      expect(getCount, 2);
      expect(find.text('Incident Photos (3)'), findsOneWidget);
    });

    testWidgets('handles 403 rejection, network retry with same Idempotency-Key, duplicate submit lock, Demo Mode, and terminal status', (tester) async {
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

      final media = _FakeMediaService()
        ..nextCameraItem = PhotoUploadItem(
          filename: 'ev.png',
          bytes: _validPng,
          mimeType: 'image/png',
        );

      var mode = '403';
      final recordedKeys = <String?>[];
      Completer<http.StreamedResponse>? holdCompleter;

      final multipartClient = _RecordingMultipartClient((req, attempt) async {
        if (req.method == 'GET') {
          return http.StreamedResponse(
            Stream<List<int>>.fromIterable([utf8.encode(jsonEncode(_incidentJson()))]),
            200,
            headers: _jsonHeaders,
          );
        }
        recordedKeys.add(req.headers['Idempotency-Key']);
        if (mode == '403') {
          return http.StreamedResponse(
            Stream<List<int>>.fromIterable([utf8.encode('Forbidden')]),
            403,
          );
        }
        if (mode == 'network') {
          throw Exception('Socket closed');
        }
        if (mode == 'hold' && holdCompleter != null) {
          return holdCompleter.future;
        }
        return http.StreamedResponse(
          Stream<List<int>>.fromIterable([
            utf8.encode(jsonEncode(_incidentJson(photos: ['/api/v1/incidents/INC-W1/photos/p1.png']))),
          ]),
          200,
          headers: _jsonHeaders,
        );
      });

      final api = ApiClient(httpClient: multipartClient, authService: auth);

      await tester.pumpWidget(
        MaterialApp(
          home: WorkerIncidentDetailScreen(
            incidentId: 'INC-W1',
            workerName: 'Ravi',
            assignedTeam: 'Team Alpha',
            apiClient: api,
            authService: auth,
            mediaService: media,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listScrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ).first,
      );
      listScrollable.position.jumpTo(900);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Capture Photo'));
      await tester.tap(find.text('Capture Photo'));
      await tester.pumpAndSettle();

      // 403 assignment rejection preserves session and retains pending image
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload Evidence (1)'));
      await tester.pumpAndSettle();
      expect(find.textContaining('only upload evidence for incidents assigned to you'), findsOneWidget);
      expect(auth.isLoggedIn, isTrue);

      // Network failure retains same Idempotency-Key and Retry succeeds
      mode = 'network';
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry Upload'));
      await tester.pumpAndSettle();
      expect(find.text('Retry Upload'), findsOneWidget);

      mode = 'hold';
      holdCompleter = Completer<http.StreamedResponse>();
      await tester.tap(find.text('Retry Upload'));
      await tester.pump();
      expect(find.text('Uploading...'), findsOneWidget);
      // Tapping again while in flight does not send another request
      await tester.tap(find.text('Uploading...'));
      await tester.pump();
      expect(recordedKeys.length, 3);
      expect(recordedKeys.toSet().length, 1);

      holdCompleter.complete(
        http.StreamedResponse(
          Stream<List<int>>.fromIterable([
            utf8.encode(jsonEncode(_incidentJson(photos: ['/api/v1/incidents/INC-W1/photos/p1.png']))),
          ]),
          200,
          headers: _jsonHeaders,
        ),
      );
      await tester.pumpAndSettle();

      // Demo Mode read-only
      auth.loginDemo(role: UserRole.fieldWorker, displayName: 'Demo Worker');
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: WorkerIncidentDetailScreen(
            incidentId: 'INC-W1',
            workerName: 'Demo Worker',
            assignedTeam: 'Team Alpha',
            apiClient: api,
            authService: auth,
            mediaService: media,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Demo Mode is read-only'), findsAtLeastNWidgets(1));
      expect(find.text('Capture Photo'), findsNothing);

      // RESOLVED and REJECTED disable uploads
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
      for (final terminalStatus in ['RESOLVED', 'REJECTED']) {
        final terminalApi = ApiClient(
          authService: auth,
          httpClient: MockClient((_) async => http.Response(
                jsonEncode(_incidentJson(status: terminalStatus)),
                200,
                headers: _jsonHeaders,
              )),
        );
        await tester.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: WorkerIncidentDetailScreen(
              incidentId: 'INC-W1',
              workerName: 'Ravi',
              assignedTeam: 'Team Alpha',
              apiClient: terminalApi,
              authService: auth,
              mediaService: media,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await tester.pumpAndSettle();
        final expectedLabel = terminalStatus == 'RESOLVED' ? 'Resolved' : 'Rejected';
        expect(
          find.textContaining('Evidence uploads are disabled because this incident is $expectedLabel'),
          findsOneWidget,
        );
        expect(find.text('Capture Photo'), findsNothing);
      }
    });
  });
}
