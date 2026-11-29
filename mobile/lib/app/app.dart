import 'package:flutter/material.dart';
import '../core/localization/kok_material_localizations.dart';
import '../core/localization/locale_controller.dart';
import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../features/auth/welcome_screen.dart';
import '../features/auth/citizen_login_screen.dart';
import '../features/auth/citizen_register_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/municipal_login_screen.dart';
import '../features/auth/worker_login_screen.dart';
import '../features/auth/unauthorized_screen.dart';
import '../features/citizen/citizen_alerts_screen.dart';
import '../features/citizen/citizen_dashboard_screen.dart';
import '../features/municipal/municipal_alerts_screen.dart';
import '../features/municipal/municipal_dashboard_screen.dart';
import '../features/municipal/municipal_duplicate_queue_screen.dart';
import '../features/municipal/municipal_gis_map_screen.dart';
import '../features/worker/worker_dashboard_screen.dart';
import '../models/user_session.dart';
import 'routes.dart';

class DrainXMobileApp extends StatelessWidget {
  final LocaleController? localeController;

  const DrainXMobileApp({super.key, this.localeController});

  @override
  Widget build(BuildContext context) {
    final controller = localeController ?? LocaleController();
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: AppRoutes.navigatorKey,
          title: 'DRAIN-X Mobile',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          locale: controller.locale,
          supportedLocales: LocaleController.supportedLocales,
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            KokMaterialLocalizationsDelegate(),
            KokCupertinoLocalizationsDelegate(),
            KokWidgetsLocalizationsDelegate(),
          ],
          initialRoute: AppRoutes.welcome,
      routes: {
        AppRoutes.welcome: (_) => const WelcomeScreen(),
        AppRoutes.citizenLogin: (_) => const CitizenLoginScreen(),
        AppRoutes.citizenRegister: (_) => AppRoutes.guestOnly(
              builder: (_) => const CitizenRegisterScreen(),
              authenticatedBuilder: (session) => switch (session.role) {
                UserRole.citizen =>
                  CitizenDashboardScreen(reporterName: session.name),
                UserRole.municipality =>
                  MunicipalDashboardScreen(officerName: session.name),
                UserRole.fieldWorker => WorkerDashboardScreen(
                    workerName: session.name,
                    assignedTeam: session.assignedTeam ?? '',
                  ),
              },
            ),
        AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
        AppRoutes.municipalLogin: (_) => const MunicipalLoginScreen(),
        AppRoutes.workerLogin: (_) => const WorkerLoginScreen(),
        AppRoutes.unauthorized: (_) => const UnauthorizedScreen(),
        AppRoutes.citizenDashboard: (_) => AppRoutes.guarded(
              requiredRole: UserRole.citizen,
              builder: (session) => CitizenDashboardScreen(reporterName: session.name),
            ),
        AppRoutes.citizenAlerts: (_) => AppRoutes.guarded(
              requiredRole: UserRole.citizen,
              builder: (_) => const CitizenAlertsScreen(),
            ),
        AppRoutes.municipalDashboard: (_) => AppRoutes.guarded(
              requiredRole: UserRole.municipality,
              builder: (session) => MunicipalDashboardScreen(officerName: session.name),
            ),
        AppRoutes.municipalAlerts: (_) => AppRoutes.guarded(
              requiredRole: UserRole.municipality,
              builder: (_) => const MunicipalAlertsScreen(),
            ),
        AppRoutes.municipalDuplicates: (_) => AppRoutes.guarded(
              requiredRole: UserRole.municipality,
              builder: (_) => const MunicipalDuplicateQueueScreen(),
            ),
        AppRoutes.municipalGisMap: (_) => AppRoutes.guarded(
              requiredRole: UserRole.municipality,
              builder: (session) => MunicipalGisMapScreen(officerName: session.name),
            ),
        AppRoutes.workerDashboard: (_) => AppRoutes.guarded(
              requiredRole: UserRole.fieldWorker,
              builder: (session) => WorkerDashboardScreen(
                workerName: session.name,
                assignedTeam: session.assignedTeam ?? '',
              ),
            ),
      },
        );
      },
    );
  }
}
