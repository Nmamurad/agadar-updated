import 'package:flutter/material.dart';

enum AppLanguage { english, kurdish }

class LanguageService extends ChangeNotifier {
  static final LanguageService _instance = LanguageService._internal();

  AppLanguage _currentLanguage = AppLanguage.english;

  factory LanguageService() => _instance;
  LanguageService._internal();

  AppLanguage get currentLanguage => _currentLanguage;
  bool get isEnglish => _currentLanguage == AppLanguage.english;
  bool get isKurdish => _currentLanguage == AppLanguage.kurdish;

  TextDirection get textDirection =>
      isKurdish ? TextDirection.rtl : TextDirection.ltr;

  void setLanguage(AppLanguage language) {
    if (_currentLanguage != language) {
      _currentLanguage = language;
      notifyListeners();
    }
  }

  Map<String, String> get translations =>
      isKurdish ? _ku : _en;

  String translate(String key) => translations[key] ?? key;
  String tr(String key) => translate(key);

  // ── English ──────────────────────────────────────────────────────────────────
  static const Map<String, String> _en = {
    // Auth
    'welcome_back': 'Welcome Back',
    'sign_in_continue': 'Sign in to continue to AGADER',
    'email': 'Email',
    'password': 'Password',
    'forgot_password': 'Forgot password?',
    'sign_in': 'Sign In',
    'or_continue': 'Or continue with',
    'phone': 'Phone',
    'google': 'Google',
    'no_account': "Don't have an account? ",
    'sign_up': 'Sign Up',
    'create_account': 'Create Account',
    'join_agader': 'Join AGADER today',
    'full_name': 'Full Name',
    'confirm_password': 'Confirm Password',
    'register_as_admin': 'Register as Admin',
    'passwords_not_match': 'Passwords do not match',
    'select_location': 'Select Location',
    'select_date_of_birth': 'Select Date of Birth',
    'account_created': 'Account created as ',
    'login_failed': 'Login failed: User data not found',
    'english': 'English',
    'kurdish': 'Kurdish (Sorani)',

    // Home
    'home': 'Home',
    'agader': 'AGADER',
    'emergency_sos': 'Emergency SOS',
    'sos_confirm_body':
      'Choose the emergency type, then we will call the matched number and send your location.',
    'select_emergency_type': 'Select emergency type',
    'emergency_type_required': 'Please select an emergency type',
    'active_alerts': 'Active Alerts',
    'status': 'Status',
    'alert_status': 'Alert',
    'safe_status': 'Safe',
    'quick_actions': 'Quick Actions',
    'emergency_contacts': 'Emergency\nContacts',
    'check_in_safe_action': 'Check-In\nSafe',
    'safe_zones_action': 'Safe\nZones',
    'kurdistan_live_action': 'Kurdistan\nLive',
    'no_active_alerts': 'No Active Alerts',
    'everything_good': 'Everything looks good',
    'view_all': 'View All',
    'safety_tips': 'Safety Tips',
    'during_earthquakes': 'During Earthquakes',
    'earthquake_tip':
        'Drop → Cover → Hold On. Move away from windows and heavy objects.',
    'during_floods': 'During Floods',
    'flood_tip':
        'Move to higher ground immediately. Do not attempt to cross flowing water.',
    'more': 'More',
    'send': 'Send',
    'cancel': 'Cancel',
    'medical': 'Medical',
    'police': 'Police',
    'general_emergency': 'General Emergency',

    // Alerts
    'alerts': 'Alerts',
    'filter_severity': 'Filter by Severity',
    'all': 'All',
    'critical': 'Critical',
    'high': 'High',
    'medium': 'Medium',
    'low': 'Low',
    'no_alerts_area': 'No alerts in your area',
    'stay_safe': 'Stay safe and be prepared!',
    'recent_alerts': 'Recent Alerts',

    // Safe Zones
    'safe_zones': 'Safe Zones',
    'nearby_safe': 'Nearby Safe Locations',
    'hospitals_shelters': 'Hospitals, shelters, and emergency services',
    'search_safe_zones': 'Search safe zones by name or address',
    'copy_address': 'Copy address',
    'copy_phone': 'Copy phone',
    'address_copied': 'Address copied',
    'phone_copied': 'Phone number copied',

    // Check-In
    'check_in_safe': 'Check-In Safe',
    'let_loved_ones_know': 'Let your loved ones know you\'re safe',
    'send_notification_contacts': 'Send a notification to your family and contacts',
    'your_status': 'Your Status',
    'youre_safe': 'You\'re Safe',
    'status_unchecked': 'Status: Unchecked',
    'contacts_notified': 'Your contacts have been notified',
    'report_status': 'Report your status to your contacts',
    'notify': 'Notify',
    'add_message': 'Add a Message (Optional)',
    'message_hint': 'E.g., I\'m safe at home...',
    'already_checked_in': 'Already Checked In',
    'check_in_button': 'Check-In Safe',
    'change_status': 'Change Status',
    'select_group': 'Please select a group to notify',
    'check_in_sent': 'Check-in sent to ',
    'check_in_failed': 'Failed to send check-in',
    'family': 'Family',
    'close_friends': 'Close Friends',
    'coworkers': 'Coworkers',
    'neighbors': 'Neighbors',

    // Disaster Guides
    'disaster_preparedness': 'Disaster Preparedness',
    'offline_available': 'Available offline',

    // Notifications
    'notifications': 'Notifications',
    'mark_all_read': 'Mark all read',
    'no_notifications': 'No notifications yet',

    // Profile
    'profile': 'Profile',
    'account_information': 'Account Information',
    'preferences': 'Preferences',
    'receive_notifications': 'Receive Notifications',
    'enable_location': 'Enable Location Tracking',
    'alert_categories': 'Alert Categories',
    'sign_out': 'Sign Out',
    'sign_out_confirm': 'Are you sure you want to sign out?',
    'member_since': 'Member Since',
    'date_of_birth': 'Date of Birth',
    'location': 'Location',
    'not_provided': 'Not provided',
    'family_members_section': 'Family Members',
    'relationship': 'Relationship',
    'no_family_members': 'No family members added',
    'administrator': 'Administrator',
    'regular_user': 'Regular User',
    'language': 'Language',
    'select_language': 'Select Language',

    // Crowd Report
    'submit_report': 'Submit Report',
    'report_title': 'Title',
    'report_description': 'Description',
    'report_type': 'Incident Type',
    'submit': 'Submit',
    'report_submitted': 'Report submitted for admin review',
    'report_failed': 'Failed to submit report',

    // Admin
    'admin_panel': 'Admin Panel',
    'system_overview': 'System Overview',
    'pending_reviews': 'Pending Reviews',
    'community_reports': 'Community Reports — Pending Review',
    'approve': 'Approve',
    'reject': 'Reject',
    'report_approved': 'Report approved',
    'report_removed': 'Report removed',
    'system_controls': 'System Controls',
    'send_system_alert': 'Send System Alert',
    'sync_government': 'Sync Government Data',

    // General
    'no_user_logged_in': 'No user logged in',
    'loading': 'Loading…',
    'retry': 'Retry',
    'error': 'Error',
    'ok': 'OK',
    'save': 'Save',
    'delete': 'Delete',
    'earthquake': 'Earthquake',
    'flood': 'Flood',
    'fire': 'Fire',
    'weather': 'Severe Weather',
    'accident': 'Accident',
    'other': 'Other',

    // Alert Detail
    'alert_details': 'Alert Details',
    'timing': 'Timing',
    'reported_at': 'Reported:',
    'expires_at': 'Expires:',
    'section_description': 'Description',
    'impact': 'Impact',
    'tags': 'Tags',
    'share_alert': 'Share Alert',
    'alert_shared': 'Alert details copied to clipboard. Share it in any app.',
    'notification_prefs': 'Notification Preferences',
    'enable_push': 'Enable push notifications',
    'subscribed_categories': 'Subscribed alert categories',
    'save_prefs': 'Save Preferences',
    'prefs_updated': 'Notification preferences updated',

    // Emergency Contacts screen
    'emergency_contacts_title': 'Emergency Contacts',
    'calling': 'Calling',
    'opening_sms': 'Opening SMS for',

    // Admin Panel
    'system_activity': 'System Activity',
    'system_status': 'System Status',
    'database': 'Database',
    'operating_normally': 'Operating normally',
    'connected': 'Connected',
    'active': 'Active',
    'reporter_label': 'Reporter:',
    'gps_label': 'GPS:',
    'no_reports_yet': 'No community reports yet.',
    'approved_status': 'Approved',
    'pending_status': 'Pending',
    'alert_broadcast_sent': 'System alert broadcast initiated',
    'syncing_government': 'Syncing with government databases…',

    // Forgot password & phone auth
    'reset_password_desc': 'Enter your email and we\'ll send you a reset link.',
    'reset_email_sent': 'Reset email sent! Check your inbox.',
    'send_reset': 'Send Reset Link',
    'phone_sign_in': 'Phone Sign In',
    'enter_phone_desc': 'Enter your phone number with country code (e.g. +964 750 xxxxxxx).',
    'otp_sent_to': 'Code sent to',
    'verify_otp': 'Verify Code',
    'verify': 'Verify',
    'send_code': 'Send Code',

    // Email verification
    'verify_email_title': 'Verify Your Email',
    'verify_email_sent_to': 'We sent a verification link to',
    'verify_email_instructions':
        'Click the link in the email to activate your account. Don\'t see it? Check your spam / junk folder.',
    'resend_verification': 'Resend Verification Email',
    'resend_success': 'Verification email resent! Check your inbox.',
    'go_to_login': 'I\'ve Verified — Go to Login',

    // Family members
    'family_members': 'Family Members',
    'add_family_member': 'Add Family Member',
    'family_member_hint': 'They will be alerted when you trigger SOS',
    'family_required': 'Please add at least one family member',
    'member_name': 'Full Name',
    'member_phone': 'Phone Number',
    'member_location': 'Location',
    'add_member': 'Add Member',
    'no_members_yet': 'No members added yet',

    // Auth validation
    'already_have_account': 'Already have an account? ',
    'min_6_chars': 'Minimum 6 characters',
    'enter_name': 'Please enter your name',
    'enter_email': 'Please enter email',
    'valid_email': 'Enter a valid email',
    'enter_phone': 'Please enter your phone number',
    'valid_phone': 'Enter a valid phone number',
    'enter_password': 'Please enter password',
    'confirm_password_prompt': 'Please confirm password',
    'select_location_error': 'Please select your location',
    'select_dob_error': 'Please select your date of birth',

    // Alert detail extra
    'set_notif_prefs': 'Set Notification Preferences',
    'latitude_label': 'Latitude:',
    'longitude_label': 'Longitude:',
    'coverage_radius': 'Coverage Radius:',
    'affected_people': 'Affected People:',
    'source_agency': 'Source Agency:',
    'verified_label': 'Verified:',
    'yes_verified': '✓ Yes',
    'not_verified': '✗ Not verified',
    'alert_image': 'Alert Image',

    // Admin extra
    'report_rejected': 'Report rejected',
  };

