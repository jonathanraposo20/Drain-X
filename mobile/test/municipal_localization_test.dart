import 'dart:convert';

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
import 'package:drainx_mobile/features/municipal/municipal_alerts_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_dashboard_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_duplicate_queue_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_duplicate_review_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_gis_map_screen.dart';
import 'package:drainx_mobile/features/municipal/municipal_incident_detail_screen.dart';
import 'package:drainx_mobile/l10n/app_localizations.dart';
import 'package:drainx_mobile/models/duplicate_link.dart';
import 'package:drainx_mobile/models/user_session.dart';
import 'package:drainx_mobile/widgets/language_selector_button.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

Map<String, dynamic> _sampleIncidentJson({
  String id = 'INC-MUN-1',
  String status = 'REPORTED',
  String? assignedTo,
  String description = 'Citizen-authored culvert blockage note',
  String? internalNotes,
}) {
  return {
    'id': id,
    'category': 'DRAIN_BLOCKAGE',
    'description': description,
    'latitude': 15.4925,
    'longitude': 73.8240,
    'severity': 'HIGH',
    'status': status,
    'source': 'CITIZEN',
    'reporter_name': 'Maria Fernandes',
    'assigned_to': assignedTo,
    'municipal_notes': 'Dispatch pump unit',
    'internal_notes': internalNotes,
    'photos': <String>[],
    'is_demo': false,
    'created_at': '2026-11-27T08:00:00Z',
    'updated_at': '2026-11-27T09:00:00Z',
  };
}

