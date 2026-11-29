import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../models/alert_item.dart';
import '../../models/user_session.dart';
import '../storage/worker_offline_models.dart';

/// Presentation-layer localization helpers for backend domain enums, roles,
/// and locale-safe date formatting.
///
/// Underlying API/DB enum identifiers (`REPORTED`, `CRITICAL`, `DRAIN_BLOCKAGE`,
/// etc.) remain untouched in models and network payloads.
class DomainL10n {
  const DomainL10n._();

  static String incidentStatusLabel(String rawStatus, AppLocalizations l10n) {
    switch (rawStatus.trim().toUpperCase()) {
      case 'REPORTED':
        return l10n.statusReported;
      case 'VERIFIED':
        return l10n.statusVerified;
      case 'ASSIGNED':
        return l10n.statusAssigned;
      case 'INVESTIGATING':
        return l10n.statusInvestigating;
      case 'RESOLVED':
        return l10n.statusResolved;
      case 'REJECTED':
        return l10n.statusRejected;
      default:
        return rawStatus.trim().toUpperCase();
    }
  }

  static String severityLabel(String rawSeverity, AppLocalizations l10n) {
    switch (rawSeverity.trim().toUpperCase()) {
      case 'CRITICAL':
        return l10n.severityCritical;
      case 'HIGH':
        return l10n.severityHigh;
      case 'MEDIUM':
        return l10n.severityMedium;
      case 'LOW':
        return l10n.severityLow;
      default:
        return rawSeverity.trim().toUpperCase();
    }
  }

  static String incidentCategoryLabel(
    String rawCategory,
    AppLocalizations l10n,
  ) {
    switch (rawCategory.trim().toUpperCase()) {
      case 'DRAIN_BLOCKAGE':
        return l10n.categoryDrainBlockage;
      case 'DRAIN_OVERFLOW':
        return l10n.categoryDrainOverflow;
      case 'WATERLOGGING':
        return l10n.categoryWaterlogging;
      case 'FLOODING':
        return l10n.categoryFlooding;
      case 'MANHOLE_DAMAGE':
        return l10n.categoryManholeDamage;
      case 'WATER_CONTAMINATION':
        return l10n.categoryWaterContamination;
      case 'INFRASTRUCTURE_DAMAGE':
        return l10n.categoryInfrastructureDamage;
      case 'OTHER':
        return l10n.categoryOtherDrainage;
      default:
        return rawCategory.trim().toUpperCase();
    }
  }

  static String incidentCategoryDescription(
    String rawCategory,
    AppLocalizations l10n,
  ) {
    switch (rawCategory.trim().toUpperCase()) {
      case 'DRAIN_BLOCKAGE':
        return l10n.categoryDescDrainBlockage;
      case 'FLOODING':
        return l10n.categoryDescFlooding;
      case 'WATERLOGGING':
        return l10n.categoryDescWaterlogging;
      case 'DRAIN_OVERFLOW':
        return l10n.categoryDescDrainOverflow;
      case 'MANHOLE_DAMAGE':
        return l10n.categoryDescManholeDamage;
      case 'INFRASTRUCTURE_DAMAGE':
        return l10n.categoryDescInfrastructureDamage;
      case 'OTHER':
      default:
        return l10n.categoryDescOther;
    }
  }

  static String severitySubtitle(
    String rawSeverity,
    AppLocalizations l10n,
  ) {
    switch (rawSeverity.trim().toUpperCase()) {
      case 'LOW':
        return l10n.severitySubtitleLow;
      case 'MEDIUM':
        return l10n.severitySubtitleMedium;
      case 'HIGH':
        return l10n.severitySubtitleHigh;
      case 'CRITICAL':
        return l10n.severitySubtitleCritical;
      default:
        return '';
    }
  }

  static String offlineSyncStatusLabel(
    OfflineSyncStatus status,
    AppLocalizations l10n,
  ) {
    switch (status) {
      case OfflineSyncStatus.pending:
        return l10n.syncStatusPending;
      case OfflineSyncStatus.inProgress:
        return l10n.syncStatusInProgress;
      case OfflineSyncStatus.synced:
        return l10n.syncStatusSynced;
      case OfflineSyncStatus.conflict:
        return l10n.syncStatusConflict;
      case OfflineSyncStatus.authRequired:
        return l10n.syncStatusAuthRequired;
      case OfflineSyncStatus.failed:
        return l10n.syncStatusFailed;
    }
  }

  static String alertSeverityLabel(
    AlertSeverityLevel level,
    AppLocalizations l10n, {
    String? rawSeverity,
  }) {
    switch (level) {
      case AlertSeverityLevel.critical:
        return l10n.alertSeverityCritical;
      case AlertSeverityLevel.high:
        return l10n.alertSeverityHigh;
      case AlertSeverityLevel.warning:
        return l10n.alertSeverityWarning;
      case AlertSeverityLevel.info:
        return l10n.alertSeverityInfo;
      case AlertSeverityLevel.unknown:
        if (rawSeverity != null && rawSeverity.trim().isNotEmpty) {
          return rawSeverity.trim().toUpperCase();
        }
        return level.wireValue;
    }
  }

  static String roleDisplayName(UserRole role, AppLocalizations l10n) {
    switch (role) {
      case UserRole.citizen:
        return l10n.roleCitizen;
      case UserRole.municipality:
        return l10n.roleMunicipality;
      case UserRole.fieldWorker:
        return l10n.roleFieldWorker;
    }
  }

  /// Resolves a locale tag safe for `intl` [DateFormat].
  /// Returns `null` for `'en'` and `'kok'` so `DateFormat` uses its built-in
  /// default symbols without requiring explicit `initializeDateFormatting('en')`.
  static String? safeDateFormatLocale(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    return resolveDateFormatLocale(locale);
  }

  static String? resolveDateFormatLocale(Locale? locale) {
    if (locale == null) return null;
    final code = locale.languageCode.toLowerCase();
    if (code == 'en' || code == 'kok') return null;
    return DateFormat.localeExists(code) ? code : null;
  }
}
