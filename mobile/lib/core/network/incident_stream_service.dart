import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../models/incident_stream_event.dart';
import '../../models/user_session.dart';
import '../auth/auth_service.dart';
import '../config/api_config.dart';
import 'ws_channel_factory.dart';

enum IncidentStreamConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

typedef WsChannelConnector = WebSocketChannel Function(
  Uri uri, {
  Map<String, String>? headers,
});

class IncidentStreamService {
  final AuthService _authService;
  final WsChannelConnector _channelConnector;
  final bool _useQueryToken;
  final Duration baseReconnectDelay;
  final Duration maxReconnectDelay;
  final double reconnectFactor;
  final Duration? pingIntervalOverride;
  final int maxSeenEventIds;
  final Duration expiryRefreshLeadTime;
  final DateTime Function() _now;
  final Future<bool> Function()? _refreshSessionOverride;

  final StreamController<IncidentStreamEvent> _eventController =
      StreamController<IncidentStreamEvent>.broadcast();
  final StreamController<IncidentStreamInitMessage> _initController =
      StreamController<IncidentStreamInitMessage>.broadcast();
  final StreamController<String?> _resyncController =
      StreamController<String?>.broadcast();
  final StreamController<IncidentStreamConnectionStatus> _statusController =
      StreamController<IncidentStreamConnectionStatus>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _channelSubscription;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  Timer? _expiryTimer;

  IncidentStreamConnectionStatus _status =
      IncidentStreamConnectionStatus.disconnected;
  bool _isDisposed = false;
  bool _isConnecting = false;
  bool _isRefreshingToken = false;
  bool _shouldStayConnected = false;
  bool _isAppActive = true;
  int _reconnectAttempts = 0;

  String? _activeUserId;
  String? _activeToken;
  int? _lastSeqId;
  String? _instanceId;

  final Set<String> _seenEventIds = <String>{};
  final Queue<String> _seenEventOrder = Queue<String>();

  IncidentStreamService({
    AuthService? authService,
    WsChannelConnector? channelConnector,
    bool? useQueryToken,
    this.baseReconnectDelay = const Duration(seconds: 1),
    this.maxReconnectDelay = const Duration(seconds: 30),
    this.reconnectFactor = 2.0,
    this.pingIntervalOverride,
    this.maxSeenEventIds = 500,
    this.expiryRefreshLeadTime = const Duration(seconds: 60),
    DateTime Function()? now,
    Future<bool> Function()? onRefreshSession,
  })  : _authService = authService ?? AuthService(),
        _channelConnector = channelConnector ?? connectWebSocketChannel,
        _useQueryToken = useQueryToken ?? kIsWeb,
        _now = now ?? (() => DateTime.now().toUtc()),
        _refreshSessionOverride = onRefreshSession {
    _authService.addListener(_handleAuthStateChange);
  }

  Stream<IncidentStreamEvent> get events => _eventController.stream;
  Stream<IncidentStreamInitMessage> get initMessages => _initController.stream;
  Stream<String?> get resyncRequired => _resyncController.stream;
  Stream<IncidentStreamConnectionStatus> get statusStream =>
      _statusController.stream;

  IncidentStreamConnectionStatus get status => _status;
  bool get isConnected => _status == IncidentStreamConnectionStatus.connected;
  int? get lastSeqId => _lastSeqId;
  String? get instanceId => _instanceId;

  @visibleForTesting
  int get reconnectAttempts => _reconnectAttempts;

  @visibleForTesting
  bool get hasExpiryTimer => _expiryTimer?.isActive ?? false;

