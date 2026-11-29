import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/api_config.dart';
import '../auth/auth_service.dart';
import '../../models/alert_item.dart';
import '../../models/duplicate_link.dart';
import '../../models/gis_hotspot.dart';
import '../../models/incident.dart';

class PhotoUploadItem {
  final String filename;
  final Uint8List bytes;
  final String mimeType;

  PhotoUploadItem({
    required this.filename,
    required this.bytes,
    this.mimeType = 'image/jpeg',
  });
}

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException ($statusCode): $message';
}

class ApiClient {
  static const Duration defaultRequestTimeout = Duration(seconds: 60);

  final http.Client _httpClient;
  final AuthService _authService;
  final Duration requestTimeout;

  ApiClient({
    http.Client? httpClient,
    AuthService? authService,
    Duration? requestTimeout,
  })  : _httpClient = httpClient ?? http.Client(),
        _authService = authService ?? AuthService(),
        requestTimeout = requestTimeout ?? defaultRequestTimeout;

  Never _rethrowMappedException(Object e) {
    if (e is ApiException) throw e;
    if (e is TimeoutException) {
      throw ApiException(
        0,
        'Request timed out after ${requestTimeout.inSeconds}s. The DRAIN-X backend at ${ApiConfig.baseUrl} may be waking up or responding slowly.',
      );
    }
    if (e is FormatException || e is TypeError) {
      throw ApiException(
        0,
        'Received an invalid or unexpected response from DRAIN-X backend.',
      );
    }
    final text = e.toString();
    if (e is http.ClientException ||
        text.contains('SocketException') ||
        text.contains('HandshakeException') ||
        text.contains('Failed host lookup')) {
      throw ApiException(
        0,
        'Unable to connect to DRAIN-X backend at ${ApiConfig.baseUrl}. Please check your internet connection.',
      );
    }
    throw ApiException(
      0,
      'Unexpected error communicating with DRAIN-X backend: $text',
    );
  }

