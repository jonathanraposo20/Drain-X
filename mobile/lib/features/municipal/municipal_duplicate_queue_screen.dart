import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_service.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/network/incident_stream_service.dart';
import '../../models/duplicate_link.dart';
import '../../models/incident_stream_event.dart';
import '../../models/user_session.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_badge.dart';
import '../auth/unauthorized_screen.dart';
import 'municipal_duplicate_review_screen.dart';

class MunicipalDuplicateQueueScreen extends StatefulWidget {
  final ApiClient? apiClient;
  final AuthService? authService;
  final IncidentStreamService? streamService;
  final int pageSize;

  const MunicipalDuplicateQueueScreen({
    super.key,
    this.apiClient,
    this.authService,
    this.streamService,
    this.pageSize = 20,
  });

  @override
  State<MunicipalDuplicateQueueScreen> createState() =>
      _MunicipalDuplicateQueueScreenState();
}

class _MunicipalDuplicateQueueScreenState
    extends State<MunicipalDuplicateQueueScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final IncidentStreamService _streamService;
  late final bool _ownsStreamService;

  StreamSubscription<IncidentStreamEvent>? _streamSub;
  List<DuplicateLinkDetail> _items = <DuplicateLinkDetail>[];
  int _total = 0;
  int _suspectedCount = 0;
  int _confirmedCount = 0;
  int _dismissedCount = 0;
  int _offset = 0;
  String _selectedStatus = 'SUSPECTED';
  bool _isLoading = true;
  String? _errorMessage;

  bool _refreshInFlight = false;
  bool _refreshQueued = false;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _authService = widget.authService ?? AuthService();
    _streamService = widget.streamService ??
        IncidentStreamService(authService: _authService);
    _ownsStreamService = widget.streamService == null;

    if (_isAuthorized) {
      _streamSub = _streamService.events.listen((event) {
        if (!mounted || !event.eventType.isDuplicateEvent) return;
        unawaited(_fetchQueue(silent: true));
      });
      if (_ownsStreamService && !_authService.isDemo) {
        unawaited(_streamService.connect());
      }
      _fetchQueue();
    } else {
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    unawaited(_streamSub?.cancel() ?? Future<void>.value());
    if (_ownsStreamService) {
      unawaited(_streamService.dispose());
    }
    super.dispose();
  }

  bool get _isAuthorized => _authService.checkAccess(UserRole.municipality);

  Future<void> _fetchQueue({bool silent = false}) async {
    if (_refreshInFlight) {
      _refreshQueued = true;
      return;
    }
    _refreshInFlight = true;

    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final resp = await _apiClient.getDuplicateQueue(
        status: _selectedStatus == 'ALL' ? null : _selectedStatus,
        limit: widget.pageSize,
        offset: _offset,
      );
      if (!mounted) return;
      setState(() {
        _items = resp.items;
        _total = resp.total;
        _suspectedCount = resp.suspectedCount;
        _confirmedCount = resp.confirmedCount;
        _dismissedCount = resp.dismissedCount;
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    } finally {
      _refreshInFlight = false;
      if (_refreshQueued && mounted) {
        _refreshQueued = false;
        unawaited(_fetchQueue(silent: true));
      } else {
        _refreshQueued = false;
      }
    }
  }

  void _selectStatus(String status) {
    if (_selectedStatus == status) return;
    setState(() {
      _selectedStatus = status;
      _offset = 0;
    });
    _fetchQueue();
  }

  void _goToPage(int newOffset) {
    setState(() {
      _offset = newOffset;
    });
    _fetchQueue();
  }

  String _formatTimeDelta(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final minutes = seconds ~/ 60;
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final remMin = minutes % 60;
    return remMin == 0 ? '${hours}h' : '${hours}h ${remMin}m';
  }

  String _statusChipLabel(String status, BuildContext context) {
    switch (status) {
      case 'SUSPECTED':
        return context.l10n.dupStatusSuspected;
      case 'CONFIRMED':
        return context.l10n.dupStatusConfirmed;
      case 'DISMISSED':
        return context.l10n.dupStatusDismissed;
      case 'ALL':
        return context.l10n.municipalFilterAll;
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthorized) {
      return UnauthorizedScreen(
        requiredRole: UserRole.municipality,
        userRole: _authService.currentRole,
      );
    }

    final hasPrev = _offset > 0;
    final hasNext = _offset + _items.length < _total;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.dupQueueTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: context.l10n.municipalRefreshQueueTooltip,
            onPressed: _fetchQueue,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFF8FAFC),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.dupQueueCountsSummary(
                    _suspectedCount,
                    _confirmedCount,
                    _dismissedCount,
                  ),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final status in ['SUSPECTED', 'CONFIRMED', 'DISMISSED', 'ALL'])
                      ChoiceChip(
                        label: Text(_statusChipLabel(status, context)),
                        selected: _selectedStatus == status,
                        onSelected: (_) => _selectStatus(status),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchQueue,
              child: _buildBody(),
            ),
          ),
          if (_total > widget.pageSize || _offset > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: hasPrev
                        ? () => _goToPage(
                              (_offset - widget.pageSize).clamp(0, _total),
                            )
                        : null,
                    icon: const Icon(Icons.chevron_left),
                    label: Text(context.l10n.dupPrevious),
                  ),
                  Text(
                    _items.isEmpty
                        ? context.l10n.dupPageEmpty(_total)
                        : context.l10n.dupPageRange(
                            _offset + 1,
                            _offset + _items.length,
                            _total,
                          ),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: hasNext
                        ? () => _goToPage(_offset + widget.pageSize)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                    label: Text(context.l10n.dupNext),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 44,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n.dupLoadErrorTitle,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF475569)),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _fetchQueue,
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.retry),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          EmptyStateView(
            icon: Icons.compare_arrows_rounded,
            title: context.l10n.dupEmptyTitle,
            description: _selectedStatus == 'SUSPECTED'
                ? context.l10n.dupEmptySuspectedDesc
                : context.l10n.dupEmptyFilteredDesc(
                    _statusChipLabel(_selectedStatus, context),
                  ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _items.length,
      itemBuilder: (context, index) => _buildQueueCard(_items[index]),
    );
  }

  Widget _buildQueueCard(DuplicateLinkDetail detail) {
    final link = detail.link;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final reviewed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => MunicipalDuplicateReviewScreen(
                detail: detail,
                apiClient: _apiClient,
                authService: _authService,
              ),
            ),
          );
          if (reviewed == true && mounted) {
            await _fetchQueue();
          }
        },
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
                  _ConfidenceBadge(
                    band: link.confidenceBand,
                    percent: link.confidencePercent,
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      link.rawLinkStatus,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  Text(
                    context.l10n.dupDistanceTimeApart(
                      link.distanceMeters.toStringAsFixed(1),
                      _formatTimeDelta(link.timeDeltaSeconds),
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${link.incidentLowId} ↔ ${link.incidentHighId}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (link.matchReasons.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: link.matchReasons
                      .map(
                        (r) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            r,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 10),
              if (detail.incidentLow != null)
                _IncidentSummaryLine(summary: detail.incidentLow!),
              if (detail.incidentHigh != null) ...[
                const SizedBox(height: 6),
                _IncidentSummaryLine(summary: detail.incidentHigh!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfidenceBadge extends StatelessWidget {
  final DuplicateConfidenceLevel band;
  final int percent;

  const _ConfidenceBadge({required this.band, required this.percent});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    switch (band) {
      case DuplicateConfidenceLevel.high:
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        break;
      case DuplicateConfidenceLevel.medium:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        break;
      case DuplicateConfidenceLevel.low:
      case DuplicateConfidenceLevel.unknown:
        bg = const Color(0xFFE0F2FE);
        fg = const Color(0xFF0369A1);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '${band.wireValue} ($percent%)',
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _IncidentSummaryLine extends StatelessWidget {
  final DuplicateIncidentSummary summary;

  const _IncidentSummaryLine({required this.summary});

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat(
      'MMM d, HH:mm',
      DomainL10n.safeDateFormatLocale(context),
    ).format(summary.createdAt.toLocal());
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            summary.id,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          Text(
            DomainL10n.incidentCategoryLabel(summary.category, context.l10n),
            style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
          ),
          SeverityBadge(severity: summary.severity, isCompact: true),
          StatusBadge(status: summary.status, isCompact: true),
          Text(
            context.l10n.dupSummaryPhotos(timeStr, summary.photoCount),
            style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}
