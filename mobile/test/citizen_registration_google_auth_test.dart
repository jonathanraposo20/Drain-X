import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import 'package:drainx_mobile/app/app.dart';
import 'package:drainx_mobile/app/routes.dart';
import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/config/api_config.dart';
import 'package:drainx_mobile/features/auth/citizen_register_screen.dart';
import 'package:drainx_mobile/features/auth/forgot_password_screen.dart';
import 'package:drainx_mobile/features/auth/municipal_login_screen.dart';
import 'package:drainx_mobile/features/auth/supabase_login_screen.dart';
import 'package:drainx_mobile/features/auth/unauthorized_screen.dart';
import 'package:drainx_mobile/features/auth/worker_login_screen.dart';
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

String _craftJwt({int offsetSeconds = 3600}) {
  final exp = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + offsetSeconds;
  final payload = base64Url
      .encode(utf8.encode(jsonEncode({'exp': exp})))
      .replaceAll('=', '');
  return 'eyJhbGciOiJub25lIn0.$payload.signature';
}

supabase.SupabaseClient _createMockSupabaseClient(MockClient mockClient) {
  return supabase.SupabaseClient(
    'https://mock.supabase.co',
    'mock-publishable-key',
    authOptions: supabase.AuthClientOptions(
      autoRefreshToken: false,
      pkceAsyncStorage: _InMemoryGotrueAsyncStorage(),
    ),
    httpClient: mockClient,
  );
}

