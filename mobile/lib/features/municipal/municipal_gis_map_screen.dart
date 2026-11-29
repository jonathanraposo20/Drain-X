import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/auth/auth_service.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/network/incident_stream_service.dart';
import '../../models/gis_hotspot.dart';
import '../../models/incident.dart';
import '../../models/incident_stream_event.dart';
import '../../models/user_session.dart';
import '../../widgets/drainx_map_widget.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_badge.dart';
import 'municipal_incident_detail_screen.dart';

class MunicipalGisMapScreen extends StatefulWidget {
  final String officerName;
  final ApiClient? apiClient;
  final AuthService? authService;
  final IncidentStreamService? streamService;

  const MunicipalGisMapScreen({
    super.key,
    required this.officerName,
    this.apiClient,
    this.authService,
    this.streamService,
  });

  @override
  State<MunicipalGisMapScreen> createState() => _MunicipalGisMapScreenState();
}

class _MunicipalGisMapScreenState extends State<MunicipalGisMapScreen> {
  static const Duration _viewportDebounce = Duration(milliseconds: 450);

  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final IncidentStreamService? _streamService;

  final MapController _mapController = MapController();
  StreamSubscription<IncidentStreamEvent>? _eventSub;
  StreamSubscription<String?>? _resyncSub;
  Timer? _debounceTimer;

  LatLngBounds? _currentBounds;
  int _fetchGeneration = 0;
  bool _isLoading = true;
  bool _isFetchingInFlight = false;
  String? _errorMessage;
  String? _hotspotErrorMessage;

  List<Incident> _incidents = [];
  List<HotspotCell> _hotspots = [];
  String _aggregationNote =
      'Aggregated from verified/resolved non-demo historical incidents only; does not represent a flood-risk prediction.';

  String _selectedStatus = 'ALL';
  String _selectedCategory = 'ALL';
  String _selectedSeverity = 'ALL';
  bool _showHotspots = true;
  int _minHotspotCount = 1;
  String? _selectedIncidentId;

  static const List<String> _statusOptions = [
    'ALL',
    'REPORTED',
    'VERIFIED',
    'ASSIGNED',
    'INVESTIGATING',
    'RESOLVED',
  ];

  static const List<String> _categoryOptions = [
    'ALL',
    'FLOODING',
    'WATERLOGGING',
    'DRAIN_BLOCKAGE',
    'DRAIN_OVERFLOW',
    'MANHOLE_DAMAGE',
    'INFRASTRUCTURE_DAMAGE',
    'OTHER',
  ];

  static const List<String> _severityOptions = [
    'ALL',
    'LOW',
    'MEDIUM',
    'HIGH',
    'CRITICAL',
  ];

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _apiClient = widget.apiClient ?? ApiClient(authService: _authService);
    _streamService = widget.streamService;

    final stream = _streamService;
    if (stream != null) {
      _eventSub = stream.events.listen(_handleStreamEvent);
      _resyncSub = stream.resyncRequired.listen((_) {
        _fetchMapData(bounds: _currentBounds);
      });
    }

    _fetchMapData();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _eventSub?.cancel();
    _resyncSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  bool get _isAuthorizedMunicipal {
    final role = _authService.currentRole;
    return role == UserRole.municipality;
  }

