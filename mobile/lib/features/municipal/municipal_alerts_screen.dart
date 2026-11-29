import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/auth/auth_service.dart';
import '../../core/localization/domain_l10n.dart';
import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../models/alert_item.dart';
import '../../models/user_session.dart';
import '../../widgets/alert_card.dart';
import '../../widgets/empty_state_view.dart';
import '../auth/unauthorized_screen.dart';

class MunicipalAlertsScreen extends StatefulWidget {
  final ApiClient? apiClient;
  final AuthService? authService;

  const MunicipalAlertsScreen({
    super.key,
    this.apiClient,
    this.authService,
  });

  @override
  State<MunicipalAlertsScreen> createState() => _MunicipalAlertsScreenState();
}

class _MunicipalAlertsScreenState extends State<MunicipalAlertsScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;

  List<AlertItem> _alerts = <AlertItem>[];
  bool _activeOnly = true;
  bool _isLoading = true;
  String? _errorMessage;
  String? _resolvingAlertId;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _authService = widget.authService ?? AuthService();
    if (_isAuthorized) {
      _fetchAlerts();
    } else {
      _isLoading = false;
    }
  }

  bool get _isAuthorized => _authService.checkAccess(UserRole.municipality);

  Future<void> _fetchAlerts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final alerts = await _apiClient.getAlerts(activeOnly: _activeOnly);
      if (!mounted) return;
      setState(() {
        _alerts = alerts;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _setFilter(bool activeOnly) {
    if (_activeOnly == activeOnly) return;
    setState(() {
      _activeOnly = activeOnly;
    });
    _fetchAlerts();
  }

  void _showSnackBar(String text, Color backgroundColor) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: backgroundColor,
        ),
      );
  }

  void _showDemoReadOnlyMessage() {
    _showSnackBar(
      context.l10n.municipalAlertsDemoSnack,
      const Color(0xFFB45309),
    );
  }

  Future<void> _openCreateAlertDialog() async {
    if (_authService.isDemo) {
      _showDemoReadOnlyMessage();
      return;
    }

    final created = await showDialog<AlertItem>(
      context: context,
      builder: (_) => _CreateAlertDialog(apiClient: _apiClient),
    );

    if (created != null && mounted) {
      setState(() {
        final idx = _alerts.indexWhere((a) => a.alertId == created.alertId);
        if (idx >= 0) {
          _alerts[idx] = created;
        } else {
          _alerts.insert(0, created);
        }
      });
      _showSnackBar(
        context.l10n.municipalAlertIssuedSnack(
          created.alertType,
          created.sectionId,
        ),
        const Color(0xFF047857),
      );
    }
  }

  Future<void> _confirmAndResolveAlert(AlertItem alert) async {
    if (_authService.isDemo) {
      _showDemoReadOnlyMessage();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.municipalResolveAlertTitle),
        content: Text(
          context.l10n.municipalResolveAlertConfirm(
            alert.alertType,
            alert.sectionId,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.alertResolve),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _resolvingAlertId = alert.alertId;
    });

    try {
      final resolved = await _apiClient.resolveAlert(alert.alertId);
      if (!mounted) return;
      setState(() {
        _resolvingAlertId = null;
        if (_activeOnly) {
          _alerts.removeWhere((a) => a.alertId == resolved.alertId);
        } else {
          final idx = _alerts.indexWhere((a) => a.alertId == resolved.alertId);
          if (idx >= 0) {
            _alerts[idx] = resolved;
          }
        }
      });
      _showSnackBar(
        context.l10n.municipalAlertResolvedSnack(resolved.alertType),
        const Color(0xFF047857),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _resolvingAlertId = null;
      });
      _showSnackBar(
        e.statusCode == 403
            ? context.l10n.municipalPermissionDenied
            : e.message,
        const Color(0xFFDC2626),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resolvingAlertId = null;
      });
      _showSnackBar(
        context.l10n.municipalResolveAlertFailed('$e'),
        const Color(0xFFDC2626),
      );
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

    final totalCount = _alerts.length;
    final activeCount = _alerts.where((a) => !a.resolved).length;
    final highCriticalCount = _alerts
        .where(
          (a) =>
              !a.resolved &&
              (a.severity == AlertSeverityLevel.high ||
                  a.severity == AlertSeverityLevel.critical),
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.municipalAlertsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: context.l10n.citizenAlertsRefreshTooltip,
            onPressed: _fetchAlerts,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateAlertDialog,
        icon: const Icon(Icons.add_alert),
        label: Text(context.l10n.municipalCreateAlert),
      ),
      body: Column(
        children: [
          if (_authService.isDemo)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: const Color(0xFFFFFBEB),
              child: Text(
                context.l10n.municipalAlertsDemoBanner,
                style: const TextStyle(fontSize: 12, color: Color(0xFF92400E)),
              ),
            ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFF8FAFC),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(context.l10n.citizenAlertsActiveChip),
                      selected: _activeOnly,
                      onSelected: (_) => _setFilter(true),
                    ),
                    ChoiceChip(
                      label: Text(context.l10n.citizenAlertsAllChip),
                      selected: !_activeOnly,
                      onSelected: (_) => _setFilter(false),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.municipalAlertsSummary(
                    totalCount,
                    activeCount,
                    highCriticalCount,
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchAlerts,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 44,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n.citizenAlertsLoadErrorTitle,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF475569)),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _fetchAlerts,
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.retry),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_alerts.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          EmptyStateView(
            icon: Icons.notifications_none_rounded,
            title: _activeOnly
                ? context.l10n.citizenAlertsEmptyActiveTitle
                : context.l10n.citizenAlertsEmptyAllTitle,
            description: _activeOnly
                ? context.l10n.municipalAlertsEmptyActiveDesc
                : context.l10n.municipalAlertsEmptyAllDesc,
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: _alerts.length,
      itemBuilder: (context, index) {
        final alert = _alerts[index];
        return AlertCard(
          alert: alert,
          isResolving: _resolvingAlertId == alert.alertId,
          onResolve:
              alert.resolved ? null : () => _confirmAndResolveAlert(alert),
        );
      },
    );
  }
}