Map<String, dynamic> _sampleQueueItemJson() {
  return {
    'link': {
      'link_id': 'lnk_101',
      'incident_low_id': 'INC-101',
      'incident_high_id': 'INC-102',
      'link_status': 'SUSPECTED',
      'primary_incident_id': null,
      'duplicate_incident_id': null,
      'detection_origin': 'AUTOMATED',
      'detected_in_mode': 'LIVE',
      'distance_meters': 18.4,
      'time_delta_seconds': 240,
      'confidence_score': 0.88,
      'confidence_band': 'HIGH',
      'match_reasons': ['CATEGORY_EXACT'],
      'review_version': 0,
      'reviewed_by': null,
      'reviewed_role': null,
      'reviewed_at': null,
      'review_reason': null,
      'created_at': '2026-11-27T01:00:00Z',
      'updated_at': '2026-11-27T01:00:00Z',
    },
    'incident_low': {
      'id': 'INC-101',
      'category': 'FLOODING',
      'description': 'Raw citizen text A',
      'latitude': 15.492,
      'longitude': 73.8185,
      'severity': 'HIGH',
      'status': 'REPORTED',
      'source': 'CITIZEN',
      'photo_count': 1,
      'created_at': '2026-11-27T01:00:00Z',
      'updated_at': '2026-11-27T01:05:00Z',
    },
    'incident_high': {
      'id': 'INC-102',
      'category': 'FLOODING',
      'description': 'Raw citizen text B',
      'latitude': 15.4921,
      'longitude': 73.8186,
      'severity': 'HIGH',
      'status': 'REPORTED',
      'source': 'CITIZEN',
      'photo_count': 0,
      'created_at': '2026-11-27T01:04:00Z',
      'updated_at': '2026-11-27T01:05:00Z',
    },
  };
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
    AuthService().loginDemo(
      role: UserRole.municipality,
      displayName: 'Officer Naik',
    );
    LocaleController().resetForTesting();
  });

  group('P3.1.5 Municipality Interface Localization', () {
    testWidgets(
      'MunicipalDashboardScreen renders in all 4 locales and switches at runtime',
      (tester) async {
        final controller = LocaleController();
        await controller.initialize();

        final mockClient = MockClient((req) async {
          if (req.url.path.contains('/municipal/kpis')) {
            return http.Response(
              jsonEncode({
                'total_incidents': 1,
                'active_incidents': 1,
                'critical_incidents': 0,
                'resolved_incidents': 0,
                'demo_incidents_count': 0,
                'genuine_incidents_count': 1,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.endsWith('/duplicates')) {
            return http.Response(
              jsonEncode({
                'items': [],
                'total': 0,
                'suspected_count': 0,
                'confirmed_count': 0,
                'dismissed_count': 0,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.contains('/incidents')) {
            return http.Response(
              jsonEncode({
                'items': [_sampleIncidentJson()],
                'total': 1,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            MunicipalDashboardScreen(
              officerName: 'Officer Naik',
              apiClient: ApiClient(httpClient: mockClient),
            ),
          ),
        );
        await tester.pumpAndSettle();

        var l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.municipalOperationsTitle), findsOneWidget);
        expect(find.text(l10n.municipalQueueHeader), findsOneWidget);
        expect(
          find.text('Citizen-authored culvert blockage note'),
          findsOneWidget,
        );

        // Runtime switch via LanguageSelectorButton -> Konkani
        await tester.tap(find.byType(LanguageSelectorButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text('कोंकणी'));
        await tester.pumpAndSettle();

        l10n = lookupAppLocalizations(const Locale('kok'));
        expect(find.text(l10n.municipalOperationsTitle), findsOneWidget);
        expect(find.text(l10n.municipalQueueHeader), findsOneWidget);
        expect(find.text(l10n.municipalKpiActiveOpen), findsOneWidget);

        // Hindi
        await controller.setLocale(const Locale('hi'));
        await tester.pumpAndSettle();
        l10n = lookupAppLocalizations(const Locale('hi'));
        expect(find.text(l10n.municipalOperationsTitle), findsOneWidget);
        expect(find.text(l10n.municipalKpiResolved), findsOneWidget);

        // Marathi
        await controller.setLocale(const Locale('mr'));
        await tester.pumpAndSettle();
        l10n = lookupAppLocalizations(const Locale('mr'));
        expect(find.text(l10n.municipalOperationsTitle), findsOneWidget);
        expect(find.text(l10n.municipalKpiCriticalHigh), findsOneWidget);
      },
    );

    testWidgets(
      'MunicipalIncidentDetailScreen localizes verification, assignment, and rejection labels',
      (tester) async {
        final controller = LocaleController.forTesting(
          initialLocale: const Locale('hi'),
        );
        final l10n = lookupAppLocalizations(const Locale('hi'));

        final mockClient = MockClient((req) async {
          if (req.url.path.endsWith('/incidents/INC-MUN-1')) {
            return http.Response(
              jsonEncode(
                _sampleIncidentJson(
                  status: 'REPORTED',
                  internalNotes: 'Staff-only internal note',
                ),
              ),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.endsWith('/teams')) {
            return http.Response(
              jsonEncode([
                {'id': 't1', 'name': 'Panaji Crew A', 'zone': 'Panaji'},
              ]),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.endsWith('/audit')) {
            return http.Response(jsonEncode([]), 200, headers: _jsonHeaders);
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            MunicipalIncidentDetailScreen(
              incidentId: 'INC-MUN-1',
              officerName: 'Officer Naik',
              apiClient: ApiClient(httpClient: mockClient),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.citizenDetailTicketTitle('INC-MUN-1')),
          findsOneWidget,
        );
        expect(find.text(l10n.munDetailActionsHeading), findsOneWidget);
        expect(find.text(l10n.munDetailVerificationHeading), findsOneWidget);
        expect(find.text(l10n.munDetailVerifyButton), findsOneWidget);
        expect(find.text(l10n.munDetailAssignmentHeading), findsOneWidget);
        expect(find.text(l10n.munDetailAssignCrewBtn), findsOneWidget);
        expect(find.text(l10n.munDetailLifecycleHeading), findsOneWidget);
        expect(find.text(l10n.munDetailRejectBtn), findsOneWidget);
        expect(find.text(l10n.munDetailAuditHeading), findsOneWidget);
        // Untranslated user-authored / staff-authored text preserved
        expect(
          find.text('Citizen-authored culvert blockage note'),
          findsOneWidget,
        );
        expect(find.text('Staff-only internal note'), findsOneWidget);
      },
    );

    testWidgets(
      'MunicipalAlertsScreen localizes alerts view and create-alert dialog in Marathi',
      (tester) async {
        AuthService().setSessionForTesting(
          UserSession(
            userId: 'mun-1',
            name: 'Officer Naik',
            role: UserRole.municipality,
            authType: AuthType.authenticated,
            token: 'muni-jwt',
            expiresAt: DateTime.now().toUtc().add(const Duration(hours: 1)),
          ),
        );
        final controller = LocaleController.forTesting(
          initialLocale: const Locale('mr'),
        );
        final l10n = lookupAppLocalizations(const Locale('mr'));

        final mockClient = MockClient((req) async {
          if (req.url.path.endsWith('/alerts')) {
            return http.Response(
              jsonEncode([
                {
                  'alert_id': 'alt-1',
                  'section_id': 'SEC_01',
                  'alert_type': 'HIGH_SURGE',
                  'severity': 'HIGH',
                  'message': 'Raw alert message body',
                  'created_at': '2026-11-27T08:00:00Z',
                  'resolved': false,
                },
              ]),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            MunicipalAlertsScreen(apiClient: ApiClient(httpClient: mockClient)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.municipalAlertsTitle), findsOneWidget);
        expect(find.text(l10n.citizenAlertsActiveChip), findsOneWidget);
        expect(find.text(l10n.citizenAlertsAllChip), findsOneWidget);
        expect(find.text(l10n.municipalCreateAlert), findsOneWidget);
        expect(find.text('Raw alert message body'), findsOneWidget);

        // Open Create Alert dialog
        await tester.tap(find.text(l10n.municipalCreateAlert));
        await tester.pumpAndSettle();
        expect(find.text(l10n.municipalIssueAlertTitle), findsOneWidget);
        expect(find.text(l10n.municipalSectionIdLabel), findsOneWidget);
        expect(find.text(l10n.municipalAlertTypeLabel), findsOneWidget);
      },
    );

    testWidgets(
      'MunicipalDuplicateQueueScreen & MunicipalDuplicateReviewScreen localize in Konkani',
      (tester) async {
        final controller = LocaleController.forTesting(
          initialLocale: const Locale('kok'),
        );
        final l10n = lookupAppLocalizations(const Locale('kok'));

        final queueItemJson = _sampleQueueItemJson();
        final detail = DuplicateLinkDetail.fromJson(queueItemJson);

        final mockClient = MockClient((req) async {
          if (req.url.path.endsWith('/duplicates')) {
            return http.Response(
              jsonEncode({
                'items': [queueItemJson],
                'total': 1,
                'suspected_count': 1,
                'confirmed_count': 0,
                'dismissed_count': 0,
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.contains('/incidents/')) {
            return http.Response(
              jsonEncode(_sampleIncidentJson()),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            MunicipalDuplicateQueueScreen(
              apiClient: ApiClient(httpClient: mockClient),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.dupQueueTitle), findsOneWidget);
        expect(find.text(l10n.dupStatusSuspected), findsOneWidget);
        expect(find.text(l10n.dupStatusConfirmed), findsOneWidget);
        expect(
          find.text(l10n.dupQueueCountsSummary(1, 0, 0)),
          findsOneWidget,
        );

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            MunicipalDuplicateReviewScreen(
              detail: detail,
              apiClient: ApiClient(httpClient: mockClient),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.dupReviewTitle('lnk_101')), findsOneWidget);
        expect(find.text(l10n.dupIncidentALabel), findsOneWidget);
        expect(find.text(l10n.dupIncidentBLabel), findsOneWidget);
        expect(find.text(l10n.dupDecisionHeading), findsOneWidget);
        expect(find.text(l10n.dupConfirmButton), findsOneWidget);
        expect(find.text(l10n.dupDismissButton), findsOneWidget);
      },
    );

    testWidgets(
      'MunicipalGisMapScreen localizes UI labels while keeping backend GIS wire params intact',
      (tester) async {
        final controller = LocaleController.forTesting(
          initialLocale: const Locale('hi'),
        );
        final l10n = lookupAppLocalizations(const Locale('hi'));

        final requestedUris = <Uri>[];
        final mockClient = MockClient((req) async {
          requestedUris.add(req.url);
          if (req.url.path.endsWith('/incidents/hotspots')) {
            return http.Response(
              jsonEncode({
                'hotspots': [],
                'aggregation_note': '',
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          if (req.url.path.contains('/incidents')) {
            return http.Response(
              jsonEncode({
                'items': [_sampleIncidentJson()],
                'total': 1,
                'summary': {},
              }),
              200,
              headers: _jsonHeaders,
            );
          }
          return http.Response('Not Found', 404);
        });

        await tester.pumpWidget(
          _wrapWithController(
            controller,
            MunicipalGisMapScreen(
              officerName: 'Officer Naik',
              apiClient: ApiClient(httpClient: mockClient),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.gisMapTitle), findsOneWidget);
        expect(find.text(l10n.gisFilterHotspots), findsOneWidget);
        expect(find.text(l10n.gisFilterReset), findsOneWidget);
        expect(find.text(l10n.gisLiveIncidentsCount(1)), findsOneWidget);
        expect(
          find.text(
            l10n.gisFilterStatus(l10n.municipalFilterAll),
          ),
          findsOneWidget,
        );

        // Select a localized status filter and verify API still receives raw wire value
        await tester.tap(
          find.text(l10n.gisFilterStatus(l10n.municipalFilterAll)),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(
            l10n.gisFilterStatus(DomainL10n.incidentStatusLabel('VERIFIED', l10n)),
          ).last,
        );
        await tester.pumpAndSettle();

        final queueCalls = requestedUris
            .where((u) => u.path.contains('/incidents') && !u.path.endsWith('/hotspots'))
            .toList();
        expect(queueCalls.isNotEmpty, isTrue);
        expect(queueCalls.last.queryParameters['status'], 'VERIFIED');
      },
    );
  });
}
