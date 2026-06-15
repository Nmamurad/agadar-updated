import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../models/alert_model.dart';
import '../providers/alert_provider.dart';
import '../services/language_service.dart';
import 'alert_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
            title: Text(lang.tr('agader')),
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () =>
                    Navigator.pushNamed(context, '/notifications'),
              ),
            ],
          ),
          body: Consumer<AlertProvider>(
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
                      const Icon(Icons.error_outline,
                          size: 48, color: AppTheme.errorColor),
                      const SizedBox(height: 16),
                      Text(alertProvider.error!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => alertProvider.fetchAlerts(),
                        child: Text(lang.tr('retry')),
                      ),
                    ],
                  ),
                );
              }

              final alerts = alertProvider.alerts;

              if (alerts.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle,
                          size: 64, color: AppTheme.successColor),
                      const SizedBox(height: 16),
                      Text(lang.tr('no_alerts_area'),
                          style: AppTextStyles.headline3),
                      const SizedBox(height: 8),
                      Text(lang.tr('stay_safe'),
                          style: AppTextStyles.body2),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => alertProvider.fetchAlerts(),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: alerts.length,
                  itemBuilder: (context, index) =>
                      _buildAlertTile(context, alerts[index], lang),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildAlertTile(
      BuildContext context, Alert alert, LanguageService lang) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => AlertDetailScreen(alert: alert)),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      alert.title,
                      style: AppTextStyles.headline3,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getSeverityColor(alert.severity)
                          .withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      lang.tr(alert.severity.name),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _getSeverityColor(alert.severity),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                alert.description,
                style: AppTextStyles.body2,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.tr(alert.category.name),
                    style: AppTextStyles.caption,
                  ),
                  Text(
                    _getTimeAgo(alert.timestamp),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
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

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) return 'now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }
}
