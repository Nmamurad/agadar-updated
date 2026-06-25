import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/app_theme.dart';
import '../models/alert_model.dart';
import '../providers/alert_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/user_provider.dart';
import '../services/language_service.dart';
import '../services/location_service.dart';
import '../services/api_service.dart';
import 'alert_detail_screen.dart';
import 'emergency_contacts_screen.dart';
import 'check_in_safe_screen.dart';
import 'kurdistan_globe_screen.dart';

class HomeProfessionalScreen extends StatefulWidget {
  const HomeProfessionalScreen({super.key});

  @override
  State<HomeProfessionalScreen> createState() => _HomeProfessionalScreenState();
}

class _HomeProfessionalScreenState extends State<HomeProfessionalScreen> {
  static const List<Map<String, dynamic>> _sosOptions = [
    {
      'type': 'medical',
      'label': 'Ambulance / Medical Emergency',
      'number': '122',
      'icon': Icons.local_hospital,
      'color': AppTheme.errorColor,
    },
    {
      'type': 'police',
      'label': 'Police',
      'number': '104',
      'icon': Icons.local_police,
      'color': AppTheme.primaryColor,
    },
    {
      'type': 'fire',
      'label': 'Fire / Civil Defense',
      'number': '115',
      'icon': Icons.local_fire_department,
      'color': AppTheme.highOrange,
    },
    {
      'type': 'general',
      'label': 'General Emergency',
      'number': '911',
      'icon': Icons.emergency,
      'color': AppTheme.warningColor,
    },
    {
      'type': 'violence',
      'label': 'Violence Support',
      'number': '119',
      'icon': Icons.support_agent,
      'color': AppTheme.infoColor,
    },
  ];

