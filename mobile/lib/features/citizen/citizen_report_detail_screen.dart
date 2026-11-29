import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/auth/auth_service.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/network/incident_detail_realtime_sync.dart';
import '../../core/network/incident_stream_service.dart';
import '../../models/incident.dart';
import '../../widgets/authenticated_network_image.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_badge.dart';

class CitizenReportDetailScreen extends StatefulWidget {
  final String incidentId;
  final ApiClient? apiClient;
  final AuthService? authService;
  final IncidentStreamService? streamService;

  const CitizenReportDetailScreen({
    super.key,
    required this.incidentId,
    this.apiClient,
    this.authService,
    this.streamService,
  });

  @override
  State<CitizenReportDetailScreen> createState() => _CitizenReportDetailScreenState();
}

class _CitizenReportDetailScreenState extends State<CitizenReportDetailScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final IncidentDetailRealtimeSync _realtimeSync;
  Incident? _incident;
  bool _isLoading = true;
  String? _errorMessage;
  int _fetchGeneration = 0;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _authService = widget.authService ?? AuthService();
    _realtimeSync = IncidentDetailRealtimeSync(
      incidentId: widget.incidentId,
      streamService: widget.streamService,
      onRefresh: _fetchDetails,
      isMounted: () => mounted,
      isDemoMode: () => _authService.isDemo,
    );
    unawaited(_initializeAndStartRealtime());
  }

  Future<void> _initializeAndStartRealtime() async {
    await _fetchDetails();
    if (!mounted) return;
    _realtimeSync.start();
  }

  @override
  void dispose() {
    unawaited(_realtimeSync.dispose());
    super.dispose();
  }

  Future<void> _fetchDetails({bool silent = false}) async {
    final generation = ++_fetchGeneration;
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final incident = await _apiClient.getIncident(widget.incidentId);
      if (!mounted || generation != _fetchGeneration) return;
      setState(() {
        _incident = incident;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted || silent || generation != _fetchGeneration) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _copyCoordinatesToClipboard() {
    if (_incident == null) return;
    final coordStr = '${_incident!.latitude}, ${_incident!.longitude}';
    Clipboard.setData(ClipboardData(text: coordStr));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.citizenDetailCoordsCopied(coordStr)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showPhotoDialog(String photoPath, int index) {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF0F172A),
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: Text(l10n.citizenDetailPhotoDialogTitle(index + 1), style: const TextStyle(fontSize: 14)),
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            Container(
              constraints: const BoxConstraints(maxHeight: 380),
              color: Colors.black,
              child: AuthenticatedNetworkImage(
                photoPath: photoPath,
                fit: BoxFit.contain,
                apiClient: _apiClient,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                l10n.citizenDetailPhotoSource(photoPath),
                style: const TextStyle(color: Colors.white54, fontSize: 10, fontFamily: 'monospace'),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLifecycleProgress(String currentStatus) {
    final l10n = context.l10n;
    if (currentStatus == 'REJECTED') {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_outlined, color: Color(0xFFDC2626), size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.citizenDetailRejectedTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF991B1B))),
                  const SizedBox(height: 2),
                  Text(l10n.citizenDetailRejectedDesc, style: const TextStyle(fontSize: 11, color: Color(0xFF7F1D1D))),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final stages = ['REPORTED', 'VERIFIED', 'ASSIGNED', 'INVESTIGATING', 'RESOLVED'];
    final currentIndex = stages.indexOf(currentStatus);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  l10n.citizenDetailLifecycleTitle,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5),
                ),
              ),
              Text(
                l10n.citizenDetailStageLabel(
                  DomainL10n.incidentStatusLabel(currentStatus, l10n),
                ),
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF0284C7)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(stages.length * 2 - 1, (index) {
              if (index.isOdd) {
                final stageBeforeIndex = index ~/ 2;
                final isPassed = currentIndex > stageBeforeIndex;
                return Expanded(
                  child: Container(
                    height: 2,
                    color: isPassed ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1),
                  ),
                );
              }

              final stageIndex = index ~/ 2;
              final isCompleted = currentIndex >= stageIndex;
              final isCurrent = currentIndex == stageIndex;

              return Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCurrent
                          ? const Color(0xFF0284C7)
                          : isCompleted
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFE2E8F0),
                      border: Border.all(
                        color: isCurrent ? const Color(0xFF38BDF8) : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: isCompleted
                          ? const Icon(Icons.check, size: 13, color: Colors.white)
                          : Text(
                              '${stageIndex + 1}',
                              style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 54),
                    child: Text(
                      DomainL10n.incidentStatusLabel(stages[stageIndex], l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: isCurrent ? const Color(0xFF0284C7) : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dateLocale = DomainL10n.safeDateFormatLocale(context);
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm', dateLocale);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _incident != null
              ? l10n.citizenDetailTicketTitle(_incident!.id)
              : l10n.citizenDetailFallbackTitle,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.citizenDetailRefreshTooltip,
            onPressed: _fetchDetails,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 40),
                        const SizedBox(height: 12),
                        Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13)),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.refresh, size: 16),
                          label: Text(l10n.retry),
                          onPressed: _fetchDetails,
                        ),
                      ],
                    ),
                  ),
                )
              : _incident == null
                  ? Center(child: Text(l10n.citizenDetailNotFound))
                  : RefreshIndicator(
                      onRefresh: _fetchDetails,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Status & Severity Header Card
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.04),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _incident!.id,
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF0284C7),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          SeverityBadge(severity: _incident!.severity),
                                          const SizedBox(width: 6),
                                          StatusBadge(status: _incident!.status),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    DomainL10n.incidentCategoryLabel(_incident!.category, l10n),
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDCFCE7),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: const Color(0xFF86EFAC)),
                                        ),
                                        child: Text(
                                          _incident!.isDemo
                                              ? l10n.sourceDemoSeed
                                              : _incident!.source.toUpperCase() == 'SENSOR'
                                                  ? l10n.sourceSensor
                                                  : l10n.sourceCitizen,
                                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
                                        ),
                                      ),
                                      Text(
                                        l10n.citizenDetailReportedByAt(
                                          _incident!.reporterName ?? l10n.citizenAnonymous,
                                          dateFormat.format(_incident!.createdAt.toLocal()),
                                        ),
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Lifecycle Progress Tracker
                            _buildLifecycleProgress(_incident!.status),

                            const SizedBox(height: 16),

                            // Observations & Location Card
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.citizenDetailObservationsTitle,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _incident!.description,
                                    style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B), height: 1.4),
                                  ),
                                  const Divider(height: 24, color: Color(0xFFE2E8F0)),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            const Icon(Icons.place, size: 16, color: Color(0xFF0891B2)),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                '${_incident!.latitude.toStringAsFixed(4)}° N, ${_incident!.longitude.toStringAsFixed(4)}° E',
                                                style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Color(0xFF334155), fontWeight: FontWeight.w600),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      TextButton.icon(
                                        icon: const Icon(Icons.copy_rounded, size: 14),
                                        label: Text(l10n.citizenDetailCopyCoords, style: const TextStyle(fontSize: 11)),
                                        onPressed: _copyCoordinatesToClipboard,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Photographic Evidence Gallery
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        l10n.citizenDetailEvidenceTitle,
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                                      ),
                                      Text(
                                        l10n.citizenDetailImageCount(_incident!.photos.length),
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (_incident!.photos.isEmpty)
                                    Text(
                                      l10n.citizenDetailNoPhotos,
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontStyle: FontStyle.italic),
                                    )
                                  else
                                    SizedBox(
                                      height: 120,
                                      child: ListView.builder(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: _incident!.photos.length,
                                        itemBuilder: (ctx, idx) {
                                          final photoPath = _incident!.photos[idx];
                                          return InkWell(
                                            onTap: () => _showPhotoDialog(photoPath, idx),
                                            borderRadius: BorderRadius.circular(8),
                                            child: Container(
                                              width: 140,
                                              margin: const EdgeInsets.only(right: 12),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF0F172A),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(color: const Color(0xFF0284C7)),
                                              ),
                                              clipBehavior: Clip.antiAlias,
                                              child: Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  AuthenticatedNetworkImage(
                                                    photoPath: photoPath,
                                                    fit: BoxFit.cover,
                                                    apiClient: _apiClient,
                                                  ),
                                                  Positioned(
                                                    bottom: 4,
                                                    right: 4,
                                                    child: Container(
                                                      padding: const EdgeInsets.all(3),
                                                      decoration: BoxDecoration(
                                                        color: Colors.black.withValues(alpha: 0.6),
                                                        borderRadius: BorderRadius.circular(4),
                                                      ),
                                                      child: const Icon(Icons.zoom_in, color: Colors.white, size: 14),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Municipal Response & Dispatch Notes
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.citizenDetailMunicipalResponseTitle,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.groups_outlined, size: 18, color: Color(0xFF4F46E5)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(l10n.citizenDetailAssignedCrewLabel, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                            Text(
                                              _incident!.assignedTo ?? l10n.citizenDetailAwaitingCrew,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: _incident!.assignedTo != null ? const Color(0xFF4F46E5) : const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.note_alt_outlined, size: 18, color: Color(0xFF059669)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(l10n.citizenDetailDispatchNotesLabel, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                            Text(
                                              (_incident!.municipalNotes?.trim().isNotEmpty ?? false)
                                                  ? _incident!.municipalNotes!
                                                  : l10n.citizenDetailNoNotes,
                                              style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
    );
  }
}