  Future<void> connect() async {
    if (_isDisposed) return;
    _shouldStayConnected = true;

    if (!_isAppActive) return;
    if (_isConnecting || _channel != null) return;

    if (!_authService.isLoggedIn || _authService.isDemo) {
      await _teardownChannel(clearTracking: true);
      _setStatus(IncidentStreamConnectionStatus.disconnected);
      return;
    }

    _isConnecting = true;
    _setStatus(
      _reconnectAttempts > 0
          ? IncidentStreamConnectionStatus.reconnecting
          : IncidentStreamConnectionStatus.connecting,
    );

    try {
      await _authService.ensureValidSession();
    } catch (_) {
      _isConnecting = false;
      await _teardownChannel(clearTracking: true);
      _setStatus(IncidentStreamConnectionStatus.disconnected);
      return;
    }

    if (_isDisposed || !_shouldStayConnected || !_isAppActive) {
      _isConnecting = false;
      return;
    }

    final session = _authService.currentSession;
    final token = _authService.currentToken;
    if (session == null ||
        session.isDemo ||
        token == null ||
        token.isEmpty) {
      _isConnecting = false;
      await _teardownChannel(clearTracking: true);
      _setStatus(IncidentStreamConnectionStatus.disconnected);
      return;
    }

    if (_activeUserId != null && _activeUserId != session.userId) {
      _resetTrackingState();
    }
    _activeUserId = session.userId;
    _activeToken = token;

    final streamUrl = ApiConfig.incidentStreamUrl(
      token: _useQueryToken ? token : null,
      lastSeqId: _lastSeqId,
      lastInstanceId: _instanceId,
    );
    final headers = _useQueryToken
        ? null
        : <String, String>{'Authorization': 'Bearer $token'};

    try {
      final channel = _channelConnector(
        Uri.parse(streamUrl),
        headers: headers,
      );
      _channel = channel;

      _channelSubscription = channel.stream.listen(
        _handleRawMessage,
        onError: (_) => _handleConnectionClosed(),
        onDone: _handleConnectionClosed,
        cancelOnError: true,
      );

      await channel.ready;
      _scheduleTokenExpiryTimer(session);
    } catch (_) {
      _isConnecting = false;
      await _teardownChannel(clearTracking: false);
      _scheduleReconnect();
      return;
    }

    _isConnecting = false;
  }

  void handleAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;

    if (state == AppLifecycleState.resumed) {
      _isAppActive = true;
      if (_shouldStayConnected && _channel == null && !_isConnecting) {
        _reconnectTimer?.cancel();
        _reconnectTimer = null;
        unawaited(connect());
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isAppActive = false;
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      _cancelExpiryTimer();
      unawaited(_teardownChannel(clearTracking: false));
      _setStatus(IncidentStreamConnectionStatus.disconnected);
    }
  }

  Future<void> disconnect({bool clearTracking = false}) async {
    _shouldStayConnected = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _cancelExpiryTimer();
    _reconnectAttempts = 0;
    await _teardownChannel(clearTracking: clearTracking);
    _setStatus(IncidentStreamConnectionStatus.disconnected);
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _authService.removeListener(_handleAuthStateChange);
    await disconnect(clearTracking: true);
    unawaited(_eventController.close());
    unawaited(_initController.close());
    unawaited(_resyncController.close());
    unawaited(_statusController.close());
  }

  void _handleAuthStateChange() {
    if (_isDisposed) return;

    final session = _authService.currentSession;
    final token = _authService.currentToken;

    if (session == null ||
        session.isDemo ||
        token == null ||
        token.isEmpty) {
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      _cancelExpiryTimer();
      _reconnectAttempts = 0;
      unawaited(_teardownChannel(clearTracking: true));
      _setStatus(IncidentStreamConnectionStatus.disconnected);
      return;
    }

    final userChanged = _activeUserId != null && _activeUserId != session.userId;
    final tokenChanged = _activeToken != null && _activeToken != token;

    if (userChanged) {
      _cancelExpiryTimer();
      _resetTrackingState();
      if (_shouldStayConnected && !_isRefreshingToken) {
        unawaited(_reconnectWithFreshToken());
      }
    } else if (tokenChanged && _shouldStayConnected && !_isRefreshingToken) {
      unawaited(_reconnectWithFreshToken());
    }
  }

