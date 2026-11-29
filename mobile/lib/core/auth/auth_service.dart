
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../app/routes.dart';
import '../../models/user_session.dart';
import '../config/api_config.dart';

class AuthException implements Exception {
  final String message;
  final int? statusCode;

  AuthException(this.message, {this.statusCode});

  @override
  String toString() => 'AuthException: $message';
}

class CitizenRegistrationResult {
  final bool requiresEmailVerification;
  final String email;
  final UserSession? session;

  const CitizenRegistrationResult({
    required this.requiresEmailVerification,
    required this.email,
    this.session,
  });
}

class AuthService with ChangeNotifier {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  AuthService._internal();

  static const String mobileAuthRedirectUrl =
      'com.example.drainxmobile://login-callback';

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  UserSession? _currentSession;
  supabase.SupabaseClient? _supabaseClient;
  StreamSubscription<supabase.AuthState>? _authStateSubscription;
  Future<void>? _initializationFuture;
  Future<void>? _refreshInFlight;
  String? _initializationError;
  String? _pendingVerificationEmail;
  String? _lastAuthStreamError;
  Future<bool> Function(supabase.SupabaseClient client, String? redirectTo)?
      _googleOAuthLauncherForTesting;

  Future<void> initialize() =>
      _initializationFuture ??= _initializeSupabase();

  String? get _authRedirectUrl => kIsWeb ? null : mobileAuthRedirectUrl;

