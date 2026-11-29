import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../models/incident.dart';
import '../../models/incident_stream_event.dart';
import 'incident_stream_service.dart';

class DashboardRealtimeCoordinator with WidgetsBindingObserver {
  final IncidentStreamService streamService;
  final bool _ownsStreamService;
  final Future<void> Function() onRefresh;
  final void Function(IncidentStreamEvent event) onEvent;
  final bool Function() isMounted;
  final bool Function() isDemoMode;
  final Duration pollingInterval;

  StreamSubscription<IncidentStreamEvent>? _eventsSub;
  StreamSubscription<String?>? _resyncSub;
  StreamSubscription<IncidentStreamConnectionStatus>? _statusSub;
  Timer? _pollingTimer;
  bool _isStarted = false;
  bool _isDisposed = false;
  bool _isActive = true;
  bool _pollingRefreshInFlight = false;

  DashboardRealtimeCoordinator({
    IncidentStreamService? streamService,
    required this.onRefresh,
    required this.onEvent,
    required this.isMounted,
    required this.isDemoMode,
    this.pollingInterval = const Duration(seconds: 30),
  })  : streamService = streamService ?? IncidentStreamService(),
        _ownsStreamService = streamService == null;

  @visibleForTesting
  bool get isPollingActive => _pollingTimer?.isActive ?? false;

  void start() {
    if (_isDisposed || _isStarted) return;
    _isStarted = true;
    WidgetsBinding.instance.addObserver(this);

    _eventsSub = streamService.events.listen((event) {
      if (_isDisposed || !isMounted()) return;
      onEvent(event);
    });

    _resyncSub = streamService.resyncRequired.listen((_) {
      if (_isDisposed || !isMounted()) return;
      unawaited(onRefresh());
    });

    _statusSub = streamService.statusStream.listen((_) {
      if (_isDisposed || !isMounted()) return;
      _syncPollingWithStreamStatus();
    });

    if (!isDemoMode()) {
      unawaited(streamService.connect());
    }
    _syncPollingWithStreamStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;
    streamService.handleAppLifecycleState(state);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isActive = false;
      _stopPolling();
    } else if (state == AppLifecycleState.resumed) {
      _isActive = true;
      _syncPollingWithStreamStatus();
    }
  }

  void _syncPollingWithStreamStatus() {
    if (_isDisposed || !_isActive) {
      _stopPolling();
      return;
    }
    if (streamService.isConnected) {
      _stopPolling();
      return;
    }
    _startPollingIfNeeded();
  }

  void _startPollingIfNeeded() {
    if (_pollingTimer != null && _pollingTimer!.isActive) return;
    _pollingTimer = Timer.periodic(pollingInterval, (_) {
      if (_isDisposed ||
          !_isActive ||
          !isMounted() ||
          streamService.isConnected ||
          _pollingRefreshInFlight) {
        return;
      }
      _pollingRefreshInFlight = true;
      unawaited(
        onRefresh().whenComplete(() {
          _pollingRefreshInFlight = false;
        }),
      );
    });
  }

  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _stopPolling();
    await _eventsSub?.cancel();
    await _resyncSub?.cancel();
    await _statusSub?.cancel();
    if (_ownsStreamService) {
      await streamService.dispose();
    }
  }

  static List<Incident> upsertIncident(
    List<Incident> current,
    Incident incoming,
  ) {
    final next = List<Incident>.from(current);
    final idx = next.indexWhere((item) => item.id == incoming.id);
    if (idx >= 0) {
      next[idx] = incoming;
    } else {
      next.insert(0, incoming);
    }
    return next;
  }

  static List<Incident> removeIncidentById(
    List<Incident> current,
    String incidentId,
  ) {
    return current.where((item) => item.id != incidentId).toList();
  }

  static List<Incident> reconcileRestSnapshot(
    List<Incident> restSnapshot,
    Map<String, Incident> liveUpdatesDuringFetch, {
    Set<String> removedIdsDuringFetch = const <String>{},
  }) {
    var result = restSnapshot
        .where((item) => !removedIdsDuringFetch.contains(item.id))
        .toList();

    for (final live in liveUpdatesDuringFetch.values) {
      if (removedIdsDuringFetch.contains(live.id)) continue;
      final idx = result.indexWhere((item) => item.id == live.id);
      if (idx >= 0) {
        if (!live.updatedAt.isBefore(result[idx].updatedAt)) {
          result[idx] = live;
        }
      } else {
        result.insert(0, live);
      }
    }
    return result;
  }
}
