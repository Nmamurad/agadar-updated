import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/crowd_report_model.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';
import '../services/location_service.dart';
import '../config/app_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SubmitCrowdReportScreen extends StatefulWidget {
  const SubmitCrowdReportScreen({super.key});

  @override
  State<SubmitCrowdReportScreen> createState() =>
      _SubmitCrowdReportScreenState();
}

class _SubmitCrowdReportScreenState extends State<SubmitCrowdReportScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(title: Text(lang.tr('submit_report'))),
          body: Padding(
            padding: const EdgeInsets.all(AppTheme.lg),
            child: Column(
              children: [
                TextField(
                  controller: _titleController,
                  decoration:
                      InputDecoration(labelText: lang.tr('report_title')),
                ),
                const SizedBox(height: AppTheme.md),
                TextField(
                  controller: _descController,
                  decoration: InputDecoration(
                      labelText: lang.tr('report_description')),
                  maxLines: 4,
                ),
                const SizedBox(height: AppTheme.lg),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : () => _submit(lang),
                    child: _submitting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(lang.tr('submit')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submit(LanguageService lang) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final api = context.read<ApiService>();
    final locService = context.read<LocationService>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => _submitting = true);

    try {
      final position = await locService.getCurrentLocation();
      final report = CrowdReport(
        id: '',
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        latitude: position?.latitude ?? 0.0,
        longitude: position?.longitude ?? 0.0,
        reporterId: user.uid,
      );

      final id = await api.submitReport(report.toMap());

      if (!mounted) return;
      setState(() => _submitting = false);

      if (id != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(lang.tr('report_submitted'))),
        );
        navigator.pop();
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text(lang.tr('report_failed'))),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      messenger.showSnackBar(
        SnackBar(content: Text(lang.tr('report_failed'))),
      );
    }
  }
}