void main() {
  late AuthService authService;

  setUp(() {
    authService = AuthService();
    authService.setGoogleOAuthLauncherForTesting(null);
    authService.setSupabaseClientForTesting(null);
    authService.logout();
  });

  tearDown(() {
    authService.setGoogleOAuthLauncherForTesting(null);
    authService.setSupabaseClientForTesting(null);
    authService.logout();
    ApiConfig.supabaseUrl = null;
    ApiConfig.supabaseAnonKey = null;
  });

  group('P2.2 Citizen Registration, Forgot Password & Google Auth UI', () {
    testWidgets('1-5: registration form renders and validates required, email, password length & match', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CitizenRegisterScreen(authService: authService),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Create Citizen Account'), findsAtLeastNWidgets(1));
      expect(find.widgetWithText(TextFormField, 'Full name'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Email address'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Confirm password'), findsOneWidget);

      // Required fields
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.tap(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.pumpAndSettle();

      expect(find.text('Enter your full name'), findsOneWidget);
      expect(find.text('Enter your email address'), findsOneWidget);
      expect(find.text('Enter a password'), findsOneWidget);
      expect(find.text('Confirm your password'), findsOneWidget);

      // Invalid email, short password, mismatch
      await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Maria Fernandes');
      await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'bad-email');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'short');
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm password'), 'different');

      await tester.tap(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.pumpAndSettle();

      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(find.text('Password must be at least 8 characters'), findsOneWidget);
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('6: immediate-session registration navigates to citizen dashboard', (tester) async {
      final now = DateTime.now().toUtc();
      final exp = now.millisecondsSinceEpoch ~/ 1000 + 3600;
      final accessToken = _craftJwt();

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/signup')) {
          return http.Response(
            jsonEncode({
              'access_token': accessToken,
              'refresh_token': 'reg-refresh',
              'token_type': 'bearer',
              'expires_in': 3600,
              'expires_at': exp,
              'user': {
                'id': 'citizen-ui-1',
                'aud': 'authenticated',
                'created_at': now.toIso8601String(),
                'email': 'maria@example.com',
                'app_metadata': <String, dynamic>{},
                'user_metadata': {'full_name': 'Maria Fernandes'},
              },
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final client = _createMockSupabaseClient(mockClient);
      authService.setSupabaseClientForTesting(client);

      await tester.pumpWidget(
        MaterialApp(
          routes: {
            AppRoutes.citizenDashboard: (_) => const Scaffold(
                  body: Text('Citizen Dashboard Target'),
                ),
          },
          home: CitizenRegisterScreen(authService: authService),
        ),
      );

      await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Maria Fernandes');
      await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'maria@example.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'StrongPass123!');
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm password'), 'StrongPass123!');

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.tap(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Citizen Dashboard Target'), findsOneWidget);
      expect(authService.currentRole, UserRole.citizen);

      authService.setSupabaseClientForTesting(null);
      unawaited(client.dispose());
    });

    testWidgets('7-8: verification-pending state shows email and resend verification works', (tester) async {
      final now = DateTime.now().toUtc();
      var resendCalls = 0;

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/signup')) {
          return http.Response(
            jsonEncode({
              'id': 'citizen-pending-ui',
              'aud': 'authenticated',
              'created_at': now.toIso8601String(),
              'email': 'pending.ui@example.com',
              'app_metadata': <String, dynamic>{},
              'user_metadata': {'full_name': 'Pending User'},
              'identities': [
                {
                  'id': 'id-1',
                  'user_id': 'citizen-pending-ui',
                  'identity_id': 'id-1',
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
        if (request.url.path.endsWith('/resend')) {
          resendCalls++;
          return http.Response('{}', 200,
              headers: {'Content-Type': 'application/json'});
        }
        return http.Response('Not Found', 404);
      });

      final client = _createMockSupabaseClient(mockClient);
      authService.setSupabaseClientForTesting(client);

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenRegisterScreen(authService: authService),
        ),
      );

      await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Pending User');
      await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'pending.ui@example.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'StrongPass123!');
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm password'), 'StrongPass123!');

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.tap(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Verify your email address'), findsOneWidget);
      expect(find.text('pending.ui@example.com'), findsOneWidget);

      // Advance past 60s cooldown so resend button is enabled
      await tester.pump(const Duration(seconds: 61));
      await tester.tap(find.text('Resend verification email'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(resendCalls, 1);
      expect(
        find.text('Verification email resend request accepted. Please check your inbox and spam folder.'),
        findsOneWidget,
      );

      authService.setSupabaseClientForTesting(null);
      unawaited(client.dispose());
    });

    testWidgets('9: duplicate registration submission is prevented while in flight', (tester) async {
      final completer = Completer<http.Response>();
      var signupCalls = 0;

      final mockClient = MockClient((request) {
        if (request.url.path.endsWith('/signup')) {
          signupCalls++;
          return completer.future;
        }
        return Future.value(http.Response('Not Found', 404));
      });

      final client = _createMockSupabaseClient(mockClient);
      authService.setSupabaseClientForTesting(client);

      await tester.pumpWidget(
        MaterialApp(
          home: CitizenRegisterScreen(authService: authService),
        ),
      );

      await tester.enterText(find.widgetWithText(TextFormField, 'Full name'), 'Maria Fernandes');
      await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'maria@example.com');
      await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'StrongPass123!');
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm password'), 'StrongPass123!');

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.tap(find.widgetWithText(FilledButton, 'Create Citizen Account'));
      await tester.pump();
      await tester.tap(find.text('Creating account…'));
      await tester.pump();

      expect(signupCalls, 1);

      completer.complete(
        http.Response(
          jsonEncode({'code': 422, 'error_code': 'user_already_exists', 'msg': 'User already registered'}),
          422,
          headers: {'Content-Type': 'application/json'},
        ),
      );
      await tester.pumpAndSettle();

      authService.setSupabaseClientForTesting(null);
      unawaited(client.dispose());
    });

    testWidgets('10-11: Google Sign-In invokes AuthService and cancellation does not show error', (tester) async {
      final client = _createMockSupabaseClient(
        MockClient((_) async => http.Response('{}', 200)),
      );
      authService.setSupabaseClientForTesting(client);

      var oauthCalls = 0;
      authService.setGoogleOAuthLauncherForTesting((_, __) async {
        oauthCalls++;
        return true;
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SupabaseLoginScreen(authService: authService),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Continue with Google'));
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(oauthCalls, 1);
      expect(
        find.text('Complete Google sign-in in your browser to return to DRAIN-X.'),
        findsOneWidget,
      );

      // Cancellation should show neutral status message, not error text
      authService.setGoogleOAuthLauncherForTesting((_, __) async => false);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(find.text('Google sign-in was cancelled.'), findsOneWidget);

      authService.setSupabaseClientForTesting(null);
      unawaited(client.dispose());
    });

    testWidgets('12: ForgotPasswordScreen displays generic non-enumerating success message', (tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/recover')) {
          return http.Response('{}', 200,
              headers: {'Content-Type': 'application/json'});
        }
        return http.Response('Not Found', 404);
      });

      final client = _createMockSupabaseClient(mockClient);
      authService.setSupabaseClientForTesting(client);

      await tester.pumpWidget(
        MaterialApp(
          home: ForgotPasswordScreen(authService: authService),
        ),
      );

      await tester.enterText(find.widgetWithText(TextFormField, 'Email address'), 'anyone@example.com');
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(
        find.text('If an account exists for that email address, a password reset link has been requested. Please check your inbox.'),
        findsOneWidget,
      );

      authService.setSupabaseClientForTesting(null);
      unawaited(client.dispose());
    });

    testWidgets('13-14: municipality/worker portals and role-based route guards remain intact', (tester) async {
      // Municipal & Worker login portals still render
      await tester.pumpWidget(const MaterialApp(home: MunicipalLoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Municipal Demo Login'), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(home: WorkerLoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Field Worker Demo Login'), findsOneWidget);

      // Role guard blocks citizen from municipal dashboard
      authService.loginDemo(role: UserRole.citizen, displayName: 'Citizen Test');
      await tester.pumpWidget(const DrainXMobileApp());
      await tester.pumpAndSettle();

      AppRoutes.navigatorKey.currentState?.pushNamed(AppRoutes.municipalDashboard);
      await tester.pumpAndSettle();

      expect(find.byType(UnauthorizedScreen), findsOneWidget);
    });
  });
}
