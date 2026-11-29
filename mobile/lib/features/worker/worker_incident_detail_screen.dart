import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/auth/auth_service.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/network/incident_detail_realtime_sync.dart';
import '../../core/network/incident_stream_service.dart';
import '../../core/services/media_service.dart';
import '../../core/services/worker_sync_service.dart';
import '../../core/storage/worker_offline_models.dart';
import '../../core/storage/worker_offline_store.dart';
import '../../models/incident.dart';
import '../../models/incident_stream_event.dart';
import '../../widgets/authenticated_network_image.dart';
import '../../widgets/drainx_map_widget.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/worker_sync_sheet.dart';
import 'worker_dashboard_screen.dart';

class WorkerIncidentDetailScreen extends StatefulWidget {
  final String incidentId;
  final String workerName;
  final String assignedTeam;
  final ApiClient? apiClient;
  final AuthService? authService;
  final MediaService? mediaService;
  final IncidentStreamService? streamService;
  final WorkerOfflineStore? offlineStore;
  final WorkerSyncService? syncService;

  const WorkerIncidentDetailScreen({
    super.key,
    required this.incidentId,
    required this.workerName,
    required this.assignedTeam,
    this.apiClient,
    this.authService,
    this.mediaService,
    this.streamService,
    this.offlineStore,
    this.syncService,
  });

  @override
  State<WorkerIncidentDetailScreen> createState() => _WorkerIncidentDetailScreenState();
}

