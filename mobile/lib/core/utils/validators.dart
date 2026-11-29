import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';

class Validators {
  static String? validateDescription(
    String? value, {
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? AppLocalizationsEn();
    if (value == null || value.trim().isEmpty) {
      return loc.validatorDescriptionRequired;
    }
    if (value.trim().length < 3) {
      return loc.validatorDescriptionMinLength;
    }
    if (value.trim().length > 1000) {
      return loc.validatorDescriptionMaxLength;
    }
    return null;
  }

  static String? validateLatitude(
    String? value, {
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? AppLocalizationsEn();
    if (value == null || value.trim().isEmpty) {
      return loc.validatorLatitudeRequired;
    }
    final lat = double.tryParse(value.trim());
    if (lat == null) {
      return loc.validatorInvalidNumber;
    }
    if (lat < -90.0 || lat > 90.0) {
      return loc.validatorLatitudeRange;
    }
    return null;
  }

  static String? validateLongitude(
    String? value, {
    AppLocalizations? l10n,
  }) {
    final loc = l10n ?? AppLocalizationsEn();
    if (value == null || value.trim().isEmpty) {
      return loc.validatorLongitudeRequired;
    }
    final lng = double.tryParse(value.trim());
    if (lng == null) {
      return loc.validatorInvalidNumber;
    }
    if (lng < -180.0 || lng > 180.0) {
      return loc.validatorLongitudeRange;
    }
    return null;
  }
}
