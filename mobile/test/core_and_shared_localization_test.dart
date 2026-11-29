import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/localization/domain_l10n.dart';
import 'package:drainx_mobile/core/localization/kok_material_localizations.dart';
import 'package:drainx_mobile/core/localization/locale_controller.dart';
import 'package:drainx_mobile/core/services/location_service.dart';
import 'package:drainx_mobile/core/storage/worker_offline_models.dart';
import 'package:drainx_mobile/core/utils/validators.dart';
import 'package:drainx_mobile/features/auth/citizen_register_screen.dart';
import 'package:drainx_mobile/features/auth/forgot_password_screen.dart';
import 'package:drainx_mobile/features/auth/supabase_login_screen.dart';
import 'package:drainx_mobile/features/auth/unauthorized_screen.dart';
import 'package:drainx_mobile/features/auth/welcome_screen.dart';
import 'package:drainx_mobile/l10n/app_localizations.dart';
import 'package:drainx_mobile/l10n/app_localizations_en.dart';
import 'package:drainx_mobile/l10n/app_localizations_hi.dart';
import 'package:drainx_mobile/l10n/app_localizations_kok.dart';
import 'package:drainx_mobile/l10n/app_localizations_mr.dart';
import 'package:drainx_mobile/models/alert_item.dart';
import 'package:drainx_mobile/models/incident.dart';
import 'package:drainx_mobile/models/user_session.dart';
import 'package:drainx_mobile/widgets/alert_card.dart';
import 'package:drainx_mobile/widgets/drainx_map_widget.dart';
import 'package:drainx_mobile/widgets/incident_card.dart';
import 'package:drainx_mobile/widgets/severity_badge.dart';
import 'package:drainx_mobile/widgets/status_badge.dart';

