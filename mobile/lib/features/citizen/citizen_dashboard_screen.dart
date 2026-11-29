import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/auth/auth_service.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/network/dashboard_realtime_sync.dart';
import '../../core/network/incident_stream_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/incident.dart';
import '../../models/incident_stream_event.dart';
import '../../widgets/incident_card.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/language_selector_button.dart';
import '../auth/welcome_screen.dart';
import 'citizen_alerts_screen.dart';
import 'citizen_report_screen.dart';
import 'citizen_report_detail_screen.dart';

class CitizenDashboardScreen extends StatefulWidget {
  final String reporterName;
  final ApiClient? apiClient;
  final AuthService? authService;
  final IncidentStreamService? streamService;
  final Duration pollingInterval;

  const CitizenDashboardScreen({
    super.key,
    required this.reporterName,
    this.apiClient,
    this.authService,
    this.streamService,
    this.pollingInterval = const Duration(seconds: 30),
  });

  @override
  State<CitizenDashboardScreen> createState() => _CitizenDashboardScreenState();
}

class _CitizenDashboardScreenState extends State<CitizenDashboardScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final DashboardRealtimeCoordinator _realtime;
  List<Incident> _incidents = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _activeFilter = 'ALL'; // 'ALL', 'ACTIVE', 'RESOLVED', 'MINE'
  final TextEditingController _searchController = TextEditingController();
  bool _fetchInFlight = false;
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
    if (!mounted || !event.eventType.isIncidentLifecycle) return;
    final incoming = event.incident;
    if (incoming != null) {
      if (_fetchInFlight) {
        _liveUpdatesDuringFetch[incoming.id] = incoming;
      }
      setState(() {
        _incidents = DashboardRealtimeCoordinator.upsertIncident(
          _incidents,
          incoming,
        );
      });
    } else if (event.incidentId != null) {
      unawaited(_fetchIncidents(silent: true));
    }
  }

  Future<void> _fetchIncidents({bool silent = false}) async {
    if (_fetchInFlight && silent) return;
    _fetchInFlight = true;
    _liveUpdatesDuringFetch.clear();

    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final incidents = await _apiClient.getIncidents();
      if (!mounted) return;
      final reconciled = DashboardRealtimeCoordinator.reconcileRestSnapshot(
        incidents,
        _liveUpdatesDuringFetch,
      );
      setState(() {
        _incidents = reconciled;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    } finally {
      _fetchInFlight = false;
      _liveUpdatesDuringFetch.clear();
    }
  }

  bool get _isAnonymousUser {
    final name = widget.reporterName.trim().toLowerCase();
    return name.isEmpty || name == 'citizen anonymous' || name == 'citizen';
  }

  List<Incident> _getFilteredIncidents() {
    final query = _searchController.text.trim().toLowerCase();

    return _incidents.where((item) {
      // 1. Tab filter
      if (_activeFilter == 'ACTIVE') {
        if (item.status == 'RESOLVED' || item.status == 'REJECTED') {
          return false;
        }
      } else if (_activeFilter == 'RESOLVED') {
        if (item.status != 'RESOLVED') {
          return false;
        }
      } else if (_activeFilter == 'MINE') {
        if (_isAnonymousUser) {
          // Anonymous reports are unlinked to protect privacy; they cannot claim
          // all other anonymous submissions across all citizens as "MINE".
          return false;
        }
        final reporter = widget.reporterName.trim().toLowerCase();
        final itemReporter = (item.reporterName ?? '').trim().toLowerCase();
        if (!itemReporter.contains(reporter)) {
          return false;
        }
      }

      // 2. Search query filter
      if (query.isNotEmpty) {
        final idMatch = item.id.toLowerCase().contains(query);
        final catMatch = item.category.toLowerCase().contains(query);
        final descMatch = item.description.toLowerCase().contains(query);
        if (!idMatch && !catMatch && !descMatch) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Widget _buildEmptyState() {
    final l10n = context.l10n;
    if (_searchController.text.trim().isNotEmpty) {
      return EmptyStateView(
        icon: Icons.search_off_rounded,
        title: l10n.citizenEmptySearchTitle,
        description: l10n.citizenEmptySearchDesc(_searchController.text.trim()),
      );
    }
    if (_activeFilter == 'MINE') {
      if (_isAnonymousUser) {
        return EmptyStateView(
          icon: Icons.lock_outline_rounded,
          title: l10n.citizenEmptyAnonTitle,
          description: l10n.citizenEmptyAnonDesc,
        );
      }
      return EmptyStateView(
        icon: Icons.assignment_outlined,
        title: l10n.citizenEmptyMineTitle,
        description: l10n.citizenEmptyMineDesc(widget.reporterName),
      );
    }
    if (_activeFilter == 'ACTIVE') {
      return EmptyStateView(
        icon: Icons.check_circle_outline,
        title: l10n.citizenEmptyActiveTitle,
        description: l10n.citizenEmptyActiveDesc,
      );
    }
    if (_activeFilter == 'RESOLVED') {
      return EmptyStateView(
        icon: Icons.task_alt_rounded,
        title: l10n.citizenEmptyResolvedTitle,
        description: l10n.citizenEmptyResolvedDesc,
      );
    }
    return EmptyStateView(
      icon: Icons.check_circle_outline,
      title: l10n.citizenEmptyAllTitle,
      description: l10n.citizenEmptyAllDesc,
    );
  }

  void _showLogoutDialog() {
    final l10n = context.l10n;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.citizenLogoutTitle),
        content: Text(l10n.citizenLogoutContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () {
              Navigator.pop(ctx);
              _authService.logout();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                (route) => false,
              );
            },
            child: Text(l10n.citizenLogoutButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasData = _incidents.isNotEmpty;
    final bool isStale = _errorMessage != null && hasData;

    final activeCount = _incidents.where((i) => i.status != 'RESOLVED' && i.status != 'REJECTED').length;
    final resolvedCount = _incidents.where((i) => i.status == 'RESOLVED').length;
    final assignedCrewCount = _incidents.where((i) =>
        (i.status == 'ASSIGNED' || i.status == 'INVESTIGATING') &&
        (i.assignedTo != null && i.assignedTo!.trim().isNotEmpty)).length;

    final activeDisplay = hasData ? '$activeCount' : (_isLoading ? '...' : '--');
    final crewDisplay = hasData ? '$assignedCrewCount' : (_isLoading ? '...' : '--');
    final resolvedDisplay = hasData ? '$resolvedCount' : (_isLoading ? '...' : '--');

    final l10n = context.l10n;
    final filteredIncidents = _getFilteredIncidents();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.citizenPortalTitle),
        actions: [
          const LanguageSelectorButton(),
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            tooltip: l10n.citizenAlertsTooltip,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CitizenAlertsScreen(apiClient: _apiClient),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.citizenRefreshReportsTooltip,
            onPressed: _fetchIncidents,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.citizenLogoutButton,
            onPressed: _showLogoutDialog,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF0284C7),
        icon: const Icon(Icons.add_a_photo_rounded, color: Colors.white),
        label: Text(l10n.citizenReportHazardFab, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => CitizenReportScreen(reporterName: widget.reporterName),
            ),
          );
          if (created == true) {
            _fetchIncidents();
          }
        },
      ),
      body: RefreshIndicator(
        onRefresh: _fetchIncidents,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppTheme.primaryNavy,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.citizenWelcomeUser(
                                  widget.reporterName.isEmpty
                                      ? l10n.citizenDefaultRoleLabel
                                      : widget.reporterName,
                                ),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.citizenBasinSubtitle,
                                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFF334155)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.shield_outlined, size: 14, color: Color(0xFF38BDF8)),
                              const SizedBox(width: 4),
                              Text(l10n.citizenLiveSentinelBadge, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF38BDF8))),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Quick KPI Counts
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFF334155)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.citizenKpiActiveHazards, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(
                                  activeDisplay,
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF38BDF8)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFF334155)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.citizenKpiCrewAssigned, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(
                                  crewDisplay,
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFFFBBF24)),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFF334155)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.citizenKpiResolved, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
                                const SizedBox(height: 4),
                                Text(
                                  resolvedDisplay,
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF4ADE80)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (isStale)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.sync_problem_rounded, size: 18, color: Color(0xFFD97706)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.citizenSyncWarningCached(_errorMessage!),
                          style: const TextStyle(fontSize: 11, color: Color(0xFF92400E)),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, size: 16, color: Color(0xFFD97706)),
                        onPressed: _fetchIncidents,
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // Search & Filter Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // Search Bar
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: l10n.citizenSearchHint,
                        prefixIcon: const Icon(Icons.search, size: 20, color: Color(0xFF64748B)),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 10),

                    // Filter Chips Row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('ALL', hasData ? l10n.citizenFilterAllReportsCount(_incidents.length) : l10n.citizenFilterAllReports),
                          const SizedBox(width: 6),
                          _buildFilterChip('ACTIVE', hasData ? l10n.citizenFilterActiveHazardsCount(activeCount) : l10n.citizenFilterActiveHazards),
                          const SizedBox(width: 6),
                          _buildFilterChip('RESOLVED', hasData ? l10n.citizenFilterResolvedCount(resolvedCount) : l10n.citizenFilterResolved),
                          const SizedBox(width: 6),
                          _buildFilterChip('MINE', l10n.citizenFilterMySubmissions),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Incident Feed Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.citizenFeedHeader,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF475569),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Text(
                      l10n.citizenFeedShownCount(filteredIncidents.length),
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Incident List or State Views
              if (_isLoading && !hasData)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_errorMessage != null && !hasData)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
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
                        ElevatedButton.icon(
                          icon: const Icon(Icons.refresh, size: 16),
                          onPressed: _fetchIncidents,
                          label: Text(l10n.citizenRetryConnection),
                        ),
                      ],
                    ),
                  ),
                )
              else if (filteredIncidents.isEmpty)
                _buildEmptyState()
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredIncidents.length,
                  itemBuilder: (context, index) {
                    final item = filteredIncidents[index];
                    return IncidentCard(
                      incident: item,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CitizenReportDetailScreen(
                              incidentId: item.id,
                              apiClient: _apiClient,
                              authService: _authService,
                              streamService: _realtime.streamService,
                            ),
                          ),
                        );
                        _fetchIncidents();
                      },
                    );
                  },
                ),

              const SizedBox(height: 80), // Padding for floating action button
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _activeFilter == key;
    return ChoiceChip(
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.white : const Color(0xFF334155),
      ),
      selected: isSelected,
      selectedColor: const Color(0xFF0284C7),
      backgroundColor: Colors.white,
      side: BorderSide(color: isSelected ? const Color(0xFF0284C7) : const Color(0xFFCBD5E1)),
      onSelected: (val) {
        if (val) {
          setState(() {
            _activeFilter = key;
          });
        }
      },
    );
  }
}
