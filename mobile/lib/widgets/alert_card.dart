import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/localization/domain_l10n.dart';
import '../core/localization/locale_controller.dart';
import '../models/alert_item.dart';

class AlertSeverityBadge extends StatelessWidget {
  final AlertSeverityLevel severity;
  final String? rawSeverity;

  const AlertSeverityBadge({
    super.key,
    required this.severity,
    this.rawSeverity,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final Color text;

    switch (severity) {
      case AlertSeverityLevel.critical:
        bg = const Color(0xFF450A0A);
        border = const Color(0xFFEF4444);
        text = const Color(0xFFFECACA);
        break;
      case AlertSeverityLevel.high:
        bg = const Color(0xFF431407);
        border = const Color(0xFFF97316);
        text = const Color(0xFFFED7AA);
        break;
      case AlertSeverityLevel.warning:
        bg = const Color(0xFF451A03);
        border = const Color(0xFFF59E0B);
        text = const Color(0xFFFDE68A);
        break;
      case AlertSeverityLevel.info:
        bg = const Color(0xFF0C4A6E);
        border = const Color(0xFF0EA5E9);
        text = const Color(0xFFBAE6FD);
        break;
      case AlertSeverityLevel.unknown:
        bg = const Color(0xFF1E293B);
        border = const Color(0xFF64748B);
        text = const Color(0xFFE2E8F0);
        break;
    }

    final label = DomainL10n.alertSeverityLabel(
      severity,
      context.l10n,
      rawSeverity: rawSeverity,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: text,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class AlertCard extends StatelessWidget {
  final AlertItem alert;
  final VoidCallback? onResolve;
  final bool isResolving;

  const AlertCard({
    super.key,
    required this.alert,
    this.onResolve,
    this.isResolving = false,
  });

  String _formatDateTime(BuildContext context, DateTime dt) {
    final locale = DomainL10n.safeDateFormatLocale(context);
    return DateFormat('MMM d, HH:mm', locale).format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final statusColor =
        alert.resolved ? const Color(0xFF059669) : const Color(0xFFD97706);
    final statusBg =
        alert.resolved ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AlertSeverityBadge(
                  severity: alert.severity,
                  rawSeverity: alert.rawSeverity,
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    alert.resolved ? l10n.alertStatusResolved : l10n.alertStatusActive,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    alert.sectionId.isEmpty ? l10n.alertUnknownSection : alert.sectionId,
                    style: const TextStyle(
                      color: Color(0xFF334155),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              alert.alertType.isEmpty ? l10n.alertSystemTitle : alert.alertType,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              alert.message,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF334155),
                height: 1.4,
              ),
            ),
            if (alert.contextData.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: alert.contextData.entries.map((entry) {
                    return Text(
                      '${entry.key}: ${entry.value}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                        fontFamily: 'monospace',
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.schedule,
                  size: 14,
                  color: Color(0xFF64748B),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    alert.resolved && alert.resolvedAt != null
                        ? l10n.alertIssuedAndResolvedAt(
                            _formatDateTime(context, alert.timestamp),
                            _formatDateTime(context, alert.resolvedAt!),
                          )
                        : l10n.alertIssuedAt(
                            _formatDateTime(context, alert.timestamp),
                          ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                if (!alert.resolved && onResolve != null)
                  TextButton.icon(
                    onPressed: isResolving ? null : onResolve,
                    icon: isResolving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_outline, size: 16),
                    label: Text(isResolving ? l10n.alertResolving : l10n.alertResolve),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF047857),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
