import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/auth/auth_service.dart';
import '../core/localization/domain_l10n.dart';
import '../core/localization/locale_controller.dart';
import '../core/services/worker_sync_service.dart';
import '../core/storage/worker_offline_models.dart';
import '../core/storage/worker_offline_store.dart';
import '../l10n/app_localizations.dart';

class WorkerSyncSheet extends StatefulWidget {
  final WorkerOfflineStore store;
  final WorkerSyncService syncService;
  final AuthService authService;
  final String? incidentId;

  const WorkerSyncSheet({
    super.key,
    required this.store,
    required this.syncService,
    required this.authService,
    this.incidentId,
  });

  @override
  State<WorkerSyncSheet> createState() => _WorkerSyncSheetState();
}

class _WorkerSyncSheetState extends State<WorkerSyncSheet> {
  List<OfflineSyncOperation> _operations = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    widget.syncService.addListener(_onSyncChanged);
    _loadOperations();
  }

  @override
  void dispose() {
    widget.syncService.removeListener(_onSyncChanged);
    super.dispose();
  }

  void _onSyncChanged() {
    if (mounted) _loadOperations();
  }

  Future<void> _loadOperations() async {
    final session = widget.authService.currentSession;
    if (session == null || session.isDemo) {
      if (mounted) {
        setState(() {
          _operations = const [];
          _loading = false;
        });
      }
      return;
    }

    try {
      final ops = await widget.store.getAllUnresolvedOperations(
        workerUserId: session.userId,
        incidentId: widget.incidentId,
      );
      if (mounted) {
        setState(() {
          _operations = ops;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  (String label, Color color) _statusMeta(
    OfflineSyncStatus status,
    AppLocalizations l10n,
  ) {
    final label = DomainL10n.offlineSyncStatusLabel(status, l10n);
    switch (status) {
      case OfflineSyncStatus.pending:
        return (label, const Color(0xFFD97706));
      case OfflineSyncStatus.inProgress:
        return (label, const Color(0xFF0284C7));
      case OfflineSyncStatus.conflict:
        return (label, const Color(0xFFDC2626));
      case OfflineSyncStatus.failed:
        return (label, const Color(0xFFB91C1C));
      case OfflineSyncStatus.authRequired:
        return (label, const Color(0xFF7C3AED));
      case OfflineSyncStatus.synced:
        return (label, const Color(0xFF0F766E));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sync = widget.syncService;
    final dateLocale = DomainL10n.safeDateFormatLocale(context);
    final lastSync = sync.lastSyncAt != null
        ? DateFormat('MMM d, HH:mm', dateLocale).format(sync.lastSyncAt!.toLocal())
        : l10n.syncNever;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  sync.isOnline ? Icons.cloud_done_outlined : Icons.cloud_off,
                  color: sync.isOnline
                      ? const Color(0xFF0F766E)
                      : const Color(0xFFD97706),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.incidentId == null
                        ? l10n.syncQueueTitle
                        : l10n.syncQueueIncidentTitle(widget.incidentId!),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: (sync.isSyncing || widget.authService.isDemo)
                      ? null
                      : () => sync.syncNow(),
                  icon: sync.isSyncing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync, size: 16),
                  label: Text(sync.isSyncing ? l10n.syncing : l10n.syncNow),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              l10n.syncSummaryLine(
                sync.isOnline ? l10n.syncOnline : l10n.syncOffline,
                lastSync,
                sync.pendingOperationCount,
                sync.pendingEvidenceCount,
              ),
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_operations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  l10n.syncQueueEmpty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _operations.length,
                  separatorBuilder: (_, __) => const Divider(height: 12),
                  itemBuilder: (context, index) {
                    final op = _operations[index];
                    final (label, color) = _statusMeta(op.status, l10n);
                    final canRetry = op.status == OfflineSyncStatus.failed ||
                        op.status == OfflineSyncStatus.conflict ||
                        op.status == OfflineSyncStatus.authRequired ||
                        op.status == OfflineSyncStatus.pending;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${op.incidentId} • ${op.opType == OfflineSyncOpType.statusUpdate ? l10n.syncOpStatusUpdate : l10n.syncOpEvidenceUpload}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: color),
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (op.evidenceFiles.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            l10n.syncFilesAwaiting(
                              op.evidenceFiles.map((f) => f.filename).join(', '),
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ],
                        if (op.lastError != null && op.lastError!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            op.lastError!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFFB91C1C),
                            ),
                          ),
                        ],
                        if (canRetry && !widget.authService.isDemo)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: sync.isSyncing
                                  ? null
                                  : () => sync.retryOperation(op.opId),
                              icon: const Icon(Icons.refresh, size: 15),
                              label: Text(
                                op.status == OfflineSyncStatus.authRequired
                                    ? l10n.syncRetryAfterSignIn
                                    : l10n.retry,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
