import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../services/language_service.dart';

class DisasterGuidesScreen extends StatelessWidget {
  const DisasterGuidesScreen({super.key});

  static IconData _iconFor(String key) {
    switch (key) {
      case 'earthquake':
        return Icons.vibration;
      case 'flood':
        return Icons.water_drop;
      case 'fire':
        return Icons.local_fire_department;
      case 'weather':
        return Icons.thunderstorm;
      case 'accident':
        return Icons.car_crash;
      case 'sos':
        return Icons.emergency;
      default:
        return Icons.info_outline;
    }
  }

  static Color _colorFor(String key) {
    switch (key) {
      case 'earthquake':
        return AppTheme.warningColor;
      case 'flood':
        return AppTheme.infoColor;
      case 'fire':
        return AppTheme.criticalRed;
      case 'weather':
        return const Color(0xFF6A1B9A);
      case 'accident':
        return AppTheme.highOrange;
      case 'sos':
        return AppTheme.errorColor;
      default:
        return AppTheme.infoColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();

    return Scaffold(
      appBar: AppBar(
        title: Text(lang.tr('disaster_preparedness')),
        elevation: 0,
        backgroundColor: AppTheme.surfaceColor,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppTheme.sm),
            child: Chip(
              avatar: const Icon(Icons.offline_bolt, size: 14),
              label: Text(lang.tr('offline_available'),
                  style: const TextStyle(fontSize: 10)),
              backgroundColor: AppTheme.successColor.withValues(alpha: 0.15),
            ),
          ),
        ],
      ),
      body: FutureBuilder<String>(
        future: rootBundle.loadString('assets/guides/sorani_guides.json'),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor));
          }

          final map = jsonDecode(snapshot.data!) as Map<String, dynamic>;
          final guides = map.entries.map((e) {
            final value = e.value as Map<String, dynamic>;
            return _GuideEntry(
              key: e.key,
              title: value['title'] as String? ?? e.key,
              steps: List<String>.from(value['steps'] as List? ?? []),
              icon: _iconFor(e.key),
              color: _colorFor(e.key),
            );
          }).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(AppTheme.md),
            itemCount: guides.length,
            itemBuilder: (context, i) => _GuideCard(guide: guides[i]),
          );
        },
      ),
    );
  }
}

class _GuideEntry {
  const _GuideEntry({
    required this.key,
    required this.title,
    required this.steps,
    required this.icon,
    required this.color,
  });
  final String key;
  final String title;
  final List<String> steps;
  final IconData icon;
  final Color color;
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({required this.guide});
  final _GuideEntry guide;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: AppTheme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        tilePadding:
            const EdgeInsets.symmetric(horizontal: AppTheme.md, vertical: 4),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: guide.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(guide.icon, color: guide.color, size: 22),
            ),
            const SizedBox(width: AppTheme.md),
            Expanded(
              child: Text(
                guide.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
            ),
          ],
        ),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(
                AppTheme.lg, 0, AppTheme.lg, AppTheme.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(color: AppTheme.dividerColor),
                const SizedBox(height: AppTheme.sm),
                ...guide.steps.asMap().entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppTheme.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: guide.color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Center(
                            child: Text(
                              '${entry.key + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: guide.color,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTheme.md),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textDark,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