  @override
  void initState() {
    super.initState();
    final alertProvider = context.read<AlertProvider>();
    final notifProvider = context.read<NotificationProvider>();
    Future.microtask(() {
      alertProvider.fetchAlerts();
      notifProvider.fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          appBar: _buildAppBar(context, lang),
          body: RefreshIndicator(
            onRefresh: () async {
              await context.read<AlertProvider>().fetchAlerts();
            },
            color: AppTheme.primaryColor,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _buildSOSButton(context, lang),
                  _buildStatusCard(context, lang),
                  _buildQuickActions(context, lang),
                  _buildActiveAlertsSection(context, lang),
                  _buildSafetyTips(context, lang),
                  const SizedBox(height: AppTheme.lg),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, LanguageService lang) {
    return AppBar(
      elevation: 0,
      backgroundColor: AppTheme.surfaceColor,
      title: Text(
        lang.tr('agader'),
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryColor,
          letterSpacing: 1.5,
        ),
      ),
      actions: [
        Consumer<NotificationProvider>(
          builder: (context, notificationProvider, _) {
            final unreadCount = notificationProvider.unreadCount;
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined,
                      color: AppTheme.textDark, size: 24),
                  onPressed: () =>
                      Navigator.pushNamed(context, '/notifications'),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        unreadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.person_outline,
              color: AppTheme.textDark, size: 24),
          onPressed: () => Navigator.pushNamed(context, '/profile'),
        ),
      ],
    );
  }

  Widget _buildSOSButton(BuildContext context, LanguageService lang) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.md,
        vertical: AppTheme.lg,
      ),
      child: GestureDetector(
        onTap: () => _showSOSDialog(context, lang),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.criticalRed, AppTheme.errorColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppTheme.errorColor.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _showSOSDialog(context, lang),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.lg,
                  vertical: AppTheme.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emergency,
                        color: Colors.white, size: 28),
                    const SizedBox(width: AppTheme.md),
                    Text(
                      lang.tr('emergency_sos'),
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context, LanguageService lang) {
    return Consumer<AlertProvider>(
      builder: (context, alertProvider, _) {
        final activeAlerts = alertProvider.alerts
            .where((a) => a.status == AlertStatus.active)
            .length;

        return Container(
          margin: const EdgeInsets.symmetric(
              horizontal: AppTheme.md, vertical: AppTheme.md),
          padding: const EdgeInsets.all(AppTheme.md),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius:
                BorderRadius.circular(AppTheme.borderRadiusLarge),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatusItem(
                icon: Icons.info_outline,
                label: lang.tr('active_alerts'),
                value: activeAlerts.toString(),
                color: activeAlerts > 0
                    ? AppTheme.errorColor
                    : AppTheme.successColor,
              ),
              Container(
                  width: 1, height: 60, color: AppTheme.dividerColor),
              _buildStatusItem(
                icon: Icons.shield_outlined,
                label: lang.tr('status'),
                value: activeAlerts > 0
                    ? lang.tr('alert_status')
                    : lang.tr('safe_status'),
                color: activeAlerts > 0
                    ? AppTheme.errorColor
                    : AppTheme.successColor,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textLight),
        ),
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context, LanguageService lang) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.tr('quick_actions'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: AppTheme.md),
          GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: AppTheme.md,
            crossAxisSpacing: AppTheme.md,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _buildQuickActionCard(
                context,
                icon: Icons.phone,
                label: lang.tr('emergency_contacts'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const EmergencyContactsScreen(),
                  ),
                ),
              ),
              _buildQuickActionCard(
                context,
                icon: Icons.check_circle_outline,
                label: lang.tr('check_in_safe_action'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CheckInSafeScreen(),
                  ),
                ),
              ),
              _buildQuickActionCard(
                context,
                icon: Icons.location_on_outlined,
                label: lang.tr('safe_zones_action'),
                onTap: () =>
                    Navigator.pushNamed(context, '/safe-zones'),
              ),
              _buildQuickActionCard(
                context,
                icon: Icons.public,
                label: lang.tr('kurdistan_live_action'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const KurdistanGlobeScreen(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.lg),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius:
              BorderRadius.circular(AppTheme.borderRadiusMedium),
          border: Border.all(color: AppTheme.dividerColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius:
                BorderRadius.circular(AppTheme.borderRadiusMedium),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppTheme.primaryColor, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveAlertsSection(
      BuildContext context, LanguageService lang) {
    return Consumer<AlertProvider>(
      builder: (context, alertProvider, _) {
        if (alertProvider.isLoading) {
          return const Padding(
            padding: EdgeInsets.all(AppTheme.lg),
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            ),
          );
        }

        final activeAlerts = alertProvider.alerts
            .where((a) => a.status == AlertStatus.active)
            .toList();

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: AppTheme.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.tr('active_alerts'),
                    style:
                        Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                  ),
                  if (activeAlerts.isNotEmpty)
                    GestureDetector(
                      onTap: () =>
                          Navigator.pushNamed(context, '/alerts'),
                      child: Text(
                        lang.tr('view_all'),
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.md),
              if (activeAlerts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(AppTheme.lg),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(
                        AppTheme.borderRadiusMedium),
                    border: Border.all(color: AppTheme.dividerColor),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle_outline,
                          color: AppTheme.successColor, size: 48),
                      const SizedBox(height: AppTheme.md),
                      Text(
                        lang.tr('no_active_alerts'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lang.tr('everything_good'),
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.textLight,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount:
                      activeAlerts.length > 3 ? 3 : activeAlerts.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppTheme.md),
                  itemBuilder: (context, index) =>
                      _buildAlertCard(context, activeAlerts[index]),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlertCard(BuildContext context, Alert alert) {
    final severityColor = _getSeverityColor(alert.severity);
    final categoryIcon = _getCategoryIcon(alert.category);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AlertDetailScreen(alert: alert),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.md),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius:
              BorderRadius.circular(AppTheme.borderRadiusMedium),
          border:
              Border.all(color: severityColor.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: severityColor.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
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
                  child: Icon(categoryIcon, color: severityColor, size: 20),
                ),
                const SizedBox(width: AppTheme.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              alert.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textDark,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color:
                                  severityColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              alert.severity.name.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: severityColor,
                              ),
                            ),
                          ),
                        ],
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
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on,
                              size: 14, color: AppTheme.textLight),
                          const SizedBox(width: 4),
                          Text(
                            '${alert.radiusKm.toStringAsFixed(1)} km radius',
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.textLight),
                          ),
                          const SizedBox(width: AppTheme.md),
                          const Icon(Icons.people,
                              size: 14, color: AppTheme.textLight),
                          const SizedBox(width: 4),
                          Text(
                            '${alert.affectedPeople} affected',
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.textLight),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyTips(BuildContext context, LanguageService lang) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                lang.tr('safety_tips'),
                style:
                    Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
              ),
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, '/guides'),
                child: Text(
                  lang.tr('more'),
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.md),
          _buildSafetyTipCard(
            title: lang.tr('during_earthquakes'),
            tip: lang.tr('earthquake_tip'),
          ),
          const SizedBox(height: AppTheme.md),
          _buildSafetyTipCard(
            title: lang.tr('during_floods'),
            tip: lang.tr('flood_tip'),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyTipCard({
    required String title,
    required String tip,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.warningColor.withValues(alpha: 0.05),
        borderRadius:
            BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(
          color: AppTheme.warningColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tip,
            style: const TextStyle(fontSize: 12, color: AppTheme.textLight),
          ),
        ],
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

  void _showSOSDialog(BuildContext context, LanguageService lang) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: AppTheme.surfaceColor,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.lg),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.errorColor],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.emergency, color: Colors.white, size: 30),
                    const SizedBox(height: AppTheme.sm),
                    Text(
                      lang.tr('select_emergency_type'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Choose one option. The app will call that emergency number immediately after selection.',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppTheme.lg),
                child: DropdownButtonFormField<String>(
                  value: null,
                  isExpanded: true,
                  iconEnabledColor: AppTheme.primaryColor,
                  dropdownColor: AppTheme.surfaceColor,
                  decoration: InputDecoration(
                    labelText: lang.tr('select_emergency_type'),
                    hintText: lang.tr('select_emergency_type'),
                    filled: true,
                    fillColor: const Color(0xFFF5F5F7),
                    prefixIcon: const Icon(Icons.category_outlined,
                        color: AppTheme.primaryColor),
                  ),
                  items: _sosOptions
                      .map(
                        (option) => DropdownMenuItem<String>(
                          value: option['type'] as String,
                          child: Row(
                            children: [
                              Icon(
                                option['icon'] as IconData,
                                color: option['color'] as Color,
                                size: 22,
                              ),
                              const SizedBox(width: AppTheme.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      option['label'] as String,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                    Text(
                                      'Dial ${option['number']}',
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
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    Navigator.pop(ctx);
                    _sendSOS(context, lang, value);
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                  left: AppTheme.lg,
                  right: AppTheme.lg,
                  bottom: AppTheme.lg,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(lang.tr('cancel')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendSOS(
      BuildContext context, LanguageService lang, String emergencyType) async {
    final locationService = context.read<LocationService>();
    final apiService = context.read<ApiService>();
    final currentUser = context.read<UserProvider>().currentUser;
    final user = FirebaseAuth.instance.currentUser;
    final selectedOption = _sosOptions.firstWhere(
      (option) => option['type'] == emergencyType,
      orElse: () => _sosOptions[3],
    );
    final emergencyNumber = selectedOption['number'] as String;
    final familyContacts = currentUser?.familyMembers
            .map((member) => member.phone.trim())
            .where((phone) => phone.isNotEmpty)
            .toList() ??
        const <String>[];

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(lang.tr('loading'))),
    );

    try {
      final pos = await locationService.getCurrentLocation();
      if (pos == null || user == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(lang.tr('error')),
            backgroundColor: AppTheme.warningColor,
          ),
        );
        return;
      }

      await apiService.submitSos(
        userId: user.uid,
        latitude: pos.latitude,
        longitude: pos.longitude,
        emergencyType: emergencyType,
        emergencyNumber: emergencyNumber,
        contacts: familyContacts,
      );

      await apiService.submitEmergencySos(
        userId: user.uid,
        emergencyType: emergencyType,
        emergencyNumber: emergencyNumber,
        latitude: pos.latitude,
        longitude: pos.longitude,
        contacts: familyContacts,
      ).catchError((e) {
        debugPrint('SOS backend notification failed, continuing with call: $e');
      });

      final callUri = Uri.parse('tel:$emergencyNumber');

      if (await canLaunchUrl(callUri)) {
        await launchUrl(callUri, mode: LaunchMode.externalApplication);
      }

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'SOS sent successfully. Calling $emergencyNumber now.',
          ),
          backgroundColor: AppTheme.successColor,
        ),
      );

    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${lang.tr("error")}: $e'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
    }
  }

}
