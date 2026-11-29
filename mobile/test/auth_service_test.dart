import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/config/api_config.dart';
import 'package:drainx_mobile/models/user_session.dart';

class _InMemoryGotrueAsyncStorage extends supabase.GotrueAsyncStorage {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _store[key];

  @override
  Future<void> removeItem({required String key}) async => _store.remove(key);

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _store[key] = value;
}

void main() {
  late AuthService authService;

  setUp(() {
    authService = AuthService();
    authService.setSupabaseClientForTesting(null);
    authService.logout(); // Reset session before each test
  });

  tearDown(() {
    authService.setGoogleOAuthLauncherForTesting(null);
    authService.setSupabaseClientForTesting(null);
    authService.logout();
    ApiConfig.supabaseUrl = null;
    ApiConfig.supabaseAnonKey = null;
  });

  group('UserSession Model & Anti-Privilege Escalation', () {
    test('creates UserSession with demo defaults', () {
      final session = UserSession(
        userId: 'DEMO-CITIZEN-101',
        name: 'Maria Fernandes',
        role: UserRole.citizen,
      );

      expect(session.userId, 'DEMO-CITIZEN-101');
      expect(session.name, 'Maria Fernandes');
      expect(session.role, UserRole.citizen);
      expect(session.isDemo, isTrue);
      expect(session.isAuthenticated, isFalse);
    });

    test('enforces strict role-based access checks (canAccess)', () {
      final citizenSession = UserSession(
        userId: 'C1',
        name: 'Citizen Jane',
        role: UserRole.citizen,
      );

      final workerSession = UserSession(
        userId: 'W1',
        name: 'Worker Bob',
        role: UserRole.fieldWorker,
        assignedTeam: 'Team Alpha',
      );

      final municipalSession = UserSession(
        userId: 'M1',
        name: 'Officer Coutinho',
        role: UserRole.municipality,
      );

      // Citizen can only access citizen routes
      expect(citizenSession.canAccess(UserRole.citizen), isTrue);
      expect(citizenSession.canAccess(UserRole.municipality), isFalse);
      expect(citizenSession.canAccess(UserRole.fieldWorker), isFalse);

      // Field Worker can only access worker routes
      expect(workerSession.canAccess(UserRole.fieldWorker), isTrue);
      expect(workerSession.canAccess(UserRole.citizen), isFalse);
      expect(workerSession.canAccess(UserRole.municipality), isFalse);

      // Municipality supervisor can access municipal and worker triage routes
      expect(municipalSession.canAccess(UserRole.municipality), isTrue);
      expect(municipalSession.canAccess(UserRole.fieldWorker), isTrue);
      expect(municipalSession.canAccess(UserRole.citizen), isFalse);
    });

    test('serializes and deserializes UserSession correctly', () {
      final session = UserSession(
        userId: 'U-99',
        name: 'S. Naik',
        email: 's.naik@example.com',
        role: UserRole.fieldWorker,
        authType: AuthType.authenticated,
        token: 'eyJhbGciOi...',
        assignedTeam: 'Team Gamma ΓÇö Fontainhas Heritage Maintenance',
      );

      final json = session.toJson();
      final revived = UserSession.fromJson(json);

      expect(revived.userId, 'U-99');
      expect(revived.name, 'S. Naik');
      expect(revived.role, UserRole.fieldWorker);
      expect(revived.authType, AuthType.authenticated);
      expect(revived.token, 'eyJhbGciOi...');
      expect(revived.assignedTeam, 'Team Gamma ΓÇö Fontainhas Heritage Maintenance');
    });
  });

  group('AuthService Lifecycle & Demo Mode', () {
    test('logs in demo citizen and updates active session state', () {
      expect(authService.isLoggedIn, isFalse);

      final session = authService.loginDemo(
        role: UserRole.citizen,
        displayName: 'P. Fernandes',
      );

      expect(authService.isLoggedIn, isTrue);
      expect(authService.currentSession?.name, 'P. Fernandes');
      expect(authService.currentRole, UserRole.citizen);
      expect(authService.isDemo, isTrue);
      expect(session.userId, startsWith('DEMO-CITIZEN-'));
    });

    test('logs in demo worker with assigned team', () {
      final session = authService.loginDemo(
        role: UserRole.fieldWorker,
        displayName: 'R. Shirodkar',
        assignedTeam: 'Team Alpha ΓÇö St. Inez Drainage Crew',
      );

      expect(authService.isLoggedIn, isTrue);
      expect(authService.currentRole, UserRole.fieldWorker);
      expect(session.assignedTeam, 'Team Alpha ΓÇö St. Inez Drainage Crew');
      expect(session.userId, startsWith('DEMO-WORKER-'));
    });

    test('logout clears session completely', () {
      authService.loginDemo(role: UserRole.municipality, displayName: 'Eng. Coutinho');
      expect(authService.isLoggedIn, isTrue);

      authService.logout();

      expect(authService.isLoggedIn, isFalse);
      expect(authService.currentSession, isNull);
      expect(authService.currentRole, isNull);
    });

    test('authenticates through Supabase SDK and trusts app_metadata.role', () async {
      ApiConfig.supabaseUrl = 'https://mock.supabase.co';
      ApiConfig.supabaseAnonKey = 'mock-publishable-key';

      final now = DateTime.now().toUtc();
      final exp = now.millisecondsSinceEpoch ~/ 1000 + 3600;
      final payload = base64Url.encode(utf8.encode(jsonEncode({'exp': exp}))).replaceAll('=', '');
      final accessToken = 'eyJhbGciOiJub25lIn0.$payload.signature';
      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/token') &&
            request.url.queryParameters['grant_type'] == 'password') {
          return http.Response(
            jsonEncode({
              'access_token': accessToken,
              'refresh_token': 'jwt-mock-refresh-token',
              'token_type': 'bearer',
              'expires_in': 3600,
              'expires_at': exp,
              'user': {
                'id': 'usr-supabase-uuid-1',
                'aud': 'authenticated',
                'created_at': now.toIso8601String(),
                'email': 'officer@drainx.gov',
                'app_metadata': {'role': 'municipality'},
                'user_metadata': {
                  'role': 'admin_root',
                  'full_name': 'Municipal Supervisor Rao',
                },
              },
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }
        if (request.url.path.endsWith('/logout')) {
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final client = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-publishable-key',
        authOptions: supabase.AuthClientOptions(
          autoRefreshToken: false,
          pkceAsyncStorage: _InMemoryGotrueAsyncStorage(),
        ),
        httpClient: mockClient,
      );
      authService.setSupabaseClientForTesting(client);

      final session = await authService.loginWithCredentials(
        email: 'officer@drainx.gov',
        password: 'Secret123!',
      );

      expect(session.userId, 'usr-supabase-uuid-1');
      expect(session.name, 'Municipal Supervisor Rao');
      expect(session.role, UserRole.municipality);
      expect(session.token, accessToken);
      expect(session.refreshToken, 'jwt-mock-refresh-token');
      expect(session.isAuthenticated, isTrue);
      expect(session.isDemo, isFalse);

      authService.setSupabaseClientForTesting(null);
      await client.dispose();
    });

    test('refreshes an expired Supabase session before protected API use', () async {
      ApiConfig.supabaseUrl = 'https://mock.supabase.co';
      ApiConfig.supabaseAnonKey = 'mock-publishable-key';
      final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      String tokenWithExp(int exp) {
        final payload = base64Url.encode(
          utf8.encode(jsonEncode({'exp': exp})),
        ).replaceAll('=', '');
        return 'eyJhbGciOiJub25lIn0.$payload.signature';
      }

      final expiredToken = tokenWithExp(nowSeconds - 60);
      final freshToken = tokenWithExp(nowSeconds + 3600);
      var refreshRequested = false;
      final now = DateTime.now().toUtc();
      final mockClient = MockClient((request) async {
        final grantType = request.url.queryParameters['grant_type'];
        if (request.url.path.endsWith('/token') &&
            (grantType == 'password' || grantType == 'refresh_token')) {
          final expired = grantType == 'password';
          if (!expired) refreshRequested = true;
          final exp = expired ? nowSeconds - 60 : nowSeconds + 3600;
          return http.Response(
            jsonEncode({
              'access_token': expired ? expiredToken : freshToken,
              'refresh_token': expired ? 'old-refresh-token' : 'rotated-refresh-token',
              'token_type': 'bearer',
              'expires_in': expired ? 0 : 3600,
              'expires_at': exp,
              'user': {
                'id': 'usr-refresh-test',
                'aud': 'authenticated',
                'created_at': now.toIso8601String(),
                'email': 'worker@drainx.gov',
                'app_metadata': {'role': 'worker', 'team': 'Team Alpha'},
                'user_metadata': {'full_name': 'Field Worker'},
              },
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-publishable-key',
        authOptions: supabase.AuthClientOptions(
          autoRefreshToken: false,
          pkceAsyncStorage: _InMemoryGotrueAsyncStorage(),
        ),
        httpClient: mockClient,
      );
      authService.setSupabaseClientForTesting(client);
      final session = await authService.loginWithCredentials(
        email: 'worker@drainx.gov',
        password: 'Secret123!',
      );
      expect(session.isTokenExpired, isTrue);

      await authService.ensureValidSession();

      expect(refreshRequested, isTrue);
      expect(authService.currentToken, freshToken);
      expect(authService.currentSession?.refreshToken, 'rotated-refresh-token');
      expect(authService.currentSession?.isTokenExpired, isFalse);

      authService.setSupabaseClientForTesting(null);
      await client.dispose();
    });
  });

  group('P2.1 Citizen Registration, OAuth & Cold-Start Reliability', () {
    String tokenWithExp(int exp) {
      final payload = base64Url
          .encode(utf8.encode(jsonEncode({'exp': exp})))
          .replaceAll('=', '');
      return 'eyJhbGciOiJub25lIn0.$payload.signature';
    }

    test('registerCitizen succeeds with immediate session and forces citizen role', () async {
      ApiConfig.supabaseUrl = 'https://mock.supabase.co';
      ApiConfig.supabaseAnonKey = 'mock-publishable-key';
      final now = DateTime.now().toUtc();
      final exp = now.millisecondsSinceEpoch ~/ 1000 + 3600;
      final accessToken = tokenWithExp(exp);
      Map<String, dynamic>? capturedBody;

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/signup')) {
          capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'access_token': accessToken,
              'refresh_token': 'reg-refresh-token',
              'token_type': 'bearer',
              'expires_in': 3600,
              'expires_at': exp,
              'user': {
                'id': 'citizen-new-1',
                'aud': 'authenticated',
                'created_at': now.toIso8601String(),
                'email': 'citizen.new@example.com',
                'app_metadata': <String, dynamic>{},
                'user_metadata': {
                  'full_name': 'Maria Fernandes',
                  // Forged role in user_metadata must never elevate privileges
                  'role': 'municipality',
                },
              },
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-publishable-key',
        authOptions: supabase.AuthClientOptions(
          autoRefreshToken: false,
          pkceAsyncStorage: _InMemoryGotrueAsyncStorage(),
        ),
        httpClient: mockClient,
      );
      authService.setSupabaseClientForTesting(client);

      final result = await authService.registerCitizen(
        fullName: '  Maria Fernandes  ',
        email: '  citizen.new@example.com  ',
        password: 'StrongPassword123!',
      );

      expect(result.requiresEmailVerification, isFalse);
      expect(result.email, 'citizen.new@example.com');
      expect(result.session, isNotNull);
      expect(result.session!.role, UserRole.citizen);
      expect(result.session!.name, 'Maria Fernandes');
      expect(authService.isVerificationPending, isFalse);
      expect(capturedBody?['data'], {'full_name': 'Maria Fernandes'});
      expect(capturedBody?.containsKey('app_metadata'), isFalse);
      expect((capturedBody?['data'] as Map?)?.containsKey('role'), isFalse);

      authService.setSupabaseClientForTesting(null);
      await client.dispose();
    });

    test('registerCitizen handles email-verification-pending outcome', () async {
      ApiConfig.supabaseUrl = 'https://mock.supabase.co';
      ApiConfig.supabaseAnonKey = 'mock-publishable-key';
      final now = DateTime.now().toUtc();

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/signup')) {
          return http.Response(
            jsonEncode({
              'id': 'citizen-pending-1',
              'aud': 'authenticated',
              'created_at': now.toIso8601String(),
              'email': 'verify.me@example.com',
              'app_metadata': <String, dynamic>{},
              'user_metadata': {'full_name': 'Verify Citizen'},
              'identities': [
                {
                  'id': 'identity-1',
                  'user_id': 'citizen-pending-1',
                  'identity_id': 'identity-1',
                  'provider': 'email',
                  'created_at': now.toIso8601String(),
                  'updated_at': now.toIso8601String(),
                }
              ],
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-publishable-key',
        authOptions: supabase.AuthClientOptions(
          autoRefreshToken: false,
          pkceAsyncStorage: _InMemoryGotrueAsyncStorage(),
        ),
        httpClient: mockClient,
      );
      authService.setSupabaseClientForTesting(client);

      final result = await authService.registerCitizen(
        fullName: 'Verify Citizen',
        email: 'verify.me@example.com',
        password: 'StrongPassword123!',
      );

      expect(result.requiresEmailVerification, isTrue);
      expect(result.session, isNull);
      expect(authService.isVerificationPending, isTrue);
      expect(authService.pendingVerificationEmail, 'verify.me@example.com');
      expect(authService.isLoggedIn, isFalse);

      authService.setSupabaseClientForTesting(null);
      await client.dispose();
    });

    test('registerCitizen validates inputs and maps duplicate email errors', () async {
      await expectLater(
        authService.registerCitizen(
          fullName: 'A',
          email: 'valid@example.com',
          password: 'StrongPassword123!',
        ),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        authService.registerCitizen(
          fullName: 'Valid Name',
          email: 'not-an-email',
          password: 'StrongPassword123!',
        ),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        authService.registerCitizen(
          fullName: 'Valid Name',
          email: 'valid@example.com',
          password: 'short',
        ),
        throwsA(isA<AuthException>()),
      );

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/signup')) {
          return http.Response(
            jsonEncode({
              'code': 422,
              'error_code': 'user_already_exists',
              'msg': 'User already registered',
            }),
            422,
            headers: {'Content-Type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-publishable-key',
        authOptions: supabase.AuthClientOptions(
          autoRefreshToken: false,
          pkceAsyncStorage: _InMemoryGotrueAsyncStorage(),
        ),
        httpClient: mockClient,
      );
      authService.setSupabaseClientForTesting(client);

      await expectLater(
        authService.registerCitizen(
          fullName: 'Valid Name',
          email: 'dup@example.com',
          password: 'StrongPassword123!',
        ),
        throwsA(
          predicate((e) =>
              e is AuthException && e.message.contains('already exists')),
        ),
      );

      authService.setSupabaseClientForTesting(null);
      await client.dispose();
    });

    test('resendSignupVerification and resetPasswordForEmail handle success and anti-enumeration', () async {
      var resendCalled = false;
      var recoverCalled = false;
      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/resend')) {
          resendCalled = true;
          return http.Response('{}', 200,
              headers: {'Content-Type': 'application/json'});
        }
        if (request.url.path.endsWith('/recover')) {
          recoverCalled = true;
          return http.Response(
            jsonEncode({'code': 400, 'error_code': 'user_not_found', 'msg': 'User not found'}),
            400,
            headers: {'Content-Type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-publishable-key',
        authOptions: supabase.AuthClientOptions(
          autoRefreshToken: false,
          pkceAsyncStorage: _InMemoryGotrueAsyncStorage(),
        ),
        httpClient: mockClient,
      );
      authService.setSupabaseClientForTesting(client);

      await authService.resendSignupVerification(email: 'pending@example.com');
      expect(resendCalled, isTrue);
      expect(authService.pendingVerificationEmail, 'pending@example.com');

      // Reset password must not disclose non-existent accounts
      await authService.resetPasswordForEmail(email: 'missing@example.com');
      expect(recoverCalled, isTrue);

      authService.setSupabaseClientForTesting(null);
      await client.dispose();
    });

    test('signInWithGoogle invokes OAuth with deep-link redirect and handles cancellation', () async {
      final client = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-publishable-key',
        authOptions: const supabase.AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      authService.setSupabaseClientForTesting(client);

      String? capturedRedirect;
      authService.setGoogleOAuthLauncherForTesting((c, redirectTo) async {
        capturedRedirect = redirectTo;
        return true;
      });

      final launched = await authService.signInWithGoogle();
      expect(launched, isTrue);
      expect(capturedRedirect, AuthService.mobileAuthRedirectUrl);

      authService.setGoogleOAuthLauncherForTesting((c, redirectTo) async => false);
      await expectLater(
        authService.signInWithGoogle(),
        throwsA(
          predicate((e) =>
              e is AuthException && e.message.contains('cancelled')),
        ),
      );

      authService.setGoogleOAuthLauncherForTesting(null);
      authService.setSupabaseClientForTesting(null);
      await client.dispose();
    });

    test('restoreSessionOnStartup refreshes expired token and clears invalid refresh tokens', () async {
      final now = DateTime.now().toUtc();
      final nowSeconds = now.millisecondsSinceEpoch ~/ 1000;
      final expiredToken = tokenWithExp(nowSeconds - 120);
      final freshToken = tokenWithExp(nowSeconds + 3600);
      var refreshCount = 0;
      var failRefresh = false;

      final mockClient = MockClient((request) async {
        final grantType = request.url.queryParameters['grant_type'];
        if (request.url.path.endsWith('/token') && grantType == 'password') {
          return http.Response(
            jsonEncode({
              'access_token': expiredToken,
              'refresh_token': 'startup-refresh-token',
              'token_type': 'bearer',
              'expires_in': 0,
              'expires_at': nowSeconds - 120,
              'user': {
                'id': 'startup-citizen-1',
                'aud': 'authenticated',
                'created_at': now.toIso8601String(),
                'email': 'startup@example.com',
                'app_metadata': {'role': 'citizen'},
                'user_metadata': {'full_name': 'Startup Citizen'},
              },
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }
        if (request.url.path.endsWith('/token') && grantType == 'refresh_token') {
          refreshCount++;
          if (failRefresh) {
            return http.Response(
              jsonEncode({'error': 'invalid_grant', 'error_description': 'Invalid Refresh Token'}),
              400,
              headers: {'Content-Type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({
              'access_token': freshToken,
              'refresh_token': 'startup-refresh-rotated',
              'token_type': 'bearer',
              'expires_in': 3600,
              'expires_at': nowSeconds + 3600,
              'user': {
                'id': 'startup-citizen-1',
                'aud': 'authenticated',
                'created_at': now.toIso8601String(),
                'email': 'startup@example.com',
                'app_metadata': {'role': 'citizen'},
                'user_metadata': {'full_name': 'Startup Citizen'},
              },
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }
        if (request.url.path.endsWith('/logout')) {
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final client = supabase.SupabaseClient(
        'https://mock.supabase.co',
        'mock-publishable-key',
        authOptions: supabase.AuthClientOptions(
          autoRefreshToken: false,
          pkceAsyncStorage: _InMemoryGotrueAsyncStorage(),
        ),
        httpClient: mockClient,
      );
      authService.setSupabaseClientForTesting(client);

      await authService.loginWithCredentials(
        email: 'startup@example.com',
        password: 'StrongPassword123!',
      );
      expect(authService.currentSession?.isTokenExpired, isTrue);

      // 1. Cold-start restoration with valid refresh token refreshes once
      await authService.restoreSessionOnStartup();
      expect(refreshCount, 1);
      expect(authService.currentToken, freshToken);
      expect(authService.currentSession?.isTokenExpired, isFalse);

      // 2. Subsequent call with non-expired token avoids duplicate refresh
      await authService.restoreSessionOnStartup();
      expect(refreshCount, 1);

      // 3. Invalid refresh token clears expired session safely
      failRefresh = true;
      await authService.loginWithCredentials(
        email: 'startup@example.com',
        password: 'StrongPassword123!',
      );
      await authService.restoreSessionOnStartup();
      expect(authService.isLoggedIn, isFalse);
      expect(authService.currentSession, isNull);

      authService.setSupabaseClientForTesting(null);
      await client.dispose();
    });
  });
}
