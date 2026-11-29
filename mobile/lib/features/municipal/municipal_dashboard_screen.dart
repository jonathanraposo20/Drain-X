import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/auth/auth_service.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/network/dashboard_realtime_sync.dart';
import '../../core/network/incident_stream_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/incident.dart';
import '../../models/incident_stream_event.dart';
import '../../widgets/incident_card.dart';
import '../../widgets/kpi_card.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/language_selector_button.dart';
import '../auth/welcome_screen.dart';
import 'municipal_alerts_screen.dart';
import 'municipal_duplicate_queue_screen.dart';
import 'municipal_gis_map_screen.dart';
import 'municipal_incident_detail_screen.dart';

class MunicipalDashboardScreen extends StatefulWidget {
  final String officerName;
  final ApiClient? apiClient;
  final AuthService? authService;
  final IncidentStreamService? streamService;
  final Duration pollingInterval;

  const MunicipalDashboardScreen({
    super.key,
    required this.officerName,
    this.apiClient,
    this.authService,
    this.streamService,
    this.pollingInterval = const Duration(seconds: 30),
  });

  @override
  State<MunicipalDashboardScreen> createState() => _MunicipalDashboardScreenState();
}

class _MunicipalDashboardScreenState extends State<MunicipalDashboardScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final DashboardRealtimeCoordinator _realtime;
  List<Incident> _incidents = [];
  Map<String, dynamic>? _backendKpis;
  bool _isLoading = true;
  String? _errorMessage;
  bool _isUnauthorized = false;
  bool _isSessionExpired = false;

  String _selectedStatusFilter = 'ALL';
  String _selectedSeverityFilter = 'ALL';
  String _selectedSourceFilter = 'ALL';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  bool _municipalRefreshInFlight = false;
  bool _municipalRefreshQueued = false;
  bool _kpiRefreshInFlight = false;
  bool _kpiRefreshQueued = false;
  final Map<String, Incident> _liveUpdatesDuringFetch = <String, Incident>{};

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _authService = widget.authService ?? AuthService();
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

  Future<void> _initializeDataAndRealtime() async {
    await _fetchIncidents();
    if (!mounted) return;
    _realtime.start();
  }

  @override
  void dispose() {
    unawaited(_realtime.dispose());
    _searchController.dispose();
    super.dispose();
  }

  void _handleStreamEvent(IncidentStreamEvent event) {
    if (!mounted) return;
    if (event.eventType.isDuplicateEvent) {
      unawaited(_fetchIncidents(silent: true));
      return;
    }
    if (!event.eventType.isIncidentLifecycle) return;

    final incoming = event.incident;
    if (incoming != null) {
      if (_municipalRefreshInFlight) {
        _liveUpdatesDuringFetch[incoming.id] = incoming;
      }
      setState(() {
        _incidents = DashboardRealtimeCoordinator.upsertIncident(
          _incidents,
          incoming,
        );
      });
      unawaited(_refreshMunicipalKpis());
    } else {
      unawaited(_fetchIncidents(silent: true));
    }
  }

  Future<void> _refreshMunicipalKpis() async {
    if (_kpiRefreshInFlight) {
      _kpiRefreshQueued = true;
      return;
    }
    _kpiRefreshInFlight = true;
    try {
      final kpiData = await _apiClient.getMunicipalKpis();
      if (!mounted) return;
      setState(() {
        _backendKpis = kpiData;
      });
    } catch (_) {
      // Soft fallback to local KPI derivation
    } finally {
      _kpiRefreshInFlight = false;
      if (_kpiRefreshQueued && mounted) {
        _kpiRefreshQueued = false;
        unawaited(_refreshMunicipalKpis());
      } else {
        _kpiRefreshQueued = false;
      }
    }
  }

  Future<void> _fetchIncidents({bool silent = false}) async {
    if (_municipalRefreshInFlight) {
      _municipalRefreshQueued = true;
      return;
    }
    _municipalRefreshInFlight = true;
    _liveUpdatesDuringFetch.clear();

    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _isUnauthorized = false;
        _isSessionExpired = false;
      });
    }

    try {
      // 1. Attempt authoritative backend KPI retrieval
      try {
        final kpiData = await _apiClient.getMunicipalKpis();
        _backendKpis = kpiData;
      } catch (_) {
        // Soft fallback to queue-derived KPIs if running in offline test mock
      }

      // 2. Fetch queue items from backend
      List<Incident> items = [];
      try {
        final queueData = await _apiClient.getMunicipalQueue(
          status: _selectedStatusFilter != 'ALL' ? _selectedStatusFilter : null,
          severity: _selectedSeverityFilter != 'ALL' ? _selectedSeverityFilter : null,
          search: _searchQuery.isNotEmpty ? _searchQuery : null,
        );
        items = queueData['items'] as List<Incident>;
      } catch (_) {
        // Fallback to general getIncidents if queue endpoint not mocked in simple tests
        items = await _apiClient.getIncidents(
          status: _selectedStatusFilter != 'ALL' ? _selectedStatusFilter : null,
          severity: _selectedSeverityFilter != 'ALL' ? _selectedSeverityFilter : null,
        );
      }

      if (!mounted) return;
      final reconciled = DashboardRealtimeCoordinator.reconcileRestSnapshot(
        items,
        _liveUpdatesDuringFetch,
      );
      setState(() {
        _incidents = reconciled;
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _errorMessage = e.message;
        _isSessionExpired = (e.statusCode == 401);
        _isUnauthorized = (e.statusCode == 403);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    } finally {
      _municipalRefreshInFlight = false;
      _liveUpdatesDuringFetch.clear();
      if (_municipalRefreshQueued && mounted) {
        _municipalRefreshQueued = false;
        unawaited(_fetchIncidents(silent: true));
      } else {
        _municipalRefreshQueued = false;
      }
    }
  }

  List<Incident> get _filteredIncidents {
    return _incidents.filterBy(
      status: _selectedStatusFilter,
      severity: _selectedSeverityFilter,
      source: _selectedSourceFilter,
      query: _searchQuery,
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _backendKpis?['total_incidents'] ?? _incidents.length;
    final open = _backendKpis?['open_incidents'] ??
        _incidents.where((i) => i.status != 'RESOLVED' && i.status != 'REJECTED').length;
    final criticalOrHigh = _backendKpis?['critical_or_high_incidents'] ??
        _incidents.where((i) => (i.severity == 'CRITICAL' || i.severity == 'HIGH') && i.status != 'RESOLVED' && i.status != 'REJECTED').length;
    final assigned = _backendKpis?['assigned_incidents'] ??
        _incidents.where((i) => i.assignedTo != null && i.assignedTo!.isNotEmpty && i.status != 'RESOLVED' && i.status != 'REJECTED').length;
    final resolved = _backendKpis?['resolved_incidents'] ??
        _incidents.where((i) => i.status == 'RESOLVED').length;
    final genuineCount = _backendKpis?['genuine_incidents_count'] ??
        _incidents.where((i) => !i.isDemo).length;
    final demoCount = _backendKpis?['demo_incidents_count'] ??
        _incidents.where((i) => i.isDemo).length;

    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.municipalOperationsTitle),
        actions: [
          const LanguageSelectorButton(),
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: l10n.municipalGisMapTooltip,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MunicipalGisMapScreen(
                    officerName: widget.officerName,
                    apiClient: _apiClient,
                    authService: _authService,
                    streamService: _realtime.streamService,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.compare_arrows_rounded),
            tooltip: l10n.municipalDuplicateQueueTooltip,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MunicipalDuplicateQueueScreen(
                    apiClient: _apiClient,
                    authService: _authService,
                    streamService: _realtime.streamService,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            tooltip: l10n.municipalManageAlertsTooltip,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MunicipalAlertsScreen(
                    apiClient: _apiClient,
                    authService: _authService,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.municipalRefreshQueueTooltip,
            onPressed: _fetchIncidents,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.citizenLogoutButton,
            onPressed: () {
              _authService.logout();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchIncidents,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Officer Identity Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: const Color(0xFF1E1B4B),
                child: Row(
                  children: [
                    const Icon(Icons.shield, size: 20, color: Color(0xFF818CF8)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.officerName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF312E81),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFF6366F1)),
                      ),
                      child: Text(
                        l10n.municipalPanajiBasinBadge,
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFFA5B4FC)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // KPI Metrics Grid
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = (constraints.maxWidth - 8) / 2;

                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: KpiCard(
                            title: l10n.municipalKpiTotalTickets,
                            value: '$total',
                            icon: Icons.assignment_outlined,
                            accentColor: const Color(0xFF0284C7),
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: KpiCard(
                            title: l10n.municipalKpiActiveOpen,
                            value: '$open',
                            icon: Icons.hourglass_top,
                            accentColor: const Color(0xFF2563EB),
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: KpiCard(
                            title: l10n.municipalKpiCriticalHigh,
                            value: '$criticalOrHigh',
                            icon: Icons.warning_amber_rounded,
                            accentColor: AppTheme.severityCritical,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: KpiCard(
                            title: l10n.municipalKpiCrewsDispatched,
                            value: '$assigned',
                            icon: Icons.groups_outlined,
                            accentColor: const Color(0xFF4F46E5),
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: KpiCard(
                            title: l10n.municipalKpiResolved,
                            value: '$resolved',
                            icon: Icons.check_circle_outline,
                            accentColor: const Color(0xFF16A34A),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              // Audit Transparency & Source Breakdown Banner
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF16A34A),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.municipalGenuineCount(genuineCount),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF9333EA),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.municipalDemoSeedsCount(demoCount),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF6B21A8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Search Box
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val.trim();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: l10n.municipalSearchHint,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
              ),

              const SizedBox(height: 10),

              // Status Filter Chips
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    'ALL',
                    'REPORTED',
                    'VERIFIED',
                    'ASSIGNED',
                    'INVESTIGATING',
                    'RESOLVED',
                  ].map((st) {
                    final isSelected = _selectedStatusFilter == st;
                    final label = st == 'ALL'
                        ? l10n.municipalFilterAll
                        : DomainL10n.incidentStatusLabel(st, l10n);
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(label, style: TextStyle(fontSize: 11, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                        selected: isSelected,
                        selectedColor: const Color(0xFFE0E7FF),
                        checkmarkColor: const Color(0xFF4338CA),
                        backgroundColor: Colors.white,
                        side: BorderSide(color: isSelected ? const Color(0xFF6366F1) : const Color(0xFFCBD5E1)),
                        onSelected: (val) {
                          setState(() {
                            _selectedStatusFilter = st;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 6),

              // Severity Filter Chips
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    'ALL',
                    'CRITICAL',
                    'HIGH',
                    'MEDIUM',
                    'LOW',
                  ].map((sev) {
                    final isSelected = _selectedSeverityFilter == sev;
                    final label = sev == 'ALL'
                        ? l10n.municipalFilterAllSeverities
                        : DomainL10n.severityLabel(sev, l10n);
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(
                          label,
                          style: TextStyle(fontSize: 10, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                        ),
                        selected: isSelected,
                        selectedColor: const Color(0xFFFEE2E2),
                        checkmarkColor: const Color(0xFFDC2626),
                        backgroundColor: Colors.white,
                        side: BorderSide(color: isSelected ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1)),
                        onSelected: (val) {
                          setState(() {
                            _selectedSeverityFilter = sev;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 6),

              // Source Filter Chips
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    'ALL',
                    'CITIZEN',
                    'DEMO',
                    'SENSOR',
                  ].map((src) {
                    final isSelected = _selectedSourceFilter == src;
                    final label = src == 'ALL'
                        ? l10n.municipalFilterAllSources
                        : src == 'DEMO'
                            ? l10n.municipalFilterDemoSeeds
                            : src == 'CITIZEN'
                                ? l10n.sourceCitizen
                                : l10n.sourceSensor;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: Text(
                          label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: const Color(0xFFF3E8FF),
                        checkmarkColor: const Color(0xFF7E22CE),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSelected ? const Color(0xFFA855F7) : const Color(0xFFCBD5E1),
                        ),
                        onSelected: (val) {
                          setState(() {
                            _selectedSourceFilter = src;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 12),

              // Queue Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.municipalQueueHeader,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF475569), letterSpacing: 0.5),
                      ),
                    ),
                    Text(
                      l10n.citizenFeedShownCount(_filteredIncidents.length),
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // UI States
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_isSessionExpired)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    border: Border.all(color: const Color(0xFFF87171)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.lock_clock, color: Color(0xFFDC2626), size: 36),
                      const SizedBox(height: 8),
                      Text(
                        l10n.municipalSessionExpiredTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF991B1B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.municipalSessionExpiredBody,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF7F1D1D)),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          AuthService().logout();
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                            (route) => false,
                          );
                        },
                        child: Text(l10n.municipalReturnToLogin),
                      ),
                    ],
                  ),
                )
              else if (_isUnauthorized)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.gpp_bad, color: Color(0xFFD97706), size: 36),
                      const SizedBox(height: 8),
                      Text(
                        l10n.municipalAccessRestrictedTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.municipalAccessRestrictedBody,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF78350F)),
                      ),
                    ],
                  ),
                )
              else if (_errorMessage != null)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    border: Border.all(color: const Color(0xFFF87171)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 32),
                      const SizedBox(height: 8),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh, size: 16),
                        label: Text(l10n.citizenRetryConnection),
                        onPressed: _fetchIncidents,
                      ),
                    ],
                  ),
                )
              else if (_filteredIncidents.isEmpty)
                EmptyStateView(
                  icon: Icons.inbox_outlined,
                  title: l10n.municipalNoMatchingTickets,
                  description: l10n.municipalNoMatchingTicketsDesc,
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filteredIncidents.length,
                  itemBuilder: (ctx, idx) {
                    final item = _filteredIncidents[idx];
                    return IncidentCard(
                      incident: item,
                      onTap: () async {
                        final updated = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MunicipalIncidentDetailScreen(
                              incidentId: item.id,
                              officerName: widget.officerName,
                              apiClient: _apiClient,
                              authService: _authService,
                              streamService: _realtime.streamService,
                            ),
                          ),
                        );
                        if (updated == true) {
                          _fetchIncidents();
                        }
                      },
                    );
                  },
                ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

extension IncidentFilter on List<Incident> {
  List<Incident> filterBy({
    required String status,
    String severity = 'ALL',
    String source = 'ALL',
    required String query,
  }) {
    return where((i) {
      if (status != 'ALL' && i.status != status) return false;
      if (severity != 'ALL' && i.severity != severity) return false;
      if (source != 'ALL') {
        if (source == 'DEMO' && !i.isDemo) return false;
        if (source == 'CITIZEN' && (i.isDemo || i.source.toUpperCase() != 'CITIZEN')) return false;
        if (source == 'SENSOR' && i.source.toUpperCase() != 'SENSOR') return false;
      }
      if (query.isNotEmpty) {
        final q = query.toLowerCase();
        final matchesId = i.id.toLowerCase().contains(q);
        final matchesDesc = i.description.toLowerCase().contains(q);
        final matchesAssigned = (i.assignedTo ?? '').toLowerCase().contains(q);
        if (!matchesId && !matchesDesc && !matchesAssigned) return false;
      }
      return true;
    }).toList();
  }
}