Widget _wrapWithLocale(Locale locale, Widget child) {
  return MaterialApp(
    locale: locale,
    supportedLocales: LocaleController.supportedLocales,
    localizationsDelegates: const [
      ...AppLocalizations.localizationsDelegates,
      KokMaterialLocalizationsDelegate(),
      KokCupertinoLocalizationsDelegate(),
      KokWidgetsLocalizationsDelegate(),
    ],
    home: Scaffold(body: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('hi');
    await initializeDateFormatting('mr');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthService().logout();
    LocaleController().resetForTesting();
  });

  group('P3.1.3 DomainL10n, Contracts & ARB Completeness', () {
    test('untranslated_messages.txt has zero missing translations', () {
      final file = File('lib/l10n/untranslated_messages.txt');
      expect(file.existsSync(), isTrue);
      expect(file.readAsStringSync().trim(), '{}');
    });

    test('DomainL10n maps statuses, severities, categories, and sync states in all 4 locales', () {
      final locales = <String, AppLocalizations>{
        'en': AppLocalizationsEn(),
        'kok': AppLocalizationsKok(),
        'hi': AppLocalizationsHi(),
        'mr': AppLocalizationsMr(),
      };

      for (final entry in locales.entries) {
        final l10n = entry.value;
        expect(DomainL10n.incidentStatusLabel('INVESTIGATING', l10n), l10n.statusInvestigating);
        expect(DomainL10n.severityLabel('CRITICAL', l10n), l10n.severityCritical);
        expect(DomainL10n.incidentCategoryLabel('DRAIN_BLOCKAGE', l10n), l10n.categoryDrainBlockage);
        expect(DomainL10n.offlineSyncStatusLabel(OfflineSyncStatus.authRequired, l10n), l10n.syncStatusAuthRequired);
        expect(DomainL10n.roleDisplayName(UserRole.citizen, l10n), l10n.roleCitizen);
      }

      // Underlying API enum values and serialization remain unchanged
      expect(IncidentConstants.statuses, [
        'REPORTED',
        'VERIFIED',
        'ASSIGNED',
        'INVESTIGATING',
        'RESOLVED',
        'REJECTED',
      ]);
      expect(IncidentConstants.categories.first, 'DRAIN_BLOCKAGE');
      final inc = Incident(
        id: 'INC-1',
        category: 'DRAIN_BLOCKAGE',
        description: 'Blocked drain',
        latitude: 15.49,
        longitude: 73.82,
        severity: 'CRITICAL',
        status: 'INVESTIGATING',
        source: 'CITIZEN',
        createdAt: DateTime.utc(2026, 11, 27, 8),
        updatedAt: DateTime.utc(2026, 11, 27, 9),
      );
      final json = inc.toJson();
      expect(json['status'], 'INVESTIGATING');
      expect(json['severity'], 'CRITICAL');
      expect(json['category'], 'DRAIN_BLOCKAGE');
    });

    test('resolveDateFormatLocale falls back safely for Konkani and English', () {
      expect(DomainL10n.resolveDateFormatLocale(const Locale('en')), isNull);
      expect(DomainL10n.resolveDateFormatLocale(const Locale('hi')), 'hi');
      expect(DomainL10n.resolveDateFormatLocale(const Locale('mr')), 'mr');
      expect(DomainL10n.resolveDateFormatLocale(const Locale('kok')), isNull);
      expect(DomainL10n.resolveDateFormatLocale(null), isNull);
    });
  });

  group('P3.1.3 Validators & Location Error Mapping', () {
    test('Validators produce localized messages for all 4 locales', () {
      final hi = AppLocalizationsHi();
      final mr = AppLocalizationsMr();
      final kok = AppLocalizationsKok();

      expect(Validators.validateDescription('', l10n: hi), hi.validatorDescriptionRequired);
      expect(Validators.validateLatitude('abc', l10n: mr), mr.validatorInvalidNumber);
      expect(Validators.validateLongitude('999', l10n: kok), kok.validatorLongitudeRange);
    });

    test('LocationResult.localizedErrorMessage maps error codes cleanly', () {
      const disabled = LocationResult.failure(
        errorCode: LocationErrorCode.gpsDisabled,
        errorMessage: 'fallback',
        isServiceDisabled: true,
      );
      const unknown = LocationResult.failure(
        errorCode: LocationErrorCode.unknown,
        errorDetails: 'timeout-io',
        errorMessage: 'fallback',
      );

      expect(disabled.localizedErrorMessage(AppLocalizationsHi()), AppLocalizationsHi().locationGpsDisabled);
      expect(disabled.localizedErrorMessage(AppLocalizationsMr()), AppLocalizationsMr().locationGpsDisabled);
      expect(unknown.localizedErrorMessage(AppLocalizationsKok()), contains('timeout-io'));
    });
  });

  group('P3.1.3 Shared Widgets Localization', () {
    testWidgets('StatusBadge, SeverityBadge, IncidentCard, AlertCard, and DrainXMapWidget localize across locales', (tester) async {
      final incident = Incident(
        id: 'INC-101',
        category: 'FLOODING',
        description: 'Waterlogging near Panaji market',
        latitude: 15.4925,
        longitude: 73.8240,
        severity: 'HIGH',
        status: 'ASSIGNED',
        source: 'CITIZEN',
        createdAt: DateTime.utc(2026, 11, 27, 8),
        updatedAt: DateTime.utc(2026, 11, 27, 9),
      );
      final alert = AlertItem(
        alertId: 'ALT-1',
        sectionId: '',
        alertType: '',
        severity: AlertSeverityLevel.warning,
        rawSeverity: 'WARNING',
        message: 'High tide warning',
        timestamp: DateTime.utc(2026, 11, 27, 7),
        resolved: false,
      );

      for (final locale in LocaleController.supportedLocales) {
        final l10n = lookupAppLocalizations(locale);
        await tester.pumpWidget(
          _wrapWithLocale(
            locale,
            SingleChildScrollView(
              child: Column(
                children: [
                  const StatusBadge(status: 'INVESTIGATING'),
                  const SeverityBadge(severity: 'CRITICAL'),
                  IncidentCard(incident: incident, onTap: () {}),
                  AlertCard(alert: alert, onResolve: () {}),
                  DrainXMapWidget(key: ValueKey(locale.languageCode), height: 120),
                ],
              ),
            ),
          ),
        );

        expect(find.text(l10n.statusInvestigating), findsOneWidget);
        expect(find.text(l10n.severityCritical), findsOneWidget);
        expect(find.text(l10n.categoryFlooding), findsOneWidget);
        expect(find.text(l10n.sourceCitizen), findsOneWidget);
        expect(find.text(l10n.alertStatusActive), findsOneWidget);
        expect(find.text(l10n.alertUnknownSection), findsOneWidget);
        expect(find.text(l10n.alertSystemTitle), findsOneWidget);
        expect(find.text(l10n.alertResolve), findsOneWidget);
        expect(find.text(l10n.mapAttribution), findsOneWidget);
        expect(
          find.text(l10n.mapLoading).evaluate().isNotEmpty ||
              find.text(l10n.mapTilesUnavailable).evaluate().isNotEmpty,
          isTrue,
        );
      }
    });
  });

  group('P3.1.3 Authentication Screens Localization', () {
    testWidgets('WelcomeScreen renders localized portals in Hindi', (tester) async {
      final hi = AppLocalizationsHi();
      await tester.pumpWidget(_wrapWithLocale(const Locale('hi'), const WelcomeScreen()));
      await tester.pumpAndSettle();

      expect(find.text(hi.appName), findsOneWidget);
      expect(find.text(hi.portalCitizenTitle), findsOneWidget);
      expect(find.text(hi.portalMunicipalTitle), findsOneWidget);
      expect(find.text(hi.portalWorkerTitle), findsOneWidget);
    });

    testWidgets('SupabaseLoginScreen and ForgotPasswordScreen render localized labels and validation in Marathi', (tester) async {
      final mr = AppLocalizationsMr();
      await tester.pumpWidget(_wrapWithLocale(const Locale('mr'), const SupabaseLoginScreen()));
      await tester.pumpAndSettle();

      expect(find.text(mr.signInHeading), findsOneWidget);
      expect(find.text(mr.continueWithGoogle), findsOneWidget);
      await tester.tap(find.text(mr.signInButton));
      await tester.pumpAndSettle();
      expect(find.text(mr.validatorEmailInvalid), findsOneWidget);
      expect(find.text(mr.validatorPasswordRequired), findsOneWidget);

      await tester.pumpWidget(_wrapWithLocale(const Locale('mr'), const ForgotPasswordScreen()));
      await tester.pumpAndSettle();
      expect(find.text(mr.resetPasswordHeading), findsOneWidget);
      await tester.tap(find.text(mr.sendResetLink));
      await tester.pumpAndSettle();
      expect(find.text(mr.validatorEmailRequired), findsOneWidget);
    });

    testWidgets('CitizenRegisterScreen and UnauthorizedScreen render localized text in Konkani', (tester) async {
      final kok = AppLocalizationsKok();
      await tester.pumpWidget(_wrapWithLocale(const Locale('kok'), const CitizenRegisterScreen()));
      await tester.pumpAndSettle();
      expect(find.text(kok.registerAppBarTitle), findsOneWidget);
      expect(find.text(kok.fullNameLabel), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithLocale(
          const Locale('kok'),
          const UnauthorizedScreen(
            requiredRole: UserRole.municipality,
            userRole: UserRole.citizen,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(kok.accessDeniedTitle), findsOneWidget);
      expect(find.text(kok.roleMunicipality), findsOneWidget);
      expect(find.text(kok.roleCitizen), findsOneWidget);
    });
  });
}
