import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/notification_model.dart' as app_notification;
import '../providers/alert_provider.dart';
import '../providers/notification_provider.dart';
import '../services/language_service.dart';
import 'alert_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _showUnreadOnly = false;
  bool _showPinnedOnly = false;
  bool _processedInitialAlertArg = false;

  @override
  void initState() {
    super.initState();
    final notifProvider = context.read<NotificationProvider>();
    Future.microtask(() => notifProvider.fetchNotifications());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_processedInitialAlertArg) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is String && args.isNotEmpty) {
      _processedInitialAlertArg = true;
      Future.microtask(() => _openAlertFromId(args));
      return;
    }

    _processedInitialAlertArg = true;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('notifications')),
            actions: [
              Consumer<NotificationProvider>(
                builder: (context, provider, _) {
                  return TextButton(
                    onPressed: provider.unreadCount == 0
                        ? null
                        : () async {
                            await provider.markAllAsRead();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content:
                                      Text(lang.tr('mark_all_read'))),
                            );
                          },
                    child: Text(lang.tr('mark_all_read')),
                  );
                },
              ),
            ],
          ),
          body: Consumer<NotificationProvider>(
            builder: (context, provider, _) {
              if (provider.isLoading &&
                  provider.notifications.isEmpty) {
                return const Center(
                    child: CircularProgressIndicator());
              }

              if (provider.error != null &&
                  provider.notifications.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 42, color: AppTheme.errorColor),
                        const SizedBox(height: AppTheme.sm),
                        Text(provider.error!,
                            textAlign: TextAlign.center),
                        const SizedBox(height: AppTheme.md),
                        ElevatedButton(
                          onPressed: provider.fetchNotifications,
                          child: Text(lang.tr('retry')),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final notifications =
                  provider.notifications.where((item) {
                final unreadFilter =
                    !_showUnreadOnly || !item.isRead;
                final pinnedFilter =
                    !_showPinnedOnly || item.isPinned;
                return unreadFilter && pinnedFilter;
              }).toList();

              return Column(
                children: [
                  _buildFilters(provider, lang),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: provider.fetchNotifications,
                      child: notifications.isEmpty
                          ? ListView(
                              children: [
                                const SizedBox(height: 160),
                                Center(
                                  child: Text(
                                      lang.tr('no_notifications')),
                                ),
                              ],
                            )
                          : ListView.separated(
                              padding:
                                  const EdgeInsets.all(AppTheme.md),
                              itemCount: notifications.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: AppTheme.sm),
                              itemBuilder: (context, index) =>
                                  _buildNotificationTile(
                                provider,
                                notifications[index],
                                lang,
                              ),
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFilters(
      NotificationProvider provider, LanguageService lang) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.md, AppTheme.sm, AppTheme.md, 0),
      child: Row(
        children: [
          FilterChip(
            label:
                Text('${lang.tr("notifications")} (${provider.unreadCount})'),
            selected: _showUnreadOnly,
            onSelected: (value) =>
                setState(() => _showUnreadOnly = value),
          ),
          const SizedBox(width: AppTheme.sm),
          FilterChip(
            label: const Text('📌'),
            selected: _showPinnedOnly,
            onSelected: (value) =>
                setState(() => _showPinnedOnly = value),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationTile(
    NotificationProvider provider,
    app_notification.Notification item,
    LanguageService lang,
  ) {
    final tileColor = item.isRead
        ? AppTheme.surfaceColor
        : AppTheme.primaryColor.withValues(alpha: 0.06);

    return Material(
      color: tileColor,
      borderRadius:
          BorderRadius.circular(AppTheme.borderRadiusMedium),
      child: InkWell(
        borderRadius:
            BorderRadius.circular(AppTheme.borderRadiusMedium),
        onTap: () async {
          if (!item.isRead) await provider.markAsRead(item.id);
          await _openNotification(item, lang);
        },
        child: Container(
          padding: const EdgeInsets.all(AppTheme.md),
          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(AppTheme.borderRadiusMedium),
            border: Border.all(color: AppTheme.dividerColor),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.accentColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(item.typeIcon,
                    style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: AppTheme.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: item.isRead
                            ? FontWeight.w500
                            : FontWeight.w700,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(item.body, style: AppTextStyles.body2),
                    const SizedBox(height: 6),
                    Text(_formatTime(item.createdAt),
                        style: AppTextStyles.caption),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    tooltip: item.isPinned ? 'Unpin' : 'Pin',
                    onPressed: () => provider.togglePin(item.id),
                    icon: Icon(
                      item.isPinned
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                      color: item.isPinned
                          ? AppTheme.primaryColor
                          : AppTheme.textLight,
                    ),
                  ),
                  if (!item.isRead)
                    const Icon(Icons.circle,
                        size: 10, color: AppTheme.primaryColor),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }

  Future<void> _openNotification(
      app_notification.Notification item, LanguageService lang) async {
    if (item.relatedAlertId == null || item.relatedAlertId!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(item.title)),
      );
      return;
    }
    await _openAlertFromId(item.relatedAlertId!);
  }

  Future<void> _openAlertFromId(String alertId) async {
    final alertProvider = context.read<AlertProvider>();
    final alert = await alertProvider.getAlertById(alertId);

    if (!mounted) return;
    if (alert == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Alert details are not available right now.')),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AlertDetailScreen(alert: alert),
      ),
    );
  }
}
