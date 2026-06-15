import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../widgets/logo_widget.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../providers/user_provider.dart';
import 'signup_screen.dart';
import 'main_app_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  late Animation<Alignment> _gradientAnimation;
  late LanguageService _languageService;

  bool _obscure = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _languageService = LanguageService();
    _glowController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 10, end: 40).animate(_glowController);
    _gradientAnimation =
        Tween<Alignment>(begin: Alignment.topLeft, end: Alignment.bottomRight)
            .animate(_glowController);
  }

  @override
  void dispose() {
    _glowController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _tryLogin() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _loading = true);
    
    try {
      final authService = AuthService();
      debugPrint('🔐 Attempting to sign in with: ${_emailController.text.trim()}');
      
      final user = await authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      
      if (mounted) {
        if (user != null) {
          debugPrint('✅ Login successful for ${user.email}');
          await context.read<UserProvider>().initializeUser();

          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            PageRouteBuilder(
              transitionDuration: const Duration(milliseconds: 600),
              pageBuilder: (_, __, ___) => const MainAppScreen(),
              transitionsBuilder: (_, animation, __, child) =>
                  FadeTransition(opacity: animation, child: child),
            ),
          );
        } else {
          setState(() => _loading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Login failed: User data not found'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Login error: $e');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Login failed: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        _languageService = lang;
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
                colors: const [Color(0xFFFF3C00), Color(0xFFFFB300)],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Language Selection with Flags
                    Align(
                      alignment: Alignment.topLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // English Flag
                          GestureDetector(
                            onTap: _languageService.isEnglish
                                ? null
                                : () {
                                    setState(() {
                                      _languageService
                                          .setLanguage(AppLanguage.english);
                                    });
                                  },
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _languageService.isEnglish
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.2),
                                border: Border.all(
                                  color: _languageService.isEnglish
                                      ? Colors.white
                                      : Colors.white30,
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  'ENG',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _languageService.isEnglish
                                        ? Colors.black
                                        : Colors.black.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Kurdish Flag
                          GestureDetector(
                            onTap: _languageService.isKurdish
                                ? null
                                : () {
                                    setState(() {
                                      _languageService
                                          .setLanguage(AppLanguage.kurdish);
                                    });
                                  },
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _languageService.isKurdish
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.2),
                                border: Border.all(
                                  color: _languageService.isKurdish
                                      ? Colors.white
                                      : Colors.white30,
                                  width: 2,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  'KRD',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _languageService.isKurdish
                                        ? Colors.black
                                        : Colors.black.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const SizedBox(height: 60),
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.85),
                            blurRadius: _glowAnimation.value,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: const LogoWidget(size: 140, heroTag: null),
                      ),
                    ),

                    const SizedBox(height: 28),
                    Text(
                      _languageService.translate('welcome_back'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _languageService.translate('sign_in_continue'),
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 32),

                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Constrained input column to keep both fields same width
                          SizedBox(
                            width: 280,
                            child: Column(
                              children: [
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    hintText: _languageService.translate('email'),
                                    hintStyle: const TextStyle(color: Colors.white70),
                                    prefixIcon: const Icon(Icons.email, color: Colors.white70),
                                    border: InputBorder.none,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return _languageService.translate('email');
                                    }
                                    if (!RegExp(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
                                        .hasMatch(v)) {
                                      return _languageService.translate('email');
                                    }
                                    return null;
                                  },
                                ),
                                const Divider(color: Colors.white24),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscure,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    hintText: _languageService.translate('password'),
                                    hintStyle: const TextStyle(color: Colors.white70),
                                    prefixIcon:
                                        const Icon(Icons.lock, color: Colors.white70),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscure ? Icons.visibility : Icons.visibility_off,
                                        color: Colors.white70,
                                      ),
                                      onPressed: () => setState(() => _obscure = !_obscure),
                                    ),
                                    border: InputBorder.none,
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return _languageService.translate('password');
                                    }
                                    if (v.length < 6) return 'Minimum 6 characters';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                            const SizedBox(height: 16),
                            Column(
                              children: [
                                TextButton(
                                  onPressed: () {},
                                  child: Text(_languageService.translate('forgot_password'),
                                      style: const TextStyle(color: Colors.white70)),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: _loading ? null : _tryLogin,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                    child: _loading
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : Text(_languageService.translate('sign_in'), style: const TextStyle(fontSize: 16)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 22),
                    Text(_languageService.translate('or_continue'), 
                      style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {},
                          icon: const Icon(Icons.phone, color: Colors.white),
                          label: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 12),
                            child: Text(_languageService.translate('phone')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () {},
                          icon: const Icon(Icons.g_mobiledata, color: Colors.white),
                          label: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8.0, vertical: 12),
                            child: Text('Google'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_languageService.translate('no_account'), 
                          style: const TextStyle(color: Colors.white70)),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              PageRouteBuilder(
                                transitionDuration: const Duration(milliseconds: 400),
                                pageBuilder: (_, __, ___) => const SignupScreen(),
                                transitionsBuilder: (_, animation, __, child) =>
                                    SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(1, 0),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                              ),
                            );
                          },
                          child: Text(_languageService.translate('sign_up'), 
                            style: const TextStyle(color: Colors.white)),
                        )
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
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
