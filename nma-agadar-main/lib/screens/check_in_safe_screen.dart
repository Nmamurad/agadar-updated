import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_theme.dart';
import '../services/language_service.dart';
import '../services/location_service.dart';
import '../services/api_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CheckInSafeScreen extends StatefulWidget {
  const CheckInSafeScreen({super.key});

  @override
  State<CheckInSafeScreen> createState() => _CheckInSafeScreenState();
}

class _CheckInSafeScreenState extends State<CheckInSafeScreen> {
  bool _isSafe = false;
  String? _selectedGroup;
  final TextEditingController _messageController = TextEditingController();

  final List<String> _groupKeys = const [
    'family',
    'close_friends',
    'coworkers',
    'neighbors',
  ];

  final List<String> _emergencyNumbers = const [
    '112', '113', '111', '114', '115'
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(lang.tr('check_in_safe')),
            elevation: 0,
            backgroundColor: AppTheme.surfaceColor,
          ),
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info Card
                  Container(
                    padding: const EdgeInsets.all(AppTheme.md),
                    decoration: BoxDecoration(
                      color: AppTheme.infoColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusMedium),
                      border: Border.all(
                        color: AppTheme.infoColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.infoColor
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.info,
                              color: AppTheme.infoColor),
                        ),
                        const SizedBox(width: AppTheme.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lang.tr('let_loved_ones_know'),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                lang.tr('send_notification_contacts'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTheme.xl),

                  // Status Section
                  Text(
                    lang.tr('your_status'),
                    style:
                        Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                  ),
                  const SizedBox(height: AppTheme.md),
                  Container(
                    padding: const EdgeInsets.all(AppTheme.lg),
                    decoration: BoxDecoration(
                      color: _isSafe
                          ? AppTheme.successColor.withValues(alpha: 0.05)
                          : AppTheme.warningColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(
                          AppTheme.borderRadiusMedium),
                      border: Border.all(
                        color: _isSafe
                            ? AppTheme.successColor.withValues(alpha: 0.3)
                            : AppTheme.warningColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          _isSafe
                              ? Icons.check_circle
                              : Icons.warning_outlined,
                          size: 48,
                          color: _isSafe
                              ? AppTheme.successColor
                              : AppTheme.warningColor,
                        ),
                        const SizedBox(height: AppTheme.md),
                        Text(
                          _isSafe
                              ? lang.tr('youre_safe')
                              : lang.tr('status_unchecked'),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: _isSafe
                                ? AppTheme.successColor
                                : AppTheme.warningColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isSafe
                              ? lang.tr('contacts_notified')
                              : lang.tr('report_status'),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppTheme.textLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTheme.xl),

                  // Select Groups
                  Text(
                    lang.tr('notify'),
                    style:
                        Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                  ),
                  const SizedBox(height: AppTheme.md),
                  Wrap(
                    spacing: AppTheme.md,
                    runSpacing: AppTheme.md,
                    children: _groupKeys.map((key) {
                      final label = lang.tr(key);
                      return FilterChip(
                        label: Text(label),
                        selected: _selectedGroup == key,
                        onSelected: (_) =>
                            setState(() => _selectedGroup = key),
                        backgroundColor: Colors.transparent,
                        selectedColor: AppTheme.primaryColor
                            .withValues(alpha: 0.2),
                        side: BorderSide(
                          color: _selectedGroup == key
                              ? AppTheme.primaryColor
                              : AppTheme.dividerColor,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppTheme.xl),

                  // Optional Message
                  Text(
                    lang.tr('add_message'),
                    style:
                        Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                  ),
                  const SizedBox(height: AppTheme.md),
                  TextField(
                    controller: _messageController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: lang.tr('message_hint'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusMedium),
                        borderSide: const BorderSide(
                            color: AppTheme.dividerColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                            AppTheme.borderRadiusMedium),
                        borderSide: const BorderSide(
                          color: AppTheme.primaryColor,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.xl),

                  // Check-In Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () => _handleCheckIn(context, lang),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isSafe
                            ? AppTheme.successColor
                            : AppTheme.primaryColor,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isSafe
                                ? Icons.check
                                : Icons.check_circle_outline,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isSafe
                                ? lang.tr('already_checked_in')
                                : lang.tr('check_in_button'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_isSafe)
                    Padding(
                      padding: const EdgeInsets.only(top: AppTheme.md),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () =>
                              setState(() => _isSafe = false),
                          child: Text(lang.tr('change_status')),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleCheckIn(BuildContext context, LanguageService lang) {
    if (_selectedGroup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lang.tr('select_group')),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }
    _sendCheckIn(context, lang);
  }

  Future<void> _sendCheckIn(
      BuildContext context, LanguageService lang) async {
    final locService = context.read<LocationService>();
    final api = context.read<ApiService>();
    final messenger = ScaffoldMessenger.of(context);
    final user = FirebaseAuth.instance.currentUser;

    try {
      final pos = await locService.getCurrentLocation();
      if (pos == null || user == null) {
        throw Exception('Location or user unavailable');
      }

      await api.submitSos(
        userId: user.uid,
        latitude: pos.latitude,
        longitude: pos.longitude,
        contacts: _emergencyNumbers,
      );

      final message = _messageController.text.trim().isEmpty
          ? 'I am safe. My current location is https://maps.google.com/?q=${pos.latitude},${pos.longitude}'
          : '${_messageController.text.trim()}\nLocation: https://maps.google.com/?q=${pos.latitude},${pos.longitude}';

      final smsUri = Uri.parse(
          'sms:${_emergencyNumbers.join(",")}?body=${Uri.encodeComponent(message)}');
      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri, mode: LaunchMode.externalApplication);
      }

      if (!mounted) return;
      setState(() => _isSafe = true);

      messenger.showSnackBar(
        SnackBar(
          content: Text(
              '${lang.tr("check_in_sent")}${lang.tr(_selectedGroup!)}'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(lang.tr('check_in_failed')),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      setState(() => _isSafe = false);
    }
  }
}
