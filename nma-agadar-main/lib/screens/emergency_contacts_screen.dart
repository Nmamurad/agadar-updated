import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../services/language_service.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  final List<Map<String, dynamic>> emergencyContacts = [
    {
      'name': 'Emergency Services',
      'phone': '112',
      'category': 'All Emergencies',
      'icon': Icons.emergency_share,
      'color': AppTheme.criticalRed,
    },
    {
      'name': 'Fire Department',
      'phone': '113',
      'category': 'Fire',
      'icon': Icons.local_fire_department,
      'color': AppTheme.highOrange,
    },
    {
      'name': 'Police',
      'phone': '111',
      'category': 'Security',
      'icon': Icons.security,
      'color': AppTheme.primaryColor,
    },
    {
      'name': 'Ambulance',
      'phone': '114',
      'category': 'Medical',
      'icon': Icons.local_hospital,
      'color': AppTheme.errorColor,
    },
    {
      'name': 'Civil Defense',
      'phone': '115',
      'category': 'Disaster',
      'icon': Icons.shield,
      'color': AppTheme.infoColor,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('emergency_contacts_title')),
            elevation: 0,
            backgroundColor: AppTheme.surfaceColor,
          ),
          body: ListView.builder(
            padding: const EdgeInsets.all(AppTheme.md),
            itemCount: emergencyContacts.length,
            itemBuilder: (context, index) =>
                _buildContactCard(context, emergencyContacts[index], lang),
          ),
        );
      },
    );
  }

  Widget _buildContactCard(
    BuildContext context,
    Map<String, dynamic> contact,
    LanguageService lang,
  ) {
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
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.md),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (contact['color'] as Color).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                contact['icon'] as IconData,
                color: contact['color'] as Color,
                size: 24,
              ),
            ),
            const SizedBox(width: AppTheme.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact['name'] as String,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    contact['category'] as String,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textLight,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  contact['phone'] as String,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () =>
                          _makeCall(contact['phone'] as String, lang),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.call,
                          size: 16,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () =>
                          _sendSMS(contact['phone'] as String, lang),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.successColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.message,
                          size: 16,
                          color: AppTheme.successColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _makeCall(String phone, LanguageService lang) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${lang.tr("calling")} $phone...'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _sendSMS(String phone, LanguageService lang) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${lang.tr("opening_sms")} $phone...'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
