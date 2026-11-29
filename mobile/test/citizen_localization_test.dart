import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/localization/domain_l10n.dart';
import 'package:drainx_mobile/core/localization/kok_material_localizations.dart';
import 'package:drainx_mobile/core/localization/locale_controller.dart';
import 'package:drainx_mobile/core/network/api_client.dart';
import 'package:drainx_mobile/core/services/location_service.dart';
import 'package:drainx_mobile/core/services/media_service.dart';
import 'package:drainx_mobile/features/citizen/citizen_alerts_screen.dart';
import 'package:drainx_mobile/features/citizen/citizen_dashboard_screen.dart';
import 'package:drainx_mobile/features/citizen/citizen_report_detail_screen.dart';
import 'package:drainx_mobile/features/citizen/citizen_report_screen.dart';
import 'package:drainx_mobile/l10n/app_localizations.dart';
import 'package:drainx_mobile/models/user_session.dart';
import 'package:drainx_mobile/widgets/language_selector_button.dart';

const _jsonHeaders = {'content-type': 'application/json'};

Map<String, dynamic> _sampleIncidentJson({
  String id = 'INC-CIT-1',
  String description = 'User-entered description stays untranslated',
}) {
  return {
    'id': id,
    'category': 'DRAIN_BLOCKAGE',
    'description': description,
    'latitude': 15.4925,
    'longitude': 73.8240,
    'severity': 'HIGH',
    'status': 'ASSIGNED',
    'source': 'CITIZEN',
    'reporter_name': 'Maria Fernandes',
    'assigned_to': 'Team Alpha',
    'municipal_notes': 'Crew en route',
    'photos': <String>[],
    'created_at': '2026-11-27T08:00:00Z',
    'updated_at': '2026-11-27T09:00:00Z',
  };
}

