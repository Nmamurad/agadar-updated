import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../models/user_model.dart';
import '../providers/user_provider.dart';
import '../widgets/logo_widget.dart';
import 'login_screen.dart';
import 'main_app_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  late Animation<Alignment> _gradientAnimation;
  late LanguageService _languageService;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  bool _isAdmin = false;
  String? _selectedLocation;
  DateTime? _selectedDateOfBirth;

  final Map<String, List<String>> _kurdishLocations = {
    'Erbil': ['Erbil', 'Ainkawa', 'Ankawa', 'Pirmam', 'Soran', 'Choman'],
    'Sulaymaniyah': ['Kalar', 'Ranya', 'Dokan', 'Halabja', 'Penjwen'],
    'Duhok': ['Duhok', 'Zakho', 'Amedi', 'Akre', 'Sumel', 'Bardarash'],
    'Kirkuk': ['Kirkuk', 'Kifri', 'Chamchamal'],
  };

  List<DropdownMenuItem<String>> _buildLocationItems() {
    final items = <DropdownMenuItem<String>>[];
    _kurdishLocations.forEach((region, cities) {
      items.add(DropdownMenuItem<String>(
        enabled: false,
        child: Text(
          region,
          style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              fontSize: 14),
        ),
      ));
      for (final city in cities) {
        items.add(DropdownMenuItem<String>(
          value: city,
          child: Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Text(city,
                style: const TextStyle(color: Colors.black87)),
          ),
        ));
      }
    });
    return items;
  }

  @override
  void initState() {
    super.initState();
    _languageService = LanguageService();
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
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _selectDateOfBirth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          primaryColor: const Color(0xFFFF3C00),
          colorScheme: const ColorScheme.light(
            primary: Color(0xFFFF3C00),
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDateOfBirth = picked);
    }
  }

  Future<void> _createAccount() async {
    final lang = _languageService;
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.tr('passwords_not_match')),
        backgroundColor: Colors.red,
      ));
      return;
    }
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.tr('select_location_error')),
        backgroundColor: Colors.red,
      ));
      return;
    }
    if (_selectedDateOfBirth == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.tr('select_dob_error')),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => _loading = true);

    try {
      final authService = AuthService();
      final user = await authService.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _nameController.text.trim(),
        role: _isAdmin ? UserRole.admin : UserRole.user,
        location: _selectedLocation,
        dateOfBirth: _selectedDateOfBirth,
      );

      if (mounted && user != null) {
        await context.read<UserProvider>().initializeUser();
        if (!mounted) return;
        setState(() => _loading = false);

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              '${lang.tr("account_created")}${_isAdmin ? lang.tr("administrator") : lang.tr("regular_user")}'),
          backgroundColor: Colors.green,
        ));

        Navigator.of(context).pushReplacement(PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, __, ___) => const MainAppScreen(),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        String msg = 'Sign up failed';
        if (e is AuthException) {
          msg = e.message;
        } else if (e is Exception) {
          final s = e.toString();
          msg = s.startsWith('Exception: ') ? s.substring(11) : s;
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ));
      }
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
                        // Language toggles
                        Align(
                          alignment: Alignment.topLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _LangButton(
                                label: 'ENG',
                                selected: lang.isEnglish,
                                onTap: () => lang.setLanguage(AppLanguage.english),
                              ),
                              const SizedBox(width: 12),
                              _LangButton(
                                label: 'KRD',
                                selected: lang.isKurdish,
                                onTap: () => lang.setLanguage(AppLanguage.kurdish),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),
                        Container(
                          width: 120,
                          height: 120,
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
                          child: const ClipOval(
                            child: LogoWidget(size: 120, heroTag: null),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          lang.tr('create_account'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          lang.tr('join_agader'),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 14),
                        ),
                        const SizedBox(height: 28),
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              SizedBox(
                                width: 280,
                                child: Column(
                                  children: [
                                    TextFormField(
                                      controller: _nameController,
                                      style: const TextStyle(
                                          color: Colors.white),
                                      decoration: InputDecoration(
                                        hintText: lang.tr('full_name'),
                                        hintStyle: const TextStyle(
                                            color: Colors.white70),
                                        prefixIcon: const Icon(
                                            Icons.person,
                                            color: Colors.white70),
                                        border: InputBorder.none,
                                      ),
                                      validator: (v) => (v == null || v.isEmpty)
                                          ? lang.tr('enter_name')
                                          : null,
                                    ),
                                    const Divider(color: Colors.white24),
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType:
                                          TextInputType.emailAddress,
                                      style: const TextStyle(
                                          color: Colors.white),
                                      decoration: InputDecoration(
                                        hintText: lang.tr('email'),
                                        hintStyle: const TextStyle(
                                            color: Colors.white70),
                                        prefixIcon: const Icon(Icons.email,
                                            color: Colors.white70),
                                        border: InputBorder.none,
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
                                    const Divider(color: Colors.white24),
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      style: const TextStyle(
                                          color: Colors.white),
                                      decoration: InputDecoration(
                                        hintText: lang.tr('password'),
                                        hintStyle: const TextStyle(
                                            color: Colors.white70),
                                        prefixIcon: const Icon(Icons.lock,
                                            color: Colors.white70),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility
                                                : Icons.visibility_off,
                                            color: Colors.white70,
                                          ),
                                          onPressed: () => setState(() =>
                                              _obscurePassword =
                                                  !_obscurePassword),
                                        ),
                                        border: InputBorder.none,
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
                                    const Divider(color: Colors.white24),
                                    TextFormField(
                                      controller:
                                          _confirmPasswordController,
                                      obscureText: _obscureConfirm,
                                      style: const TextStyle(
                                          color: Colors.white),
                                      decoration: InputDecoration(
                                        hintText:
                                            lang.tr('confirm_password'),
                                        hintStyle: const TextStyle(
                                            color: Colors.white70),
                                        prefixIcon: const Icon(Icons.lock,
                                            color: Colors.white70),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscureConfirm
                                                ? Icons.visibility
                                                : Icons.visibility_off,
                                            color: Colors.white70,
                                          ),
                                          onPressed: () => setState(() =>
                                              _obscureConfirm =
                                                  !_obscureConfirm),
                                        ),
                                        border: InputBorder.none,
                                      ),
                                      validator: (v) =>
                                          (v == null || v.isEmpty)
                                              ? lang.tr(
                                                  'confirm_password_prompt')
                                              : null,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Location
                              SizedBox(
                                width: 280,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: _selectedLocation,
                                    hint: Text(
                                      lang.tr('select_location'),
                                      style: const TextStyle(
                                          color: Colors.white70),
                                    ),
                                    dropdownColor: Colors.white,
                                    icon: const Icon(Icons.location_on,
                                        color: Colors.white70),
                                    underline: const Divider(
                                        color: Colors.white24),
                                    style: const TextStyle(
                                        color: Colors.white),
                                    items: _buildLocationItems(),
                                    onChanged: (v) => setState(
                                        () => _selectedLocation = v),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Date of birth
                              GestureDetector(
                                onTap: _selectDateOfBirth,
                                child: SizedBox(
                                  width: 280,
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.calendar_today,
                                            color: Colors.white70),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            _selectedDateOfBirth != null
                                                ? '${_selectedDateOfBirth!.day}/${_selectedDateOfBirth!.month}/${_selectedDateOfBirth!.year}'
                                                : lang.tr(
                                                    'select_date_of_birth'),
                                            style: TextStyle(
                                              color:
                                                  _selectedDateOfBirth !=
                                                          null
                                                      ? Colors.white
                                                      : Colors.white70,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const Divider(color: Colors.white24),
                              const SizedBox(height: 16),
                              // Admin checkbox
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Checkbox(
                                    value: _isAdmin,
                                    onChanged: (v) => setState(
                                        () => _isAdmin = v ?? false),
                                    checkColor: Colors.white,
                                    activeColor: Colors.orange,
                                  ),
                                  Text(
                                    lang.tr('register_as_admin'),
                                    style: const TextStyle(
                                        color: Colors.white70),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(12)),
                                ),
                                onPressed:
                                    _loading ? null : _createAccount,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  child: _loading
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child:
                                              CircularProgressIndicator(
                                                  strokeWidth: 2),
                                        )
                                      : Text(lang.tr('create_account'),
                                          style: const TextStyle(
                                              fontSize: 16)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(lang.tr('already_have_account'),
                                style: const TextStyle(
                                    color: Colors.white70)),
                            TextButton(
                              onPressed: () {
                                Navigator.of(context).pushReplacement(
                                  PageRouteBuilder(
                                    transitionDuration:
                                        const Duration(milliseconds: 400),
                                    pageBuilder: (_, __, ___) =>
                                        const LoginScreen(),
                                    transitionsBuilder:
                                        (_, animation, __, child) =>
                                            SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(-1, 0),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  ),
                                );
                              },
                              child: Text(lang.tr('sign_in'),
                                  style: const TextStyle(
                                      color: Colors.white)),
                            ),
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

class _LangButton extends StatelessWidget {
  const _LangButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: selected ? null : onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected
              ? Colors.white
              : Colors.white.withValues(alpha: 0.2),
          border: Border.all(
            color: selected ? Colors.white : Colors.white30,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: selected
                  ? Colors.black
                  : Colors.black.withValues(alpha: 0.6),
            ),
          ),
        ),
      ),
    );
  }
}
