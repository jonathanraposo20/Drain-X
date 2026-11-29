import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../models/incident_stream_event.dart';
import 'incident_stream_service.dart';

class IncidentDetailRealtimeSync with WidgetsBindingObserver {
  final String incidentId;
  final IncidentStreamService streamService;
  final bool _ownsStreamService;
  final Future<void> Function({bool silent}) onRefresh;
  final void Function(IncidentStreamEvent event)? onRelevantEvent;
  final bool Function() isMounted;
  final bool Function() isDemoMode;

  StreamSubscription<IncidentStreamEvent>? _eventsSub;
  StreamSubscription<String?>? _resyncSub;
  bool _isStarted = false;
  bool _isDisposed = false;
  bool _refreshInFlight = false;
  bool _refreshQueued = false;

  IncidentDetailRealtimeSync({
    required this.incidentId,
    IncidentStreamService? streamService,
    required this.onRefresh,
    this.onRelevantEvent,
    required this.isMounted,
    required this.isDemoMode,
  })  : streamService = streamService ?? IncidentStreamService(),
        _ownsStreamService = streamService == null;

  bool isEventRelevant(IncidentStreamEvent event) {
    if (event.incidentId == incidentId || event.incident?.id == incidentId) {
      return true;
    }
    final dup = event.duplicateLink;
    if (dup != null) {
      return dup['incident_low_id'] == incidentId ||
          dup['incident_high_id'] == incidentId ||
          dup['primary_incident_id'] == incidentId ||
          dup['duplicate_incident_id'] == incidentId;
    }
    return false;
  }

  void start() {
    if (_isDisposed || _isStarted) return;
    _isStarted = true;
    WidgetsBinding.instance.addObserver(this);

    _eventsSub = streamService.events.listen((event) {
      if (_isDisposed || !isMounted() || !isEventRelevant(event)) return;
      onRelevantEvent?.call(event);
      unawaited(requestRefresh(silent: true));
    });

    _resyncSub = streamService.resyncRequired.listen((_) {
      if (_isDisposed || !isMounted()) return;
      unawaited(requestRefresh(silent: true));
    });

    if (_ownsStreamService && !isDemoMode()) {
      unawaited(streamService.connect());
    }
  }

  Future<void> requestRefresh({bool silent = true}) async {
    if (_isDisposed || !isMounted()) return;
    if (_refreshInFlight) {
      _refreshQueued = true;
      return;
    }
    _refreshInFlight = true;
    try {
      await onRefresh(silent: silent);
    } finally {
      _refreshInFlight = false;
      if (_refreshQueued && !_isDisposed && isMounted()) {
        _refreshQueued = false;
        unawaited(requestRefresh(silent: true));
      } else {
        _refreshQueued = false;
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;
    if (_ownsStreamService) {
      streamService.handleAppLifecycleState(state);
    }
    if (state == AppLifecycleState.resumed && !isDemoMode()) {
      unawaited(requestRefresh(silent: true));
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    await _eventsSub?.cancel();
    await _resyncSub?.cancel();
    if (_ownsStreamService) {
      await streamService.dispose();
    }
  }
}
