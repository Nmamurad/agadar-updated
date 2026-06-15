import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../services/language_service.dart';

class AdminPanelScreen extends StatelessWidget {
  const AdminPanelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    return Scaffold(
      appBar: AppBar(
        title: Text(lang.tr('admin_panel')),
        elevation: 0,
        backgroundColor: AppTheme.surfaceColor,
      ),
      body: const SingleChildScrollView(
        child: Column(
          children: [
            _StatsSection(),
            _SystemActivitySection(),
            _CrowdReportsSection(),
            _SystemControlsSection(),
            SizedBox(height: AppTheme.lg),
          ],
        ),
      ),
    );
  }
}

// ── Stats ─────────────────────────────────────────────────────────────────────

class _StatsSection extends StatelessWidget {
  const _StatsSection();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    return Padding(
      padding: const EdgeInsets.all(AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.tr('system_overview'),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppTheme.md),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('crowd_reports')
                .where('approved', isEqualTo: false)
                .snapshots(),
            builder: (context, snapshot) {
              final pendingCount = snapshot.data?.docs.length ?? 0;
              return GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: AppTheme.md,
                crossAxisSpacing: AppTheme.md,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _StatCard(
                      label: lang.tr('active_alerts'),
                      value: '—',
                      icon: Icons.warning,
                      color: AppTheme.errorColor),
                  _StatCard(
                      label: lang.tr('pending_reviews'),
                      value: '$pendingCount',
                      icon: Icons.assignment,
                      color: AppTheme.warningColor),
                  _StatCard(
                      label: lang.tr('system_status'),
                      value: lang.tr('operating_normally'),
                      icon: Icons.check_circle,
                      color: AppTheme.successColor),
                  _StatCard(
                      label: lang.tr('database'),
                      value: lang.tr('connected'),
                      icon: Icons.storage,
                      color: AppTheme.infoColor),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: AppTheme.md),
          Text(value,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark)),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 11, color: AppTheme.textLight)),
        ],
      ),
    );
  }
}

// ── System Activity ────────────────────────────────────────────────────────────

class _SystemActivitySection extends StatelessWidget {
  const _SystemActivitySection();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.tr('system_activity'),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppTheme.md),
          Container(
            padding: const EdgeInsets.all(AppTheme.md),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius:
                  BorderRadius.circular(AppTheme.borderRadiusMedium),
              border: Border.all(color: AppTheme.dividerColor),
            ),
            child: Column(
              children: [
                _ActivityRow('Alert System', lang.tr('operating_normally'),
                    AppTheme.successColor),
                const Divider(color: AppTheme.dividerColor),
                _ActivityRow(
                    'Firebase Auth', lang.tr('connected'), AppTheme.successColor),
                const Divider(color: AppTheme.dividerColor),
                _ActivityRow(
                    'Firestore', lang.tr('connected'), AppTheme.successColor),
                const Divider(color: AppTheme.dividerColor),
                _ActivityRow(
                    'FCM Push', lang.tr('active'), AppTheme.successColor),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow(this.title, this.status, this.color);
  final String title;
  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textDark)),
          Row(
            children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 8),
              Text(status,
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.textLight)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Crowd Reports (live Firestore) ─────────────────────────────────────────────

class _CrowdReportsSection extends StatelessWidget {
  const _CrowdReportsSection();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    return Padding(
      padding: const EdgeInsets.all(AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.tr('community_reports'),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppTheme.md),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('crowd_reports')
                .orderBy('createdAt', descending: true)
                .limit(20)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primaryColor));
              }

              if (snapshot.hasError) {
                return Text('Error loading reports: ${snapshot.error}',
                    style:
                        const TextStyle(color: AppTheme.errorColor));
              }

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(AppTheme.lg),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(
                        AppTheme.borderRadiusMedium),
                    border: Border.all(color: AppTheme.dividerColor),
                  ),
                  child: Center(
                    child: Text(lang.tr('no_reports_yet'),
                        style: const TextStyle(
                            color: AppTheme.textLight)),
                  ),
                );
              }

              return Column(
                children: docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return _ReportCard(docId: doc.id, data: data);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.docId, required this.data});
  final String docId;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    final approved = data['approved'] as bool? ?? false;
    final title = data['title'] as String? ?? 'Untitled';
    final description = data['description'] as String? ?? '';
    final reporterId = data['reporterId'] as String? ?? 'Unknown';
    final lat = (data['latitude'] as num?)?.toDouble();
    final lng = (data['longitude'] as num?)?.toDouble();

    final statusColor =
        approved ? AppTheme.successColor : AppTheme.warningColor;
    final statusLabel =
        approved ? lang.tr('approved_status') : lang.tr('pending_status');

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.md),
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius:
            BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(statusLabel,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: statusColor)),
              ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textLight)),
          ],
          const SizedBox(height: 6),
          Text('${lang.tr("reporter_label")} $reporterId',
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textLight)),
          if (lat != null && lng != null)
            Text(
                '${lang.tr("gps_label")} ${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}',
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textLight)),
          const SizedBox(height: 10),
          if (!approved)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _updateStatus(context, docId, true, lang),
                    icon: const Icon(Icons.check,
                        size: 16, color: AppTheme.successColor),
                    label: Text(lang.tr('approve'),
                        style: const TextStyle(
                            color: AppTheme.successColor)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: AppTheme.successColor),
                      padding:
                          const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _deleteReport(context, docId, lang),
                    icon: const Icon(Icons.delete_outline,
                        size: 16, color: AppTheme.errorColor),
                    label: Text(lang.tr('reject'),
                        style: const TextStyle(
                            color: AppTheme.errorColor)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                          color: AppTheme.errorColor),
                      padding:
                          const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _updateStatus(BuildContext context, String id,
      bool approved, LanguageService lang) async {
    try {
      await FirebaseFirestore.instance
          .collection('crowd_reports')
          .doc(id)
          .update({'approved': approved});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(approved
                  ? lang.tr('report_approved')
                  : lang.tr('report_rejected')),
              backgroundColor: AppTheme.successColor),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed: $e'),
              backgroundColor: AppTheme.warningColor),
        );
      }
    }
  }

  Future<void> _deleteReport(
      BuildContext context, String id, LanguageService lang) async {
    try {
      await FirebaseFirestore.instance
          .collection('crowd_reports')
          .doc(id)
          .delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(lang.tr('report_removed')),
              backgroundColor: AppTheme.errorColor),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed: $e'),
              backgroundColor: AppTheme.warningColor),
        );
      }
    }
  }
}

// ── System Controls ────────────────────────────────────────────────────────────

class _SystemControlsSection extends StatelessWidget {
  const _SystemControlsSection();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageService>();
    return Padding(
      padding: const EdgeInsets.all(AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.tr('system_controls'),
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppTheme.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content:
                          Text(lang.tr('alert_broadcast_sent')))),
              icon: const Icon(Icons.campaign),
              label: Text(lang.tr('send_system_alert')),
            ),
          ),
          const SizedBox(height: AppTheme.md),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content:
                          Text(lang.tr('syncing_government')))),
              icon: const Icon(Icons.sync),
              label: Text(lang.tr('sync_government')),
            ),
          ),
        ],
      ),
    );
  }
}
