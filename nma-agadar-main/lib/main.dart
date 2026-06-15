import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';

import 'config/app_theme.dart';
import 'firebase_options.dart';
import 'providers/alert_provider.dart';
import 'providers/notification_provider.dart';
import 'services/language_service.dart';
import 'providers/user_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_app_screen.dart';
import 'screens/alerts_browse_screen.dart';
import 'screens/safe_zones_screen.dart';
import 'screens/disaster_guides_screen.dart';
import 'screens/admin_panel_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/profile_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'widgets/logo_widget.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/submit_crowd_report_screen.dart';
import 'screens/safe_zone_map_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('✅ Firebase initialized successfully');
  } catch (e) {
    debugPrint('❌ Firebase initialization failed: $e');
  }

  // Initialize notification service
  final apiService = ApiService();
  final notificationService = NotificationService();
  await notificationService.initialize(apiService: apiService);

  runApp(MyApp(apiService: apiService));

  notificationService.onNotificationTap.listen(_openNotificationRouteFromPayload);

  if (notificationService.launchPayload != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openNotificationRouteFromPayload(notificationService.launchPayload);
    });
  }
}

void _openNotificationRouteFromPayload(String? payload) {
  final navigator = appNavigatorKey.currentState;
  if (navigator == null) return;

  final alertId = _extractAlertId(payload);
  navigator.pushNamed('/notifications', arguments: alertId);
}

String? _extractAlertId(String? payload) {
  if (payload == null || payload.trim().isEmpty) return null;

  final trimmed = payload.trim();
  if (!trimmed.startsWith('{')) {
    return trimmed;
  }

  try {
    final decoded = jsonDecode(trimmed);
    if (decoded is Map<String, dynamic>) {
      return decoded['alertId'] as String?;
    }
  } catch (_) {
    return null;
  }
  return null;
}

class MyApp extends StatelessWidget {
  final ApiService apiService;

  const MyApp({super.key, required this.apiService});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Services
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<ApiService>.value(value: apiService),
        Provider<LocationService>(create: (_) => LocationService()),
        Provider<NotificationService>(create: (_) => NotificationService()),
        ChangeNotifierProvider<LanguageService>(
          create: (_) => LanguageService(),
        ),

        // Providers
        ChangeNotifierProvider<UserProvider>(
          create: (context) => UserProvider(
            authService: context.read<AuthService>(),
          ),
        ),
        ChangeNotifierProvider<AlertProvider>(
          create: (context) => AlertProvider(
            apiService: context.read<ApiService>(),
            locationService: context.read<LocationService>(),
          ),
        ),
        ChangeNotifierProvider<NotificationProvider>(
          create: (context) => NotificationProvider(
            apiService: context.read<ApiService>(),
          ),
        ),
      ],
      child: Consumer<LanguageService>(
        builder: (context, languageService, child) {
          return MaterialApp(
            navigatorKey: appNavigatorKey,
            debugShowCheckedModeBanner: false,
            title: 'AGADER',
            locale: languageService.isKurdish
                ? const Locale('ku')
                : const Locale('en'),
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en'), Locale('ku')],
            theme: AppTheme.darkTheme,
            builder: (context, child) => Directionality(
              textDirection: languageService.textDirection,
              child: child!,
            ),
            home: const SplashScreen(),
            routes: {
              '/home': (context) => const MainAppScreen(),
              '/alerts': (context) => const AlertsBrowseScreen(),
              '/notifications': (context) => const NotificationsScreen(),
              '/safe-zones': (context) => const SafeZonesScreen(),
              '/safe-zones/map': (context) => const SafeZoneMapScreen(),
              '/report': (context) => const SubmitCrowdReportScreen(),
              '/guides': (context) => const DisasterGuidesScreen(),
              '/admin': (context) => const AdminPanelScreen(),
              '/profile': (context) => const ProfileScreen(),
            },
          );
        },
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _glowController;
  Timer? _navigationTimer;

  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _textAnimation;
  late Animation<double> _glowAnimation;
  late Animation<Alignment> _gradientAnimation;

  @override
  void initState() {
    super.initState();

    _mainController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));

    _glowController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);

    _fadeAnimation =
        Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
      parent: _mainController,
      curve: Curves.easeIn,
    ));

    _scaleAnimation =
        Tween<double>(begin: 0.7, end: 1).animate(CurvedAnimation(
      parent: _mainController,
      curve: Curves.easeOutBack,
    ));

    _textAnimation =
        Tween<double>(begin: 50, end: 0).animate(CurvedAnimation(
      parent: _mainController,
      curve: Curves.easeOut,
    ));

    _glowAnimation =
        Tween<double>(begin: 20, end: 50).animate(_glowController);

    _gradientAnimation =
        Tween<Alignment>(begin: Alignment.topLeft, end: Alignment.bottomRight)
            .animate(_glowController);

    _mainController.forward();

    _navigationTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        // Initialize user provider
        context.read<UserProvider>().initializeUser();

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 800),
            pageBuilder: (_, __, ___) => const AuthChecker(),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _mainController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        return Scaffold(
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: _gradientAnimation.value,
                end: Alignment.bottomRight,
                colors: const [
                  Color(0xFFFF3C00),
                  Color(0xFFFFB300),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.8),
                            blurRadius: _glowAnimation.value,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: const LogoWidget(size: 170, heroTag: null),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                AnimatedBuilder(
                  animation: _mainController,
                  builder: (context, child) {
                    return Transform.translate(
                      offset: Offset(0, _textAnimation.value),
                      child: Opacity(
                        opacity: _fadeAnimation.value,
                        child: const Column(
                          children: [
                            Text(
                              "AGADER",
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 4,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 10),
                            Text(
                              "Smart Emergency Alerts for Kurdistan",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AuthChecker extends StatelessWidget {
  const AuthChecker({super.key});

  @override
  Widget build(BuildContext context) {
    // Debug builds can bypass auth unless explicitly disabled.
    const forceBypassAuth = bool.fromEnvironment('BYPASS_AUTH', defaultValue: false);
    if (kDebugMode || forceBypassAuth) {
      return const MainAppScreen();
    }

    final authService = context.read<AuthService>();
    final isUserLoggedIn = authService.currentUser != null;
    if (isUserLoggedIn) {
      return const MainAppScreen();
    } else {
      return const LoginScreen();
    }
  }
}

 
