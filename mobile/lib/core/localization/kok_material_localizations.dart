import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Fallback Material system-widget delegate for Konkani (`kok`).
///
/// Flutter does not ship built-in [GlobalMaterialLocalizations] for `kok`.
/// Application strings continue to use `app_kok.arb` via [AppLocalizations],
/// while Material system chrome (date pickers, dialogs, menus) safely delegates
/// to Hindi (`hi`) with an English (`en`) safety net.
class KokMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const KokMaterialLocalizationsDelegate();

  static const Locale _fallbackLocale = Locale('hi');
  static const Locale _secondaryFallback = Locale('en');

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'kok';

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    if (GlobalMaterialLocalizations.delegate.isSupported(_fallbackLocale)) {
      return GlobalMaterialLocalizations.delegate.load(_fallbackLocale);
    }
    return GlobalMaterialLocalizations.delegate.load(_secondaryFallback);
  }

  @override
  bool shouldReload(covariant KokMaterialLocalizationsDelegate old) => false;
}

/// Fallback Cupertino system-widget delegate for Konkani (`kok`).
class KokCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const KokCupertinoLocalizationsDelegate();

  static const Locale _fallbackLocale = Locale('hi');
  static const Locale _secondaryFallback = Locale('en');

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'kok';

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    if (GlobalCupertinoLocalizations.delegate.isSupported(_fallbackLocale)) {
      return GlobalCupertinoLocalizations.delegate.load(_fallbackLocale);
    }
    return GlobalCupertinoLocalizations.delegate.load(_secondaryFallback);
  }

  @override
  bool shouldReload(covariant KokCupertinoLocalizationsDelegate old) => false;
}

/// Fallback Widgets system delegate for Konkani (`kok`) text directionality and
/// core widget strings.
class KokWidgetsLocalizationsDelegate
    extends LocalizationsDelegate<WidgetsLocalizations> {
  const KokWidgetsLocalizationsDelegate();

  static const Locale _fallbackLocale = Locale('hi');
  static const Locale _secondaryFallback = Locale('en');

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'kok';

  @override
  Future<WidgetsLocalizations> load(Locale locale) {
    if (GlobalWidgetsLocalizations.delegate.isSupported(_fallbackLocale)) {
      return GlobalWidgetsLocalizations.delegate.load(_fallbackLocale);
    }
    return GlobalWidgetsLocalizations.delegate.load(_secondaryFallback);
  }

  @override
  bool shouldReload(covariant KokWidgetsLocalizationsDelegate old) => false;
}