  Future<void> _initializeSupabase() async {
    final url = ApiConfig.supabaseUrl;
    final key = ApiConfig.supabaseAnonKey;

    if (url == null || url.isEmpty || key == null || key.isEmpty) {
      return;
    }

    try {
      await supabase.Supabase.initialize(
        url: url,
        publishableKey: key,
        authOptions: const supabase.FlutterAuthClientOptions(
          autoRefreshToken: true,
          persistSession: true,
        ),
      );

      _attachSupabaseClient(supabase.Supabase.instance.client);
      await restoreSessionOnStartup();
      _initializationError = null;
    } catch (error, stackTrace) {
      _initializationError = error.toString();
      _initializationFuture = null;
      debugPrint('DRAIN-X Supabase initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  /// Validates or refreshes any persisted Supabase session during startup
  /// before guarded routes evaluate token expiry.
  Future<void> restoreSessionOnStartup() async {
    final client = _supabaseClient;
    if (client == null) return;

    final sdkSession = client.auth.currentSession;
    if (sdkSession == null) return;

    if (!sdkSession.isExpired) {
      if (_currentSession?.token != sdkSession.accessToken ||
          _currentSession?.refreshToken != sdkSession.refreshToken) {
        _applySupabaseSession(sdkSession);
      }
      return;
    }

    try {
      await ensureValidSession();
    } catch (_) {
      // Invalid or expired refresh tokens are already cleared by ensureValidSession.
    }
  }

  void _attachSupabaseClient(supabase.SupabaseClient client) {
    _supabaseClient = client;
    _applySupabaseSession(client.auth.currentSession);

    unawaited(_authStateSubscription?.cancel() ?? Future<void>.value());

    _authStateSubscription = client.auth.onAuthStateChange.listen(
          (state) {
        if (state.session != null) {
          _lastAuthStreamError = null;
          _applySupabaseSession(state.session);
        } else if (state.event == supabase.AuthChangeEvent.signedOut &&
            _currentSession?.isAuthenticated == true) {
          _currentSession = null;
          notifyListeners();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _lastAuthStreamError = error is supabase.AuthException
            ? _mapSupabaseAuthError(error)
            : 'Authentication callback failed. Please try again.';
        debugPrint('DRAIN-X Supabase auth-state stream error: $error');
        notifyListeners();
      },
    );
  }

  void _applySupabaseSession(supabase.Session? session) {
    if (session == null) return;

    final user = session.user;
    final appMetadata = user.appMetadata;
    final userMetadata = user.userMetadata ?? const <String, dynamic>{};
    final email = user.email;

    final displayName = userMetadata['full_name'] as String? ??
        userMetadata['name'] as String? ??
        (email == null || email.isEmpty
            ? 'DRAIN-X User'
            : email.split('@').first);

    final expiresAt = session.expiresAt;

    _pendingVerificationEmail = null;
    _lastAuthStreamError = null;
    _currentSession = UserSession(
      userId: user.id,
      name: displayName,
      email: email,
      role: UserRole.fromString(appMetadata['role'] as String? ?? 'citizen'),
      authType: AuthType.authenticated,
      token: session.accessToken,
      refreshToken: session.refreshToken,
      expiresAt: expiresAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
        expiresAt * 1000,
        isUtc: true,
      ),
      assignedTeam: appMetadata['assigned_team'] as String? ??
          appMetadata['team'] as String?,
    );

    notifyListeners();
  }

  @visibleForTesting
  void setSupabaseClientForTesting(supabase.SupabaseClient? client) {
    unawaited(_authStateSubscription?.cancel() ?? Future<void>.value());
    _authStateSubscription = null;
    _supabaseClient = client;
    if (client != null) _attachSupabaseClient(client);
  }

  @visibleForTesting
  void setSessionForTesting(UserSession? session) =>
      _currentSession = session;

  @visibleForTesting
  void updateSessionForTesting(UserSession? session) {
    _currentSession = session;
    notifyListeners();
  }

  @visibleForTesting
  void setGoogleOAuthLauncherForTesting(
    Future<bool> Function(supabase.SupabaseClient client, String? redirectTo)?
        launcher,
  ) {
    _googleOAuthLauncherForTesting = launcher;
  }

  UserSession? get currentSession => _currentSession;
  bool get isLoggedIn => _currentSession != null;
  UserRole? get currentRole => _currentSession?.role;
  bool get isDemo => _currentSession?.isDemo ?? true;
  String? get pendingVerificationEmail => _pendingVerificationEmail;
  bool get isVerificationPending => _pendingVerificationEmail != null;
  String? get lastAuthStreamError => _lastAuthStreamError;

  void clearPendingVerification() {
    if (_pendingVerificationEmail == null) return;
    _pendingVerificationEmail = null;
    notifyListeners();
  }

  String? get currentToken {
    if (_currentSession == null || _currentSession!.isDemo) return null;

    return _supabaseClient?.auth.currentSession?.accessToken ??
        _currentSession?.token;
  }

  bool get hasActiveSupabaseSession =>
      _supabaseClient?.auth.currentSession != null;

  Future<void> ensureValidSession() async {
    final current = _currentSession;
    if (current == null || current.isDemo) return;

    final client = _supabaseClient;

    if (client == null) {
      if (current.isTokenExpired) {
        throw AuthException(
          'Authentication token has expired.',
          statusCode: 401,
        );
      }
      return;
    }

    final sdkSession = client.auth.currentSession;

    if (sdkSession == null) {
      handleUnauthorized(redirect: false);
      throw AuthException(
        'Supabase session is no longer available.',
        statusCode: 401,
      );
    }

    if (!sdkSession.isExpired) {
      if (_currentSession?.token != sdkSession.accessToken ||
          _currentSession?.refreshToken != sdkSession.refreshToken) {
        _applySupabaseSession(sdkSession);
      }
      return;
    }

    await (_refreshInFlight ??= _performSessionRefresh(client).whenComplete(() {
      _refreshInFlight = null;
    }));
  }

  Future<void> _performSessionRefresh(supabase.SupabaseClient client) async {
    try {
      final refreshed = await client.auth.refreshSession();
      final validSession = refreshed.session ?? client.auth.currentSession;

      if (validSession == null || validSession.isExpired) {
        handleUnauthorized(redirect: false);
        throw AuthException(
          'Supabase session could not be refreshed.',
          statusCode: 401,
        );
      }

      _applySupabaseSession(validSession);
    } catch (error) {
      if (error is AuthException) rethrow;

      if (client.auth.currentSession == null) {
        handleUnauthorized(redirect: false);
        throw AuthException(
          'Supabase session expired. Please sign in again.',
          statusCode: 401,
        );
      }

      throw AuthException(
        'Unable to refresh the Supabase session: $error',
        statusCode: 0,
      );
    }
  }

  /// Attempts a single coalesced Supabase token refresh after an unexpected 401.
  /// Returns true only if a fresh, non-expired access token is available.
  Future<bool> tryRefreshSession() async {
    final current = _currentSession;
    final client = _supabaseClient;
    if (current == null || current.isDemo || client == null) {
      return false;
    }

    try {
      await (_refreshInFlight ??= _performSessionRefresh(client).whenComplete(() {
        _refreshInFlight = null;
      }));
      final updated = _currentSession;
      return updated != null && updated.isAuthenticated && !updated.isTokenExpired;
    } catch (_) {
      return false;
    }
  }

  UserSession loginDemo({
    required UserRole role,
    required String displayName,
    String? email,
    String? assignedTeam,
  }) {
    if (_supabaseClient?.auth.currentSession != null) {
      unawaited(_signOutSupabaseLocally());
    }

    final prefix = role == UserRole.citizen
        ? 'DEMO-CITIZEN'
        : (role == UserRole.municipality ? 'DEMO-MUNI' : 'DEMO-WORKER');

    final suffix = DateTime.now().millisecondsSinceEpoch % 10000;

    _currentSession = UserSession(
      userId: '$prefix-$suffix',
      name: displayName,
      email: email ??
          '${displayName.toLowerCase().replaceAll(' ', '.')}@drainx-demo.local',
      role: role,
      authType: AuthType.demo,
      token: null,
      assignedTeam: assignedTeam,
    );

    notifyListeners();
    return _currentSession!;
  }

  Future<supabase.SupabaseClient> _requireConfiguredClient() async {
    var client = _supabaseClient;

    if (client == null) {
      await initialize();
      client = _supabaseClient;
    }

    if (client == null) {
      final reason = _initializationError == null
          ? 'Set SUPABASE_URL and SUPABASE_ANON_KEY in ApiConfig or use Demo Mode.'
          : 'Supabase could not initialize: $_initializationError';

      throw AuthException(
        'Production Supabase Auth is not configured. $reason',
      );
    }

    return client;
  }

  String _validateEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty || !_emailPattern.hasMatch(trimmed)) {
      throw AuthException('Enter a valid email address.');
    }
    return trimmed;
  }

  String _mapSupabaseAuthError(
    supabase.AuthException error, {
    bool hideAccountExistence = false,
  }) {
    final msg = error.message.toLowerCase();
    final code = (error.code ?? '').toLowerCase();

    if (msg.contains('cancel')) {
      return 'Google sign-in was cancelled.';
    }
    if (!hideAccountExistence &&
        (msg.contains('already registered') ||
            msg.contains('already exists') ||
            code == 'user_already_exists' ||
            code == 'email_exists')) {
      return 'An account with this email already exists. Please sign in or reset your password.';
    }
    if (msg.contains('expired') ||
        msg.contains('invalid') && msg.contains('token') ||
        code == 'otp_expired') {
      return 'This verification link is invalid or has expired. Please request a new one.';
    }
    if (msg.contains('rate limit') ||
        code == 'over_email_send_rate_limit' ||
        error.statusCode == '429') {
      return 'Too many requests. Please wait a moment before trying again.';
    }
    if (msg.contains('weak password') || code == 'weak_password') {
      return 'Password does not meet security requirements. Use at least 8 characters.';
    }
    if (hideAccountExistence &&
        (msg.contains('not found') || code == 'user_not_found')) {
      return 'If an account exists for that email, a reset link has been sent.';
    }
    return error.message;
  }

  Future<UserSession> loginWithCredentials({
    required String email,
    required String password,
  }) async {
    final client = await _requireConfiguredClient();

    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final session = response.session ?? client.auth.currentSession;

      if (session == null) {
        throw AuthException(
          'Supabase sign-in completed without an active session.',
        );
      }

      _applySupabaseSession(session);
      return _currentSession!;
    } on supabase.AuthException catch (error) {
      throw AuthException(_mapSupabaseAuthError(error));
    } on AuthException {
      rethrow;
    } catch (error) {
      throw AuthException(
        'Network error connecting to authentication service: $error',
      );
    }
  }

