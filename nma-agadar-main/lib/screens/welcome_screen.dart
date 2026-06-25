import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_service.dart';
import '../widgets/logo_widget.dart';
import 'main_app_screen.dart';

class WelcomeScreen extends StatefulWidget {
  final String displayName;
  const WelcomeScreen({super.key, required this.displayName});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _glowController;
  late AnimationController _contentController;
  late Animation<double> _glowAnimation;
  late Animation<Alignment> _gradientAnimation;
  late Animation<double> _fadeIn;
  late Animation<double> _slideUp;

  static const _orange = Color(0xFFFF3C00);

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _glowAnimation =
        Tween<double>(begin: 10, end: 40).animate(_glowController);
    _gradientAnimation = Tween<Alignment>(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).animate(_glowController);

    _fadeIn = CurvedAnimation(
      parent: _contentController,
      curve: Curves.easeIn,
    );
    _slideUp = Tween<double>(begin: 40, end: 0).animate(
      CurvedAnimation(parent: _contentController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _getStarted() {
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, __, ___) => const MainAppScreen(),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return AnimatedBuilder(
          animation: _glowController,
          builder: (context, _) {
            return Scaffold(
              body: Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: _gradientAnimation.value,
                    end: Alignment.bottomRight,
                    colors: const [Color(0xFFFF3C00), Color(0xFFFFB300)],
                  ),
                ),
                child: SafeArea(
                  child: AnimatedBuilder(
                    animation: _contentController,
                    builder: (context, _) {
                      return FadeTransition(
                        opacity: _fadeIn,
                        child: Transform.translate(
                          offset: Offset(0, _slideUp.value),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 28, vertical: 20),
                            child: Column(
                              children: [
                                // Logo
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Container(
                                      width: 100,
                                      height: 100,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.transparent,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.white
                                                .withValues(alpha: 0.28),
                                            blurRadius:
                                                _glowAnimation.value * 2.5,
                                            spreadRadius:
                                                _glowAnimation.value,
                                          ),
                                          BoxShadow(
                                            color: Colors.white
                                                .withValues(alpha: 0.12),
                                            blurRadius:
                                                _glowAnimation.value * 5,
                                            spreadRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const LogoWidget(size: 130, heroTag: null),
                                  ],
                                ),
                                const SizedBox(height: 20),

                                // Welcome text
                                Text(
                                  'Welcome, ${widget.displayName}!',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'ئاگادار — ئامادەکردنی فوری بۆ کوردستان',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  "You'll be aware of every emergency\nacross Kurdistan.",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.80),
                                    fontSize: 14,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 28),

                                // Feature cards
                                _FeatureCard(
                                  icon: Icons.notifications_active_rounded,
                                  title: 'Real-Time Emergency Alerts',
                                  body:
                                      'Get instant alerts for earthquakes, floods, fires, and more — tailored to your location.',
                                ),
                                const SizedBox(height: 12),
                                _FeatureCard(
                                  icon: Icons.location_on_rounded,
                                  title: 'Safe Zone Finder',
                                  body:
                                      'Locate the nearest hospitals, shelters, and emergency services around you.',
                                ),
                                const SizedBox(height: 12),
                                _FeatureCard(
                                  icon: Icons.check_circle_outline_rounded,
                                  title: 'Check-In Safe',
                                  body:
                                      'Let your family and friends know you\'re safe with one tap.',
                                ),
                                const SizedBox(height: 12),
                                _FeatureCard(
                                  icon: Icons.menu_book_rounded,
                                  title: 'Disaster Preparedness Guides',
                                  body:
                                      'Step-by-step guides for every emergency — available offline.',
                                ),
                                const SizedBox(height: 32),

                                // Get Started button
                                Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.15),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    borderRadius: BorderRadius.circular(16),
                                    child: InkWell(
                                      onTap: _getStarted,
                                      borderRadius: BorderRadius.circular(16),
                                      splashColor:
                                          _orange.withValues(alpha: 0.12),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(
                                            vertical: 16),
                                        child: Center(
                                          child: Text(
                                            'Get Started',
                                            style: TextStyle(
                                              color: _orange,
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.30),
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.80),
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
