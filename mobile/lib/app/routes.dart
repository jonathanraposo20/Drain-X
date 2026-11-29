import 'package:flutter/material.dart';
import '../core/auth/auth_service.dart';
import '../models/user_session.dart';
import '../features/auth/unauthorized_screen.dart';

class AppRoutes {
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static const String welcome = '/';
  static const String citizenLogin = '/citizen/login';
  static const String citizenRegister = '/citizen/register';
  static const String forgotPassword = '/auth/forgot-password';
  static const String municipalLogin = '/municipal/login';
  static const String workerLogin = '/worker/login';
  static const String citizenDashboard = '/citizen/dashboard';
  static const String citizenReport = '/citizen/report';
  static const String citizenAlerts = '/citizen/alerts';
  static const String municipalDashboard = '/municipal/dashboard';
  static const String municipalAlerts = '/municipal/alerts';
  static const String municipalDuplicates = '/municipal/duplicates';
  static const String municipalGisMap = '/municipal/gis';
  static const String workerDashboard = '/worker/dashboard';
  static const String unauthorized = '/unauthorized';

  /// Wraps a destination widget in a role guard.
  /// If unauthenticated, token is expired, or possessing an invalid role,
  /// invalidates stale session and routes to UnauthorizedScreen.
  static Widget guarded({
    required UserRole requiredRole,
    required Widget Function(UserSession session) builder,
  }) {
    final authService = AuthService();
    final session = authService.currentSession;
    if (session == null || (session.isAuthenticated && session.isTokenExpired) || !session.canAccess(requiredRole)) {
      if (session != null && session.isAuthenticated && session.isTokenExpired) {
        authService.handleUnauthorized(redirect: false);
      }
      return UnauthorizedScreen(
        requiredRole: requiredRole,
        userRole: session?.role,
      );
    }
    return builder(session);
  }

  /// Prevents already-authenticated users from unnecessarily entering
  /// registration-only flows by routing them to their role's dashboard.
  static Widget guestOnly({
    required WidgetBuilder builder,
    required Widget Function(UserSession session) authenticatedBuilder,
  }) {
    final session = AuthService().currentSession;
    if (session != null && session.isAuthenticated && !session.isTokenExpired) {
      return authenticatedBuilder(session);
    }
    return Builder(builder: builder);
  }
}
