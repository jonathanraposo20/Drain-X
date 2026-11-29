import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/routes.dart';
import '../../core/auth/auth_service.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/network/dashboard_realtime_sync.dart';
import '../../core/network/incident_stream_service.dart';
import '../../core/services/worker_sync_service.dart';
import '../../core/storage/worker_offline_store.dart';
import '../../models/incident.dart';
import '../../models/incident_stream_event.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/incident_card.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/language_selector_button.dart';
import '../../widgets/worker_sync_sheet.dart';
import 'worker_incident_detail_screen.dart';

String? _canonicalTeamKey(String? raw) {
  if (raw == null) return null;
  var text = raw.trim().toLowerCase();
  if (text.isEmpty) return null;
  if (text.startsWith('[demo]')) {
    text = text.substring(6).trim();
  }
  final dashIdx = text.indexOf('—');
  if (dashIdx > 0) {
    text = text.substring(0, dashIdx).trim();
  }
  text = text.replaceAll('-', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  return text.isEmpty ? null : text;
}

bool isIncidentAssignedToWorker(
  Incident incident, {
  required String? workerUserId,
  required String? assignedTeam,
}) {
  final cleanUserId = workerUserId?.trim();
  if (cleanUserId != null &&
      cleanUserId.isNotEmpty &&
      incident.assignedWorkerId != null &&
      incident.assignedWorkerId!.trim() == cleanUserId) {
    return true;
  }

  final cleanTeam = assignedTeam?.trim();
  if (cleanTeam == null || cleanTeam.isEmpty) {
    return false;
  }

  final lowerTeam = cleanTeam.toLowerCase();
  if (incident.assignedTeamId != null &&
      incident.assignedTeamId!.trim().toLowerCase() == lowerTeam) {
    return true;
  }
  if (incident.assignedTo != null &&
      incident.assignedTo!.trim().toLowerCase() == lowerTeam) {
    return true;
  }

  final workerTeamKey = _canonicalTeamKey(cleanTeam);
  if (workerTeamKey == null) return false;

  final incTeamIdKey = _canonicalTeamKey(incident.assignedTeamId);
  if (incTeamIdKey != null && incTeamIdKey == workerTeamKey) {
    return true;
  }
  final incAssignedToKey = _canonicalTeamKey(incident.assignedTo);
  if (incAssignedToKey != null && incAssignedToKey == workerTeamKey) {
    return true;
  }

  return false;
}

class WorkerDashboardScreen extends StatefulWidget {
  final String workerName;
  final String assignedTeam;
  final ApiClient? apiClient;
  final AuthService? authService;
  final IncidentStreamService? streamService;
  final WorkerOfflineStore? offlineStore;
  final WorkerSyncService? syncService;
  final Duration pollingInterval;

  const WorkerDashboardScreen({
    super.key,
    required this.workerName,
    required this.assignedTeam,
    this.apiClient,
    this.authService,
    this.streamService,
    this.offlineStore,
    this.syncService,
    this.pollingInterval = const Duration(seconds: 30),
  });

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final WorkerOfflineStore _offlineStore;
  late final WorkerSyncService _syncService;
  late final DashboardRealtimeCoordinator _realtime;
  List<Incident> _incidents = [];
  bool _isLoading = true;
  bool _isShowingCached = false;
  DateTime? _cachedAt;
  String? _errorMessage;
  String _selectedFilter = 'MY_CREW'; // 'MY_CREW' or 'ALL_ACTIVE'

  String? _activeUserId;
  String _activeAssignedTeam = '';
  int _fetchGeneration = 0;
  bool _fetchInFlight = false;
  final Map<String, Incident> _liveUpdatesDuringFetch = <String, Incident>{};
  final Set<String> _removedIdsDuringFetch = <String>{};

  String _resolveAssignedTeam() {
    final sessionTeam = _authService.currentSession?.assignedTeam?.trim();
    if (sessionTeam != null && sessionTeam.isNotEmpty) {
      return sessionTeam;
    }
    return widget.assignedTeam;
  }

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _authService = widget.authService ?? AuthService();
    _offlineStore = widget.offlineStore ?? WorkerOfflineStore.shared;
    _syncService = widget.syncService ?? WorkerSyncService.shared;
    _activeUserId = _authService.currentSession?.userId;
    _activeAssignedTeam = _resolveAssignedTeam();
    _authService.addListener(_handleAuthChange);
    _syncService.addListener(_handleSyncStateChanged);
    _realtime = DashboardRealtimeCoordinator(
      streamService: widget.streamService,
      pollingInterval: widget.pollingInterval,
      onRefresh: () => _fetchIncidents(silent: true),
      onEvent: _handleStreamEvent,
      isMounted: () => mounted,
      isDemoMode: () => _authService.isDemo,
    );
    unawaited(_initializeDataAndRealtime());
  }

  void _handleSyncStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initializeDataAndRealtime() async {
    await _fetchIncidents();
    if (!mounted) return;
    _realtime.start();
  }

  @override
  void dispose() {
    _syncService.removeListener(_handleSyncStateChanged);
    _authService.removeListener(_handleAuthChange);
    unawaited(_realtime.dispose());
    super.dispose();
  }

  void _handleAuthChange() {
    if (!mounted) return;
    final nextSession = _authService.currentSession;
    final nextUserId = nextSession?.userId;
    final nextTeam = nextSession == null
        ? ''
        : (nextSession.assignedTeam?.trim().isNotEmpty == true
            ? nextSession.assignedTeam!.trim()
            : widget.assignedTeam);

    if (nextUserId != _activeUserId || nextTeam != _activeAssignedTeam) {
      final previousUserId = _activeUserId;
      if (previousUserId != null &&
          previousUserId.isNotEmpty &&
          !previousUserId.startsWith('DEMO-')) {
        unawaited(
          _offlineStore
              .clearCachedIncidentsForWorker(workerUserId: previousUserId)
              .catchError((_) {}),
        );
      }
      _fetchGeneration += 1;
      _liveUpdatesDuringFetch.clear();
      _removedIdsDuringFetch.clear();
      _activeUserId = nextUserId;
      _activeAssignedTeam = nextTeam;
      setState(() {
        _incidents = [];
        _isShowingCached = false;
        _cachedAt = null;
        _errorMessage = null;
      });
      if (nextSession != null) {
        unawaited(_fetchIncidents());
      }
    }
  }

  void _handleStreamEvent(IncidentStreamEvent event) {
    if (!mounted || !event.eventType.isIncidentLifecycle) return;

    final incoming = event.incident;
    if (incoming != null) {
      final authorized = _isMyCrewIncident(incoming);
      if (_fetchInFlight) {
        if (authorized) {
          _removedIdsDuringFetch.remove(incoming.id);
          _liveUpdatesDuringFetch[incoming.id] = incoming;
        } else {
          _liveUpdatesDuringFetch.remove(incoming.id);
          _removedIdsDuringFetch.add(incoming.id);
        }
      }
      setState(() {
        _isShowingCached = false;
        if (authorized) {
          _incidents = DashboardRealtimeCoordinator.upsertIncident(
            _incidents,
            incoming,
          );
          final workerId = _authService.currentSession?.userId;
          if (!_authService.isDemo && workerId != null) {
            unawaited(
              _offlineStore
                  .cacheWorkerIncident(
                    workerUserId: workerId,
                    incident: incoming,
                    assignedTeam: _activeAssignedTeam,
                  )
                  .catchError((_) {}),
            );
          }
        } else {
          _incidents = DashboardRealtimeCoordinator.removeIncidentById(
            _incidents,
            incoming.id,
          );
        }
      });
      return;
    }

    final targetId = event.incidentId;
    if (targetId != null &&
        (event.action == 'UNASSIGN' || event.action == 'REASSIGN')) {
      if (_fetchInFlight) {
        _liveUpdatesDuringFetch.remove(targetId);
        _removedIdsDuringFetch.add(targetId);
      }
      setState(() {
        _incidents = DashboardRealtimeCoordinator.removeIncidentById(
          _incidents,
          targetId,
        );
      });
    }
  }

  Future<void> _fetchIncidents({bool silent = false}) async {
    final generation = _fetchGeneration;
    _fetchInFlight = true;
    _liveUpdatesDuringFetch.clear();
    _removedIdsDuringFetch.clear();

    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final incidents = await _apiClient.getIncidents();
      if (!mounted || generation != _fetchGeneration) return;
      final reconciled = DashboardRealtimeCoordinator.reconcileRestSnapshot(
        incidents,
        _liveUpdatesDuringFetch,
        removedIdsDuringFetch: _removedIdsDuringFetch,
      );
      final workerId = _authService.currentSession?.userId;
      if (!_authService.isDemo && workerId != null) {
        final myAssigned = reconciled.where(_isMyCrewIncident).toList();
        try {
          await _offlineStore.cacheWorkerIncidents(
            workerUserId: workerId,
            incidents: myAssigned,
            assignedTeam: _activeAssignedTeam,
            replaceForWorker: true,
          );
          await _syncService.refreshSummary(workerUserId: workerId);
        } catch (_) {}
      }
      if (!mounted || generation != _fetchGeneration) return;
      setState(() {
        _incidents = reconciled;
        _isShowingCached = false;
        _cachedAt = null;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted || generation != _fetchGeneration) return;
      final workerId = _authService.currentSession?.userId;
      final isNetworkFailure = e is ApiException && e.statusCode == 0;
      if (!_authService.isDemo &&
          workerId != null &&
          (isNetworkFailure || !_syncService.isOnline)) {
        try {
          final cached =
              await _offlineStore.getCachedIncidents(workerUserId: workerId);
          final lastSync =
              await _offlineStore.getLastSyncTimestamp(workerUserId: workerId);
          if (!mounted || generation != _fetchGeneration) return;
          if (cached.isNotEmpty) {
            setState(() {
              _incidents = cached.map((c) => c.toIncident()).toList();
              _isShowingCached = true;
              _cachedAt = lastSync;
              _isLoading = false;
              _errorMessage = null;
            });
            return;
          }
        } catch (_) {}
      }
      if (silent) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    } finally {
      if (generation == _fetchGeneration) {
        _fetchInFlight = false;
        _liveUpdatesDuringFetch.clear();
        _removedIdsDuringFetch.clear();
      }
    }
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.workerLogoutTitle),
        content: Text(context.l10n.workerLogoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () {
              Navigator.pop(ctx);
              _authService.logout();
              Navigator.pushNamedAndRemoveUntil(context, AppRoutes.welcome, (route) => false);
            },
            child: Text(context.l10n.citizenLogoutButton, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  bool _isMyCrewIncident(Incident incident) {
    return isIncidentAssignedToWorker(
      incident,
      workerUserId: _authService.currentSession?.userId,
      assignedTeam: _activeAssignedTeam,
    );
  }

  List<Incident> get _filteredIncidents {
    if (_selectedFilter == 'MY_CREW') {
      return _incidents.where(_isMyCrewIncident).toList();
    }
    // All active un-resolved tickets
    return _incidents.where((i) => i.status != 'RESOLVED' && i.status != 'REJECTED').toList();
  }

  @override
  Widget build(BuildContext context) {
    final myCrewCount = _incidents.where(_isMyCrewIncident).length;
    final inProgressCount = _incidents
        .where((i) => _isMyCrewIncident(i) && i.status == 'INVESTIGATING')
        .length;
    final resolvedCount = _incidents
        .where((i) => _isMyCrewIncident(i) && i.status == 'RESOLVED')
        .length;
    final hasAssignedTeam = widget.assignedTeam.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(context.l10n.workerConsoleTitle),
        backgroundColor: const Color(0xFF0F172A),
        actions: [
          const LanguageSelectorButton(),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: context.l10n.workerRefreshTasksTooltip,
            onPressed: _fetchIncidents,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: context.l10n.welcomeLogoutTooltip,
            onPressed: _confirmLogout,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchIncidents,
          child: CustomScrollView(
            slivers: [
              // Top Banner with Worker Badge and Crew
              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  color: const Color(0xFF0F172A),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD97706),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.engineering, size: 22, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.workerName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  hasAssignedTeam ? widget.assignedTeam : context.l10n.workerNoCrewAssigned,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFFBBF24),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFF59E0B)),
                            ),
                            child: Text(
                              context.l10n.workerFieldCrewBadge,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFF59E0B),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Sync Status & Offline Cache Strip
              if (!_authService.isDemo)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Card(
                      elevation: 0,
                      color: _isShowingCached || !_syncService.isOnline
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFF8FAFC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: _isShowingCached || !_syncService.isOnline
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  _syncService.isOnline
                                      ? Icons.cloud_done_outlined
                                      : Icons.cloud_off,
                                  size: 16,
                                  color: _syncService.isOnline
                                      ? const Color(0xFF0F766E)
                                      : const Color(0xFFD97706),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _syncService.isSyncing
                                      ? context.l10n.syncing
                                      : (_syncService.isOnline
                                          ? context.l10n.syncOnline
                                          : context.l10n.syncOffline),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (_isShowingCached) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      context.l10n.workerCachedBadge,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                TextButton(
                                  onPressed: _syncService.isSyncing
                                      ? null
                                      : () => _syncService.syncNow(),
                                  child: Text(
                                    context.l10n.syncNow,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      builder: (_) => WorkerSyncSheet(
                                        store: _offlineStore,
                                        syncService: _syncService,
                                        authService: _authService,
                                      ),
                                    );
                                  },
                                  child: Text(
                                    context.l10n.workerQueueButton,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '${context.l10n.workerSyncSummaryLine((_cachedAt ?? _syncService.lastSyncAt) != null ? DateFormat('MMM d, HH:mm', DomainL10n.safeDateFormatLocale(context)).format((_cachedAt ?? _syncService.lastSyncAt)!.toLocal()) : context.l10n.syncNever, _syncService.pendingOperationCount, _syncService.pendingEvidenceCount)}'
                              '${_syncService.unresolvedConflicts.isNotEmpty ? context.l10n.workerSyncConflictsSuffix(_syncService.unresolvedConflicts.length) : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // KPI Summary Cards
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: KpiCard(
                          title: context.l10n.workerKpiMyTasks,
                          value: myCrewCount.toString(),
                          icon: Icons.assignment_outlined,
                          accentColor: const Color(0xFFD97706),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: KpiCard(
                          title: context.l10n.workerKpiInvestigating,
                          value: inProgressCount.toString(),
                          icon: Icons.search,
                          accentColor: const Color(0xFFF59E0B),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: KpiCard(
                          title: context.l10n.workerKpiResolved,
                          value: resolvedCount.toString(),
                          icon: Icons.check_circle_outline,
                          accentColor: const Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Filter Tabs (My Crew Tasks vs All Active Incidents)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedFilter == 'MY_CREW'
                                ? const Color(0xFFD97706)
                                : const Color(0xFFE2E8F0),
                            foregroundColor: _selectedFilter == 'MY_CREW'
                                ? Colors.white
                                : const Color(0xFF334155),
                            elevation: _selectedFilter == 'MY_CREW' ? 2 : 0,
                          ),
                          onPressed: () => setState(() => _selectedFilter = 'MY_CREW'),
                          child: Text(
                            context.l10n.workerFilterMyCrew(myCrewCount),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedFilter == 'ALL_ACTIVE'
                                ? const Color(0xFFD97706)
                                : const Color(0xFFE2E8F0),
                            foregroundColor: _selectedFilter == 'ALL_ACTIVE'
                                ? Colors.white
                                : const Color(0xFF334155),
                            elevation: _selectedFilter == 'ALL_ACTIVE' ? 2 : 0,
                          ),
                          onPressed: () => setState(() => _selectedFilter = 'ALL_ACTIVE'),
                          child: Text(
                            context.l10n.workerFilterAllActive,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              // Content Area: Loading / Error / Empty / List
              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFFD97706)),
                  ),
                )
              else if (_errorMessage != null)
                SliverFillRemaining(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.cloud_off, size: 48, color: Color(0xFF94A3B8)),
                          const SizedBox(height: 12),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _fetchIncidents,
                            child: Text(context.l10n.citizenRetryConnection),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (_filteredIncidents.isEmpty)
                SliverFillRemaining(
                  child: EmptyStateView(
                    icon: Icons.task_alt,
                    title: _selectedFilter == 'MY_CREW'
                        ? context.l10n.workerEmptyMyCrewTitle
                        : context.l10n.workerEmptyAllActiveTitle,
                    description: _selectedFilter == 'MY_CREW'
                        ? (hasAssignedTeam
                            ? context.l10n.workerEmptyMyCrewWithTeamDesc(widget.assignedTeam)
                            : context.l10n.workerEmptyMyCrewNoTeamDesc)
                        : context.l10n.workerEmptyAllActiveDesc,
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final incident = _filteredIncidents[index];
                      return IncidentCard(
                        incident: incident,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WorkerIncidentDetailScreen(
                                incidentId: incident.id,
                                workerName: widget.workerName,
                                assignedTeam: widget.assignedTeam,
                                apiClient: _apiClient,
                                authService: _authService,
                                streamService: _realtime.streamService,
                                offlineStore: _offlineStore,
                                syncService: _syncService,
                              ),
                            ),
                          );
                          _fetchIncidents();
                        },
                      );
                    },
                    childCount: _filteredIncidents.length,
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }
}
