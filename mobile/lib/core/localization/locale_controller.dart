import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';

/// Centralized, persistent locale state controller for DRAIN-X.
///
/// Supports English (`en`, default & fallback), Konkani (`kok`, Devanagari),
/// Hindi (`hi`), and Marathi (`mr`) completely offline.
class LocaleController extends ChangeNotifier {
  static final LocaleController _instance = LocaleController._internal();

  factory LocaleController() => _instance;

  @visibleForTesting
  LocaleController.forTesting({
    Future<SharedPreferences> Function()? prefsProvider,
    Locale initialLocale = defaultLocale,
  })  : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
        _locale = resolveSupportedLocale(initialLocale);

  LocaleController._internal() : _prefsProvider = SharedPreferences.getInstance;

  static const String prefsKey = 'drainx_preferred_locale';
  static const Locale defaultLocale = Locale('en');

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('kok'),
    Locale('hi'),
    Locale('mr'),
  ];

  static const Map<String, String> nativeLanguageNames = {
    'en': 'English',
    'kok': 'कोंकणी',
    'hi': 'हिन्दी',
    'mr': 'मराठी',
  };

  final Future<SharedPreferences> Function() _prefsProvider;
  Locale _locale = defaultLocale;
  bool _initialized = false;

  Locale get locale => _locale;
  bool get isInitialized => _initialized;

  static bool isSupportedLanguageCode(String? code) {
    if (code == null || code.trim().isEmpty) return false;
    final normalized = code.trim().toLowerCase();
    return supportedLocales.any((l) => l.languageCode == normalized);
  }

  static Locale resolveSupportedLocale(Locale? candidate) {
    if (candidate == null) return defaultLocale;
    final code = candidate.languageCode.trim().toLowerCase();
    for (final supported in supportedLocales) {
      if (supported.languageCode == code) {
        return supported;
      }
    }
    return defaultLocale;
  }

  static String nativeDisplayName(String languageCode) {
    return nativeLanguageNames[languageCode.toLowerCase()] ??
        nativeLanguageNames[defaultLocale.languageCode]!;
  }

  /// Loads the persisted locale preference from [SharedPreferences].
  /// Falls back to English (`en`) if unset, corrupted, or unsupported.
  Future<void> initialize() async {
    try {
      final prefs = await _prefsProvider();
      final raw = prefs.getString(prefsKey);
      final resolved = _parseStoredLocale(raw);
      final changed = resolved != _locale;
      _locale = resolved;
      _initialized = true;
      if (changed) {
        notifyListeners();
      }
    } catch (_) {
      _locale = defaultLocale;
      _initialized = true;
    }
  }

  /// Updates the active locale immediately and persists it offline.
  /// Unsupported or null locales safely fall back to English (`en`).
  Future<void> setLocale(Locale? nextLocale) async {
    final resolved = resolveSupportedLocale(nextLocale);
    final changed = resolved != _locale;
    _locale = resolved;
    _initialized = true;
    if (changed) {
      notifyListeners();
    }
    try {
      final prefs = await _prefsProvider();
      await prefs.setString(prefsKey, resolved.languageCode);
    } catch (_) {
      // Keep active in-memory locale even if disk persistence fails.
    }
  }

  @visibleForTesting
  void resetForTesting({Locale locale = defaultLocale}) {
    _locale = resolveSupportedLocale(locale);
    _initialized = false;
    notifyListeners();
  }

  Locale _parseStoredLocale(String? raw) {
    if (raw == null || raw.trim().isEmpty) return defaultLocale;
    final primary = raw.trim().split(RegExp(r'[-_]')).first.toLowerCase();
    if (!isSupportedLanguageCode(primary)) return defaultLocale;
    return Locale(primary);
  }
}

extension L10nContextExtension on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsEn();
}