class _WorkerIncidentDetailScreenState extends State<WorkerIncidentDetailScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final MediaService _mediaService;
  late final WorkerOfflineStore _offlineStore;
  late final WorkerSyncService _syncService;
  late final IncidentDetailRealtimeSync _realtimeSync;
  Incident? _incident;
  bool _isLoading = true;
  bool _isUpdating = false;
  bool _isUploadingPhotos = false;
  bool _isAssignmentRemoved = false;
  bool _isShowingCached = false;
  DateTime? _cachedAt;
  List<OfflineSyncOperation> _incidentPendingOps = const [];
  int _fetchGeneration = 0;
  String? _errorMessage;
  String? _uploadErrorMessage;
  String? _pendingIdempotencyKey;
  final List<PhotoUploadItem> _pendingPhotos = <PhotoUploadItem>[];

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _authService = widget.authService ?? AuthService();
    _mediaService = widget.mediaService ?? DeviceMediaService();
    _offlineStore = widget.offlineStore ?? WorkerOfflineStore.shared;
    _syncService = widget.syncService ?? WorkerSyncService.shared;
    _syncService.addListener(_onSyncChanged);
    _realtimeSync = IncidentDetailRealtimeSync(
      incidentId: widget.incidentId,
      streamService: widget.streamService,
      onRefresh: _fetchDetails,
      onRelevantEvent: _handleRelevantStreamEvent,
      isMounted: () => mounted,
      isDemoMode: () => _authService.isDemo,
    );
    unawaited(_initializeAndStartRealtime());
  }

  void _onSyncChanged() {
    if (!mounted) return;
    unawaited(_loadIncidentPendingOps());
  }

  Future<void> _loadIncidentPendingOps() async {
    final workerId = _authService.currentSession?.userId;
    if (_authService.isDemo || workerId == null) return;
    try {
      final ops = await _offlineStore.getAllUnresolvedOperations(
        workerUserId: workerId,
        incidentId: widget.incidentId,
      );
      if (mounted) {
        setState(() => _incidentPendingOps = ops);
      }
    } catch (_) {}
  }

  Future<void> _initializeAndStartRealtime() async {
    await _loadIncidentPendingOps();
    await _fetchDetails();
    if (!mounted) return;
    _realtimeSync.start();
  }

  @override
  void dispose() {
    _syncService.removeListener(_onSyncChanged);
    unawaited(_realtimeSync.dispose());
    super.dispose();
  }

  void _handleRelevantStreamEvent(IncidentStreamEvent event) {
    if (!mounted) return;
    final incoming = event.incident;
    final removedByAction = incoming == null &&
        (event.action == 'UNASSIGN' || event.action == 'REASSIGN');
    final removedBySnapshot = incoming != null &&
        !isIncidentAssignedToWorker(
          incoming,
          workerUserId: _authService.currentSession?.userId,
          assignedTeam: widget.assignedTeam,
        );

    if (removedByAction || removedBySnapshot) {
      setState(() {
        _isAssignmentRemoved = true;
        _pendingPhotos.clear();
        _pendingIdempotencyKey = null;
      });
    } else if (incoming != null) {
      setState(() {
        _isAssignmentRemoved = false;
      });
    }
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
      final stillAssigned = isIncidentAssignedToWorker(
        incident,
        workerUserId: _authService.currentSession?.userId,
        assignedTeam: widget.assignedTeam,
      );
      final workerId = _authService.currentSession?.userId;
      if (!_authService.isDemo && workerId != null && stillAssigned) {
        unawaited(
          _offlineStore
              .cacheWorkerIncident(
                workerUserId: workerId,
                incident: incident,
                assignedTeam: widget.assignedTeam,
              )
              .catchError((_) {}),
        );
      }
      setState(() {
        _incident = incident;
        _isAssignmentRemoved = !stillAssigned;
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
          final cached = await _offlineStore.getCachedIncident(
            workerUserId: workerId,
            incidentId: widget.incidentId,
          );
          if (!mounted || generation != _fetchGeneration) return;
          if (cached != null) {
            setState(() {
              _incident = cached.toIncident();
              _isShowingCached = true;
              _cachedAt = cached.syncedAt;
              _isLoading = false;
              _errorMessage = null;
            });
            return;
          }
        } catch (_) {}
      }
      if (silent) {
        if (e is ApiException && e.statusCode == 403) {
          setState(() {
            _isAssignmentRemoved = true;
            _isLoading = false;
          });
        }
        return;
      }
      setState(() {
        _errorMessage = _formatErrorMessage(e);
        _isLoading = false;
      });
    }
  }

  String _formatErrorMessage(Object error) {
    if (error is ApiException) {
      switch (error.statusCode) {
        case 401:
          return context.l10n.workerErrorSessionExpired;
        case 403:
          return context.l10n.workerErrorAccessDenied;
        case 409:
          return context.l10n.workerErrorStatusConflict;
        case 404:
          return context.l10n.workerErrorNotFound(widget.incidentId);
        default:
          return error.message;
      }
    }
    return error.toString();
  }

  Future<void> _updateWorkerStatus(String nextStatus) async {
    final incident = _incident;
    if (incident == null || _isUpdating || _authService.isDemo) return;

    setState(() => _isUpdating = true);
    final workerId = _authService.currentSession?.userId;

    if (!_syncService.isOnline && workerId != null) {
      try {
        await _offlineStore.enqueueStatusUpdate(
          workerUserId: workerId,
          incidentId: incident.id,
          nextStatus: nextStatus,
          expectedStatus: incident.status,
        );
        await _syncService.refreshSummary(workerUserId: workerId);
        await _loadIncidentPendingOps();
        if (!mounted) return;
        setState(() => _isUpdating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFD97706),
            content: Text(context.l10n.workerSavedLocallyPendingSync),
          ),
        );
        return;
      } catch (err) {
        if (!mounted) return;
        setState(() => _isUpdating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFDC2626),
            content: Text(context.l10n.workerUnableToSaveOffline('$err')),
          ),
        );
        return;
      }
    }

    try {
      await _apiClient.updateIncident(
        incident.id,
        status: nextStatus,
        expectedStatus: incident.status,
      );
    } catch (e) {
      if (!mounted) return;
      if (e is ApiException && e.statusCode == 0 && workerId != null) {
        try {
          await _offlineStore.enqueueStatusUpdate(
            workerUserId: workerId,
            incidentId: incident.id,
            nextStatus: nextStatus,
            expectedStatus: incident.status,
          );
          await _syncService.refreshSummary(workerUserId: workerId);
          await _loadIncidentPendingOps();
          if (!mounted) return;
          setState(() => _isUpdating = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFFD97706),
              content: Text(context.l10n.workerSavedLocallyPendingSync),
            ),
          );
          return;
        } catch (_) {}
      }
      setState(() => _isUpdating = false);
      final message = _formatErrorMessage(e);
      if (e is ApiException && e.statusCode == 409) {
        _fetchDetails();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(message),
        ),
      );
      return;
    }

    if (!mounted) return;
    await _fetchDetails();
    if (!mounted) return;
    setState(() => _isUpdating = false);

    final statusLabel = DomainL10n.incidentStatusLabel(nextStatus, context.l10n);
    if (_errorMessage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF0F766E),
          content: Text(context.l10n.workerStatusUpdatedSnack(statusLabel)),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFD97706),
          content: Text(
            context.l10n.workerStatusUpdatedRefreshWarning(statusLabel),
          ),
        ),
      );
    }
  }

  void _copyCoordinatesToClipboard() {
    final incident = _incident;
    if (incident == null || !incident.hasValidCoordinates) return;
    final coordStr = '${incident.latitude}, ${incident.longitude}';
    Clipboard.setData(ClipboardData(text: coordStr));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.workerCoordsCopiedSnack(coordStr)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openDirections() async {
    final incident = _incident;
    if (incident == null || !incident.hasValidCoordinates) return;

    final lat = incident.latitude.toStringAsFixed(6);
    final lng = incident.longitude.toStringAsFixed(6);
    final geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng');
    final webUri = Uri.parse(
      'https://www.openstreetmap.org/directions?to=$lat%2C$lng',
    );

    try {
      final launchedGeo = await launchUrl(
        geoUri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedGeo) return;
    } catch (_) {
      // Fall through to web navigation fallback.
    }

    try {
      final launchedWeb = await launchUrl(
        webUri,
        mode: LaunchMode.externalApplication,
      );
      if (launchedWeb) return;
    } catch (_) {
      // Handled by user-facing message below.
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.workerNoMapAppSnack),
      ),
    );
  }

  Future<void> _pickPhoto({required bool fromCamera, int? replaceIndex}) async {
    final incident = _incident;
    if (incident == null || _isUploadingPhotos || _authService.isDemo) return;

    final status = incident.status.toUpperCase();
    if (status == 'RESOLVED' || status == 'REJECTED') return;

    if (replaceIndex == null &&
        incident.photos.length + _pendingPhotos.length >=
            ApiClient.maxPhotosPerIncident) {
      setState(() {
        _uploadErrorMessage = context.l10n.workerMaxPhotosReached(
          ApiClient.maxPhotosPerIncident,
        );
      });
      return;
    }

    try {
      final picked = fromCamera
          ? await _mediaService.pickImageFromCamera()
          : await _mediaService.pickImageFromGallery();
      if (picked == null || !mounted) return;

      final mime = picked.mimeType.trim().toLowerCase();
      if (!ApiClient.allowedPhotoMimeTypes.contains(mime)) {
        setState(() {
          _uploadErrorMessage =
              context.l10n.workerUnsupportedImageType(picked.mimeType);
        });
        return;
      }
      if (picked.bytes.isEmpty) {
        setState(() {
          _uploadErrorMessage = context.l10n.workerEmptyImageError;
        });
        return;
      }
      if (picked.bytes.length > ApiClient.maxPhotoSizeBytes) {
        setState(() {
          _uploadErrorMessage =
              context.l10n.workerImageExceedsLimit(picked.filename);
        });
        return;
      }

      setState(() {
        _uploadErrorMessage = null;
        _pendingIdempotencyKey = null;
        if (replaceIndex != null &&
            replaceIndex >= 0 &&
            replaceIndex < _pendingPhotos.length) {
          _pendingPhotos[replaceIndex] = picked;
        } else {
          _pendingPhotos.add(picked);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadErrorMessage = context.l10n.workerUnableToSelectImage('$e');
      });
    }
  }

  void _removePendingPhoto(int index) {
    if (_isUploadingPhotos || index < 0 || index >= _pendingPhotos.length) {
      return;
    }
    setState(() {
      _pendingPhotos.removeAt(index);
      _pendingIdempotencyKey = null;
      _uploadErrorMessage = null;
    });
  }

  Future<void> _submitEvidenceUpload() async {
    final incident = _incident;
    if (incident == null ||
        _isUploadingPhotos ||
        _pendingPhotos.isEmpty ||
        _authService.isDemo) {
      return;
    }

    final status = incident.status.toUpperCase();
    if (status == 'RESOLVED' || status == 'REJECTED') return;

    _pendingIdempotencyKey ??= ApiClient.generateIdempotencyKey();

    setState(() {
      _isUploadingPhotos = true;
      _uploadErrorMessage = null;
    });

    final workerId = _authService.currentSession?.userId;
    if (!_syncService.isOnline && workerId != null) {
      try {
        await _offlineStore.enqueueEvidenceUpload(
          workerUserId: workerId,
          incidentId: incident.id,
          photos: List<PhotoUploadItem>.from(_pendingPhotos),
          expectedStatus: incident.status,
        );
        await _syncService.refreshSummary(workerUserId: workerId);
        await _loadIncidentPendingOps();
        if (!mounted) return;
        setState(() {
          _pendingPhotos.clear();
          _pendingIdempotencyKey = null;
          _isUploadingPhotos = false;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFFD97706),
              content: Text(context.l10n.workerEvidenceSavedLocallySnack),
            ),
          );
        return;
      } catch (err) {
        if (!mounted) return;
        setState(() {
          _isUploadingPhotos = false;
          _uploadErrorMessage = context.l10n.workerUnableToSaveEvidence('$err');
        });
        return;
      }
    }

    try {
      await _apiClient.uploadIncidentPhotos(
        incident.id,
        List<PhotoUploadItem>.from(_pendingPhotos),
        idempotencyKey: _pendingIdempotencyKey,
      );
      if (!mounted) return;

      setState(() {
        _pendingPhotos.clear();
        _pendingIdempotencyKey = null;
        _isUploadingPhotos = false;
      });
      await _fetchDetails();
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF0F766E),
            content: Text(context.l10n.workerEvidenceUploadedSnack),
          ),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 0 && workerId != null) {
        try {
          await _offlineStore.enqueueEvidenceUpload(
            workerUserId: workerId,
            incidentId: incident.id,
            photos: List<PhotoUploadItem>.from(_pendingPhotos),
            expectedStatus: incident.status,
          );
          await _syncService.refreshSummary(workerUserId: workerId);
          await _loadIncidentPendingOps();
          if (!mounted) return;
          setState(() {
            _pendingPhotos.clear();
            _pendingIdempotencyKey = null;
            _isUploadingPhotos = false;
          });
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                backgroundColor: const Color(0xFFD97706),
                content: Text(context.l10n.workerEvidenceSavedLocallySnack),
              ),
            );
          return;
        } catch (_) {}
      }
      setState(() {
        _isUploadingPhotos = false;
        _uploadErrorMessage = e.statusCode == 403
            ? context.l10n.workerUploadAccessDenied
            : _formatErrorMessage(e);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploadingPhotos = false;
        _uploadErrorMessage = context.l10n.workerUploadFailed('$e');
      });
    }
  }

  Widget _buildEvidenceUploadCard(Incident incident) {
    if (_isAssignmentRemoved) {
      return _buildInfoBanner(
        icon: Icons.assignment_late_outlined,
        color: const Color(0xFFB91C1C),
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFFCA5A5),
        title: context.l10n.workerAssignmentRemovedTitle,
        message: context.l10n.workerAssignmentRemovedShort,
      );
    }

    final status = incident.status.toUpperCase();
    final isTerminal = status == 'RESOLVED' || status == 'REJECTED';
    final remainingSlots =
        (ApiClient.maxPhotosPerIncident - incident.photos.length)
            .clamp(0, ApiClient.maxPhotosPerIncident);

    if (_authService.isDemo) {
      return _buildSectionCard(
        title: context.l10n.workerUploadEvidenceTitle,
        children: [
          Text(
            context.l10n.workerUploadDemoReadOnly,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF92400E)),
          ),
        ],
      );
    }

    if (isTerminal) {
      return _buildSectionCard(
        title: context.l10n.workerUploadEvidenceTitle,
        children: [
          Text(
            context.l10n.workerUploadDisabledTerminal(
              DomainL10n.incidentStatusLabel(status, context.l10n),
            ),
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
        ],
      );
    }

    final canPickMore = !_isUploadingPhotos &&
        (_incident!.photos.length + _pendingPhotos.length <
            ApiClient.maxPhotosPerIncident);

    return _buildSectionCard(
      title: context.l10n.workerUploadEvidenceSlots(remainingSlots),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: canPickMore ? () => _pickPhoto(fromCamera: true) : null,
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: Text(context.l10n.workerCapturePhoto),
            ),
            OutlinedButton.icon(
              onPressed:
                  canPickMore ? () => _pickPhoto(fromCamera: false) : null,
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: Text(context.l10n.workerChooseFromGallery),
            ),
          ],
        ),
        if (_pendingPhotos.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _pendingPhotos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = _pendingPhotos[index];
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: Image.memory(
                          item.bytes,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFFE2E8F0),
                            alignment: Alignment.center,
                            child: const Icon(Icons.image_outlined),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: InkWell(
                        onTap: _isUploadingPhotos
                            ? null
                            : () => _removePendingPhoto(index),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xCC0F172A),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: InkWell(
                        onTap: _isUploadingPhotos
                            ? null
                            : () => _pickPhoto(
                                  fromCamera: false,
                                  replaceIndex: index,
                                ),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Color(0xCC0F172A),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.swap_horiz,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
        if (_isUploadingPhotos) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
          const SizedBox(height: 6),
          Text(
            context.l10n.workerUploadingPhotosProgress(_pendingPhotos.length),
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
          ),
        ],
        if (_uploadErrorMessage != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _uploadErrorMessage!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB91C1C),
                  ),
                ),
                if (_pendingPhotos.isNotEmpty && !_isUploadingPhotos) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _submitEvidenceUpload,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: Text(context.l10n.workerRetryUpload),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (_pendingPhotos.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isUploadingPhotos ? null : _submitEvidenceUpload,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _isUploadingPhotos
                    ? context.l10n.workerUploading
                    : context.l10n.workerUploadEvidenceCount(_pendingPhotos.length),
              ),
            ),
          ),
        ],
      ],
    );
  }

  void _showPhotoDialog(String photoPath, int index) {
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
              title: Text(context.l10n.workerEvidencePhotoNumber(index + 1), style: const TextStyle(fontSize: 14)),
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
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return DateFormat(
      'MMM d, yyyy · HH:mm',
      DomainL10n.safeDateFormatLocale(context),
    ).format(dt.toLocal());
  }

  Widget _buildWorkerActionCard(Incident incident) {
    if (_isAssignmentRemoved) {
      return _buildInfoBanner(
        icon: Icons.assignment_late_outlined,
        color: const Color(0xFFB91C1C),
        bgColor: const Color(0xFFFEF2F2),
        borderColor: const Color(0xFFFCA5A5),
        title: context.l10n.workerAssignmentRemovedTitle,
        message: context.l10n.workerAssignmentRemovedLong,
      );
    }

    final status = incident.status.toUpperCase();

    if ((status == 'ASSIGNED' || status == 'INVESTIGATING') && _authService.isDemo) {
      return _buildInfoBanner(
        icon: Icons.lock_outline,
        color: const Color(0xFF92400E),
        bgColor: const Color(0xFFFFFBEB),
        borderColor: const Color(0xFFFDE68A),
        title: context.l10n.workerDemoReadOnlyTitle,
        message: context.l10n.workerDemoReadOnlyMessage,
      );
    }

    if (status == 'ASSIGNED') {
      return _buildActionContainer(
        title: context.l10n.workerFieldActionTitle,
        subtitle: context.l10n.workerStartInvestigationDesc,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _isUpdating ? null : () => _updateWorkerStatus('INVESTIGATING'),
            icon: _isUpdating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.play_arrow_rounded),
            label: Text(_isUpdating ? context.l10n.workerUpdating : context.l10n.workerStartInvestigationBtn),
          ),
        ),
      );
    }

    if (status == 'INVESTIGATING') {
      return _buildActionContainer(
        title: context.l10n.workerFieldActionTitle,
        subtitle: context.l10n.workerReturnToAssignedDesc,
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0F172A),
              side: const BorderSide(color: Color(0xFFD97706)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _isUpdating ? null : () => _updateWorkerStatus('ASSIGNED'),
            icon: _isUpdating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFD97706)),
                  )
                : const Icon(Icons.undo_rounded, color: Color(0xFFD97706)),
            label: Text(_isUpdating ? context.l10n.workerUpdating : context.l10n.workerReturnToAssignedBtn),
          ),
        ),
      );
    }

    if (status == 'RESOLVED' || status == 'REJECTED') {
      final statusLabel = DomainL10n.incidentStatusLabel(status, context.l10n);
      return _buildInfoBanner(
        icon: status == 'RESOLVED' ? Icons.check_circle_outline : Icons.block_outlined,
        color: status == 'RESOLVED' ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
        bgColor: status == 'RESOLVED' ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
        borderColor: status == 'RESOLVED' ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA),
        title: context.l10n.workerReadOnlyIncidentTitle(statusLabel),
        message: context.l10n.workerReadOnlyIncidentDesc(statusLabel),
      );
    }

    if (status == 'VERIFIED') {
      return _buildInfoBanner(
        icon: Icons.verified_outlined,
        color: const Color(0xFF6D28D9),
        bgColor: const Color(0xFFF5F3FF),
        borderColor: const Color(0xFFDDD6FE),
        title: context.l10n.workerVerifiedAwaitingTitle,
        message: context.l10n.workerVerifiedAwaitingDesc,
      );
    }

    return _buildInfoBanner(
      icon: Icons.info_outline,
      color: const Color(0xFF334155),
      bgColor: const Color(0xFFF1F5F9),
      borderColor: const Color(0xFFCBD5E1),
      title: context.l10n.workerStatusTitle(
        DomainL10n.incidentStatusLabel(status, context.l10n),
      ),
      message: context.l10n.workerNoTransitionAvailable,
    );
  }

  Widget _buildActionContainer({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoBanner({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required Color borderColor,
    required String title,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildMetaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, color: Color(0xFF0F172A), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(context.l10n.workerTaskTitle(widget.incidentId)),
        backgroundColor: const Color(0xFF0F172A),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: context.l10n.workerRefreshIncidentTooltip,
            onPressed: _isLoading ? null : _fetchDetails,
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFD97706)),
              )
            : _errorMessage != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Color(0xFF94A3B8)),
                          const SizedBox(height: 12),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _fetchDetails,
                            icon: const Icon(Icons.refresh),
                            label: Text(context.l10n.retry),
                          ),
                        ],
                      ),
                    ),
                  )
                : _incident == null
                    ? Center(child: Text(context.l10n.workerNoIncidentData))
                    : RefreshIndicator(
                        onRefresh: _fetchDetails,
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (_isShowingCached) ...[
                              _buildInfoBanner(
                                icon: Icons.cloud_off,
                                color: const Color(0xFF92400E),
                                bgColor: const Color(0xFFFFFBEB),
                                borderColor: const Color(0xFFF59E0B),
                                title: context.l10n.workerCachedSnapshotTitle,
                                message: _cachedAt != null
                                    ? context.l10n.workerCachedSnapshotWithTime(
                                        DateFormat(
                                          'MMM d, HH:mm',
                                          DomainL10n.safeDateFormatLocale(context),
                                        ).format(_cachedAt!.toLocal()),
                                      )
                                    : context.l10n.workerCachedSnapshotFallback,
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (_incidentPendingOps.isNotEmpty) ...[
                              Card(
                                elevation: 0,
                                color: const Color(0xFFFFF7ED),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  side: const BorderSide(color: Color(0xFFFB923C)),
                                ),
                                child: ListTile(
                                  leading: const Icon(Icons.sync_problem, color: Color(0xFFEA580C)),
                                  title: Text(
                                    '${context.l10n.syncStatusPending} (${_incidentPendingOps.length})',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    context.l10n.workerPendingSyncTapHint,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () {
                                    showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      builder: (_) => WorkerSyncSheet(
                                        store: _offlineStore,
                                        syncService: _syncService,
                                        authService: _authService,
                                        incidentId: widget.incidentId,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            // Header Summary Card
                            Card(
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: Color(0xFFE2E8F0)),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          _incident!.id,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            fontFamily: 'monospace',
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                        StatusBadge(status: _incident!.status),
                                        SeverityBadge(severity: _incident!.severity),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      DomainL10n.incidentCategoryLabel(
                                        _incident!.category,
                                        context.l10n,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Description Card
                            _buildSectionCard(
                              title: context.l10n.workerIncidentDescriptionTitle,
                              children: [
                                Text(
                                  _incident!.description,
                                  style: const TextStyle(fontSize: 13, height: 1.45, color: Color(0xFF334155)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Worker Status Action
                            _buildWorkerActionCard(_incident!),
                            const SizedBox(height: 12),

                            // Location & Coordinates Card
                            _buildSectionCard(
                              title: context.l10n.workerLocationCoordsTitle,
                              children: [
                                if (_incident!.hasValidCoordinates) ...[
                                  DrainXMapWidget(
                                    height: 170,
                                    initialCenter: LatLng(
                                      _incident!.latitude,
                                      _incident!.longitude,
                                    ),
                                    initialZoom: 15.5,
                                    markers: [
                                      DrainXMapMarker(
                                        id: _incident!.id,
                                        point: LatLng(
                                          _incident!.latitude,
                                          _incident!.longitude,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_outlined, size: 18, color: Color(0xFFD97706)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _incident!.formattedLocation,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                    if (_incident!.hasValidCoordinates)
                                      IconButton(
                                        icon: const Icon(Icons.copy, size: 18),
                                        tooltip: context.l10n.workerCopyCoordsTooltip,
                                        onPressed: _copyCoordinatesToClipboard,
                                      ),
                                  ],
                                ),
                                if (_incident!.hasValidCoordinates) ...[
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: _openDirections,
                                      icon: const Icon(Icons.directions_outlined),
                                      label: Text(context.l10n.workerOpenDirections),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Safe Assignment & Timeline Card
                            _buildSectionCard(
                              title: context.l10n.workerAssignmentTimelineTitle,
                              children: [
                                _buildMetaRow(
                                  context.l10n.workerAssignedCrewLabel,
                                  _incident!.assignedTo?.isNotEmpty == true
                                      ? _incident!.assignedTo!
                                      : context.l10n.workerUnassigned,
                                ),
                                if (_incident!.assignedTeamId?.isNotEmpty == true)
                                  _buildMetaRow(context.l10n.workerTeamIdLabel, _incident!.assignedTeamId!),
                                _buildMetaRow(context.l10n.workerAssignmentTypeLabel, _incident!.assignmentType),
                                _buildMetaRow(context.l10n.workerReportedLabel, _formatDate(_incident!.createdAt)),
                                _buildMetaRow(context.l10n.workerLastUpdatedLabel, _formatDate(_incident!.updatedAt)),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Existing Photos Card (read-only view if present)
                            if (_incident!.photos.isNotEmpty)
                              _buildSectionCard(
                                title: context.l10n.workerIncidentPhotosTitle(_incident!.photos.length),
                                children: [
                                  SizedBox(
                                    height: 92,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: _incident!.photos.length,
                                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                                      itemBuilder: (context, index) {
                                        final photoPath = _incident!.photos[index];
                                        return InkWell(
                                          onTap: () => _showPhotoDialog(photoPath, index),
                                          borderRadius: BorderRadius.circular(8),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: Container(
                                              width: 92,
                                              height: 92,
                                              color: const Color(0xFF0F172A),
                                              child: AuthenticatedNetworkImage(
                                                photoPath: photoPath,
                                                fit: BoxFit.cover,
                                                apiClient: _apiClient,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            const SizedBox(height: 12),
                            _buildEvidenceUploadCard(_incident!),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
      ),
    );
  }
}