class _CreateAlertDialog extends StatefulWidget {
  final ApiClient apiClient;

  const _CreateAlertDialog({required this.apiClient});

  @override
  State<_CreateAlertDialog> createState() => _CreateAlertDialogState();
}

class _CreateAlertDialogState extends State<_CreateAlertDialog> {
  final _formKey = GlobalKey<FormState>();
  final _sectionController = TextEditingController();
  final _typeController = TextEditingController();
  final _messageController = TextEditingController();
  final _contextController = TextEditingController();
  AlertSeverityLevel _selectedSeverity = AlertSeverityLevel.warning;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void dispose() {
    _sectionController.dispose();
    _typeController.dispose();
    _messageController.dispose();
    _contextController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    Map<String, dynamic> contextData = const <String, dynamic>{};
    final rawContext = _contextController.text.trim();
    if (rawContext.isNotEmpty) {
      contextData = Map<String, dynamic>.from(jsonDecode(rawContext) as Map);
    }

    try {
      final result = await widget.apiClient.createAlert(
        sectionId: _sectionController.text.trim(),
        alertType: _typeController.text.trim(),
        message: _messageController.text.trim(),
        severity: _selectedSeverity,
        contextData: contextData,
      );
      if (mounted) {
        Navigator.pop(context, result);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = e.statusCode == 403
            ? context.l10n.municipalPermissionDenied
            : e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.municipalIssueAlertTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_submitError != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Text(
                    _submitError!,
                    style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              TextFormField(
                controller: _sectionController,
                decoration: InputDecoration(
                  labelText: context.l10n.municipalSectionIdLabel,
                  hintText: context.l10n.municipalSectionIdHint,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return context.l10n.municipalSectionIdRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _typeController,
                decoration: InputDecoration(
                  labelText: context.l10n.municipalAlertTypeLabel,
                  hintText: context.l10n.municipalAlertTypeHint,
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.length < 2 || trimmed.length > 64) {
                    return context.l10n.municipalAlertTypeLength;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<AlertSeverityLevel>(
                initialValue: _selectedSeverity,
                decoration: InputDecoration(
                  labelText: context.l10n.municipalSeverityRequiredLabel,
                ),
                items: AlertSeverityLevel.creatableValues
                    .map(
                      (level) => DropdownMenuItem(
                        value: level,
                        child: Text(
                          DomainL10n.alertSeverityLabel(level, context.l10n),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() {
                            _selectedSeverity = val;
                          });
                        }
                      },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _messageController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: context.l10n.municipalAlertMessageLabel,
                  hintText: context.l10n.municipalAlertMessageHint,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return context.l10n.municipalAlertMessageRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _contextController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: context.l10n.municipalContextDataLabel,
                  hintText: '{"inflow_lpm": 18.5}',
                ),
                validator: (v) {
                  final raw = v?.trim() ?? '';
                  if (raw.isEmpty) return null;
                  try {
                    final decoded = jsonDecode(raw);
                    if (decoded is! Map) {
                      return context.l10n.municipalContextDataObjectError;
                    }
                  } catch (_) {
                    return context.l10n.municipalContextDataInvalidJson;
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(
            _isSubmitting
                ? context.l10n.municipalCreatingAlert
                : context.l10n.municipalCreateAlert,
          ),
        ),
      ],
    );
  }
}