  /// Registers a new citizen account via Supabase Auth.
  /// Never supplies role or app_metadata from the client; server assigns citizen role.
  Future<CitizenRegistrationResult> registerCitizen({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.length < 2) {
      throw AuthException('Enter your full name (at least 2 characters).');
    }
    final trimmedEmail = _validateEmail(email);
    if (password.length < 8) {
      throw AuthException('Password must be at least 8 characters long.');
    }

    final client = await _requireConfiguredClient();

    try {
      final response = await client.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: <String, dynamic>{'full_name': trimmedName},
        emailRedirectTo: _authRedirectUrl,
      );

      final session = response.session ?? client.auth.currentSession;
      if (session != null) {
        _applySupabaseSession(session);
        return CitizenRegistrationResult(
          requiresEmailVerification: false,
          email: trimmedEmail,
          session: _currentSession,
        );
      }

      final user = response.user;
      if (user != null) {
        // Supabase returns a user with empty identities on obfuscated duplicate signup
        // when email confirmation is enabled.
        if (user.identities != null && user.identities!.isEmpty) {
          throw AuthException(
            'An account with this email already exists. Please sign in or reset your password.',
          );
        }
        _pendingVerificationEmail = trimmedEmail;
        notifyListeners();
        return CitizenRegistrationResult(
          requiresEmailVerification: true,
          email: trimmedEmail,
        );
      }

      throw AuthException('Registration did not complete. Please try again.');
    } on supabase.AuthException catch (error) {
      throw AuthException(_mapSupabaseAuthError(error));
    } on AuthException {
      rethrow;
    } catch (error) {
      throw AuthException(
        'Network error connecting to registration service: $error',
      );
    }
  }

  Future<void> resendSignupVerification({required String email}) async {
    final trimmedEmail = _validateEmail(email);
    final client = await _requireConfiguredClient();

    try {
      await client.auth.resend(
        type: supabase.OtpType.signup,
        email: trimmedEmail,
        emailRedirectTo: _authRedirectUrl,
      );
      _pendingVerificationEmail = trimmedEmail;
      notifyListeners();
    } on supabase.AuthException catch (error) {
      throw AuthException(_mapSupabaseAuthError(error));
    } on AuthException {
      rethrow;
    } catch (error) {
      throw AuthException(
        'Unable to resend verification email: $error',
      );
    }
  }

  /// Sends a password reset email without disclosing whether the address is registered.
  Future<void> resetPasswordForEmail({required String email}) async {
    final trimmedEmail = _validateEmail(email);
    final client = await _requireConfiguredClient();

    try {
      await client.auth.resetPasswordForEmail(
        trimmedEmail,
        redirectTo: _authRedirectUrl,
      );
    } on supabase.AuthException catch (error) {
      final mapped = _mapSupabaseAuthError(
        error,
        hideAccountExistence: true,
      );
      final code = (error.code ?? '').toLowerCase();
      final msg = error.message.toLowerCase();
      if (code == 'user_not_found' || msg.contains('not found')) {
        return;
      }
      throw AuthException(mapped);
    } on AuthException {
      rethrow;
    } catch (error) {
      throw AuthException(
        'Network error requesting password reset: $error',
      );
    }
  }

  /// Initiates Google Sign-In via Supabase browser PKCE OAuth.
  /// Returns true when OAuth flow is launched or already yielded a session;
  /// throws AuthException if cancelled or failed.
  Future<bool> signInWithGoogle() async {
    final client = await _requireConfiguredClient();
    final redirectTo = _authRedirectUrl;

    try {
      final launched = _googleOAuthLauncherForTesting != null
          ? await _googleOAuthLauncherForTesting!(client, redirectTo)
          : await client.auth.signInWithOAuth(
              supabase.OAuthProvider.google,
              redirectTo: redirectTo,
              authScreenLaunchMode: supabase.LaunchMode.externalApplication,
            );

      if (!launched) {
        throw AuthException('Google sign-in was cancelled.');
      }

      final session = client.auth.currentSession;
      if (session != null) {
        _applySupabaseSession(session);
      }

      return true;
    } on supabase.AuthException catch (error) {
      throw AuthException(_mapSupabaseAuthError(error));
    } on AuthException {
      rethrow;
    } catch (error) {
      throw AuthException(
        'Google sign-in failed: $error',
      );
    }
  }

  Future<void> _signOutSupabaseLocally() async {
    final client = _supabaseClient;
    if (client == null) return;

    try {
      await client.auth.signOut(scope: supabase.SignOutScope.local);
    } catch (error) {
      debugPrint('DRAIN-X Supabase sign-out failed: $error');
    }
  }

  void logout() {
    final shouldSignOut =
        _supabaseClient?.auth.currentSession != null ||
            _currentSession?.isAuthenticated == true;

    _pendingVerificationEmail = null;
    _lastAuthStreamError = null;
    _currentSession = null;
    notifyListeners();

    if (shouldSignOut) unawaited(_signOutSupabaseLocally());
  }

  void handleUnauthorized({bool redirect = true}) {
    logout();

    if (redirect) {
      try {
        AppRoutes.navigatorKey.currentState?.pushNamedAndRemoveUntil(
          AppRoutes.welcome,
              (route) => false,
        );
      } catch (_) {
        // Safe no-op when executing in unit tests without a Navigator.
      }
    }
  }

  bool checkAccess(UserRole requiredRole) {
    if (_currentSession == null) return false;
    return _currentSession!.canAccess(requiredRole);
  }
}
