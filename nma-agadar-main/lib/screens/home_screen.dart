import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../models/alert_model.dart';
import '../providers/alert_provider.dart';
import '../providers/user_provider.dart';
import '../providers/notification_provider.dart';
import '../widgets/custom_widgets.dart' as custom_widgets;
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
    Future.microtask(() {
      context.read<AlertProvider>().fetchAlerts();
      context.read<NotificationProvider>().fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AGADER'),
        elevation: 0,
        actions: [
          Consumer<NotificationProvider>(
            builder: (context, notificationProvider, child) {
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () {
                      Navigator.pushNamed(context, '/notifications');
                    },
                  ),
                  if (notificationProvider.unreadCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: AppTheme.errorColor,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        child: Text(
                          '${notificationProvider.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () {
              // TODO: Open drawer or menu
            },
          ),
        ],
      ),
      body: Consumer<AlertProvider>(
        builder: (context, alertProvider, child) {
          if (alertProvider.isLoading) {
            return const custom_widgets.LoadingWidget(message: 'Loading alerts...');
          }

          if (alertProvider.error != null) {
            return custom_widgets.ErrorWidget(
              message: alertProvider.error!,
              onRetry: () {
                alertProvider.fetchAlerts();
              },
            );
          }

          return RefreshIndicator(
            onRefresh: () => alertProvider.fetchAlerts(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Section
                    _buildHeaderSection(context),
                    const SizedBox(height: AppTheme.lg),

                    // Stats Section
                    _buildStatsSection(context, alertProvider),
                    const SizedBox(height: AppTheme.lg),

                    // Filters Section
                    _buildFilterSection(context, alertProvider),
                    const SizedBox(height: AppTheme.md),

                    // Alerts List
                    _buildAlertsList(context, alertProvider),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderSection(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome back!',
              style: AppTextStyles.headline2,
            ),
            const SizedBox(height: 4),
            Text(
              userProvider.currentUser?.displayName ?? 'User',
              style: AppTextStyles.body2,
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatsSection(BuildContext context, AlertProvider alertProvider) {
    final alerts = alertProvider.alerts;
    final criticalCount = alerts.where((a) => a.severity == AlertSeverity.critical).length;
    final activeCount = alerts.where((a) => a.status == AlertStatus.active).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overview',
          style: AppTextStyles.headline3,
        ),
        const SizedBox(height: AppTheme.md),
        // First row
        Row(
          children: [
            Expanded(
              child: custom_widgets.StatCard(
                title: 'Active',
                value: activeCount.toString(),
                icon: '🚨',
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: AppTheme.md),
            Expanded(
              child: custom_widgets.StatCard(
                title: 'Critical',
                value: criticalCount.toString(),
                icon: '⚠️',
                color: AppTheme.criticalRed,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.md),
        // Second row
        Row(
          children: [
            Expanded(
              child: custom_widgets.StatCard(
                title: 'Total',
                value: alerts.length.toString(),
                icon: '📊',
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(width: AppTheme.md),
            Expanded(
              child: custom_widgets.StatCard(
                title: 'Nearby',
                value: '${_getAlertsNearby(alertProvider).length}',
                icon: '📍',
                color: AppTheme.infoColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterSection(BuildContext context, AlertProvider alertProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Filter by Severity',
          style: AppTextStyles.headline3,
        ),
        const SizedBox(height: AppTheme.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip('All', null, alertProvider),
              const SizedBox(width: AppTheme.sm),
              _buildFilterChip('Critical', 'critical', alertProvider),
              const SizedBox(width: AppTheme.sm),
              _buildFilterChip('High', 'high', alertProvider),
              const SizedBox(width: AppTheme.sm),
              _buildFilterChip('Medium', 'medium', alertProvider),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String? severity, AlertProvider alertProvider) {
    final isSelected = alertProvider.alerts.isEmpty ? severity == null : true;

    return GestureDetector(
      onTap: () {
        if (severity == null) {
          alertProvider.clearFilters();
        } else {
          alertProvider.filterBySeverity(severity);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.md,
          vertical: AppTheme.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.transparent,
          border: Border.all(
            color: AppTheme.primaryColor,
          ),
          borderRadius: BorderRadius.circular(AppTheme.borderRadiusSmall),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.primaryColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildAlertsList(BuildContext context, AlertProvider alertProvider) {
    final alerts = alertProvider.alerts;

    if (alerts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.lg),
        child: Column(
          children: [
            const Icon(Icons.check_circle, size: 64, color: AppTheme.successColor),
            const SizedBox(height: AppTheme.md),
            Text(
              'No alerts in your area',
              style: AppTextStyles.headline3,
            ),
            const SizedBox(height: 4),
            Text(
              'Stay safe and be prepared!',
              style: AppTextStyles.body2,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Alerts',
              style: AppTextStyles.headline3,
            ),
            Text(
              '${alerts.length} alerts',
              style: AppTextStyles.caption,
            ),
          ],
        ),
        const SizedBox(height: AppTheme.md),
        ...alerts.map((alert) {
          return custom_widgets.AlertCard(
            title: alert.title,
            description: alert.description,
            category: alert.category.name,
            severity: alert.severity.name,
            timestamp: alert.timestamp,
            location: 'Near your location',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AlertDetailScreen(alert: alert),
                ),
              );
            },
          );
        }),
      ],
    );
  }

  List<dynamic> _getAlertsNearby(AlertProvider alertProvider) {
    // Implement nearby alerts based on location
    return alertProvider.alerts.take(3).toList();
  }
}