  void _onBoundsChanged(LatLngBounds bounds) {
    _currentBounds = bounds;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_viewportDebounce, () {
      if (mounted && !_isFetchingInFlight) {
        _fetchMapData(bounds: bounds);
      }
    });
  }

  Future<void> _fetchMapData({LatLngBounds? bounds}) async {
    if (!mounted) return;
    final activeBounds = bounds ?? _currentBounds;
    final gen = ++_fetchGeneration;

    setState(() {
      _isLoading = _incidents.isEmpty;
      _isFetchingInFlight = true;
      _errorMessage = null;
      _hotspotErrorMessage = null;
    });

    try {
      final minLat = activeBounds?.south;
      final maxLat = activeBounds?.north;
      final minLng = activeBounds?.west;
      final maxLng = activeBounds?.east;

      final queueFuture = _apiClient.getMunicipalQueue(
        status: _selectedStatus,
        category: _selectedCategory,
        severity: _selectedSeverity,
        minLat: minLat,
        maxLat: maxLat,
        minLng: minLng,
        maxLng: maxLng,
        limit: 100,
      );

      Future<HistoricalHotspotsResponse?> hotspotFuture;
      if (_showHotspots && !_authService.isDemo && _isAuthorizedMunicipal) {
        hotspotFuture = _apiClient
            .getHistoricalHotspots(
              minLat: minLat,
              maxLat: maxLat,
              minLng: minLng,
              maxLng: maxLng,
              category: _selectedCategory,
              severity: _selectedSeverity,
              minCount: _minHotspotCount,
              limit: 100,
            )
            .then<HistoricalHotspotsResponse?>((v) => v)
            .catchError((Object err) {
          if (mounted && gen == _fetchGeneration) {
            setState(() {
              _hotspotErrorMessage = context.l10n.gisHotspotsUnavailable;
            });
          }
          return null;
        });
      } else {
        hotspotFuture = Future.value(null);
      }

      final queueResult = await queueFuture;
      final hotspotResult = await hotspotFuture;

      if (!mounted || gen != _fetchGeneration) return;

      final rawItems = queueResult['items'] as List<Incident>? ?? const [];
      final validIncidents = rawItems
          .where((i) => i.hasValidCoordinates)
          .where((i) => !_authService.isDemo || i.isDemo || i.status != 'REJECTED')
          .toList();

      setState(() {
        _incidents = validIncidents;
        if (hotspotResult != null) {
          _hotspots = hotspotResult.hotspots
              .where((h) => h.hasValidCoordinates)
              .toList();
          _aggregationNote = hotspotResult.aggregationNote;
        } else if (!_showHotspots || _authService.isDemo) {
          _hotspots = [];
        }
        _isLoading = false;
        _isFetchingInFlight = false;
      });
    } on ApiException catch (e) {
      if (!mounted || gen != _fetchGeneration) return;
      setState(() {
        _isLoading = false;
        _isFetchingInFlight = false;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted || gen != _fetchGeneration) return;
      setState(() {
        _isLoading = false;
        _isFetchingInFlight = false;
        _errorMessage = context.l10n.gisLoadMapError('$e');
      });
    }
  }

  void _handleStreamEvent(IncidentStreamEvent event) {
    if (!mounted) return;
    final inc = event.incident;
    final targetId = inc?.id ?? event.incidentId;
    if (targetId == null) return;

    if (event.eventType == IncidentStreamEventType.incidentRejected ||
        event.eventType == IncidentStreamEventType.duplicateReviewed) {
      setState(() {
        _incidents.removeWhere((i) => i.id == targetId);
      });
      return;
    }

    if (inc == null) return;

    final matchesFilters = (_selectedStatus == 'ALL' ||
            inc.status.toUpperCase() == _selectedStatus) &&
        (_selectedCategory == 'ALL' ||
            inc.category.toUpperCase() == _selectedCategory) &&
        (_selectedSeverity == 'ALL' ||
            inc.severity.toUpperCase() == _selectedSeverity);

    final inBounds = _currentBounds == null ||
        (_currentBounds!.contains(LatLng(inc.latitude, inc.longitude)));

    setState(() {
      final idx = _incidents.indexWhere((i) => i.id == inc.id);
      if (!inc.hasValidCoordinates || !matchesFilters || !inBounds) {
        if (idx != -1) _incidents.removeAt(idx);
        return;
      }
      if (idx != -1) {
        _incidents[idx] = inc;
      } else {
        _incidents.insert(0, inc);
      }
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedStatus = 'ALL';
      _selectedCategory = 'ALL';
      _selectedSeverity = 'ALL';
      _showHotspots = true;
      _minHotspotCount = 1;
    });
    _fetchMapData(bounds: _currentBounds);
  }

  Color _incidentColor(Incident incident) {
    switch (incident.severity.toUpperCase()) {
      case 'CRITICAL':
        return const Color(0xFFDC2626);
      case 'HIGH':
        return const Color(0xFFEA580C);
      case 'MEDIUM':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF0284C7);
    }
  }

  void _handleMapTap(LatLng point) {
    if (!_showHotspots || _hotspots.isEmpty) return;

    const distance = Distance();
    HotspotCell? matched;
    double bestMeters = double.infinity;

    for (final cell in _hotspots) {
      final meters = distance.as(
        LengthUnit.Meter,
        point,
        LatLng(cell.centerLatitude, cell.centerLongitude),
      );
      if (meters <= math.max(cell.cellSizeMeters * 0.75, 180.0) &&
          meters < bestMeters) {
        bestMeters = meters;
        matched = cell;
      }
    }

    if (matched != null) {
      _showHotspotSheet(matched);
    }
  }

  void _showIncidentSheet(Incident incident) {
    setState(() => _selectedIncidentId = incident.id);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  incident.id,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(status: incident.status),
                const SizedBox(width: 6),
                SeverityBadge(severity: incident.severity),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              incident.category,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              incident.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 8),
            Text(
              incident.formattedLocation,
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MunicipalIncidentDetailScreen(
                        incidentId: incident.id,
                        officerName: widget.officerName,
                        apiClient: _apiClient,
                        authService: _authService,
                        streamService: _streamService,
                      ),
                    ),
                  );
                  if (updated == true) {
                    _fetchMapData(bounds: _currentBounds);
                  }
                },
                icon: const Icon(Icons.open_in_new),
                label: Text(context.l10n.gisInspectTriageButton),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHotspotSheet(HotspotCell cell) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.blur_on, color: Color(0xFFD97706)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.gisHotspotTitle(cell.hotspotId),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.gisHotspotStats(
                cell.incidentCount,
                cell.cellSizeMeters.toInt(),
              ),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            if (cell.categoryCounts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                context.l10n.gisHotspotCategories,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: cell.categoryCounts.entries
                    .map(
                      (e) => Chip(
                        label: Text(
                          '${DomainL10n.incidentCategoryLabel(e.key, context.l10n)}: ${e.value}',
                          style: const TextStyle(fontSize: 10),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
            if (cell.severityCounts.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                context.l10n.gisHotspotSeverities,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: cell.severityCounts.entries
                    .map(
                      (e) => Chip(
                        label: Text(
                          '${DomainL10n.severityLabel(e.key, context.l10n)}: ${e.value}',
                          style: const TextStyle(fontSize: 10),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              _aggregationNote,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF64748B),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final markers = _incidents
        .map(
          (i) => DrainXMapMarker(
            id: i.id,
            point: LatLng(i.latitude, i.longitude),
            color: _incidentColor(i),
            icon: Icons.location_on,
            label: '${i.id} (${i.severity})',
          ),
        )
        .toList();

    final hotspotCircles = _showHotspots
        ? _hotspots
            .map(
              (h) => CircleMarker(
                point: LatLng(h.centerLatitude, h.centerLongitude),
                radius: (h.cellSizeMeters / 2).clamp(40.0, 400.0),
                useRadiusInMeter: true,
                color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
                borderColor: const Color(0xFFD97706),
                borderStrokeWidth: 2,
              ),
            )
            .toList()
        : const <CircleMarker>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.gisMapTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: context.l10n.gisRefreshMapTooltip,
            onPressed: () => _fetchMapData(bounds: _currentBounds),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_authService.isDemo)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: const Color(0xFFFEF3C7),
                child: Text(
                  context.l10n.gisDemoBanner,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF92400E)),
                ),
              ),
            if (_hotspotErrorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: const Color(0xFFFFFBEB),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _hotspotErrorMessage!,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF92400E)),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _fetchMapData(bounds: _currentBounds),
                      child: Text(context.l10n.retry, style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ),
            // Compact filter bar
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    DropdownButton<String>(
                      value: _selectedStatus,
                      underline: const SizedBox.shrink(),
                      items: _statusOptions
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  context.l10n.gisFilterStatus(
                                    s == 'ALL'
                                        ? context.l10n.municipalFilterAll
                                        : DomainL10n.incidentStatusLabel(
                                            s,
                                            context.l10n,
                                          ),
                                  ),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() => _selectedStatus = val);
                        _fetchMapData(bounds: _currentBounds);
                      },
                    ),
                    const SizedBox(width: 10),
                    DropdownButton<String>(
                      value: _selectedCategory,
                      underline: const SizedBox.shrink(),
                      items: _categoryOptions
                          .map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(
                                  context.l10n.gisFilterCategory(
                                    c == 'ALL'
                                        ? context.l10n.municipalFilterAll
                                        : DomainL10n.incidentCategoryLabel(
                                            c,
                                            context.l10n,
                                          ),
                                  ),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() => _selectedCategory = val);
                        _fetchMapData(bounds: _currentBounds);
                      },
                    ),
                    const SizedBox(width: 10),
                    DropdownButton<String>(
                      value: _selectedSeverity,
                      underline: const SizedBox.shrink(),
                      items: _severityOptions
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(
                                  context.l10n.gisFilterSeverity(
                                    s == 'ALL'
                                        ? context.l10n.municipalFilterAll
                                        : DomainL10n.severityLabel(
                                            s,
                                            context.l10n,
                                          ),
                                  ),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() => _selectedSeverity = val);
                        _fetchMapData(bounds: _currentBounds);
                      },
                    ),
                    const SizedBox(width: 10),
                    FilterChip(
                      label: Text(context.l10n.gisFilterHotspots, style: const TextStyle(fontSize: 11)),
                      selected: _showHotspots,
                      onSelected: (val) {
                        setState(() => _showHotspots = val);
                        _fetchMapData(bounds: _currentBounds);
                      },
                    ),
                    if (_showHotspots) ...[
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        value: _minHotspotCount,
                        underline: const SizedBox.shrink(),
                        items: const [1, 2, 3, 5]
                            .map((n) => DropdownMenuItem(
                                  value: n,
                                  child: Text(
                                    context.l10n.gisFilterMinCount(n),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _minHotspotCount = val);
                          _fetchMapData(bounds: _currentBounds);
                        },
                      ),
                    ],
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: _resetFilters,
                      icon: const Icon(Icons.clear_all, size: 16),
                      label: Text(context.l10n.gisFilterReset, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (_isLoading && _incidents.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (_errorMessage != null && _incidents.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_errorMessage!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () =>
                                  _fetchMapData(bounds: _currentBounds),
                              child: Text(context.l10n.retry),
                            ),
                          ],
                        ),
                      );
                    }
                    return Stack(
                      children: [
                        DrainXMapWidget(
                          height: constraints.maxHeight,
                          mapController: _mapController,
                          markers: markers,
                          circles: hotspotCircles,
                          selectedMarkerId: _selectedIncidentId,
                          onBoundsChanged: _onBoundsChanged,
                          onTap: _handleMapTap,
                          onMarkerTap: (marker) {
                            final match = _incidents
                                .where((i) => i.id == marker.id)
                                .firstOrNull;
                            if (match != null) _showIncidentSheet(match);
                          },
                        ),
                        if (_incidents.isEmpty && _hotspots.isEmpty)
                          Positioned(
                            bottom: 36,
                            left: 16,
                            right: 16,
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Text(
                                  context.l10n.gisEmptyViewport,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n.gisLiveIncidentsCount(_incidents.length),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    context.l10n.gisHotspotCellsCount(_hotspots.length),
                    style: const TextStyle(fontSize: 11, color: Color(0xFFB45309)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
