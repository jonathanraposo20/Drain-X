import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:drainx_mobile/app/app.dart';
import 'package:drainx_mobile/core/auth/auth_service.dart';
import 'package:drainx_mobile/core/localization/domain_l10n.dart';
import 'package:drainx_mobile/core/localization/kok_material_localizations.dart';
import 'package:drainx_mobile/core/localization/locale_controller.dart';
import 'package:drainx_mobile/core/storage/worker_offline_models.dart';
import 'package:drainx_mobile/l10n/app_localizations.dart';
import 'package:drainx_mobile/l10n/app_localizations_en.dart';
import 'package:drainx_mobile/models/user_session.dart';
import 'package:drainx_mobile/widgets/language_selector_button.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthService().logout();
    LocaleController().resetForTesting();
  });

  group('P3.1.2 LocaleController & Persistence', () {
    test('defaults to English and persists supported locales offline', () async {
      final controller = LocaleController.forTesting();
      await controller.initialize();
      expect(controller.locale, const Locale('en'));

      var notified = 0;
      controller.addListener(() => notified++);

      await controller.setLocale(const Locale('kok'));
      expect(controller.locale, const Locale('kok'));
      expect(notified, 1);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(LocaleController.prefsKey), 'kok');

      // New controller instance restores persisted locale before runApp
      final restored = LocaleController.forTesting();
      await restored.initialize();
      expect(restored.locale, const Locale('kok'));
    });

    test('falls back to English for corrupted or unsupported stored values', () async {
      SharedPreferences.setMockInitialValues({
        LocaleController.prefsKey: 'xx_CORRUPT_123',
      });
      final controller = LocaleController.forTesting();
      await controller.initialize();
      expect(controller.locale, const Locale('en'));

      await controller.setLocale(const Locale('fr'));
      expect(controller.locale, const Locale('en'));

      await controller.setLocale(null);
      expect(controller.locale, const Locale('en'));
    });

    test('persists locale across logout and account switching', () async {
      final controller = LocaleController.forTesting();
      await controller.setLocale(const Locale('mr'));

      final auth = AuthService();
      auth.loginDemo(role: UserRole.citizen, displayName: 'Citizen Demo');
      expect(controller.locale, const Locale('mr'));

      auth.logout();
      expect(controller.locale, const Locale('mr'));

      auth.loginDemo(role: UserRole.fieldWorker, displayName: 'Worker Demo');
      expect(controller.locale, const Locale('mr'));

      final restored = LocaleController.forTesting();
      await restored.initialize();
      expect(restored.locale, const Locale('mr'));
    });
  });

  group('P3.1.2 MaterialApp, Selector & Konkani Fallback', () {
    testWidgets('LanguageSelectorButton switches locales immediately without restart', (tester) async {
      final controller = LocaleController.forTesting();
      await controller.initialize();

      await tester.pumpWidget(
        ListenableBuilder(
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
              home: Scaffold(
                appBar: AppBar(
                  actions: [LanguageSelectorButton(controller: controller)],
                ),
                body: Builder(
                  builder: (ctx) => Column(
                    children: [
                      Text(ctx.l10n.welcome),
                      Text(ctx.l10n.cancel),
                      Text(ctx.l10n.save),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);

      // Open language selector and verify native language names
      await tester.tap(find.byType(LanguageSelectorButton));
      await tester.pumpAndSettle();
      expect(find.text('English'), findsOneWidget);
      expect(find.text('कोंकणी'), findsOneWidget);
      expect(find.text('हिन्दी'), findsOneWidget);
      expect(find.text('मराठी'), findsOneWidget);

      // Switch to Konkani
      await tester.tap(find.text('कोंकणी'));
      await tester.pumpAndSettle();
      expect(find.text('येवकार'), findsOneWidget);
      expect(find.text('रद्द करात'), findsOneWidget);
      expect(find.text('जतन करात'), findsOneWidget);

      // Switch to Hindi
      await tester.tap(find.byType(LanguageSelectorButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('हिन्दी'));
      await tester.pumpAndSettle();
      expect(find.text('स्वागत है'), findsOneWidget);
      expect(find.text('रद्द करें'), findsOneWidget);

      // Switch to Marathi
      await tester.tap(find.byType(LanguageSelectorButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('मराठी'));
      await tester.pumpAndSettle();
      expect(find.text('स्वागत आहे'), findsOneWidget);
      expect(find.text('जतन करा'), findsOneWidget);
    });

    testWidgets('Konkani Material, Cupertino, and Widgets fallback delegates prevent exceptions', (tester) async {
      final controller = LocaleController.forTesting(
        initialLocale: const Locale('kok'),
      );

      late MaterialLocalizations materialL10n;
      late CupertinoLocalizations cupertinoL10n;
      late AppLocalizations appL10n;

      await tester.pumpWidget(
        MaterialApp(
          locale: controller.locale,
          supportedLocales: LocaleController.supportedLocales,
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            KokMaterialLocalizationsDelegate(),
            KokCupertinoLocalizationsDelegate(),
            KokWidgetsLocalizationsDelegate(),
          ],
          home: Builder(
            builder: (context) {
              materialL10n = MaterialLocalizations.of(context);
              cupertinoL10n = CupertinoLocalizations.of(context);
              appL10n = context.l10n;
              return Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    showDatePicker(
                      context: context,
                      initialDate: DateTime(2026, 11, 27),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                  },
                  child: Text(appL10n.welcome),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // App strings are Konkani; Material/Cupertino system widgets resolve safely
      expect(appL10n.welcome, 'येवकार');
      expect(materialL10n.okButtonLabel.isNotEmpty, isTrue);
      expect(cupertinoL10n.todayLabel.isNotEmpty, isTrue);

      // Opening Material DatePicker under kok does not throw
      await tester.tap(find.text('येवकार'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
    });

    testWidgets('DrainXMobileApp integrates WelcomeScreen with LanguageSelectorButton', (tester) async {
      final controller = LocaleController.forTesting();
      await controller.initialize();

      await tester.pumpWidget(DrainXMobileApp(localeController: controller));
      await tester.pumpAndSettle();

      expect(find.byType(LanguageSelectorButton), findsOneWidget);
    });

    test('DomainL10n maps domain enums cleanly without mutating API identifiers', () {
      final l10n = AppLocalizationsEn();
      expect(DomainL10n.incidentStatusLabel('INVESTIGATING', l10n), 'Investigating');
      expect(DomainL10n.severityLabel('CRITICAL', l10n), 'Critical');
      expect(DomainL10n.incidentCategoryLabel('DRAIN_BLOCKAGE', l10n), 'Drain Blockage');
      expect(DomainL10n.offlineSyncStatusLabel(OfflineSyncStatus.conflict, l10n), 'Conflict');
      expect(DomainL10n.incidentStatusLabel('UNKNOWN_FUTURE', l10n), 'UNKNOWN_FUTURE');
    });
  });
}
