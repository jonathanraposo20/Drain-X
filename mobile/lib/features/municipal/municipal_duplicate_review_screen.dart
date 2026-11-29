import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_service.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../models/duplicate_link.dart';
import '../../models/user_session.dart';
import '../../widgets/authenticated_network_image.dart';
import '../../widgets/severity_badge.dart';
import '../../widgets/status_badge.dart';
import '../auth/unauthorized_screen.dart';

class MunicipalDuplicateReviewScreen extends StatefulWidget {
  final DuplicateLinkDetail detail;
  final ApiClient? apiClient;
  final AuthService? authService;

  const MunicipalDuplicateReviewScreen({
    super.key,
    required this.detail,
    this.apiClient,
    this.authService,
  });

  @override
  State<MunicipalDuplicateReviewScreen> createState() =>
      _MunicipalDuplicateReviewScreenState();
}

class _MunicipalDuplicateReviewScreenState
    extends State<MunicipalDuplicateReviewScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late DuplicateLink _link;

  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _notesController = TextEditingController();

  late String _selectedPrimaryId;
  bool _isSubmitting = false;
  String? _actionError;

  final Map<String, List<String>> _loadedPhotos = <String, List<String>>{};
  final Set<String> _loadingPhotoIds = <String>{};
  final Map<String, String> _photoErrors = <String, String>{};

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _authService = widget.authService ?? AuthService();
    _link = widget.detail.link;
    _selectedPrimaryId = _link.primaryIncidentId ?? _link.incidentLowId;

    if (_isAuthorized) {
      _loadPhotosIfNeeded(widget.detail.incidentLow);
      _loadPhotosIfNeeded(widget.detail.incidentHigh);
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool get _isAuthorized => _authService.checkAccess(UserRole.municipality);

  void _loadPhotosIfNeeded(DuplicateIncidentSummary? summary) {
    if (summary == null || summary.photoCount <= 0) return;
    final id = summary.id;
    if (id.isEmpty || _loadingPhotoIds.contains(id)) return;

    _loadingPhotoIds.add(id);
    unawaited(_fetchIncidentPhotos(id));
  }

  Future<void> _fetchIncidentPhotos(String incidentId) async {
    try {
      final full = await _apiClient.getIncident(incidentId);
      if (!mounted) return;
      setState(() {
        _loadingPhotoIds.remove(incidentId);
        _loadedPhotos[incidentId] = full.photos;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingPhotoIds.remove(incidentId);
        _photoErrors[incidentId] = e.statusCode == 403
            ? context.l10n.dupPhotoRestricted
            : context.l10n.dupPhotoLoadError;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingPhotoIds.remove(incidentId);
        _photoErrors[incidentId] = context.l10n.dupPhotoLoadError;
      });
    }
  }

  Future<void> _reloadLatestLinkState() async {
    try {
      final queue = await _apiClient.getDuplicateQueue(status: 'ALL', limit: 100);
      if (!mounted) return;
      for (final item in queue.items) {
        if (item.link.linkId == _link.linkId) {
          setState(() {
            _link = item.link;
            if (_link.primaryIncidentId != null) {
              _selectedPrimaryId = _link.primaryIncidentId!;
            }
          });
          return;
        }
      }
    } catch (_) {
      // Preserve existing state if reload fails
    }
  }

  Future<void> _submitReview({required bool confirmDuplicate}) async {
    if (_isSubmitting) return;
    if (_authService.isDemo) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.dupReviewDemoSnack),
            backgroundColor: const Color(0xFFB45309),
          ),
        );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          confirmDuplicate
              ? context.l10n.dupConfirmDialogTitle
              : context.l10n.dupDismissDialogTitle,
        ),
        content: Text(
          confirmDuplicate
              ? context.l10n.dupConfirmDialogBody(
                  _link.incidentLowId,
                  _link.incidentHighId,
                  _selectedPrimaryId,
                )
              : context.l10n.dupDismissDialogBody(
                  _link.incidentLowId,
                  _link.incidentHighId,
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              confirmDuplicate
                  ? context.l10n.dupConfirmAction
                  : context.l10n.dupDismissAction,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isSubmitting = true;
      _actionError = null;
    });

    try {
      final updated = confirmDuplicate
          ? await _apiClient.confirmDuplicateLink(
              _link.linkId,
              primaryIncidentId: _selectedPrimaryId,
              reason: _reasonController.text.trim(),
              internalNotes: _notesController.text.trim(),
              override: false,
              expectedVersion: _link.reviewVersion,
            )
          : await _apiClient.dismissDuplicateLink(
              _link.linkId,
              reason: _reasonController.text.trim(),
              internalNotes: _notesController.text.trim(),
              override: false,
              expectedVersion: _link.reviewVersion,
            );

      if (!mounted) return;
      setState(() {
        _link = updated;
        _isSubmitting = false;
      });
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        if (e.statusCode == 403) {
          _actionError = context.l10n.municipalPermissionDenied;
        } else if (e.statusCode == 409) {
          _actionError = context.l10n.dupConflictReloaded;
        } else {
          _actionError = e.message;
        }
      });
      if (e.statusCode == 409) {
        await _reloadLatestLinkState();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _actionError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthorized) {
      return UnauthorizedScreen(
        requiredRole: UserRole.municipality,
        userRole: _authService.currentRole,
      );
    }

    final lowCard = _buildIncidentCard(
      label: context.l10n.dupIncidentALabel,
      incidentId: _link.incidentLowId,
      summary: widget.detail.incidentLow,
    );
    final highCard = _buildIncidentCard(
      label: context.l10n.dupIncidentBLabel,
      incidentId: _link.incidentHighId,
      summary: widget.detail.incidentHigh,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.dupReviewTitle(_link.linkId)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_authService.isDemo)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Text(
                  context.l10n.dupReviewDemoBanner,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF92400E)),
                ),
              ),
            _buildLinkHeaderCard(),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 720) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: lowCard),
                      const SizedBox(width: 12),
                      Expanded(child: highCard),
                    ],
                  );
                }
                return Column(
                  children: [
                    lowCard,
                    const SizedBox(height: 12),
                    highCard,
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            if (_link.linkStatus.isPendingReview)
              _buildReviewFormCard()
            else
              _buildReviewedOutcomeCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkHeaderCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            Text(
              context.l10n.dupHeaderStatus(_link.rawLinkStatus),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              context.l10n.dupHeaderConfidence(
                _link.rawConfidenceBand,
                _link.confidencePercent,
              ),
            ),
            Text(
              context.l10n.dupHeaderDistance(
                _link.distanceMeters.toStringAsFixed(1),
              ),
            ),
            Text(context.l10n.dupHeaderTimeDelta(_link.timeDeltaSeconds)),
            Text(context.l10n.dupHeaderVersion(_link.reviewVersion)),
            if (_link.matchReasons.isNotEmpty)
              Text(
                context.l10n.dupHeaderReasons(_link.matchReasons.join(', ')),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncidentCard({
    required String label,
    required String incidentId,
    required DuplicateIncidentSummary? summary,
  }) {
    final photos = _loadedPhotos[incidentId] ?? const <String>[];
    final isLoadingPhotos = _loadingPhotoIds.contains(incidentId);
    final photoError = _photoErrors[incidentId];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              incidentId,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (summary == null) ...[
              const SizedBox(height: 8),
              Text(context.l10n.dupSummaryUnavailable),
            ] else ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  SeverityBadge(severity: summary.severity, isCompact: true),
                  StatusBadge(status: summary.status, isCompact: true),
                  Chip(
                    label: Text(
                      DomainL10n.incidentCategoryLabel(
                        summary.category,
                        context.l10n,
                      ),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(summary.description),
              const SizedBox(height: 8),
              Text(
                context.l10n.dupCardSource(summary.source),
                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
              ),
              if (summary.hasValidCoordinates)
                Text(
                  context.l10n.dupCardCoordinates(
                    summary.latitude.toStringAsFixed(4),
                    summary.longitude.toStringAsFixed(4),
                  ),
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF475569)),
                ),
              Text(
                context.l10n.dupCardCreated(
                  DateFormat(
                    'MMM d, HH:mm',
                    DomainL10n.safeDateFormatLocale(context),
                  ).format(summary.createdAt.toLocal()),
                ),
                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
              ),
              Text(
                context.l10n.dupCardUpdated(
                  DateFormat(
                    'MMM d, HH:mm',
                    DomainL10n.safeDateFormatLocale(context),
                  ).format(summary.updatedAt.toLocal()),
                ),
                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
              ),
              Text(
                context.l10n.dupCardPhotos(summary.photoCount),
                style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
              ),
              if (isLoadingPhotos) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(),
              ] else if (photoError != null) ...[
                const SizedBox(height: 8),
                Text(
                  photoError,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB45309),
                  ),
                ),
              ] else if (photos.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) => ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: AuthenticatedNetworkImage(
                          photoPath: photos[idx],
                          apiClient: _apiClient,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReviewFormCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.dupDecisionHeading,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              if (_actionError != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Text(
                    _actionError!,
                    style: const TextStyle(color: Color(0xFFB91C1C)),
                  ),
                ),
              ],
              Text(
                context.l10n.dupPrimaryPrompt,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              RadioGroup<String>(
                groupValue: _selectedPrimaryId,
                onChanged: _isSubmitting
                    ? (_) {}
                    : (v) {
                        if (v != null) {
                          setState(() => _selectedPrimaryId = v);
                        }
                      },
                child: Column(
                  children: [
                    RadioListTile<String>(
                      title: Text(_link.incidentLowId),
                      value: _link.incidentLowId,
                      contentPadding: EdgeInsets.zero,
                    ),
                    RadioListTile<String>(
                      title: Text(_link.incidentHighId),
                      value: _link.incidentHighId,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
              TextFormField(
                controller: _reasonController,
                enabled: !_isSubmitting,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: context.l10n.dupReasonLabel,
                  hintText: context.l10n.dupReasonHint,
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.length < 3 || trimmed.length > 500) {
                    return context.l10n.dupReasonLengthError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _notesController,
                enabled: !_isSubmitting,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: context.l10n.dupInternalNotesLabel,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : () => _submitReview(confirmDuplicate: true),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      _isSubmitting
                          ? context.l10n.dupSubmitting
                          : context.l10n.dupConfirmButton,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : () => _submitReview(confirmDuplicate: false),
                    icon: const Icon(Icons.cancel_outlined),
                    label: Text(context.l10n.dupDismissButton),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviewedOutcomeCard() {
    return Card(
      color: const Color(0xFFF8FAFC),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.dupCompletedHeading(_link.rawLinkStatus),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_link.primaryIncidentId != null)
              Text(context.l10n.dupOutcomePrimary(_link.primaryIncidentId!)),
            if (_link.duplicateIncidentId != null)
              Text(
                context.l10n.dupOutcomeDuplicate(_link.duplicateIncidentId!),
              ),
            if (_link.reviewedBy != null)
              Text(
                context.l10n.dupOutcomeReviewedBy(
                  _link.reviewedBy!,
                  _link.reviewedRole ?? 'municipality',
                ),
              ),
            if (_link.reviewedAt != null)
              Text(
                context.l10n.dupOutcomeReviewedAt(
                  DateFormat(
                    'MMM d, HH:mm',
                    DomainL10n.safeDateFormatLocale(context),
                  ).format(_link.reviewedAt!.toLocal()),
                ),
              ),
            if (_link.reviewReason != null && _link.reviewReason!.isNotEmpty)
              Text(context.l10n.dupOutcomeReason(_link.reviewReason!)),
          ],
        ),
      ),
    );
  }
}