  Future<void> _reconnectWithFreshToken() async {
    if (_isRefreshingToken) return;
    _isRefreshingToken = true;
    try {
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
      _cancelExpiryTimer();
      _reconnectAttempts = 0;
      _setStatus(IncidentStreamConnectionStatus.reconnecting);
      await _teardownChannel(clearTracking: false);
      if (!_isDisposed && _shouldStayConnected && _isAppActive) {
        await connect();
      }
    } finally {
      _isRefreshingToken = false;
    }
  }

  void _scheduleTokenExpiryTimer(UserSession session) {
    _cancelExpiryTimer();
    if (_isDisposed ||
        !_shouldStayConnected ||
        !_isAppActive ||
        session.isDemo) {
      return;
    }
    final expiresAt = session.expiresAt;
    if (expiresAt == null) return;

    final refreshAt = expiresAt.toUtc().subtract(expiryRefreshLeadTime);
    final rawDelay = refreshAt.difference(_now());
    final delay = rawDelay.isNegative ? Duration.zero : rawDelay;

    _expiryTimer = Timer(delay, () {
      _expiryTimer = null;
      unawaited(_handleProactiveTokenRefresh());
    });
  }

  void _cancelExpiryTimer() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
  }

  Future<void> _handleProactiveTokenRefresh() async {
    if (_isDisposed ||
        !_shouldStayConnected ||
        !_isAppActive ||
        _isRefreshingToken) {
      return;
    }

    final current = _authService.currentSession;
    if (current == null || current.isDemo) {
      await disconnect(clearTracking: true);
      return;
    }

    _isRefreshingToken = true;
    bool refreshed = false;
    try {
      final refreshFn =
          _refreshSessionOverride ?? _authService.tryRefreshSession;
      refreshed = await refreshFn();
    } catch (_) {
      refreshed = false;
    } finally {
      _isRefreshingToken = false;
    }

    if (_isDisposed || !_shouldStayConnected || !_isAppActive) return;

    final updatedSession = _authService.currentSession;
    final updatedToken = _authService.currentToken;

    if (!refreshed ||
        updatedSession == null ||
        updatedSession.isDemo ||
        updatedToken == null ||
        updatedToken.isEmpty) {
      // Do not leave a WebSocket open with an expired or unrefreshed token.
      await _teardownChannel(clearTracking: false);
      _scheduleReconnect();
      return;
    }

    if (updatedToken != _activeToken || _channel == null || !isConnected) {
      await _reconnectWithFreshToken();
    } else {
      _scheduleTokenExpiryTimer(updatedSession);
    }
  }

  void _handleRawMessage(dynamic raw) {
    if (_isDisposed) return;

    Map<String, dynamic> json;
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) return;
        json = decoded;
      } catch (_) {
        return;
      }
    } else if (raw is Map<String, dynamic>) {
      json = raw;
    } else {
      return;
    }

    final eventType = IncidentStreamEventType.fromWire(
      json['event_type'] as String?,
    );

    if (eventType == IncidentStreamEventType.init) {
      final init = IncidentStreamInitMessage.fromJson(json);
      _instanceId = init.instanceId;
      _lastSeqId ??= init.currentSeqId;
      _reconnectAttempts = 0;
      _setStatus(IncidentStreamConnectionStatus.connected);
      _startPingTimer(init.heartbeatIntervalSec);
      if (!_initController.isClosed) {
        _initController.add(init);
      }
      return;
    }

    final event = IncidentStreamEvent.fromJson(json);

    if (event.eventType == IncidentStreamEventType.heartbeat ||
        event.eventType == IncidentStreamEventType.pong ||
        event.eventType == IncidentStreamEventType.error) {
      return;
    }

    if (event.eventType == IncidentStreamEventType.resyncRequired) {
      if (event.instanceId.isNotEmpty) {
        _instanceId = event.instanceId;
      }
      _lastSeqId = event.seqId;
      if (!_resyncController.isClosed) {
        _resyncController.add(event.reason);
      }
      return;
    }

    if (_isDuplicateOrStale(event)) {
      return;
    }

    _recordEvent(event);
    if (!_eventController.isClosed) {
      _eventController.add(event);
    }
  }

  bool _isDuplicateOrStale(IncidentStreamEvent event) {
    if (event.eventId.isNotEmpty && _seenEventIds.contains(event.eventId)) {
      return true;
    }
    if (event.seqId > 0 &&
        _lastSeqId != null &&
        event.instanceId == _instanceId &&
        event.seqId <= _lastSeqId!) {
      return true;
    }
    return false;
  }

  void _recordEvent(IncidentStreamEvent event) {
    if (event.eventId.isNotEmpty) {
      _seenEventIds.add(event.eventId);
      _seenEventOrder.addLast(event.eventId);
      while (_seenEventOrder.length > maxSeenEventIds) {
        final oldest = _seenEventOrder.removeFirst();
        _seenEventIds.remove(oldest);
      }
    }
    if (event.seqId > 0) {
      _lastSeqId = event.seqId;
    }
    if (event.instanceId.isNotEmpty) {
      _instanceId = event.instanceId;
    }
  }

  void _startPingTimer(double serverHeartbeatSec) {
    _pingTimer?.cancel();
    final interval = pingIntervalOverride ??
        Duration(
          milliseconds: math.max(5000, (serverHeartbeatSec * 1000).round()),
        );
    _pingTimer = Timer.periodic(interval, (_) {
      final channel = _channel;
      if (_isDisposed ||
          channel == null ||
          _status != IncidentStreamConnectionStatus.connected) {
        return;
      }
      try {
        channel.sink.add(jsonEncode(<String, String>{'action': 'ping'}));
      } catch (_) {
        _handleConnectionClosed();
      }
    });
  }

  void _handleConnectionClosed() {
    if (_isDisposed) return;
    _isConnecting = false;
    unawaited(_teardownChannel(clearTracking: false));
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_isDisposed || !_shouldStayConnected || !_isAppActive) {
      _setStatus(IncidentStreamConnectionStatus.disconnected);
      return;
    }
    if (!_authService.isLoggedIn || _authService.isDemo) {
      _setStatus(IncidentStreamConnectionStatus.disconnected);
      return;
    }
    if (_reconnectTimer != null && _reconnectTimer!.isActive) {
      return;
    }

    final delay = computeReconnectDelay(_reconnectAttempts);
    _reconnectAttempts += 1;
    _setStatus(IncidentStreamConnectionStatus.reconnecting);

    _reconnectTimer = Timer(delay, () {
      _reconnectTimer = null;
      if (!_isDisposed && _shouldStayConnected && _isAppActive) {
        unawaited(connect());
      }
    });
  }

  @visibleForTesting
  Duration computeReconnectDelay(int attempt) {
    final multiplier = math.pow(reconnectFactor, attempt).toDouble();
    final rawMs = (baseReconnectDelay.inMilliseconds * multiplier).round();
    final clampedMs = math.min(rawMs, maxReconnectDelay.inMilliseconds);
    return Duration(milliseconds: math.max(0, clampedMs));
  }

  Future<void> _teardownChannel({required bool clearTracking}) async {
    _pingTimer?.cancel();
    _pingTimer = null;

    final sub = _channelSubscription;
    _channelSubscription = null;
    if (sub != null) {
      try {
        await sub.cancel();
      } catch (_) {}
    }

    final channel = _channel;
    _channel = null;
    if (channel != null) {
      try {
        await channel.sink.close();
      } catch (_) {}
    }

    if (clearTracking) {
      _resetTrackingState();
    }
  }

  void _resetTrackingState() {
    _activeUserId = null;
    _activeToken = null;
    _lastSeqId = null;
    _instanceId = null;
    _seenEventIds.clear();
    _seenEventOrder.clear();
  }

  void _setStatus(IncidentStreamConnectionStatus next) {
    if (_status == next) return;
    _status = next;
    if (!_statusController.isClosed) {
      _statusController.add(next);
    }
  }
}
