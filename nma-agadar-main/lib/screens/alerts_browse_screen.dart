import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../models/alert_model.dart';
import '../providers/alert_provider.dart';
import '../services/language_service.dart';
import 'alert_detail_screen.dart';

class AlertsBrowseScreen extends StatefulWidget {
  const AlertsBrowseScreen({super.key});

  @override
  State<AlertsBrowseScreen> createState() => _AlertsBrowseScreenState();
}

class _AlertsBrowseScreenState extends State<AlertsBrowseScreen> {
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    final alertProvider = context.read<AlertProvider>();
    Future.microtask(() => alertProvider.fetchAlerts());
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('alerts')),
            elevation: 0,
            backgroundColor: AppTheme.surfaceColor,
          ),
          body: Column(
            children: [
              _buildFilterBar(lang),
              Expanded(
                child: Consumer<AlertProvider>(
                  builder: (context, alertProvider, _) {
                    if (alertProvider.isLoading) {
                      return const Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.primaryColor),
                      );
                    }

                    if (alertProvider.error != null) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(alertProvider.error!),
                            const SizedBox(height: AppTheme.md),
                            ElevatedButton(
                              onPressed: () => alertProvider.fetchAlerts(),
                              child: Text(lang.tr('retry')),
                            ),
                          ],
                        ),
                      );
                    }

                    final filtered = _filterAlerts(alertProvider.alerts);

                    if (filtered.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_outlined,
                                size: 48, color: Colors.grey[400]),
                            const SizedBox(height: AppTheme.md),
                            Text(
                              lang.tr('no_alerts_area'),
                              style: TextStyle(
                                  fontSize: 16, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(AppTheme.md),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) =>
                          _buildAlertTile(context, filtered[index], lang),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterBar(LanguageService lang) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      color: AppTheme.surfaceColor,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip(
              label: lang.tr('all'),
              active: _selectedCategory == null,
              onTap: () => setState(() => _selectedCategory = null),
            ),
            _buildFilterChip(
              label: lang.tr('earthquake'),
              active: _selectedCategory == 'earthquake',
              onTap: () =>
                  setState(() => _selectedCategory = 'earthquake'),
            ),
            _buildFilterChip(
              label: lang.tr('fire'),
              active: _selectedCategory == 'fire',
              onTap: () => setState(() => _selectedCategory = 'fire'),
            ),
            _buildFilterChip(
              label: lang.tr('flood'),
              active: _selectedCategory == 'flood',
              onTap: () =>
                  setState(() => _selectedCategory = 'flood'),
            ),
            _buildFilterChip(
              label: lang.tr('weather'),
              active: _selectedCategory == 'weather',
              onTap: () =>
                  setState(() => _selectedCategory = 'weather'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        label: Text(label),
        selected: active,
        onSelected: (_) => onTap(),
        backgroundColor: Colors.transparent,
        selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
        side: BorderSide(
          color: active ? AppTheme.primaryColor : AppTheme.dividerColor,
        ),
        labelStyle: TextStyle(
          color: active ? AppTheme.primaryColor : AppTheme.textDark,
          fontWeight: active ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildAlertTile(
      BuildContext context, Alert alert, LanguageService lang) {
    final severityColor = _getSeverityColor(alert.severity);
    final categoryIcon = _getCategoryIcon(alert.category);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border:
            Border.all(color: severityColor.withValues(alpha: 0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AlertDetailScreen(alert: alert),
            ),
          ),
          borderRadius:
              BorderRadius.circular(AppTheme.borderRadiusMedium),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: severityColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(categoryIcon,
                          color: severityColor, size: 20),
                    ),
                    const SizedBox(width: AppTheme.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            alert.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: severityColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        lang.tr(alert.severity.name).toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: severityColor,
                        ),
                      ),
                    ),
                    Text(
                      _formatTime(alert.timestamp),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textLight,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Alert> _filterAlerts(List<Alert> alerts) {
    return alerts.where((alert) {
      if (_selectedCategory != null &&
          alert.category.name != _selectedCategory) {
        return false;
      }
      return true;
    }).toList();
  }

  Color _getSeverityColor(AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.critical:
        return AppTheme.criticalRed;
      case AlertSeverity.high:
        return AppTheme.highOrange;
      case AlertSeverity.medium:
        return AppTheme.mediumYellow;
      case AlertSeverity.low:
        return AppTheme.lowGreen;
    }
  }

  IconData _getCategoryIcon(AlertCategory category) {
    switch (category) {
      case AlertCategory.earthquake:
        return Icons.vibration;
      case AlertCategory.flood:
        return Icons.water_drop;
      case AlertCategory.fire:
        return Icons.local_fire_department;
      case AlertCategory.weather:
        return Icons.cloud;
      case AlertCategory.accident:
        return Icons.car_crash;
      case AlertCategory.other:
        return Icons.info;
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}
