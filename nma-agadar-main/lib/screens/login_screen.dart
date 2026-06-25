import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../widgets/logo_widget.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../providers/user_provider.dart';
import 'signup_screen.dart';
import 'main_app_screen.dart';
import 'profile_completion_screen.dart';
import 'email_verification_screen.dart';
import 'welcome_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  late Animation<Alignment> _gradientAnimation;
  bool _obscure = true;
  bool _loading = false;

  static const _orange = Color(0xFFFF3C00);
  static const _fieldFill = Color(0xFFF5F5F7);

  @override
  void initState() {
    super.initState();
    _glowController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _glowAnimation =
        Tween<double>(begin: 10, end: 40).animate(_glowController);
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

  InputDecoration _fieldDec({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Icon(icon, color: _orange, size: 20),
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: _fieldFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _orange, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
      );

  // Shared post-login navigation: profile completion → welcome → main app
  Future<void> _navigateAfterLogin(dynamic user) async {
    if (user == null) return;
    await context.read<UserProvider>().initializeUser();
    if (!mounted) return;

    final authService = AuthService();
    final isComplete =
        await authService.isProfileComplete(user.uid as String);
    if (!mounted) return;

    if (!isComplete) {
      setState(() => _loading = false);
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => ProfileCompletionScreen(
          uid: user.uid as String,
          displayName: user.displayName as String?,
        ),
      ));
      return;
    }

    final isFirst = await authService.isFirstLogin(user.uid as String);
    if (!mounted) return;
    setState(() => _loading = false);

    if (isFirst) {
      await authService.markWelcomed(
        user.uid as String,
        user.email as String,
        user.displayName as String? ?? 'User',
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => WelcomeScreen(
          displayName: user.displayName as String? ?? 'User',
        ),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ));
    } else {
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const MainAppScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ));
    }
  }

  void _forgotPassword() {
    showDialog(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
      ),
    );
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _loading = true);
    try {
      final user = await AuthService().signInWithGoogle();
      if (!mounted) return;
      if (user != null) {
        await _navigateAfterLogin(user);
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$e'),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ));
    }
  }

  void _signInWithPhone() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PhoneAuthDialog(
        onSuccess: (user) async {
          if (!mounted) return;
          if (user != null) {
            setState(() => _loading = true);
            await _navigateAfterLogin(user);
          }
        },
      ),
    );
  }

  Future<void> _tryLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final authService = AuthService();
      final user = await authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (mounted) {
        if (user != null) {
          await _navigateAfterLogin(user);
        } else {
          setState(() => _loading = false);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Login failed: User data not found'),
            backgroundColor: Colors.red,
          ));
        }
      }
    } on EmailNotVerifiedException catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        Navigator.of(context).pushReplacement(PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (_, __, ___) =>
              EmailVerificationScreen(email: e.email),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ));
      }
    } on GoogleSignInRequiredException catch (_) {
      // Account was created with Google — auto-trigger Google sign-in
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('This account uses Google Sign-In. Opening Google…'),
          duration: Duration(seconds: 2),
          backgroundColor: Color(0xFF333333),
        ));
        await Future.delayed(const Duration(milliseconds: 400));
        if (mounted) await _signInWithGoogle();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Login failed: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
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
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ── Header (padded) ──────────────────────────────
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            children: [
                              // Language dropdown
                              Align(
                                alignment: Alignment.topLeft,
                                child: _LanguageDropdown(lang: lang),
                              ),
                              const SizedBox(height: 20),

                              // Logo with soft diffuse glow
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 160,
                                    height: 160,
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
                                              _glowAnimation.value * 1.2,
                                        ),
                                        BoxShadow(
                                          color: Colors.white
                                              .withValues(alpha: 0.12),
                                          blurRadius:
                                              _glowAnimation.value * 5,
                                          spreadRadius: 10,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const LogoWidget(size: 210, heroTag: null),
                                ],
                              ),
                              const SizedBox(height: 2),

                              Text(
                                lang.tr('welcome_back'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                lang.tr('sign_in_continue'),
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 28),
                            ],
                          ),
                        ),

                        // ── Card with glow above ─────────────────────────
                        Stack(
                          alignment: Alignment.topCenter,
                          clipBehavior: Clip.none,
                          children: [
                            // White glow — same style as signup screen
                            Positioned(
                              top: 0,
                              child: Container(
                                width: 260,
                                height: 2,
                                decoration: BoxDecoration(
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white
                                          .withValues(alpha: 0.65),
                                      blurRadius: 55,
                                      spreadRadius: 32,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Card
                            Container(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 28),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black
                                        .withValues(alpha: 0.14),
                                    blurRadius: 32,
                                    offset: const Offset(0, 8),
                                    spreadRadius: 0,
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                  18, 24, 18, 24),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Email
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType:
                                          TextInputType.emailAddress,
                                      style: TextStyle(
                                          color: Colors.grey[850],
                                          fontSize: 15),
                                      decoration: _fieldDec(
                                        hint: lang.tr('email'),
                                        icon: Icons.email_outlined,
                                      ),
                                      validator: (v) {
                                        if (v == null || v.isEmpty) {
                                          return lang.tr('enter_email');
                                        }
                                        if (!RegExp(
                                                r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
                                            .hasMatch(v)) {
                                          return lang.tr('valid_email');
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    // Password
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscure,
                                      style: TextStyle(
                                          color: Colors.grey[850],
                                          fontSize: 15),
                                      decoration: _fieldDec(
                                        hint: lang.tr('password'),
                                        icon: Icons.lock_outline_rounded,
                                        suffix: IconButton(
                                          icon: Icon(
                                            _obscure
                                                ? Icons.visibility_outlined
                                                : Icons
                                                    .visibility_off_outlined,
                                            color: Colors.grey[400],
                                            size: 20,
                                          ),
                                          onPressed: () => setState(
                                              () => _obscure = !_obscure),
                                        ),
                                      ),
                                      validator: (v) {
                                        if (v == null || v.isEmpty) {
                                          return lang.tr('enter_password');
                                        }
                                        if (v.length < 6) {
                                          return lang.tr('min_6_chars');
                                        }
                                        return null;
                                      },
                                    ),

                                    // Forgot password
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () => _forgotPassword(),
                                        style: TextButton.styleFrom(
                                          foregroundColor: _orange,
                                          padding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 8),
                                        ),
                                        child: Text(
                                          lang.tr('forgot_password'),
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),

                                    // Sign in button — gradient matches background
                                    Container(
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFF3C00),
                                            Color(0xFFFFB300),
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        ),
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFFF3C00)
                                                .withValues(alpha: 0.4),
                                            blurRadius: 14,
                                            offset: const Offset(0, 5),
                                          ),
                                        ],
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        borderRadius:
                                            BorderRadius.circular(16),
                                        child: InkWell(
                                          onTap: _loading ? null : _tryLogin,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          splashColor: Colors.white
                                              .withValues(alpha: 0.2),
                                          highlightColor: Colors.white
                                              .withValues(alpha: 0.1),
                                          child: Padding(
                                            padding: const EdgeInsets
                                                .symmetric(vertical: 16),
                                            child: Center(
                                              child: _loading
                                                  ? const SizedBox(
                                                      width: 20,
                                                      height: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2.5,
                                                        color: Colors.white,
                                                      ),
                                                    )
                                                  : Text(
                                                      lang.tr('sign_in'),
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        letterSpacing: 0.4,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 26),

                                    // "Or continue with" divider
                                    Row(
                                      children: [
                                        Expanded(
                                            child: Divider(
                                                color: Colors.grey[200])),
                                        Padding(
                                          padding: const EdgeInsets
                                              .symmetric(horizontal: 14),
                                          child: Text(
                                            lang.tr('or_continue'),
                                            style: TextStyle(
                                                color: Colors.grey[400],
                                                fontSize: 13),
                                          ),
                                        ),
                                        Expanded(
                                            child: Divider(
                                                color: Colors.grey[200])),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    // Phone + Google buttons
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _AltLoginButton(
                                            icon: Icons.phone_outlined,
                                            iconColor: const Color(0xFF555555),
                                            label: lang.tr('phone'),
                                            onTap: () => _signInWithPhone(),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: _AltLoginButton(
                                            icon: Icons.g_mobiledata,
                                            iconColor: const Color(0xFF4285F4),
                                            label: lang.tr('google'),
                                            onTap: () => _signInWithGoogle(),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),

                                    // Sign up link
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          lang.tr('no_account'),
                                          style: TextStyle(
                                              color: Colors.grey[500],
                                              fontSize: 14),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(context).push(
                                              PageRouteBuilder(
                                                transitionDuration:
                                                    const Duration(
                                                        milliseconds: 400),
                                                pageBuilder: (_, __, ___) =>
                                                    const SignupScreen(),
                                                transitionsBuilder: (_,
                                                        animation,
                                                        __,
                                                        child) =>
                                                    SlideTransition(
                                                  position: Tween<Offset>(
                                                    begin: const Offset(
                                                        1, 0),
                                                    end: Offset.zero,
                                                  ).animate(animation),
                                                  child: child,
                                                ),
                                              ),
                                            );
                                          },
                                          style: TextButton.styleFrom(
                                            foregroundColor: _orange,
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 4),
                                          ),
                                          child: Text(
                                            lang.tr('sign_up'),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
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

// ── Alternative login button (Phone / Google) ──────────────────────────────

class _AltLoginButton extends StatelessWidget {
  const _AltLoginButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Language dropdown (liquid glass) ──────────────────────────────────────

class _LanguageDropdown extends StatefulWidget {
  const _LanguageDropdown({required this.lang});
  final LanguageService lang;

  @override
  State<_LanguageDropdown> createState() => _LanguageDropdownState();
}

class _LanguageDropdownState extends State<_LanguageDropdown> {
  final _key = GlobalKey();

  void _show() async {
    final box = _key.currentContext!.findRenderObject() as RenderBox;
    final offset = box.localToGlobal(Offset.zero);
    final size = box.size;

    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'close',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (ctx, anim, _) {
        return Stack(
          children: [
            Positioned(
              left: offset.dx,
              top: offset.dy + size.height + 8,
              child: ScaleTransition(
                scale: CurvedAnimation(
                  parent: anim,
                  curve: Curves.easeOutBack,
                ),
                alignment: Alignment.topLeft,
                child: FadeTransition(
                  opacity: anim,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                      child: Container(
                        width: 220,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.40),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _item(ctx, AppLanguage.english, 'English', 'EN'),
                            Container(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                            _item(
                                ctx,
                                AppLanguage.kurdish,
                                'Kurdish (Sorani)',
                                'KU'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _item(
      BuildContext ctx, AppLanguage lang, String label, String code) {
    final selected = widget.lang.currentLanguage == lang;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          widget.lang.setLanguage(lang);
          Navigator.pop(ctx);
        },
        splashColor: Colors.white.withValues(alpha: 0.15),
        highlightColor: Colors.white.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.30)
                      : Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(
                        alpha: selected ? 0.70 : 0.25),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    code,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w400,
                    color: Colors.white,
                  ),
                ),
              ),
              if (selected)
                const Icon(Icons.check_rounded,
                    color: Colors.white, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isKurdish = widget.lang.isKurdish;
    return GestureDetector(
      key: _key,
      onTap: _show,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white38, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 7),
            Text(
              isKurdish ? 'کوردی' : 'English',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded,
                color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Forgot Password Dialog ─────────────────────────────────────────────────

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({required this.initialEmail});
  final String initialEmail;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _emailCtrl;
  bool _loading = false;
  bool _sent = false;
  String? _error;

  static const _orange = Color(0xFFFF3C00);
  static const _fieldFill = Color(0xFFF5F5F7);

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _emailCtrl.text.trim();
    // Validate before sending
    if (email.isEmpty) {
      setState(() => _error = 'Please enter your email address.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await AuthService().sendPasswordResetEmail(email);
      if (mounted) setState(() { _loading = false; _sent = true; });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(lang.tr('forgot_password'),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      content: _sent
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.mark_email_read_outlined,
                    color: _orange, size: 48),
                const SizedBox(height: 12),
                Text(
                  'Reset email sent to\n${_emailCtrl.text.trim()}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.grey[800],
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  'Check your inbox and spam/junk folder.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[500], fontSize: 13),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lang.tr('reset_password_desc'),
                    style: TextStyle(color: Colors.grey[600], fontSize: 14)),
                const SizedBox(height: 16),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: lang.tr('email'),
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon:
                        const Icon(Icons.email_outlined, color: _orange, size: 20),
                    filled: true,
                    fillColor: _fieldFill,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            const BorderSide(color: _orange, width: 1.5)),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!,
                      style: const TextStyle(color: Colors.red, fontSize: 13)),
                ],
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(_sent ? lang.tr('ok') : lang.tr('cancel'),
              style: TextStyle(color: Colors.grey[600])),
        ),
        if (!_sent)
          _loading
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _orange)),
                )
              : ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _send,
                  child: Text(lang.tr('send_reset')),
                ),
      ],
    );
  }
}

// ── Phone Auth Dialog ──────────────────────────────────────────────────────

class _PhoneAuthDialog extends StatefulWidget {
  const _PhoneAuthDialog({required this.onSuccess});
  final void Function(dynamic user) onSuccess;

  @override
  State<_PhoneAuthDialog> createState() => _PhoneAuthDialogState();
}

class _PhoneAuthDialogState extends State<_PhoneAuthDialog> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _loading = false;
  bool _codeSent = false;
  String? _verificationId;
  String? _error;

  static const _orange = Color(0xFFFF3C00);
  static const _fieldFill = Color(0xFFF5F5F7);

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final input = _phoneCtrl.text.trim();
    if (input.isEmpty) return;
    // Prepend +964 if user only typed the local number
    final phone = input.startsWith('+') ? input : '+964$input';
    setState(() { _loading = true; _error = null; });

    await AuthService().verifyPhoneNumber(
      phoneNumber: phone,
      onCodeSent: (vid) {
        if (mounted) setState(() { _verificationId = vid; _codeSent = true; _loading = false; });
      },
      onFailed: (err) {
        if (mounted) setState(() { _error = err; _loading = false; });
      },
      onAutoVerified: (user) {
        if (mounted) {
          Navigator.pop(context);
          widget.onSuccess(user);
        }
      },
    );
  }

  Future<void> _verifyCode() async {
    final otp = _otpCtrl.text.trim();
    if (otp.isEmpty || _verificationId == null) return;
    setState(() { _loading = true; _error = null; });
    try {
      final user = await AuthService().signInWithPhoneOTP(
        verificationId: _verificationId!,
        smsCode: otp,
      );
      if (mounted) {
        Navigator.pop(context);
        widget.onSuccess(user);
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageService();
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        _codeSent ? lang.tr('verify_otp') : lang.tr('phone_sign_in'),
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_codeSent) ...[
            Text(lang.tr('enter_phone_desc'),
                style: TextStyle(color: Colors.grey[600], fontSize: 14)),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                prefixIcon:
                    const Icon(Icons.phone_outlined, color: _orange, size: 20),
                prefixText: '+964  ',
                prefixStyle: const TextStyle(
                    color: Color(0xFF333333),
                    fontSize: 15,
                    fontWeight: FontWeight.w500),
                hintText: '750 xxx xxxx',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
                filled: true,
                fillColor: _fieldFill,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _orange, width: 1.5)),
              ),
            ),
          ] else ...[
            Text('${lang.tr("otp_sent_to")} +964 ${_phoneCtrl.text}',
                style: TextStyle(color: Colors.grey[600], fontSize: 14)),
            const SizedBox(height: 16),
            TextField(
              controller: _otpCtrl,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: 10),
              decoration: InputDecoration(
                hintText: '• • • • • •',
                hintStyle: TextStyle(color: Colors.grey[300], fontSize: 18),
                counterText: '',
                filled: true,
                fillColor: _fieldFill,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _orange, width: 1.5)),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!,
                style: const TextStyle(color: Colors.red, fontSize: 13)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context),
          child: Text(lang.tr('cancel'),
              style: TextStyle(color: Colors.grey[600])),
        ),
        _loading
            ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: _orange)),
              )
            : ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _codeSent ? _verifyCode : _sendCode,
                child: Text(
                    _codeSent ? lang.tr('verify') : lang.tr('send_code')),
              ),
      ],
    );
  }
}