  // ── Sorani Kurdish ────────────────────────────────────────────────────────────
  static const Map<String, String> _ku = {
    // Auth
    'welcome_back': 'بەخێربێن',
    'sign_in_continue': 'تێکەڵ بن بۆ درێژەکەی AGADER',
    'email': 'ئیمەیڵ',
    'password': 'تێپەڕ',
    'forgot_password': 'تێپەڕت لەبیر کردی؟',
    'sign_in': 'تێکەڵ بن',
    'or_continue': 'یان درێژەکە بدەوە',
    'phone': 'تێلەفۆن',
    'google': 'Google',
    'no_account': 'ئایا هیچ هەژمار نیت؟ ',
    'sign_up': 'خۆتۆمار کردن',
    'create_account': 'دروستکردنی هەژمار',
    'join_agader': 'ئەمڕۆ بە AGADER تێکەڵ بن',
    'full_name': 'ناوی تەواو',
    'confirm_password': 'دووبارە تێپەڕ',
    'register_as_admin': 'خۆتۆمار کردن وەک بەڕێوەبەر',
    'passwords_not_match': 'تێپەڕەکان یەکسان نین',
    'select_location': 'شوێنەکە هەڵبژێرە',
    'select_date_of_birth': 'بەرواری لەدایکبونت هەڵبژێرە',
    'account_created': 'هەژمار دروست کرا وەک ',
    'login_failed': 'تێکەڵ بوون شکست هێنا: زانیاری بەکارهێنەر نەدۆزرایەوە',
    'english': 'English',
    'kurdish': 'کوردی (سۆرانی)',

    // Home
    'home': 'ماڵەوە',
    'agader': 'ئاگادار',
    'emergency_sos': 'کۆمەکی فوری SOS',
    'sos_confirm_body':
      'جۆری فریاکەوتن هەڵبژێرە، پاشان ژمارەی گونجاو دەگیرێت و شوێنت دەنێرین.',
    'select_emergency_type': 'جۆری فریاکەوتن هەڵبژێرە',
    'emergency_type_required': 'تکایە جۆری فریاکەوتن هەڵبژێرە',
    'active_alerts': 'ئاگادارییە چالاکەکان',
    'status': 'دۆخ',
    'alert_status': 'ئاگادارکردنەوە',
    'safe_status': 'سەلامەت',
    'quick_actions': 'کارە خێراکان',
    'emergency_contacts': 'پەیوەندییە\nفوریەکان',
    'check_in_safe_action': 'راپۆرتی\nسەلامەتی',
    'safe_zones_action': 'شوێنە\nپارێزراوەکان',
    'kurdistan_live_action': 'کوردستان\nڕاستەوخۆ',
    'no_active_alerts': 'هیچ ئاگادارکردنەوەی چالاک نیە',
    'everything_good': 'هەموو شتێک باشە',
    'view_all': 'هەموو ببینە',
    'safety_tips': 'ئامۆژگاری سەلامەتی',
    'during_earthquakes': 'کاتی زەلزەلە',
    'earthquake_tip':
        'دابنیشە → خۆت بپارێزە → بگرەوە. لە پەنجەرە و شتە قورسەکان دووربە.',
    'during_floods': 'کاتی سیلاو',
    'flood_tip':
        'خێرا بچۆ بۆ شوێنی بەرز. هەرگیز هەوڵ مەدە تا ئاوی بەجۆش تێبپەری.',
    'more': 'زیاتر',
    'send': 'ناردن',
    'cancel': 'هەڵوەشاندنەوە',
    'medical': 'پزشکی',
    'police': 'پۆلیس',
    'general_emergency': 'فریاکەوتنی گشتی',

    // Alerts
    'alerts': 'ئاگادارکردنەوەکان',
    'filter_severity': 'پێلاو بکە بەپێی گرنگی',
    'all': 'هەموو',
    'critical': 'زۆر گرنگ',
    'high': 'بەرز',
    'medium': 'ناوەند',
    'low': 'کەم',
    'no_alerts_area': 'هیچ ئاگادارکردنەوەیەک لە ناوچەکەتدا نییە',
    'stay_safe': 'سەلامەت بمێنەوە و ئامادە بە!',
    'recent_alerts': 'ئاگادارکردنەوە تازەکان',

    // Safe Zones
    'safe_zones': 'شوێنە پارێزراوەکان',
    'nearby_safe': 'شوێنە پارێزراوە نزیکەکان',
    'hospitals_shelters': 'نەخۆشخانە، پاراستنگا، و خزمەتگوزارییە فوریەکان',
    'search_safe_zones': 'گەڕان بۆ شوێنە پارێزراوەکان بەناو یان ناونیشان',
    'copy_address': 'کۆپیکردنی ناونیشان',
    'copy_phone': 'کۆپیکردنی ژمارەی تەلەفۆن',
    'address_copied': 'ناونیشان کۆپی کرا',
    'phone_copied': 'ژمارەی تەلەفۆن کۆپی کرا',

    // Check-In
    'check_in_safe': 'راپۆرتی سەلامەتی',
    'let_loved_ones_know': 'با خزمانت بزانن کە سەلامەتی',
    'send_notification_contacts': 'ئاگاداری بنێرە بۆ خێزانەکەت و پەیوەندییەکانت',
    'your_status': 'دۆخی تۆ',
    'youre_safe': 'تۆ سەلامەتیت',
    'status_unchecked': 'دۆخ: پشکنین نەکراوە',
    'contacts_notified': 'پەیوەندییەکانت ئاگادار کران',
    'report_status': 'دۆخەکەت ئاگادار بکە بۆ پەیوەندییەکانت',
    'notify': 'ئاگادارکردنەوە',
    'add_message': 'نامەیەک زیاد بکە (ئارەزووکارانە)',
    'message_hint': 'بۆ نموونە: لەماڵمدام، سەلامەتم...',
    'already_checked_in': 'پێشتر راپۆرت کراوە',
    'check_in_button': 'راپۆرتی سەلامەتی',
    'change_status': 'گۆڕینی دۆخ',
    'select_group': 'تکایە گرووپێک هەڵبژێرە بۆ ئاگادارکردنەوە',
    'check_in_sent': 'راپۆرت نەرا بۆ ',
    'check_in_failed': 'ناتوانرێت راپۆرت بنێردرێت',
    'family': 'خێزان',
    'close_friends': 'هاوڕێ نزیکەکان',
    'coworkers': 'هاوکارەکان',
    'neighbors': 'دراوسێکان',

    // Disaster Guides
    'disaster_preparedness': 'ئامادەبوونی بۆ تاوانی سروشتی',
    'offline_available': 'بەبێ ئینتەرنێت بەردەستە',

    // Notifications
    'notifications': 'ئاگادارکردنەوەکان',
    'mark_all_read': 'هەموو وەک خوێندراوە نیشان بکە',
    'no_notifications': 'هێشتا هیچ ئاگادارکردنەوەیەک نییە',

    // Profile
    'profile': 'پرۆفایل',
    'account_information': 'زانیاری هەژمار',
    'preferences': 'ئارەزووەکان',
    'receive_notifications': 'ئاگادارکردنەوە وەربگرە',
    'enable_location': 'بەکارهێنانی شوێننیشاندەر',
    'alert_categories': 'جۆرەکانی ئاگادارکردنەوە',
    'sign_out': 'دەرچوون',
    'sign_out_confirm': 'دڵنیایت دەرچوون؟',
    'member_since': 'ئەندامێتی لە',
    'date_of_birth': 'بەرواری لەدایکبوون',
    'location': 'شوێن',
    'not_provided': 'نەدراوە',
    'family_members_section': 'ئەندامانی خێزان',
    'relationship': 'پەیوەندی',
    'no_family_members': 'هیچ ئەندامێکی خێزان زیاد نەکراوە',
    'administrator': 'بەڕێوەبەر',
    'regular_user': 'بەکارهێنەری ئاسایی',
    'language': 'زمان',
    'select_language': 'زمانەکە هەڵبژێرە',

    // Crowd Report
    'submit_report': 'ناردنی راپۆرت',
    'report_title': 'ناونیشان',
    'report_description': 'وەسف',
    'report_type': 'جۆری ڕووداو',
    'submit': 'ناردن',
    'report_submitted': 'راپۆرت نەرا بۆ پشکنین بەلایەن بەڕێوەبەرەوە',
    'report_failed': 'ناتوانرێت راپۆرت بنێردرێت',

    // Admin
    'admin_panel': 'پانێلی بەڕێوەبەر',
    'system_overview': 'پوختەی سیستەم',
    'pending_reviews': 'چاوەڕوانی پشکنین',
    'community_reports': 'راپۆرتەکانی کۆمەڵگا — چاوەڕوانی پشکنین',
    'approve': 'پەسەندکردن',
    'reject': 'ڕەتکردنەوە',
    'report_approved': 'راپۆرت پەسەند کرا',
    'report_removed': 'راپۆرت سڕایەوە',
    'system_controls': 'کۆنترۆڵی سیستەم',
    'send_system_alert': 'ناردنی ئاگادارکردنەوەی سیستەم',
    'sync_government': 'هاوکێشانەوەی بانکی زانیاری حکومەت',

    // General
    'no_user_logged_in': 'هیچ بەکارهێنەرێک تێکەڵ نەبووە',
    'loading': 'چاوەڕوانبە...',
    'retry': 'دووبارە هەوڵبدەرەوە',
    'error': 'هەڵە',
    'ok': 'باشە',
    'save': 'پاشەکەوتکردن',
    'delete': 'سڕینەوە',
    'earthquake': 'زەلزەلە',
    'flood': 'سیلاو',
    'fire': 'ئاگر',
    'weather': 'کەشوهەوای گران',
    'accident': 'ڕووداو',
    'other': 'جۆری تر',

    // Alert Detail
    'alert_details': 'وردەکاری ئاگادارکردنەوە',
    'timing': 'کات',
    'reported_at': 'راپۆرتکرا:',
    'expires_at': 'دەکابێت:',
    'section_description': 'وەسف',
    'impact': 'کاریگەری',
    'tags': 'تاگەکان',
    'share_alert': 'هاوبەشکردنی ئاگادارکردنەوە',
    'alert_shared': 'وردەکاری ئاگادارکردنەوە کۆپی کرا. لە هەر بەرنامەیەک هاوبەشی بکە.',
    'notification_prefs': 'ئارەزووی ئاگادارکردنەوە',
    'enable_push': 'ئاگادارکردنەوەی پوش چالاک بکە',
    'subscribed_categories': 'جۆرەکانی ئاگادارکردنەوەی بەشداریکراو',
    'save_prefs': 'پاشەکەوتکردنی ئارەزووەکان',
    'prefs_updated': 'ئارەزووەکانی ئاگادارکردنەوە نوێکرایەوە',

    // Emergency Contacts screen
    'emergency_contacts_title': 'پەیوەندییە فوریەکان',
    'calling': 'پەیوەندی',
    'opening_sms': 'کردنەوەی SMS بۆ',

    // Admin Panel
    'system_activity': 'چالاکیی سیستەم',
    'system_status': 'دۆخی سیستەم',
    'database': 'بانکی زانیاری',
    'operating_normally': 'بە ئاساییەوە کاردەکات',
    'connected': 'پەیوەست',
    'active': 'چالاک',
    'reporter_label': 'راپۆرتکار:',
    'gps_label': 'GPS:',
    'no_reports_yet': 'هێشتا هیچ راپۆرتی کۆمەڵگایەک نییە.',
    'approved_status': 'پەسەندکراو',
    'pending_status': 'چاوەڕوانکردن',
    'alert_broadcast_sent': 'ناردنی ئاگادارکردنەوەی سیستەم دەستپێکرا',
    'syncing_government': 'هاوکێشانەوەی بانکی زانیاری حکومەت...',

    // Forgot password & phone auth
    'reset_password_desc': 'ئیمەیڵەکەت بنووسە، لینکی نوێکردنەوە دەنێرینەت.',
    'reset_email_sent': 'ئیمەیڵی نوێکردنەوە نەرا! چوارچێوەکەت پشکنە.',
    'send_reset': 'ناردنی لینکی نوێکردنەوە',
    'phone_sign_in': 'تێکەڵبوون بە تەلەفۆن',
    'enter_phone_desc': 'ژمارەی تەلەفۆنەکەت بنووسە لەگەڵ کۆدی وڵات (بۆ نموونە: +964 750 xxxxxxx).',
    'otp_sent_to': 'کۆد نەرا بۆ',
    'verify_otp': 'پشکنینی کۆد',
    'verify': 'پشکنین',
    'send_code': 'ناردنی کۆد',

    // Email verification
    'verify_email_title': 'ئیمەیڵەکەت پشکنە',
    'verify_email_sent_to': 'لینکی پشکنینمان نارد بۆ',
    'verify_email_instructions':
        'کلیک لەسەر لینکەکە بکە لە ئیمەیڵەکەدا بۆ چالاک کردنی هەژمارەکەت. نەتدیت؟ چوارچێوەی سپامت پشکنە.',
    'resend_verification': 'دووبارە ناردنی ئیمەیڵی پشکنین',
    'resend_success': 'ئیمەیڵی پشکنین دووبارە نەرا! چوارچێوەکەت پشکنە.',
    'go_to_login': 'پشکنیم — بڕۆ بۆ تێکەڵبوون',

    // Family members
    'family_members': 'ئەندامانی خێزان',
    'add_family_member': 'زیادکردنی ئەندامی خێزان',
    'family_member_hint': 'دەگەیێنرێن کاتێک SOS دەکەیت',
    'family_required': 'تکایە کەمترین یەک ئەندامی خێزان زیاد بکە',
    'member_name': 'ناوی تەواو',
    'member_phone': 'ژمارەی تەلەفۆن',
    'member_location': 'شوێن',
    'add_member': 'زیادکردنی ئەندام',
    'no_members_yet': 'هێشتا هیچ ئەندامێک زیادنەکراوە',

    // Auth validation
    'already_have_account': 'پێشتر هەژمارت هەیە؟ ',
    'min_6_chars': 'کەمترین ٦ پیت',
    'enter_name': 'تکایە ناوەکەت بنووسە',
    'enter_email': 'تکایە ئیمەیڵەکەت بنووسە',
    'valid_email': 'ئیمەیڵی دروست بنووسە',
    'enter_phone': 'تکایە ژمارەی تەلەفۆنەکەت بنووسە',
    'valid_phone': 'ژمارەی تەلەفۆنی دروست بنووسە',
    'enter_password': 'تکایە تێپەڕەکەت بنووسە',
    'confirm_password_prompt': 'تکایە تێپەڕ دووبارە بکەرەوە',
    'select_location_error': 'تکایە شوێنەکەت هەڵبژێرە',
    'select_dob_error': 'تکایە بەرواری لەدایکبونت هەڵبژێرە',

    // Alert detail extra
    'set_notif_prefs': 'دیاریکردنی ئارەزووی ئاگادارکردنەوە',
    'latitude_label': 'پانی:',
    'longitude_label': 'درێژی:',
    'coverage_radius': 'ئەندازەی چەرخەوە:',
    'affected_people': 'خەڵکی متأثر:',
    'source_agency': 'سازمانی سەرچاوە:',
    'verified_label': 'پشکنراوە:',
    'yes_verified': '✓ بەڵێ',
    'not_verified': '✗ پشکنران نەکراوە',
    'alert_image': 'وێنەی ئاگادارکردنەوە',

    // Admin extra
    'report_rejected': 'راپۆرت ڕەتکرایەوە',
  };
}