class _FakeLocationService implements LocationService {
  @override
  Future<LocationResult> getCurrentLocation({
    Duration timeout = const Duration(seconds: 12),
  }) async {
    return const LocationResult.failure(
      errorCode: LocationErrorCode.gpsDisabled,
      errorMessage: 'GPS disabled',
      isServiceDisabled: true,
    );
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _FakeMediaService implements MediaService {
  PhotoUploadItem? nextItem;

  @override
  Future<PhotoUploadItem?> pickImageFromCamera() async => nextItem;

  @override
  Future<PhotoUploadItem?> pickImageFromGallery() async => nextItem;
}

Widget _wrapWithController(LocaleController controller, Widget child) {
  return ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      return MaterialApp(
        locale: controller.locale,
        supportedLocales: LocaleController.supportedLocales,
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          KokMaterialLocalizationsDelegate(),
          KokCupertinoLocalizationsDelegate(),
          KokWidgetsLocalizationsDelegate(),
        ],
        home: child,
      );
    },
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
    AuthService().loginDemo(role: UserRole.citizen, displayName: 'Maria Fernandes');
    LocaleController().resetForTesting();
  });

  group('P3.1.4 Citizen Interface Localization', () {
    testWidgets('CitizenDashboardScreen renders in all 4 locales and switches at runtime', (tester) async {
      final controller = LocaleController();
      await controller.initialize();

      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/incidents')) {
          return http.Response(
            jsonEncode([_sampleIncidentJson()]),
            200,
            headers: _jsonHeaders,
          );
        }
        return http.Response('Not Found', 404);
      });

      await tester.pumpWidget(
        _wrapWithController(
          controller,
          CitizenDashboardScreen(
            reporterName: 'Maria Fernandes',
            apiClient: ApiClient(httpClient: mockClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // English
      var l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.citizenPortalTitle), findsOneWidget);
      expect(find.text(l10n.citizenReportHazardFab), findsOneWidget);

      // Runtime switch via LanguageSelectorButton -> Konkani
      await tester.tap(find.byType(LanguageSelectorButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('कोंकणी'));
      await tester.pumpAndSettle();
      l10n = lookupAppLocalizations(const Locale('kok'));
      expect(find.text(l10n.citizenPortalTitle), findsOneWidget);
      expect(find.text(l10n.citizenReportHazardFab), findsOneWidget);
      expect(find.text(l10n.citizenKpiActiveHazards), findsOneWidget);

      // Hindi
      await controller.setLocale(const Locale('hi'));
      await tester.pumpAndSettle();
      l10n = lookupAppLocalizations(const Locale('hi'));
      expect(find.text(l10n.citizenPortalTitle), findsOneWidget);
      expect(find.text(l10n.citizenFeedHeader), findsOneWidget);

      // Marathi
      await controller.setLocale(const Locale('mr'));
      await tester.pumpAndSettle();
      l10n = lookupAppLocalizations(const Locale('mr'));
      expect(find.text(l10n.citizenPortalTitle), findsOneWidget);
      expect(find.text(l10n.citizenFeedHeader), findsOneWidget);
    });

    testWidgets('CitizenReportScreen localizes form, categories, map hint, validation, and photo errors', (tester) async {
      final controller = LocaleController.forTesting(initialLocale: const Locale('hi'));
      final l10n = lookupAppLocalizations(const Locale('hi'));
      final media = _FakeMediaService();

      await tester.pumpWidget(
        _wrapWithController(
          controller,
          CitizenReportScreen(
            reporterName: 'Maria Fernandes',
            apiClient: ApiClient(httpClient: MockClient((_) async => http.Response('{}', 200))),
            locationService: _FakeLocationService(),
            mediaService: media,
          ),
        ),
      );
      await tester.pump();

      expect(find.text(l10n.citizenReportTitle), findsOneWidget);
      expect(find.text(l10n.citizenReportSectionCategory), findsOneWidget);
      expect(find.text(DomainL10n.incidentCategoryLabel('DRAIN_BLOCKAGE', l10n)), findsOneWidget);
      expect(find.text(DomainL10n.severitySubtitle('HIGH', l10n)), findsOneWidget);
      expect(find.text(l10n.citizenReportMapTapHint), findsOneWidget);

      // Oversized photo triggers localized error
      media.nextItem = PhotoUploadItem(
        filename: 'big.jpg',
        bytes: Uint8List(5 * 1024 * 1024 + 1024),
        mimeType: 'image/jpeg',
      );
      await tester.ensureVisible(find.text(l10n.citizenReportCaptureCamera));
      await tester.tap(find.text(l10n.citizenReportCaptureCamera));
      await tester.pump();
      expect(find.textContaining('5 MB'), findsOneWidget);

      // Submit empty form triggers localized validation errors
      await tester.ensureVisible(find.byKey(const Key('submit_report_button')));
      await tester.tap(find.byKey(const Key('submit_report_button')));
      await tester.pump();
      expect(find.text(l10n.validatorLatitudeRequired), findsOneWidget);
      expect(find.text(l10n.validatorDescriptionRequired), findsOneWidget);
    });

    testWidgets('CitizenReportDetailScreen localizes labels while keeping user description untouched', (tester) async {
      final controller = LocaleController.forTesting(initialLocale: const Locale('mr'));
      final l10n = lookupAppLocalizations(const Locale('mr'));
      const rawUserDescription = 'Water overflowing near Panaji bus stand';

      final mockClient = MockClient((req) async {
        return http.Response(
          jsonEncode(_sampleIncidentJson(description: rawUserDescription)),
          200,
          headers: _jsonHeaders,
        );
      });

      await tester.pumpWidget(
        _wrapWithController(
          controller,
          CitizenReportDetailScreen(
            incidentId: 'INC-CIT-1',
            apiClient: ApiClient(httpClient: mockClient),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.citizenDetailTicketTitle('INC-CIT-1')), findsOneWidget);
      expect(find.text(l10n.citizenDetailObservationsTitle), findsOneWidget);
      expect(find.text(rawUserDescription), findsOneWidget);
      expect(find.text(l10n.citizenDetailMunicipalResponseTitle), findsOneWidget);
      expect(find.text(l10n.citizenDetailNoPhotos), findsOneWidget);
    });

    testWidgets('CitizenAlertsScreen localizes headings, filter chips, and empty state in Konkani', (tester) async {
      final controller = LocaleController.forTesting(initialLocale: const Locale('kok'));
      final l10n = lookupAppLocalizations(const Locale('kok'));

      final mockClient = MockClient((req) async {
        return http.Response(jsonEncode([]), 200, headers: _jsonHeaders);
      });

      await tester.pumpWidget(
        _wrapWithController(
          controller,
          CitizenAlertsScreen(apiClient: ApiClient(httpClient: mockClient)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.citizenAlertsTitle), findsOneWidget);
      expect(find.text(l10n.citizenAlertsActiveChip), findsOneWidget);
      expect(find.text(l10n.citizenAlertsAllChip), findsOneWidget);
      expect(find.text(l10n.citizenAlertsEmptyActiveTitle), findsOneWidget);
    });
  });
}
