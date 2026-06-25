import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../models/user_model.dart';
import '../widgets/logo_widget.dart';
import 'login_screen.dart';
import 'email_verification_screen.dart';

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
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  late Animation<Alignment> _gradientAnimation;
  late LanguageService _languageService;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  String? _selectedLocation;
  DateTime? _selectedDateOfBirth;
  final List<FamilyMember> _familyMembers = [];

  static const _orange = Color(0xFFFF3C00);
  static const _fieldFill = Color(0xFFF5F5F7);

  final Map<String, List<String>> _kurdishLocations = {
    'Erbil': ['Erbil', 'Ainkawa', 'Ankawa', 'Pirmam', 'Soran', 'Choman'],
    'Sulaymaniyah': [
      'Sulaymaniyah',
      'Kalar',
      'Ranya',
      'Dokan',
      'Halabja',
      'Penjwen'
    ],
    'Duhok': ['Duhok', 'Zakho', 'Amedi', 'Akre', 'Sumel', 'Bardarash'],
    'Kirkuk': ['Kirkuk', 'Kifri', 'Chamchamal'],
  };

  static const _regionIcons = <String, IconData>{
    'Erbil': Icons.location_city,
    'Sulaymaniyah': Icons.account_balance,
    'Duhok': Icons.landscape,
    'Kirkuk': Icons.castle,
  };

  static const _regionColors = <String, Color>{
    'Erbil': Color(0xFF1565C0),
    'Sulaymaniyah': Color(0xFF2E7D32),
    'Duhok': Color(0xFF6A1B9A),
    'Kirkuk': Color(0xFF558B2F),
  };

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
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ── helpers ────────────────────────────────────────────────────────────────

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

  // ── date picker ────────────────────────────────────────────────────────────

  Future<void> _selectDateOfBirth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          primaryColor: _orange,
          colorScheme: const ColorScheme.light(
            primary: _orange,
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

  // ── location bottom sheet ──────────────────────────────────────────────────

  Future<void> _showLocationPicker() async {
    final lang = _languageService;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.location_on,
                          color: _orange, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      lang.tr('select_location'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: Colors.grey[200], height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.zero,
                  children: _kurdishLocations.entries.map((entry) {
                    final region = entry.key;
                    final cities = entry.value;
                    final regionColor = _regionColors[region] ?? _orange;
                    final regionIcon =
                        _regionIcons[region] ?? Icons.location_city;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          color: regionColor.withValues(alpha: 0.07),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: regionColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(regionIcon,
                                    color: regionColor, size: 17),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                region.toUpperCase(),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  color: regionColor,
                                  letterSpacing: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...cities.map((city) {
                          final selected = _selectedLocation == city;
                          return InkWell(
                            onTap: () {
                              setState(() => _selectedLocation = city);
                              Navigator.pop(ctx);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 14),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _orange.withValues(alpha: 0.05)
                                    : null,
                                border: Border(
                                  bottom: BorderSide(
                                      color: Colors.grey[100]!, width: 1),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const SizedBox(width: 42),
                                  Icon(
                                    selected
                                        ? Icons.location_on
                                        : Icons.location_on_outlined,
                                    size: 17,
                                    color:
                                        selected ? _orange : Colors.grey[400],
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      city,
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: selected
                                            ? _orange
                                            : Colors.grey[700],
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    const Icon(Icons.check_circle_rounded,
                                        color: _orange, size: 18),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── family member sheet ────────────────────────────────────────────────────

  Future<void> _showAddFamilyMemberSheet() async {
    final member = await showModalBottomSheet<FamilyMember>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddFamilyMemberSheet(
        kurdishLocations: _kurdishLocations,
      ),
    );
    if (member != null && mounted) {
      setState(() => _familyMembers.add(member));
    }
  }

  // ── create account ─────────────────────────────────────────────────────────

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
    if (_familyMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.tr('family_required')),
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
        phone: _phoneController.text.trim(),
        role: UserRole.user,
        location: _selectedLocation,
        dateOfBirth: _selectedDateOfBirth,
        familyMembers: _familyMembers,
      );

      if (mounted && user != null) {
        setState(() => _loading = false);
        Navigator.of(context).pushReplacement(PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, __, ___) => EmailVerificationScreen(
            email: _emailController.text.trim(),
          ),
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

  // ── build ──────────────────────────────────────────────────────────────────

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
                    // No horizontal padding here — card is full-width
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ── Header (padded) ──────────────────────────────
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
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
                                lang.tr('create_account'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                lang.tr('join_agader'),
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),

                        // ── Card (full-width, rounded top, glow above) ───
                        Stack(
                          alignment: Alignment.topCenter,
                          clipBehavior: Clip.none,
                          children: [
                            // White glow at the card's top edge — mirrors
                            // the logo's glow style for visual continuity
                            Positioned(
                              top: 0,
                              child: Container(
                                width: 260,
                                height: 2,
                                decoration: BoxDecoration(
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.white.withValues(alpha: 0.65),
                                      blurRadius: 55,
                                      spreadRadius: 32,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // The card itself
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 28),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.14),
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
                                    // Full Name
                                    TextFormField(
                                      controller: _nameController,
                                      style: TextStyle(
                                          color: Colors.grey[850],
                                          fontSize: 15),
                                      decoration: _fieldDec(
                                        hint: lang.tr('full_name'),
                                        icon: Icons.person_outline_rounded,
                                      ),
                                      validator: (v) =>
                                          (v == null || v.isEmpty)
                                              ? lang.tr('enter_name')
                                              : null,
                                    ),
                                    const SizedBox(height: 14),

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
                                    const SizedBox(height: 14),

                                    // Phone
                                    TextFormField(
                                      controller: _phoneController,
                                      keyboardType: TextInputType.phone,
                                      style: TextStyle(
                                          color: Colors.grey[850],
                                          fontSize: 15),
                                      decoration: _fieldDec(
                                        hint: lang.tr('phone'),
                                        icon: Icons.phone_outlined,
                                      ),
                                      validator: (v) {
                                        if (v == null || v.trim().isEmpty) {
                                          return lang.tr('enter_phone');
                                        }
                                        if (!RegExp(r'^\+?[0-9]{7,15}$')
                                            .hasMatch(v.trim())) {
                                          return lang.tr('valid_phone');
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 14),

                                    // Password
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      style: TextStyle(
                                          color: Colors.grey[850],
                                          fontSize: 15),
                                      decoration: _fieldDec(
                                        hint: lang.tr('password'),
                                        icon: Icons.lock_outline_rounded,
                                        suffix: IconButton(
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_outlined
                                                : Icons
                                                    .visibility_off_outlined,
                                            color: Colors.grey[400],
                                            size: 20,
                                          ),
                                          onPressed: () => setState(() =>
                                              _obscurePassword =
                                                  !_obscurePassword),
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
                                    const SizedBox(height: 14),

                                    // Confirm Password
                                    TextFormField(
                                      controller: _confirmPasswordController,
                                      obscureText: _obscureConfirm,
                                      style: TextStyle(
                                          color: Colors.grey[850],
                                          fontSize: 15),
                                      decoration: _fieldDec(
                                        hint: lang.tr('confirm_password'),
                                        icon: Icons.lock_outline_rounded,
                                        suffix: IconButton(
                                          icon: Icon(
                                            _obscureConfirm
                                                ? Icons.visibility_outlined
                                                : Icons
                                                    .visibility_off_outlined,
                                            color: Colors.grey[400],
                                            size: 20,
                                          ),
                                          onPressed: () => setState(() =>
                                              _obscureConfirm =
                                                  !_obscureConfirm),
                                        ),
                                      ),
                                      validator: (v) =>
                                          (v == null || v.isEmpty)
                                              ? lang.tr(
                                                  'confirm_password_prompt')
                                              : null,
                                    ),
                                    const SizedBox(height: 14),

                                    // Location picker — same fill as text fields
                                    _PickerField(
                                      icon: Icons.location_on_outlined,
                                      activeIcon: Icons.location_on,
                                      label: _selectedLocation ??
                                          lang.tr('select_location'),
                                      floatingLabel: _selectedLocation != null
                                          ? lang.tr('location')
                                          : null,
                                      isSelected: _selectedLocation != null,
                                      trailing: Icons.keyboard_arrow_down_rounded,
                                      onTap: _showLocationPicker,
                                    ),
                                    const SizedBox(height: 14),

                                    // Date of birth picker
                                    _PickerField(
                                      icon: Icons.calendar_today_outlined,
                                      activeIcon: Icons.calendar_today,
                                      label: _selectedDateOfBirth != null
                                          ? '${_selectedDateOfBirth!.day}/${_selectedDateOfBirth!.month}/${_selectedDateOfBirth!.year}'
                                          : lang.tr('select_date_of_birth'),
                                      floatingLabel:
                                          _selectedDateOfBirth != null
                                              ? lang.tr(
                                                  'select_date_of_birth')
                                              : null,
                                      isSelected:
                                          _selectedDateOfBirth != null,
                                      trailing: Icons.chevron_right_rounded,
                                      onTap: _selectDateOfBirth,
                                    ),
                                    const SizedBox(height: 20),

                                    // ── Family Members ──────────────────
                                    Row(
                                      children: [
                                        const Icon(
                                            Icons.people_outline_rounded,
                                            color: _orange,
                                            size: 18),
                                        const SizedBox(width: 8),
                                        Text(
                                          lang.tr('family_members'),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF333333),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: _orange.withValues(
                                                alpha: 0.10),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            lang.tr('family_member_hint'),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: _orange,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    // Member cards
                                    ..._familyMembers
                                        .asMap()
                                        .entries
                                        .map((entry) {
                                      final i = entry.key;
                                      final m = entry.value;
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                            bottom: 8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 12),
                                          decoration: BoxDecoration(
                                            color: _fieldFill,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: _orange.withValues(
                                                  alpha: 0.25),
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 36,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  color: _orange.withValues(
                                                      alpha: 0.10),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                    _relationshipIcon(
                                                        m.relationship),
                                                    color: _orange,
                                                    size: 18),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Text(
                                                          m.name,
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700,
                                                            fontSize: 13,
                                                            color: Colors
                                                                .grey[850],
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 6),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal:
                                                                      6,
                                                                  vertical:
                                                                      2),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: _orange
                                                                .withValues(
                                                                    alpha:
                                                                        0.10),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        6),
                                                          ),
                                                          child: Text(
                                                            m.relationship,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 10,
                                                              color: _orange,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '${m.phone}  ·  ${m.location}',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color:
                                                            Colors.grey[500],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                    Icons.delete_outline_rounded,
                                                    color: Colors.red,
                                                    size: 20),
                                                onPressed: () => setState(
                                                    () => _familyMembers
                                                        .removeAt(i)),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }),

                                    // Add member button
                                    GestureDetector(
                                      onTap: _showAddFamilyMemberSheet,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 13),
                                        decoration: BoxDecoration(
                                          color: _fieldFill,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: _orange.withValues(
                                                alpha: 0.45),
                                            width: 1.4,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.add_rounded,
                                                color: _orange, size: 20),
                                            const SizedBox(width: 6),
                                            Text(
                                              lang.tr('add_family_member'),
                                              style: const TextStyle(
                                                color: _orange,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Create Account button — gradient matches background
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
                                          onTap: _loading
                                              ? null
                                              : _createAccount,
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
                                                      lang.tr(
                                                          'create_account'),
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
                                    const SizedBox(height: 20),

                                    // Sign in link
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          lang.tr('already_have_account'),
                                          style: TextStyle(
                                              color: Colors.grey[500],
                                              fontSize: 14),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(context)
                                                .pushReplacement(
                                              PageRouteBuilder(
                                                transitionDuration:
                                                    const Duration(
                                                        milliseconds: 400),
                                                pageBuilder: (_, __, ___) =>
                                                    const LoginScreen(),
                                                transitionsBuilder: (_,
                                                        animation,
                                                        __,
                                                        child) =>
                                                    SlideTransition(
                                                  position: Tween<Offset>(
                                                    begin:
                                                        const Offset(-1, 0),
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
                                            lang.tr('sign_in'),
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

// ── Reusable picker row (location / date) ──────────────────────────────────

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.trailing,
    required this.onTap,
    this.floatingLabel,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String? floatingLabel;
  final bool isSelected;
  final IconData trailing;
  final VoidCallback onTap;

  static const _orange = Color(0xFFFF3C00);
  static const _fieldFill = Color(0xFFF5F5F7);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _fieldFill,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, right: 8),
                child: Icon(
                  isSelected ? activeIcon : icon,
                  size: 20,
                  color: _orange,
                ),
              ),
              Expanded(
                child: floatingLabel != null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            floatingLabel!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: _orange,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.grey[850],
                            ),
                          ),
                        ],
                      )
                    : Text(
                        label,
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey[400],
                        ),
                      ),
              ),
              Icon(trailing, color: Colors.grey[400], size: 20),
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
                            _item(ctx, AppLanguage.kurdish,
                                'Kurdish (Sorani)', 'KU'),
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
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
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
                    color: Colors.white
                        .withValues(alpha: selected ? 0.70 : 0.25),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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

// ── Add Family Member Bottom Sheet ────────────────────────────────────────

class _AddFamilyMemberSheet extends StatefulWidget {
  const _AddFamilyMemberSheet({required this.kurdishLocations});
  final Map<String, List<String>> kurdishLocations;

  @override
  State<_AddFamilyMemberSheet> createState() => _AddFamilyMemberSheetState();
}

// Relationship options with icon + label
const _kRelationships = [
  (label: 'Dad',     icon: Icons.man_rounded),
  (label: 'Mom',     icon: Icons.woman_rounded),
  (label: 'Brother', icon: Icons.boy_rounded),
  (label: 'Sister',  icon: Icons.girl_rounded),
  (label: 'Son',     icon: Icons.child_care_rounded),
  (label: 'Daughter',icon: Icons.child_care_rounded),
  (label: 'Spouse',  icon: Icons.favorite_rounded),
  (label: 'Other',   icon: Icons.people_alt_rounded),
];

IconData _relationshipIcon(String rel) =>
    _kRelationships.firstWhere(
      (r) => r.label == rel,
      orElse: () => (label: 'Other', icon: Icons.people_alt_rounded),
    ).icon;

class _AddFamilyMemberSheetState extends State<_AddFamilyMemberSheet> {
  static const _orange = Color(0xFFFF3C00);
  static const _fieldFill = Color(0xFFF5F5F7);

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String? _selectedGovernorate;
  String? _selectedDistrict;
  String? _selectedRelationship;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    if (name.isEmpty || phone.isEmpty || _selectedGovernorate == null || _selectedRelationship == null) {
      setState(() => _error = 'Please fill in all fields.');
      return;
    }
    final location = _selectedDistrict != null
        ? '$_selectedGovernorate — $_selectedDistrict'
        : _selectedGovernorate!;
    Navigator.of(context).pop(
      FamilyMember(
        name: name,
        phone: phone,
        location: location,
        relationship: _selectedRelationship!,
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _orange, size: 20),
        filled: true,
        fillColor: _fieldFill,
        labelStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _orange, width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: EdgeInsets.only(
          left: 20, right: 20, top: 20, bottom: 20 + bottomInset),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 24,
              offset: const Offset(0, -4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 18),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Title
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _orange.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person_add_rounded,
                    color: _orange, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Add Family Member',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A)),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Name field
          TextField(
            controller: _nameCtrl,
            decoration: _dec('Full Name', Icons.badge_outlined),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),

          // Phone field
          TextField(
            controller: _phoneCtrl,
            decoration: _dec('Phone Number', Icons.phone_outlined),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),

          // Relationship picker
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _fieldFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _selectedRelationship,
                hint: Row(children: [
                  const Icon(Icons.people_alt_rounded, color: _orange, size: 20),
                  const SizedBox(width: 10),
                  Text('Relationship',
                      style: TextStyle(color: Colors.grey[500], fontSize: 14)),
                ]),
                icon: Icon(Icons.keyboard_arrow_down_rounded,
                    color: Colors.grey[400]),
                items: _kRelationships
                    .map((r) => DropdownMenuItem<String>(
                          value: r.label,
                          child: Row(
                            children: [
                              Icon(r.icon, color: _orange, size: 18),
                              const SizedBox(width: 10),
                              Text(r.label,
                                  style: const TextStyle(fontSize: 14)),
                            ],
                          ),
                        ))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedRelationship = v),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Governorate picker
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _fieldFill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _selectedGovernorate,
                hint: Row(children: [
                  const Icon(Icons.location_on_outlined,
                      color: _orange, size: 20),
                  const SizedBox(width: 10),
                  Text('Governorate',
                      style: TextStyle(
                          color: Colors.grey[500], fontSize: 14)),
                ]),
                icon: Icon(Icons.keyboard_arrow_down_rounded,
                    color: Colors.grey[400]),
                items: widget.kurdishLocations.keys
                    .map((g) => DropdownMenuItem(
                        value: g,
                        child: Text(g,
                            style:
                                const TextStyle(fontSize: 14))))
                    .toList(),
                onChanged: (v) => setState(() {
                  _selectedGovernorate = v;
                  _selectedDistrict = null;
                }),
              ),
            ),
          ),

          // District picker (shown when governorate selected)
          if (_selectedGovernorate != null &&
              (widget.kurdishLocations[_selectedGovernorate]?.isNotEmpty ??
                  false)) ...[
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: _fieldFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedDistrict,
                  hint: Row(children: [
                    const Icon(Icons.location_city_outlined,
                        color: _orange, size: 20),
                    const SizedBox(width: 10),
                    Text('District',
                        style: TextStyle(
                            color: Colors.grey[500], fontSize: 14)),
                  ]),
                  icon: Icon(Icons.keyboard_arrow_down_rounded,
                      color: Colors.grey[400]),
                  items: widget
                      .kurdishLocations[_selectedGovernorate]!
                      .map((d) => DropdownMenuItem(
                          value: d,
                          child: Text(d,
                              style: const TextStyle(fontSize: 14))))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _selectedDistrict = v),
                ),
              ),
            ),
          ],

          // Error
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!,
                style: const TextStyle(color: Colors.red, fontSize: 13)),
          ],

          const SizedBox(height: 20),

          // Add button
          GestureDetector(
            onTap: _submit,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF6A00), Color(0xFFFF3C00)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: _orange.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'Add Member',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
