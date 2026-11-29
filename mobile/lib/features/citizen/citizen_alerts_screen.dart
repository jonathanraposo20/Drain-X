import 'package:flutter/material.dart';

import '../../core/localization/locale_controller.dart';
import '../../core/network/api_client.dart';
import '../../models/alert_item.dart';
import '../../widgets/alert_card.dart';
import '../../widgets/empty_state_view.dart';

class CitizenAlertsScreen extends StatefulWidget {
  final ApiClient? apiClient;

  const CitizenAlertsScreen({
    super.key,
    this.apiClient,
  });

  @override
  State<CitizenAlertsScreen> createState() => _CitizenAlertsScreenState();
}

class _CitizenAlertsScreenState extends State<CitizenAlertsScreen> {
  late final ApiClient _apiClient;
  List<AlertItem> _alerts = <AlertItem>[];
  bool _activeOnly = true;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ?? ApiClient();
    _fetchAlerts();
  }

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.citizenAlertsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.citizenAlertsRefreshTooltip,
            onPressed: _fetchAlerts,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFF8FAFC),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(l10n.citizenAlertsActiveChip),
                  selected: _activeOnly,
                  onSelected: (_) => _setFilter(true),
                ),
                ChoiceChip(
                  label: Text(l10n.citizenAlertsAllChip),
                  selected: !_activeOnly,
                  onSelected: (_) => _setFilter(false),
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
      final l10n = context.l10n;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          EmptyStateView(
            icon: Icons.notifications_none_rounded,
            title: _activeOnly
                ? l10n.citizenAlertsEmptyActiveTitle
                : l10n.citizenAlertsEmptyAllTitle,
            description: _activeOnly
                ? l10n.citizenAlertsEmptyActiveDesc
                : l10n.citizenAlertsEmptyAllDesc,
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _alerts.length,
      itemBuilder: (context, index) => AlertCard(alert: _alerts[index]),
    );
  }
}