  Map<String, String> _buildHeaders([Map<String, String>? extra]) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    final token = _authService.currentToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    if (extra != null) {
      headers.addAll(extra);
    }
    return headers;
  }

  /// Validates and refreshes session expiry prior to initiating an authenticated request.
  /// Coalesces concurrent Supabase token refreshes before placing bytes on the network.
  Future<void> _preflightSessionCheck() async {
    try {
      await _authService.ensureValidSession();
    } on AuthException catch (e) {
      if (e.statusCode == 401) {
        _authService.handleUnauthorized();
        throw ApiException(401, e.message);
      }
      throw ApiException(e.statusCode ?? 0, e.message);
    }
  }

  /// Sends a request and retries at most once on HTTP 401 if Supabase refresh succeeds.
  Future<http.Response> _sendWithAuthRetry(
    Future<http.Response> Function() sendRequest,
  ) async {
    var response = await sendRequest();
    if (response.statusCode == 401 && await _authService.tryRefreshSession()) {
      response = await sendRequest();
    }
    return response;
  }

  /// Centralized response inspection for 401/403 status codes.
  /// Enforces:
  /// - 401 Unauthorized: Invalidates session and clears credentials centrally.
  /// - 403 Forbidden: Preserves valid user session (do NOT log out).
  void _handleResponseStatus(int statusCode, String responseBody) {
    if (statusCode == 401) {
      if (!_authService.hasActiveSupabaseSession) {
        _authService.handleUnauthorized();
      }
      throw ApiException(401, 'Session unauthorized or expired (HTTP 401).');
    }
    if (statusCode == 403) {
      // HTTP 403 Forbidden strictly does NOT invalidate the user session.
      // The user is authenticated but lacks permission for this action.
      throw ApiException(403, 'Permission denied (HTTP 403): $responseBody');
    }
  }

  // 1. GET /api/v1/incidents
  Future<List<Incident>> getIncidents({
    String? status,
    String? category,
    String? severity,
    String? source,
    double? minLat,
    double? maxLat,
    double? minLng,
    double? maxLng,
    int? limit,
    int? offset,
  }) async {
    await _preflightSessionCheck();

    final queryParams = <String, String>{};
    if (status != null && status != 'ALL') queryParams['status'] = status;
    if (category != null && category != 'ALL') queryParams['category'] = category;
    if (severity != null && severity != 'ALL') queryParams['severity'] = severity;
    if (source != null && source != 'ALL') queryParams['source'] = source;
    if (minLat != null &&
        maxLat != null &&
        minLng != null &&
        maxLng != null) {
      queryParams['min_lat'] = minLat.toString();
      queryParams['max_lat'] = maxLat.toString();
      queryParams['min_lng'] = minLng.toString();
      queryParams['max_lng'] = maxLng.toString();
    }
    if (limit != null) queryParams['limit'] = limit.toString();
    if (offset != null) queryParams['offset'] = offset.toString();

    final uri = Uri.parse(ApiConfig.incidentsUrl).replace(queryParameters: queryParams.isEmpty ? null : queryParams);

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient.get(uri, headers: _buildHeaders()).timeout(requestTimeout),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        return data.map((json) => Incident.fromJson(json as Map<String, dynamic>)).toList();
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Failed to fetch incidents: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 2. GET /api/v1/incidents/{id}
  Future<Incident> getIncident(String id) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentDetailUrl(id));
    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient.get(uri, headers: _buildHeaders()).timeout(requestTimeout),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else if (response.statusCode == 404) {
        throw ApiException(404, 'Incident with ID $id not found.');
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Failed to retrieve incident: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 3. POST /api/v1/incidents
  Future<Incident> createIncident({
    required String category,
    required String description,
    required double latitude,
    required double longitude,
    required String severity,
    String source = 'CITIZEN',
    String? reporterName,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentsUrl);
    final payload = {
      'category': category,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'severity': severity,
      'source': source,
      'reporter_name': reporterName ?? 'Citizen Anonymous',
    };

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient
            .post(
              uri,
              headers: _buildHeaders(),
              body: jsonEncode(payload),
            )
            .timeout(requestTimeout),
      );

      if (response.statusCode == 201) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Failed to create report: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  static const int maxPhotosPerIncident = 3;
  static const int maxPhotoSizeBytes = 5 * 1024 * 1024;
  static const Set<String> allowedPhotoMimeTypes = <String>{
    'image/jpeg',
    'image/png',
    'image/webp',
  };
  static final RegExp _idempotencyKeyPattern =
      RegExp(r'^[A-Za-z0-9._-]{8,64}$');

  static String generateIdempotencyKey() {
    final micros = DateTime.now().toUtc().microsecondsSinceEpoch;
    final rand = math.Random().nextInt(0x7fffffff).toRadixString(16);
    return 'mob_${micros}_$rand';
  }

  // 4. POST /api/v1/incidents/{id}/photos
  Future<Incident> uploadIncidentPhotos(
    String incidentId,
    List<PhotoUploadItem> photos, {
    String? idempotencyKey,
  }) async {
    if (photos.isEmpty) {
      return getIncident(incidentId);
    }
    if (photos.length > maxPhotosPerIncident) {
      throw ApiException(
        400,
        'Cannot upload more than $maxPhotosPerIncident photos per incident.',
      );
    }

    for (final photo in photos) {
      if (photo.bytes.isEmpty) {
        throw ApiException(400, 'Empty photo upload is not permitted.');
      }
      if (photo.bytes.length > maxPhotoSizeBytes) {
        throw ApiException(
          400,
          'Image "${photo.filename}" exceeds the maximum 5 MB file size limit.',
        );
      }
      final normalizedMime = photo.mimeType.trim().toLowerCase();
      if (!allowedPhotoMimeTypes.contains(normalizedMime)) {
        throw ApiException(
          400,
          'Unsupported image type "${photo.mimeType}". Allowed types: JPEG, PNG, WebP.',
        );
      }
    }

    final effectiveKey =
        (idempotencyKey != null && idempotencyKey.trim().isNotEmpty)
            ? idempotencyKey.trim()
            : generateIdempotencyKey();
    if (!_idempotencyKeyPattern.hasMatch(effectiveKey)) {
      throw ApiException(
        400,
        'Invalid Idempotency-Key format. Must be 8-64 characters of [A-Za-z0-9._-].',
      );
    }

    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentPhotosUploadUrl(incidentId));

    Future<http.Response> sendMultipartAttempt() async {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Idempotency-Key'] = effectiveKey;

      final token = _authService.currentToken;
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      for (final photo in photos) {
        final mediaParts = photo.mimeType.trim().toLowerCase().split('/');
        final mediaType = MediaType(
          mediaParts[0],
          mediaParts.length > 1 ? mediaParts[1] : 'jpeg',
        );

        request.files.add(
          http.MultipartFile.fromBytes(
            'files',
            photo.bytes,
            filename: photo.filename,
            contentType: mediaType,
          ),
        );
      }

      final streamedResponse =
          await _httpClient.send(request).timeout(requestTimeout);
      return http.Response.fromStream(streamedResponse);
    }

    try {
      var response = await sendMultipartAttempt();
      if (response.statusCode == 401 && await _authService.tryRefreshSession()) {
        response = await sendMultipartAttempt();
      }

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(
          response.statusCode,
          'Photo upload error (HTTP ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 5. PATCH /api/v1/incidents/{id}
  Future<Incident> updateIncident(
    String id, {
    String? status,
    String? assignedTo,
    String? municipalNotes,
    String? expectedStatus,
    String? idempotencyKey,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentDetailUrl(id));
    final payload = <String, dynamic>{};

    if (status != null) payload['status'] = status;
    if (assignedTo != null) payload['assigned_to'] = assignedTo;
    if (municipalNotes != null) payload['municipal_notes'] = municipalNotes;
    if (expectedStatus != null) payload['expected_status'] = expectedStatus;

    final extraHeaders = <String, String>{};
    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      final cleanKey = idempotencyKey.trim();
      if (!_idempotencyKeyPattern.hasMatch(cleanKey)) {
        throw ApiException(
          400,
          'Invalid Idempotency-Key format. Must be 8-64 characters of [A-Za-z0-9._-].',
        );
      }
      extraHeaders['Idempotency-Key'] = cleanKey;
    }

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient
            .patch(
              uri,
              headers: _buildHeaders()..addAll(extraHeaders),
              body: jsonEncode(payload),
            )
            .timeout(requestTimeout),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Failed to update ticket: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 6. GET /api/v1/incidents/municipal/kpis
  Future<Map<String, dynamic>> getMunicipalKpis() async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.municipalKpisUrl);
    try {
      final response = await _httpClient
          .get(uri, headers: _buildHeaders())
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Failed to fetch municipal KPIs: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 7. GET /api/v1/incidents/municipal/queue
  Future<Map<String, dynamic>> getMunicipalQueue({
    String? status,
    String? category,
    String? severity,
    String? source,
    String? assignedTo,
    String? search,
    double? minLat,
    double? maxLat,
    double? minLng,
    double? maxLng,
    int limit = 50,
    int offset = 0,
  }) async {
    await _preflightSessionCheck();

    final queryParams = <String, String>{
      'limit': limit.toString(),
      'offset': offset.toString(),
    };
    if (status != null && status != 'ALL') queryParams['status'] = status;
    if (category != null && category != 'ALL') queryParams['category'] = category;
    if (severity != null && severity != 'ALL') queryParams['severity'] = severity;
    if (source != null && source != 'ALL') queryParams['source'] = source;
    if (assignedTo != null && assignedTo != 'ALL') queryParams['assigned_to'] = assignedTo;
    if (search != null && search.trim().isNotEmpty) queryParams['search'] = search.trim();
    if (minLat != null &&
        maxLat != null &&
        minLng != null &&
        maxLng != null) {
      queryParams['min_lat'] = minLat.toString();
      queryParams['max_lat'] = maxLat.toString();
      queryParams['min_lng'] = minLng.toString();
      queryParams['max_lng'] = maxLng.toString();
    }

    final uri = Uri.parse(ApiConfig.municipalQueueUrl).replace(queryParameters: queryParams);
    try {
      final response = await _httpClient
          .get(uri, headers: _buildHeaders())
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        final itemsList = (data['items'] as List<dynamic>?)
            ?.map((json) => Incident.fromJson(json as Map<String, dynamic>))
            .toList() ?? [];
        return {
          'total': data['total'] ?? data['total_count'] ?? 0,
          'items': itemsList,
          'limit': data['limit'] ?? limit,
          'offset': data['offset'] ?? offset,
        };
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Failed to fetch operations queue: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // GET /api/v1/gis/hotspots
  Future<HistoricalHotspotsResponse> getHistoricalHotspots({
    double? minLat,
    double? maxLat,
    double? minLng,
    double? maxLng,
    double cellSizeMeters = 250.0,
    int minCount = 1,
    String? category,
    String? severity,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) async {
    await _preflightSessionCheck();

    final queryParams = <String, String>{
      'cell_size_meters': cellSizeMeters.toString(),
      'min_count': minCount.toString(),
      'limit': limit.toString(),
    };
    if (minLat != null &&
        maxLat != null &&
        minLng != null &&
        maxLng != null) {
      queryParams['min_lat'] = minLat.toString();
      queryParams['max_lat'] = maxLat.toString();
      queryParams['min_lng'] = minLng.toString();
      queryParams['max_lng'] = maxLng.toString();
    }
    if (category != null && category != 'ALL') queryParams['category'] = category;
    if (severity != null && severity != 'ALL') queryParams['severity'] = severity;
    if (startDate != null) {
      queryParams['start_date'] = startDate.toUtc().toIso8601String();
    }
    if (endDate != null) {
      queryParams['end_date'] = endDate.toUtc().toIso8601String();
    }

    final uri = Uri.parse(ApiConfig.gisHotspotsUrl)
        .replace(queryParameters: queryParams);
    try {
      final response = await _httpClient
          .get(uri, headers: _buildHeaders())
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        return HistoricalHotspotsResponse.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(
          response.statusCode,
          'Failed to fetch historical hotspots: ${response.body}',
        );
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 8. GET /api/v1/incidents/field-teams
  Future<List<FieldTeam>> getFieldTeams() async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.fieldTeamsUrl);
    try {
      final response = await _httpClient
          .get(uri, headers: _buildHeaders())
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        return data.map((j) => FieldTeam.fromJson(j as Map<String, dynamic>)).toList();
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Failed to fetch field teams: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 9. POST /api/v1/incidents/{id}/verify
  Future<Incident> verifyIncident(
    String id, {
    String? notes,
    String? severity,
    String? internalNotes,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentVerifyUrl(id));
    final payload = <String, dynamic>{};
    if (notes != null && notes.isNotEmpty) payload['notes'] = notes;
    if (severity != null) payload['severity'] = severity;
    if (internalNotes != null && internalNotes.isNotEmpty) payload['internal_notes'] = internalNotes;

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Verification failed: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 10. POST /api/v1/incidents/{id}/assign
  Future<Incident> assignIncident(
    String id, {
    required String assignedTo,
    String? reason,
    String? internalNotes,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentAssignUrl(id));
    final payload = <String, dynamic>{
      'assigned_to': assignedTo,
    };
    if (reason != null && reason.isNotEmpty) payload['reason'] = reason;
    if (internalNotes != null && internalNotes.isNotEmpty) payload['internal_notes'] = internalNotes;

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Assignment failed: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 11. POST /api/v1/incidents/{id}/reassign
  Future<Incident> reassignIncident(
    String id, {
    required String assignedTo,
    required String reason,
    String? internalNotes,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentReassignUrl(id));
    final payload = <String, dynamic>{
      'assigned_to': assignedTo,
      'reason': reason,
    };
    if (internalNotes != null && internalNotes.isNotEmpty) payload['internal_notes'] = internalNotes;

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Reassignment failed: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 12. POST /api/v1/incidents/{id}/unassign
  Future<Incident> unassignIncident(
    String id, {
    required String reason,
    String? internalNotes,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentUnassignUrl(id));
    final payload = <String, dynamic>{
      'reason': reason,
    };
    if (internalNotes != null && internalNotes.isNotEmpty) payload['internal_notes'] = internalNotes;

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Unassignment failed: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 13. POST /api/v1/incidents/{id}/reject
  Future<Incident> rejectIncident(
    String id, {
    required String reason,
    String? internalNotes,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentRejectUrl(id));
    final payload = <String, dynamic>{
      'reason': reason,
    };
    if (internalNotes != null && internalNotes.isNotEmpty) payload['internal_notes'] = internalNotes;

    try {
      final response = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode(payload),
          )
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body) as Map<String, dynamic>;
        return Incident.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Rejection failed: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 14. GET /api/v1/incidents/{id}/audit
  Future<List<IncidentAudit>> getIncidentAudits(String id) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.incidentAuditUrl(id));
    try {
      final response = await _httpClient
          .get(uri, headers: _buildHeaders())
          .timeout(requestTimeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        return data.map((j) => IncidentAudit.fromJson(j as Map<String, dynamic>)).toList();
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(response.statusCode, 'Failed to fetch incident audit trail: ${response.body}');
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  bool _isDrainXBackendUri(Uri targetUri) {
    final baseUri = Uri.tryParse(ApiConfig.baseUrl);
    if (baseUri == null || !targetUri.hasScheme || targetUri.host.isEmpty) {
      return false;
    }
    return targetUri.scheme == baseUri.scheme &&
        targetUri.host == baseUri.host &&
        targetUri.port == baseUri.port;
  }

  // 15. Authenticated photo byte retrieval (Android & Flutter Web compatible)
  Future<Uint8List> fetchPhotoBytes(String photoPath) async {
    final resolvedUrl = ApiConfig.resolvePhotoUrl(photoPath);
    final uri = Uri.parse(resolvedUrl);
    final isBackend = _isDrainXBackendUri(uri);

    if (isBackend) {
      await _preflightSessionCheck();
    }

    Map<String, String> buildPhotoHeaders() {
      if (!isBackend) return const {};
      final token = _authService.currentToken;
      if (token != null && token.isNotEmpty) {
        return {'Authorization': 'Bearer $token'};
      }
      return const {};
    }

    try {
      final response = isBackend
          ? await _sendWithAuthRetry(
              () => _httpClient
                  .get(uri, headers: buildPhotoHeaders())
                  .timeout(requestTimeout),
            )
          : await _httpClient
              .get(uri)
              .timeout(requestTimeout);

      if (response.statusCode == 200) {
        return response.bodyBytes;
      }

      if (isBackend) {
        _handleResponseStatus(response.statusCode, response.body);
      }
      throw ApiException(
        response.statusCode,
        'Failed to load photo (HTTP ${response.statusCode}).',
      );
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 16. GET /api/v1/alerts?active_only=true|false
  Future<List<AlertItem>> getAlerts({bool activeOnly = true}) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.alertsUrl).replace(
      queryParameters: <String, String>{
        'active_only': activeOnly.toString(),
      },
    );

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient
            .get(uri, headers: _buildHeaders())
            .timeout(requestTimeout),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
        return data
            .whereType<Map<String, dynamic>>()
            .map(AlertItem.fromJson)
            .toList();
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(
          response.statusCode,
          'Failed to fetch alerts (HTTP ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 17. POST /api/v1/alerts
  Future<AlertItem> createAlert({
    required String sectionId,
    required String alertType,
    required String message,
    AlertSeverityLevel severity = AlertSeverityLevel.warning,
    Map<String, dynamic> contextData = const <String, dynamic>{},
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.alertsUrl);
    final payload = <String, dynamic>{
      'section_id': sectionId.trim(),
      'alert_type': alertType.trim(),
      'message': message.trim(),
      'severity': severity.wireValue,
      'context_data': contextData,
    };

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient
            .post(
              uri,
              headers: _buildHeaders(),
              body: jsonEncode(payload),
            )
            .timeout(requestTimeout),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        return AlertItem.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(
          response.statusCode,
          'Failed to create alert (HTTP ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 18. POST /api/v1/alerts/{alert_id}/resolve
  Future<AlertItem> resolveAlert(String alertId) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.alertResolveUrl(alertId));

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient
            .post(uri, headers: _buildHeaders())
            .timeout(requestTimeout),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        return AlertItem.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        if (response.statusCode == 404) {
          throw ApiException(404, 'Alert not found.');
        }
        throw ApiException(
          response.statusCode,
          'Failed to resolve alert (HTTP ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 19. GET /api/v1/incidents/municipal/duplicates
  Future<DuplicateQueueResponse> getDuplicateQueue({
    String? status,
    int limit = 50,
    int offset = 0,
  }) async {
    await _preflightSessionCheck();

    final queryParams = <String, String>{
      'limit': limit.toString(),
      'offset': offset.toString(),
    };
    if (status != null && status.isNotEmpty && status != 'ALL') {
      queryParams['status'] = status;
    }

    final uri = Uri.parse(ApiConfig.municipalDuplicatesUrl).replace(
      queryParameters: queryParams,
    );

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient
            .get(uri, headers: _buildHeaders())
            .timeout(requestTimeout),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        return DuplicateQueueResponse.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        throw ApiException(
          response.statusCode,
          'Failed to fetch duplicate queue (HTTP ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 20. POST /api/v1/incidents/municipal/duplicates/{link_id}/confirm
  Future<DuplicateLink> confirmDuplicateLink(
    String linkId, {
    required String primaryIncidentId,
    required String reason,
    String? internalNotes,
    bool override = false,
    int? expectedVersion,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.duplicateConfirmUrl(linkId));
    final payload = <String, dynamic>{
      'primary_incident_id': primaryIncidentId,
      'reason': reason.trim(),
      'override': override,
    };
    if (internalNotes != null && internalNotes.trim().isNotEmpty) {
      payload['internal_notes'] = internalNotes.trim();
    }
    if (expectedVersion != null) {
      payload['expected_version'] = expectedVersion;
    }

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient
            .post(
              uri,
              headers: _buildHeaders(),
              body: jsonEncode(payload),
            )
            .timeout(requestTimeout),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        return DuplicateLink.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        if (response.statusCode == 404) {
          throw ApiException(404, 'Duplicate link not found.');
        }
        if (response.statusCode == 409) {
          throw ApiException(
            409,
            'This duplicate link was modified or already reviewed. Please reload the latest state.',
          );
        }
        throw ApiException(
          response.statusCode,
          'Failed to confirm duplicate (HTTP ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }

  // 21. POST /api/v1/incidents/municipal/duplicates/{link_id}/dismiss
  Future<DuplicateLink> dismissDuplicateLink(
    String linkId, {
    required String reason,
    String? internalNotes,
    bool override = false,
    int? expectedVersion,
  }) async {
    await _preflightSessionCheck();

    final uri = Uri.parse(ApiConfig.duplicateDismissUrl(linkId));
    final payload = <String, dynamic>{
      'reason': reason.trim(),
      'override': override,
    };
    if (internalNotes != null && internalNotes.trim().isNotEmpty) {
      payload['internal_notes'] = internalNotes.trim();
    }
    if (expectedVersion != null) {
      payload['expected_version'] = expectedVersion;
    }

    try {
      final response = await _sendWithAuthRetry(
        () => _httpClient
            .post(
              uri,
              headers: _buildHeaders(),
              body: jsonEncode(payload),
            )
            .timeout(requestTimeout),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data =
            jsonDecode(response.body) as Map<String, dynamic>;
        return DuplicateLink.fromJson(data);
      } else {
        _handleResponseStatus(response.statusCode, response.body);
        if (response.statusCode == 404) {
          throw ApiException(404, 'Duplicate link not found.');
        }
        if (response.statusCode == 409) {
          throw ApiException(
            409,
            'This duplicate link was modified or already reviewed. Please reload the latest state.',
          );
        }
        throw ApiException(
          response.statusCode,
          'Failed to dismiss duplicate (HTTP ${response.statusCode}): ${response.body}',
        );
      }
    } catch (e) {
      _rethrowMappedException(e);
    }
  }
}
