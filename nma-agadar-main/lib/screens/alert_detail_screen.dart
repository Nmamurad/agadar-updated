import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../models/alert_model.dart';
import '../providers/user_provider.dart';
import '../services/language_service.dart';

class AlertDetailScreen extends StatelessWidget {
  final Alert alert;

  const AlertDetailScreen({super.key, required this.alert});

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('alert_details')),
            elevation: 0,
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(AppTheme.md),
                  color: _getSeverityColor().withValues(alpha: 0.1),
                  child: Row(
                    children: [
                      Text(
                        alert.categoryIcon,
                        style: const TextStyle(fontSize: 48),
                      ),
                      const SizedBox(width: AppTheme.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(alert.title, style: AppTextStyles.headline3),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.sm,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _getSeverityColor().withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(
                                    AppTheme.borderRadiusSmall),
                              ),
                              child: Text(
                                lang.tr(alert.severity.name).toUpperCase(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _getSeverityColor(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(AppTheme.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoSection(
                        lang.tr('timing'),
                        [
                          _buildInfoRow(lang.tr('reported_at'),
                              _formatDateTime(alert.timestamp)),
                          if (alert.expiryTime != null)
                            _buildInfoRow(lang.tr('expires_at'),
                                _formatDateTime(alert.expiryTime!)),
                        ],
                      ),
                      const SizedBox(height: AppTheme.lg),

                      Text(lang.tr('section_description'),
                          style: AppTextStyles.headline3),
                      const SizedBox(height: AppTheme.sm),
                      Text(alert.description, style: AppTextStyles.body1),
                      const SizedBox(height: AppTheme.lg),

                      _buildInfoSection(
                        lang.tr('location'),
                        [
                          _buildInfoRow(lang.tr('latitude_label'),
                              alert.latitude.toStringAsFixed(4)),
                          _buildInfoRow(lang.tr('longitude_label'),
                              alert.longitude.toStringAsFixed(4)),
                          _buildInfoRow(lang.tr('coverage_radius'),
                              '${alert.radiusKm.toStringAsFixed(1)} km'),
                        ],
                      ),
                      const SizedBox(height: AppTheme.lg),

                      _buildInfoSection(
                        lang.tr('impact'),
                        [
                          _buildInfoRow(lang.tr('affected_people'),
                              alert.affectedPeople.toString()),
                          _buildInfoRow(
                              lang.tr('source_agency'), alert.sourceAgency),
                          _buildInfoRow(
                            lang.tr('verified_label'),
                            alert.isVerified
                                ? lang.tr('yes_verified')
                                : lang.tr('not_verified'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.lg),

                      if (alert.tags.isNotEmpty) ...[
                        Text(lang.tr('tags'), style: AppTextStyles.headline3),
                        const SizedBox(height: AppTheme.sm),
                        Wrap(
                          spacing: AppTheme.sm,
                          runSpacing: AppTheme.sm,
                          children: alert.tags.map((tag) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTheme.md,
                                vertical: AppTheme.xs,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(
                                    AppTheme.borderRadiusSmall),
                                border:
                                    Border.all(color: AppTheme.primaryColor),
                              ),
                              child: Text(
                                tag,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: AppTheme.lg),
                      ],

                      if (alert.imageUrl != null) ...[
                        Text(lang.tr('alert_image'),
                            style: AppTextStyles.headline3),
                        const SizedBox(height: AppTheme.sm),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                              AppTheme.borderRadiusMedium),
                          child: Image.network(
                            alert.imageUrl!,
                            fit: BoxFit.cover,
                            height: 200,
                            width: double.infinity,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 200,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: AppTheme.dividerColor,
                                  borderRadius: BorderRadius.circular(
                                      AppTheme.borderRadiusMedium),
                                ),
                                child: const Center(
                                  child: Icon(Icons.image_not_supported),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: AppTheme.lg),
                      ],

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => _shareAlert(context, lang),
                          child: Text(lang.tr('share_alert')),
                        ),
                      ),
                      const SizedBox(height: AppTheme.sm),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () =>
                              _showNotificationPreferences(context, lang),
                          child: Text(lang.tr('set_notif_prefs')),
                        ),
                      ),
                      const SizedBox(height: AppTheme.md),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getSeverityColor() {
    switch (alert.severity) {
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

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.headline3),
        const SizedBox(height: AppTheme.sm),
        Container(
          padding: const EdgeInsets.all(AppTheme.md),
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius:
                BorderRadius.circular(AppTheme.borderRadiusMedium),
            border: Border.all(color: AppTheme.dividerColor),
          ),
          child: Column(
            children: [
              ...children.asMap().entries.map((entry) {
                final isLast = entry.key == children.length - 1;
                return Column(
                  children: [
                    entry.value,
                    if (!isLast) const Divider(height: AppTheme.md),
                  ],
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.body2),
        Flexible(
          child: Text(
            value,
            style: AppTextStyles.body1,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _shareAlert(BuildContext context, LanguageService lang) async {
    final payload = StringBuffer()
      ..writeln('AGADER Emergency Alert')
      ..writeln('Title: ${alert.title}')
      ..writeln('Category: ${alert.category.name.toUpperCase()}')
      ..writeln('Severity: ${alert.severity.name.toUpperCase()}')
      ..writeln('Reported: ${_formatDateTime(alert.timestamp)}')
      ..writeln(
          'Location: ${alert.latitude.toStringAsFixed(4)}, ${alert.longitude.toStringAsFixed(4)}')
      ..writeln('Description: ${alert.description}')
      ..writeln('Source: ${alert.sourceAgency}')
      ..writeln('Verified: ${alert.isVerified ? 'Yes' : 'No'}');

    await Clipboard.setData(ClipboardData(text: payload.toString()));

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(lang.tr('alert_shared'))),
    );
  }

  Future<void> _showNotificationPreferences(
      BuildContext context, LanguageService lang) async {
    final userProvider = context.read<UserProvider>();
    final currentUser = userProvider.currentUser;

    bool notificationsEnabled = currentUser?.receiveNotifications ?? true;
    final selectedCategories = <String>{
      ...(currentUser?.subscribedCategories ?? []),
      alert.category.name,
    };

    final allCategories = AlertCategory.values.map((e) => e.name).toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppTheme.md,
                right: AppTheme.md,
                top: AppTheme.md,
                bottom:
                    MediaQuery.of(context).viewInsets.bottom + AppTheme.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lang.tr('notification_prefs'),
                      style: AppTextStyles.headline3),
                  const SizedBox(height: AppTheme.sm),
                  SwitchListTile(
                    value: notificationsEnabled,
                    contentPadding: EdgeInsets.zero,
                    title: Text(lang.tr('enable_push')),
                    onChanged: (value) {
                      setSheetState(() => notificationsEnabled = value);
                    },
                  ),
                  const SizedBox(height: AppTheme.sm),
                  Text(lang.tr('subscribed_categories')),
                  const SizedBox(height: AppTheme.sm),
                  Wrap(
                    spacing: AppTheme.sm,
                    runSpacing: AppTheme.sm,
                    children: allCategories.map((category) {
                      final isSelected =
                          selectedCategories.contains(category);
                      return FilterChip(
                        selected: isSelected,
                        label: Text(lang.tr(category).toUpperCase()),
                        onSelected: (value) {
                          setSheetState(() {
                            if (value) {
                              selectedCategories.add(category);
                            } else {
                              selectedCategories.remove(category);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppTheme.md),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        await userProvider.updateNotificationPreferences(
                            notificationsEnabled);
                        await userProvider.updateSubscribedCategories(
                          selectedCategories.toList()..sort(),
                        );

                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(lang.tr('prefs_updated'))),
                        );
                      },
                      child: Text(lang.tr('save_prefs')),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
