import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../core/services/location_service.dart';
import '../../core/services/media_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../models/incident.dart';
import '../../widgets/drainx_map_widget.dart';
import '../../widgets/severity_badge.dart';
import 'citizen_report_detail_screen.dart';

class CitizenReportScreen extends StatefulWidget {
  final String reporterName;
  final ApiClient? apiClient;
  final LocationService? locationService;
  final MediaService? mediaService;

  const CitizenReportScreen({
    super.key,
    required this.reporterName,
    this.apiClient,
    this.locationService,
    this.mediaService,
  });

  @override
  State<CitizenReportScreen> createState() => _CitizenReportScreenState();
}

class _CitizenReportScreenState extends State<CitizenReportScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ApiClient _apiClient;
  late final LocationService _locationService;
  late final MediaService _mediaService;

  String _selectedCategory = 'DRAIN_BLOCKAGE';
  String _selectedSeverity = 'HIGH';
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _landmarkController = TextEditingController();
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();

  final List<PhotoUploadItem> _attachedPhotos = [];
  final MapController _mapController = MapController();
  LatLng? _selectedMapPoint;
  LatLng? _currentGpsPoint;
  bool _isAcquiringLocation = false;
  String? _locationStatus;
  bool _isSubmitting = false;
  String? _submissionStatusMessage;

  final List<Map<String, dynamic>> _quickLocations = [
    {'name': 'St. Inez Creek Culvert', 'lat': 15.4925, 'lng': 73.8240},
    {'name': 'Patto Plaza Junction', 'lat': 15.4989, 'lng': 73.8342},
    {'name': 'Fontainhas Heritage Drain', 'lat': 15.4965, 'lng': 73.8305},
    {'name': 'Miramar Outfall Sluice', 'lat': 15.4835, 'lng': 73.8078},
    {'name': 'Panaji Bus Terminus', 'lat': 15.4912, 'lng': 73.8210},
    {'name': 'Ribandar Causeway Bridge', 'lat': 15.5034, 'lng': 73.8541},
  ];

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _locationService = widget.locationService ?? const GeolocatorLocationService();
    _mediaService = widget.mediaService ?? DeviceMediaService();
    _latController.addListener(_syncMapFromManualInputs);
    _lngController.addListener(_syncMapFromManualInputs);
  }

  @override
  void dispose() {
    _latController.removeListener(_syncMapFromManualInputs);
    _lngController.removeListener(_syncMapFromManualInputs);
    _mapController.dispose();
    _descController.dispose();
    _landmarkController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _syncMapFromManualInputs() {
    final lat = double.tryParse(_latController.text.trim());
    final lng = double.tryParse(_lngController.text.trim());
    if (lat == null || lng == null) return;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return;
    final next = LatLng(lat, lng);
    if (_selectedMapPoint?.latitude == next.latitude &&
        _selectedMapPoint?.longitude == next.longitude) {
      return;
    }
    setState(() => _selectedMapPoint = next);
  }

  void _selectLocationOnMap(LatLng point, {String? statusText}) {
    _latController.text = point.latitude.toStringAsFixed(6);
    _lngController.text = point.longitude.toStringAsFixed(6);
    setState(() {
      _selectedMapPoint = point;
      _locationStatus = statusText ??
          context.l10n.citizenReportMapPinSelected(
            point.latitude.toStringAsFixed(4),
            point.longitude.toStringAsFixed(4),
          );
    });
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'DRAIN_BLOCKAGE':
        return Icons.delete_sweep_rounded;
      case 'FLOODING':
        return Icons.flood_rounded;
      case 'WATERLOGGING':
        return Icons.water_damage_rounded;
      case 'DRAIN_OVERFLOW':
        return Icons.waves_rounded;
      case 'MANHOLE_DAMAGE':
        return Icons.warning_amber_rounded;
      case 'INFRASTRUCTURE_DAMAGE':
        return Icons.construction_rounded;
      case 'OTHER':
      default:
        return Icons.report_problem_outlined;
    }
  }

  Future<void> _acquireGpsLocation() async {
    final l10n = context.l10n;
    setState(() {
      _isAcquiringLocation = true;
      _locationStatus = l10n.citizenReportAcquiringGps;
    });

    final result = await _locationService.getCurrentLocation();

    if (!mounted) return;

    setState(() {
      _isAcquiringLocation = false;
      if (result.isSuccess) {
        final gpsPoint = LatLng(result.latitude!, result.longitude!);
        _latController.text = result.latitude!.toStringAsFixed(6);
        _lngController.text = result.longitude!.toStringAsFixed(6);
        _currentGpsPoint = gpsPoint;
        _selectedMapPoint = gpsPoint;
        try {
          _mapController.move(gpsPoint, 16.0);
        } catch (_) {}
        _locationStatus = result.accuracyMeters != null
            ? l10n.citizenReportGpsFixedAccuracy(
                result.accuracyMeters!.toStringAsFixed(1),
              )
            : l10n.citizenReportGpsFixed;
      } else {
        final errText = result.localizedErrorMessage(l10n);
        _locationStatus = errText.isNotEmpty ? errText : l10n.citizenReportGpsFailed;
      }
    });

    if (result.isSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_locationStatus ?? l10n.citizenReportGpsFixed),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      final errText = result.localizedErrorMessage(l10n);
      if (result.isPermissionPermanentlyDenied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errText.isNotEmpty ? errText : l10n.locationPermissionDeniedForever),
            backgroundColor: const Color(0xFFDC2626),
            action: SnackBarAction(
              label: l10n.settings,
              textColor: Colors.white,
              onPressed: () => _locationService.openAppSettings(),
            ),
          ),
        );
      } else if (result.isServiceDisabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errText.isNotEmpty ? errText : l10n.locationGpsDisabled),
            backgroundColor: const Color(0xFFDC2626),
            action: SnackBarAction(
              label: l10n.citizenReportEnableAction,
              textColor: Colors.white,
              onPressed: () => _locationService.openLocationSettings(),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errText.isNotEmpty ? errText : l10n.citizenReportGpsFailed),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
      }
    }
  }

  Future<void> _addEvidencePhoto({required bool isCamera}) async {
    final l10n = context.l10n;
    if (_attachedPhotos.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.citizenReportMaxPhotosError),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
      return;
    }

    try {
      final item = isCamera
          ? await _mediaService.pickImageFromCamera()
          : await _mediaService.pickImageFromGallery();

      if (item == null) {
        // User cancelled photo selection
        return;
      }

      // Check size limit: 5MB (5242880 bytes)
      if (item.bytes.lengthInBytes > 5 * 1024 * 1024) {
        final mb = (item.bytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(2);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.citizenReportPhotoTooLarge(mb)),
            backgroundColor: const Color(0xFFDC2626),
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _attachedPhotos.add(item);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.citizenReportPhotoAttached(
              item.filename,
              (item.bytes.lengthInBytes / 1024).toStringAsFixed(0),
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.citizenReportMediaAccessFailed(e.toString())),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _attachedPhotos.removeAt(index);
    });
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final l10n = context.l10n;
    setState(() {
      _isSubmitting = true;
      _submissionStatusMessage = l10n.citizenReportRegisteringStatus;
    });

    try {
      final lat = double.parse(_latController.text.trim());
      final lng = double.parse(_lngController.text.trim());

      String description = _descController.text.trim();
      final landmark = _landmarkController.text.trim();
      if (landmark.isNotEmpty) {
        description = '$description (Landmark: $landmark)';
      }

      // Step 1: Create incident record via backend API
      final createdIncident = await _apiClient.createIncident(
        category: _selectedCategory,
        description: description,
        latitude: lat,
        longitude: lng,
        severity: _selectedSeverity,
        source: 'CITIZEN',
        reporterName: widget.reporterName.isEmpty ? 'Citizen Anonymous' : widget.reporterName,
      );

      final incidentId = createdIncident.id;

      // Step 2: Upload attached photos if present
      bool photoUploadFailed = false;
      String photoErrorMessage = '';

      if (_attachedPhotos.isNotEmpty) {
        setState(() {
          _submissionStatusMessage =
              l10n.citizenReportUploadingPhotosStatus(_attachedPhotos.length);
        });

        try {
          await _apiClient.uploadIncidentPhotos(incidentId, _attachedPhotos);
        } catch (photoErr) {
          photoUploadFailed = true;
          photoErrorMessage = photoErr.toString();
        }
      }

      setState(() {
        _isSubmitting = false;
      });

      if (!mounted) return;

      // Handle Partial Failure (Incident Created, but Photos Failed)
      if (photoUploadFailed) {
        await _showPhotoUploadFailureDialog(incidentId, photoErrorMessage);
        return;
      }

      // Complete Success Dialog
      await _showSuccessDialog(incidentId, lat, lng);
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.citizenReportSubmissionFailedTitle, style: const TextStyle(color: Color(0xFFDC2626))),
          content: Text(e.toString(), style: const TextStyle(fontSize: 12)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.commonOk),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _retryPhotoUpload(String incidentId) async {
    final l10n = context.l10n;
    setState(() {
      _isSubmitting = true;
      _submissionStatusMessage =
          l10n.citizenReportRetryingPhotosStatus(_attachedPhotos.length);
    });

    bool photoUploadFailed = false;
    String photoErrorMessage = '';

    try {
      await _apiClient.uploadIncidentPhotos(incidentId, _attachedPhotos);
    } catch (photoErr) {
      photoUploadFailed = true;
      photoErrorMessage = photoErr.toString();
    }

    setState(() {
      _isSubmitting = false;
    });

    if (!mounted) return;

    if (photoUploadFailed) {
      await _showPhotoUploadFailureDialog(incidentId, photoErrorMessage);
    } else {
      final lat = double.tryParse(_latController.text.trim()) ?? 0.0;
      final lng = double.tryParse(_lngController.text.trim()) ?? 0.0;
      await _showSuccessDialog(incidentId, lat, lng);
    }
  }

  Future<void> _showPhotoUploadFailureDialog(String incidentId, String photoErrorMessage) async {
    final l10n = context.l10n;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, size: 44, color: Color(0xFFF59E0B)),
        title: Text(l10n.citizenReportPhotoWarningTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.citizenReportPhotoWarningBody(incidentId),
              style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 8),
            Text(
              photoErrorMessage,
              style: const TextStyle(fontSize: 11, color: Color(0xFFDC2626), fontFamily: 'monospace'),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.citizenReportPhotoWarningReassurance,
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context, true);
            },
            child: Text(l10n.citizenReportReturnDashboard),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh, size: 16),
            label: Text(l10n.citizenReportRetryPhotoUpload),
            onPressed: () {
              Navigator.pop(ctx);
              _retryPhotoUpload(incidentId);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showSuccessDialog(String incidentId, double lat, double lng) async {
    final l10n = context.l10n;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, size: 48, color: Color(0xFF16A34A)),
        title: Text(l10n.citizenReportSuccessTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.citizenReportSuccessBody,
              style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Text(l10n.citizenReportTrackingRefLabel, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)))),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(incidentId, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0284C7))),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.copy, size: 14, color: Color(0xFF0284C7)),
                            tooltip: l10n.citizenReportCopyTrackingTooltip,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: incidentId));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.citizenReportTrackingCopied(incidentId))),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 14, color: Color(0xFFCBD5E1)),
                  Text(l10n.citizenReportSummaryCategory(DomainL10n.incidentCategoryLabel(_selectedCategory, l10n)), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                  Text(l10n.citizenReportSummarySeverity(DomainL10n.severityLabel(_selectedSeverity, l10n)), style: const TextStyle(fontSize: 11)),
                  Text(l10n.citizenReportSummaryCoords(lat.toString(), lng.toString()), style: const TextStyle(fontSize: 11)),
                  if (_attachedPhotos.isNotEmpty)
                    Text(l10n.citizenReportSummaryEvidence(_attachedPhotos.length), style: const TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFDBEAFE)),
              ),
              child: Text(
                l10n.citizenReportAnonNotice,
                style: const TextStyle(fontSize: 10, color: Color(0xFF1E40AF)),
              ),
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context, true);
            },
            child: Text(l10n.citizenReportDashboardButton),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => CitizenReportDetailScreen(incidentId: incidentId),
                ),
              );
            },
            child: Text(l10n.citizenReportViewTicketButton),
          ),
        ],
      ),
    );
  }

  Future<bool> _onWillPop() async {
    final l10n = context.l10n;
    if (_descController.text.trim().isNotEmpty || _attachedPhotos.isNotEmpty) {
      final shouldPop = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.citizenReportDiscardTitle),
          content: Text(l10n.citizenReportDiscardContent),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.citizenReportContinueEditing),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.citizenReportDiscardButton),
            ),
          ],
        ),
      );
      return shouldPop ?? false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.citizenReportTitle),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // SECTION 1: Incident Category
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryNavy,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.category_rounded, size: 16, color: AppTheme.accentCyan),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.citizenReportSectionCategory,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B), letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Category Card Grid
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 2.2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: IncidentConstants.categories.length,
                  itemBuilder: (ctx, idx) {
                    final cat = IncidentConstants.categories[idx];
                    final isSelected = _selectedCategory == cat;
                    return InkWell(
                      onTap: () => setState(() => _selectedCategory = cat),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFE0F2FE) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF0284C7) : const Color(0xFFCBD5E1),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _getCategoryIcon(cat),
                              color: isSelected ? const Color(0xFF0284C7) : const Color(0xFF64748B),
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DomainL10n.incidentCategoryLabel(cat, l10n),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                      color: isSelected ? const Color(0xFF0369A1) : const Color(0xFF1E293B),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    DomainL10n.incidentCategoryDescription(cat, l10n),
                                    style: const TextStyle(fontSize: 9, color: Color(0xFF64748B)),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // SECTION 2: Perceived Severity
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryNavy,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.speed_rounded, size: 16, color: AppTheme.accentTeal),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.citizenReportSectionSeverity,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B), letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Row(
                  children: IncidentConstants.severities.map((sev) {
                    final isSelected = _selectedSeverity == sev;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          onTap: () => setState(() => _selectedSeverity = sev),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.primaryNavy : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected ? AppTheme.accentCyan : const Color(0xFFCBD5E1),
                                width: isSelected ? 1.8 : 1,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: SeverityBadge(severity: sev, isCompact: true),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    DomainL10n.severitySubtitle(_selectedSeverity, l10n),
                    style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                  ),
                ),

                const SizedBox(height: 24),

                // SECTION 3: Incident Location
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryNavy,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(Icons.my_location_rounded, size: 16, color: Color(0xFF38BDF8)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.citizenReportSectionLocation,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B), letterSpacing: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // GPS Acquisition Button + Status Banner
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.satellite_alt_rounded, size: 16, color: Color(0xFF0284C7)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    _locationStatus ?? l10n.citizenReportLocationUnset,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                            ),
                            icon: _isAcquiringLocation
                                ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.gps_fixed_rounded, size: 14),
                            label: Text(l10n.citizenReportAcquireGps, style: const TextStyle(fontSize: 11)),
                            onPressed: _isAcquiringLocation ? null : _acquireGpsLocation,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DrainXMapWidget(
                        height: 200,
                        mapController: _mapController,
                        initialCenter: _selectedMapPoint ?? DrainXMapWidget.defaultCenter,
                        initialZoom: _selectedMapPoint != null ? 16.0 : 13.5,
                        currentLocation: _currentGpsPoint,
                        selectedLocation: _selectedMapPoint,
                        onTap: (point) => _selectLocationOnMap(point),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.citizenReportMapTapHint,
                        style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _latController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (v) => Validators.validateLatitude(v, l10n: l10n),
                              decoration: InputDecoration(labelText: l10n.citizenReportLatitudeLabel, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _lngController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (v) => Validators.validateLongitude(v, l10n: l10n),
                              decoration: InputDecoration(labelText: l10n.citizenReportLongitudeLabel, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _landmarkController,
                        decoration: InputDecoration(
                          hintText: l10n.citizenReportLandmarkHint,
                          labelText: l10n.citizenReportLandmarkLabel,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Common Panaji Basin Hotspots
                Text(l10n.citizenReportPresetsTitle, style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                Text(l10n.citizenReportPresetsDisclaimer, style: const TextStyle(fontSize: 9, color: Color(0xFF94A3B8), fontStyle: FontStyle.italic)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _quickLocations.map((loc) {
                    return ActionChip(
                      avatar: const Icon(Icons.place, size: 14, color: AppTheme.accentTeal),
                      label: Text(loc['name'] as String, style: const TextStyle(fontSize: 10)),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      onPressed: () {
                        setState(() {
                          _latController.text = (loc['lat'] as double).toStringAsFixed(4);
                          _lngController.text = (loc['lng'] as double).toStringAsFixed(4);
                          _locationStatus = l10n.citizenReportPresetSelected(loc['name'] as String);
                        });
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 24),

                // SECTION 4: Observations & Description
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryNavy,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.edit_note_rounded, size: 16, color: Color(0xFF38BDF8)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.citizenReportSectionObservations,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B), letterSpacing: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${_descController.text.length}/1000',
                      style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontFamily: 'monospace'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('description_field'),
                  controller: _descController,
                  maxLines: 4,
                  maxLength: 1000,
                  validator: (v) => Validators.validateDescription(v, l10n: l10n),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.citizenReportDescriptionHint,
                    counterText: '',
                  ),
                ),

                const SizedBox(height: 24),

                // SECTION 5: Photo Evidence
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryNavy,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(Icons.camera_alt_rounded, size: 16, color: AppTheme.accentCyan),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.citizenReportSectionPhotos,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E293B), letterSpacing: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      l10n.citizenReportPhotoLimitBadge(_attachedPhotos.length),
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Photo Capture Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.camera_alt_outlined, size: 16),
                        label: Text(l10n.citizenReportCaptureCamera, style: const TextStyle(fontSize: 11)),
                        onPressed: _attachedPhotos.length >= 3 ? null : () => _addEvidencePhoto(isCamera: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.photo_library_outlined, size: 16),
                        label: Text(l10n.citizenReportDeviceGallery, style: const TextStyle(fontSize: 11)),
                        onPressed: _attachedPhotos.length >= 3 ? null : () => _addEvidencePhoto(isCamera: false),
                      ),
                    ),
                  ],
                ),

                // Attached Photo Previews
                if (_attachedPhotos.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _attachedPhotos.length,
                      itemBuilder: (ctx, idx) {
                        final photo = _attachedPhotos[idx];
                        final kbSize = (photo.bytes.lengthInBytes / 1024).toStringAsFixed(0);
                        return Container(
                          width: 130,
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF0284C7)),
                          ),
                          child: Stack(
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const Icon(Icons.image_rounded, color: Color(0xFF38BDF8), size: 30),
                                  const SizedBox(height: 4),
                                  Text(
                                    photo.filename,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    l10n.citizenReportPhotoKbMeta(kbSize, 'JPEG'),
                                    style: const TextStyle(color: Colors.white60, fontSize: 9),
                                  ),
                                ],
                              ),
                              Positioned(
                                top: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: () => _removePhoto(idx),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFDC2626),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, size: 12, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 36),

                // SUBMIT BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    key: const Key('submit_report_button'),
                    onPressed: _isSubmitting ? null : _submitReport,
                    child: _isSubmitting
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              ),
                              const SizedBox(width: 14),
                              Flexible(
                                child: Text(
                                  _submissionStatusMessage ?? l10n.citizenReportSubmitting,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          )
                        : Text(
                            l10n.citizenReportSubmitButton,
                            style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.8),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
