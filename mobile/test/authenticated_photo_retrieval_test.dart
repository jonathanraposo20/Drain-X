import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/config/api_config.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/models/user_session.dart';
import 'package:drainx_mobile/widgets/authenticated_network_image.dart';

// Valid 1x1 transparent PNG bytes for Image.memory widget rendering
final Uint8List _validPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

String _craftJwt({required int expOffsetSec}) {
  final exp = (DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000) + expOffsetSec;
  final h = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'}))).replaceAll('=', '');
  final p = base64Url.encode(utf8.encode(jsonEncode({
    'sub': 'user-photo-01',
    'exp': exp,
    'app_metadata': {'role': 'municipality'},
  }))).replaceAll('=', '');
  return '$h.$p.sig';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AuthService authService;

  setUp(() {
    authService = AuthService();
    authService.setSessionForTesting(null);
    authService.setSupabaseClientForTesting(null);
  });

  tearDown(() {
    authService.setSessionForTesting(null);
    authService.setSupabaseClientForTesting(null);
  });

  group('ApiClient.fetchPhotoBytes', () {
    test('attaches Bearer token for authenticated backend photo request and returns bytes', () async {
      final token = _craftJwt(expOffsetSec: 3600);
      authService.setSessionForTesting(
        UserSession(
          userId: 'user-photo-01',
          name: 'Officer',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: token,
        ),
      );

      String? sentAuth;
      Uri? requestedUri;
      final mockClient = MockClient((req) async {
        sentAuth = req.headers['Authorization'];
        requestedUri = req.url;
        return http.Response.bytes(_validPngBytes, 200);
      });

      final apiClient = ApiClient(httpClient: mockClient, authService: authService);
      final bytes = await apiClient.fetchPhotoBytes('/api/v1/incidents/INC-1/photos/p1.png');

      expect(bytes, _validPngBytes);
      expect(sentAuth, 'Bearer $token');
      expect(requestedUri.toString(), '${ApiConfig.baseUrl}/api/v1/incidents/INC-1/photos/p1.png');
    });

    test('omits Authorization header in Demo Mode', () async {
      authService.loginDemo(role: UserRole.citizen, displayName: 'Demo Citizen');

      Map<String, String>? sentHeaders;
      final mockClient = MockClient((req) async {
        sentHeaders = req.headers;
        return http.Response.bytes(_validPngBytes, 200);
      });

      final apiClient = ApiClient(httpClient: mockClient, authService: authService);
      final bytes = await apiClient.fetchPhotoBytes('/api/v1/incidents/INC-1/photos/p1.png');

      expect(bytes, _validPngBytes);
      expect(sentHeaders?.containsKey('Authorization'), isFalse);
    });

    test('refreshes expired session before backend photo retrieval', () async {
      final expiredToken = _craftJwt(expOffsetSec: -120);
      final freshToken = _craftJwt(expOffsetSec: 3600);
      final now = DateTime.now().toUtc();
      final nowSec = now.millisecondsSinceEpoch ~/ 1000;

      final supaHttp = MockClient((req) async {
        final grantType = req.url.queryParameters['grant_type'];
        final isLogin = grantType == 'password';
        return http.Response(
          jsonEncode({
            'access_token': isLogin ? expiredToken : freshToken,
            'refresh_token': isLogin ? 'r1' : 'r2',
            'token_type': 'bearer',
            'expires_in': isLogin ? 0 : 3600,
            'expires_at': isLogin ? nowSec - 120 : nowSec + 3600,
            'user': {
              'id': 'user-photo-01',
              'aud': 'authenticated',
              'created_at': now.toIso8601String(),
              'email': 'officer@drainx.gov',
              'app_metadata': {'role': 'municipality'},
              'user_metadata': {'full_name': 'Officer'},
            },
          }),
          200,
          headers: {'Content-Type': 'application/json'},
        );
      });

      final supaClient = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-anon-key',
        authOptions: const supabase.AuthClientOptions(autoRefreshToken: false),
        httpClient: supaHttp,
      );
      authService.setSupabaseClientForTesting(supaClient);
      await authService.loginWithCredentials(email: 'officer@drainx.gov', password: 'Secret123!');

      String? sentAuth;
      final apiHttp = MockClient((req) async {
        sentAuth = req.headers['Authorization'];
        return http.Response.bytes(_validPngBytes, 200);
      });

      final apiClient = ApiClient(httpClient: apiHttp, authService: authService);
      final bytes = await apiClient.fetchPhotoBytes('/api/v1/incidents/INC-1/photos/p1.png');

      expect(bytes, _validPngBytes);
      expect(sentAuth, 'Bearer $freshToken');
      expect(authService.isLoggedIn, isTrue);

      authService.setSupabaseClientForTesting(null);
      await supaClient.dispose();
    });

    test('403 and 404 throw ApiException without logging out the user', () async {
      final token = _craftJwt(expOffsetSec: 3600);
      authService.setSessionForTesting(
        UserSession(
          userId: 'user-photo-01',
          name: 'Worker',
          role: UserRole.fieldWorker,
          authType: AuthType.authenticated,
          token: token,
        ),
      );

      for (final code in [403, 404]) {
        final mockClient = MockClient((_) async => http.Response('Denied', code));
        final apiClient = ApiClient(httpClient: mockClient, authService: authService);

        await expectLater(
          apiClient.fetchPhotoBytes('/api/v1/incidents/INC-1/photos/p1.png'),
          throwsA(predicate((e) => e is ApiException && e.statusCode == code)),
        );
        expect(authService.isLoggedIn, isTrue);
      }
    });

    test('external URLs never receive backend Authorization credentials', () async {
      final token = _craftJwt(expOffsetSec: 3600);
      authService.setSessionForTesting(
        UserSession(
          userId: 'user-photo-01',
          name: 'Officer',
          role: UserRole.municipality,
          authType: AuthType.authenticated,
          token: token,
        ),
      );

      Map<String, String>? sentHeaders;
      final mockClient = MockClient((req) async {
        sentHeaders = req.headers;
        return http.Response.bytes(_validPngBytes, 200);
      });

      final apiClient = ApiClient(httpClient: mockClient, authService: authService);
      await apiClient.fetchPhotoBytes('https://external-cdn.example.com/signed-photo.png');

      expect(sentHeaders?.containsKey('Authorization'), isFalse);
    });
  });

  group('AuthenticatedNetworkImage widget', () {
    testWidgets('shows loading indicator then renders Image.memory on success', (tester) async {
      final completer = Completer<http.Response>();
      final mockClient = MockClient((_) => completer.future);
      final apiClient = ApiClient(httpClient: mockClient, authService: authService);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuthenticatedNetworkImage(
              photoPath: '/api/v1/incidents/INC-1/photos/p1.png',
              apiClient: apiClient,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(http.Response.bytes(_validPngBytes, 200));
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('displays error state and retries successfully', (tester) async {
      int attempts = 0;
      final mockClient = MockClient((_) async {
        attempts++;
        if (attempts == 1) {
          return http.Response('Not Found', 404);
        }
        return http.Response.bytes(_validPngBytes, 200);
      });
      final apiClient = ApiClient(httpClient: mockClient, authService: authService);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuthenticatedNetworkImage(
              photoPath: '/api/v1/incidents/INC-1/photos/p1.png',
              apiClient: apiClient,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Photo unavailable'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('photoPath update triggers a new request', (tester) async {
      final requestedPaths = <String>[];
      final mockClient = MockClient((req) async {
        requestedPaths.add(req.url.path);
        return http.Response.bytes(_validPngBytes, 200);
      });
      final apiClient = ApiClient(httpClient: mockClient, authService: authService);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuthenticatedNetworkImage(
              photoPath: '/api/v1/incidents/INC-1/photos/first.png',
              apiClient: apiClient,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuthenticatedNetworkImage(
              photoPath: '/api/v1/incidents/INC-1/photos/second.png',
              apiClient: apiClient,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(requestedPaths, [
        '/api/v1/incidents/INC-1/photos/first.png',
        '/api/v1/incidents/INC-1/photos/second.png',
      ]);
    });
  });
}
