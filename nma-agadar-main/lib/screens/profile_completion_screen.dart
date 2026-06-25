import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../providers/user_provider.dart';
import 'main_app_screen.dart';

const _orange = Color(0xFFFF3C00);
const _fieldFill = Color(0xFFF5F5F7);

const _kLocations = <String, List<String>>{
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

const _kRegionIcons = <String, IconData>{
  'Erbil': Icons.location_city,
  'Sulaymaniyah': Icons.account_balance,
  'Duhok': Icons.landscape,
  'Kirkuk': Icons.castle,
};

const _kRegionColors = <String, Color>{
  'Erbil': Color(0xFF1565C0),
  'Sulaymaniyah': Color(0xFF2E7D32),
  'Duhok': Color(0xFF6A1B9A),
  'Kirkuk': Color(0xFF558B2F),
};

const _kRelationships = [
  (label: 'Dad', icon: Icons.man_rounded),
  (label: 'Mom', icon: Icons.woman_rounded),
  (label: 'Brother', icon: Icons.boy_rounded),
  (label: 'Sister', icon: Icons.girl_rounded),
  (label: 'Son', icon: Icons.child_care_rounded),
  (label: 'Daughter', icon: Icons.child_care_rounded),
  (label: 'Spouse', icon: Icons.favorite_rounded),
  (label: 'Other', icon: Icons.people_alt_rounded),
];

IconData _relIcon(String rel) => _kRelationships
    .firstWhere((r) => r.label == rel,
        orElse: () => (label: 'Other', icon: Icons.people_alt_rounded))
    .icon;

class ProfileCompletionScreen extends StatefulWidget {
  const ProfileCompletionScreen({
    super.key,
    required this.uid,
    this.displayName,
  });

  final String uid;
  final String? displayName;

  @override
  State<ProfileCompletionScreen> createState() =>
      _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends State<ProfileCompletionScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  String? _selectedGovernorate;
  String? _selectedDistrict;
  DateTime? _dateOfBirth;
  final List<FamilyMember> _familyMembers = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _glowController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _glowAnimation =
        Tween<double>(begin: 10, end: 40).animate(_glowController);
  }

  @override
  void dispose() {
    _glowController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDec({required String hint, required IconData icon}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Icon(icon, color: _orange, size: 20),
        ),
        filled: true,
        fillColor: _fieldFill,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _orange, width: 1.5)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 1)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 1.5)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
      );

  Future<void> _pickDOB() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: _orange),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  Future<void> _showLocationPicker() async {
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
                    borderRadius: BorderRadius.circular(2)),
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
                          borderRadius: BorderRadius.circular(10)),
                      child:
                          const Icon(Icons.location_on, color: _orange, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Select Location',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87),
                    ),
                  ],
                ),
              ),
              Divider(color: Colors.grey[200], height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.zero,
                  children: _kLocations.entries.map((entry) {
                    final region = entry.key;
                    final cities = entry.value;
                    final regionColor = _kRegionColors[region] ?? _orange;
                    final regionIcon =
                        _kRegionIcons[region] ?? Icons.location_city;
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
                                    borderRadius: BorderRadius.circular(8)),
                                child:
                                    Icon(regionIcon, color: regionColor, size: 17),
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
                          final selected = _selectedGovernorate == region &&
                              (_selectedDistrict == city ||
                                  (_selectedDistrict == null &&
                                      _selectedGovernorate == city));
                          return InkWell(
                            onTap: () {
                              setState(() {
                                _selectedGovernorate = region;
                                _selectedDistrict = city;
                              });
                              Navigator.pop(ctx);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 14),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _orange.withValues(alpha: 0.06)
                                    : null,
                                border: Border(
                                    bottom: BorderSide(
                                        color: Colors.grey[100]!, width: 0.8)),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    selected
                                        ? Icons.location_on
                                        : Icons.location_on_outlined,
                                    color:
                                        selected ? _orange : Colors.grey[400],
                                    size: 18,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      city,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        color: selected
                                            ? Colors.grey[900]
                                            : Colors.grey[700],
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    const Icon(Icons.check_rounded,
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

  Future<void> _showAddMemberSheet() async {
    final member = await showModalBottomSheet<FamilyMember>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddMemberSheet(),
    );
    if (member != null && mounted) {
      setState(() => _familyMembers.add(member));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGovernorate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select your location.'),
        backgroundColor: Colors.red,
      ));
      return;
    }
    if (_familyMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please add at least one family member.'),
        backgroundColor: Colors.red,
      ));
      return;
    }
    setState(() => _loading = true);
    try {
      final location = _selectedDistrict != null
          ? '$_selectedGovernorate — $_selectedDistrict'
          : _selectedGovernorate!;
      await AuthService().updateFirestoreProfile(
        widget.uid,
        phone: _phoneController.text.trim(),
        location: location,
        dateOfBirth: _dateOfBirth,
        familyMembers: _familyMembers,
      );
      if (!mounted) return;
      await context.read<UserProvider>().initializeUser();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (_, __, ___) => const MainAppScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$e'),
        backgroundColor: Colors.red,
      ));
    }
  }

  String get _locationLabel {
    if (_selectedGovernorate == null) return 'Select Location';
    if (_selectedDistrict != null) return '$_selectedGovernorate — $_selectedDistrict';
    return _selectedGovernorate!;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, _) => Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFF3C00), Color(0xFFFFB300)],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 8, bottom: 32),
              child: Column(
                children: [
                  // ── Header ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        const SizedBox(height: 40),
                        Container(
                          width: 80,
                          height: 80,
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
                          child: const Icon(Icons.person_outline_rounded,
                              color: _orange, size: 40),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Complete Your Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.displayName != null
                              ? 'Welcome, ${widget.displayName}! Just a few more details.'
                              : 'Just a few more details to get you started.',
                          style:
                              const TextStyle(color: Colors.white70, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),

                  // ── Card ────────────────────────────────────────────
                  Stack(
                    alignment: Alignment.topCenter,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        top: 0,
                        child: Container(
                          width: 260,
                          height: 2,
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.65),
                                blurRadius: 55,
                                spreadRadius: 32,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 32,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Info row
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: _orange.withValues(alpha: 0.07),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.info_outline_rounded,
                                        color: _orange, size: 18),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Fill in your details so your family members can be notified in emergencies.',
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey[700]),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // ── Phone ──────────────────────────────
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                style: TextStyle(
                                    color: Colors.grey[850], fontSize: 15),
                                decoration: _fieldDec(
                                  hint: 'Phone Number',
                                  icon: Icons.phone_outlined,
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Please enter your phone number.';
                                  }
                                  if (v.trim().length < 7) {
                                    return 'Enter a valid phone number.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              // ── Location ───────────────────────────
                              GestureDetector(
                                onTap: _showLocationPicker,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 16),
                                  decoration: BoxDecoration(
                                    color: _fieldFill,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            left: 4, right: 8),
                                        child: Icon(
                                          _selectedGovernorate != null
                                              ? Icons.location_on
                                              : Icons.location_on_outlined,
                                          size: 20,
                                          color: _orange,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          _locationLabel,
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: _selectedGovernorate != null
                                                ? Colors.grey[850]
                                                : Colors.grey[400],
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: Colors.grey[400],
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              // ── Date of Birth ──────────────────────
                              GestureDetector(
                                onTap: _pickDOB,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 16),
                                  decoration: BoxDecoration(
                                    color: _fieldFill,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            left: 4, right: 8),
                                        child: Icon(
                                          _dateOfBirth != null
                                              ? Icons.cake_rounded
                                              : Icons.cake_outlined,
                                          size: 20,
                                          color: _orange,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          _dateOfBirth != null
                                              ? '${_dateOfBirth!.year}-'
                                                  '${_dateOfBirth!.month.toString().padLeft(2, '0')}-'
                                                  '${_dateOfBirth!.day.toString().padLeft(2, '0')}'
                                              : 'Date of Birth (optional)',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: _dateOfBirth != null
                                                ? Colors.grey[850]
                                                : Colors.grey[400],
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: Colors.grey[400],
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // ── Family Members ─────────────────────
                              Row(
                                children: [
                                  const Icon(Icons.people_outline_rounded,
                                      color: _orange, size: 18),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Family Members',
                                    style: TextStyle(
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
                                      color: _orange.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'required',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: _orange,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'They will be alerted when you trigger SOS',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey[500]),
                              ),
                              const SizedBox(height: 10),

                              // Member cards
                              ..._familyMembers.asMap().entries.map((entry) {
                                final i = entry.key;
                                final m = entry.value;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: _fieldFill,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _orange.withValues(alpha: 0.25),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color:
                                                _orange.withValues(alpha: 0.10),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(_relIcon(m.relationship),
                                              color: _orange, size: 18),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    m.name,
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 13,
                                                      color: Colors.grey[850],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: _orange.withValues(
                                                          alpha: 0.10),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                    ),
                                                    child: Text(
                                                      m.relationship,
                                                      style: const TextStyle(
                                                          fontSize: 10,
                                                          color: _orange,
                                                          fontWeight:
                                                              FontWeight.w600),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${m.phone}  ·  ${m.location}',
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[500]),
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
                                              () => _familyMembers.removeAt(i)),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),

                              // Add member button
                              GestureDetector(
                                onTap: _showAddMemberSheet,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  decoration: BoxDecoration(
                                    color: _fieldFill,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _orange.withValues(alpha: 0.45),
                                      width: 1.4,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(Icons.add_rounded,
                                          color: _orange, size: 20),
                                      SizedBox(width: 6),
                                      Text(
                                        'Add Family Member',
                                        style: TextStyle(
                                          color: _orange,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),

                              // ── Save button ────────────────────────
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
                                  borderRadius: BorderRadius.circular(16),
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
                                  borderRadius: BorderRadius.circular(16),
                                  child: InkWell(
                                    onTap: _loading ? null : _save,
                                    borderRadius: BorderRadius.circular(16),
                                    splashColor:
                                        Colors.white.withValues(alpha: 0.2),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 16),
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
                                            : const Text(
                                                'Complete Profile',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.4,
                                                  color: Colors.white,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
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
      ),
    );
  }
}

// ── Add member bottom sheet ────────────────────────────────────────────────

class _AddMemberSheet extends StatefulWidget {
  const _AddMemberSheet();

  @override
  State<_AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends State<_AddMemberSheet> {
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
    if (name.isEmpty ||
        phone.isEmpty ||
        _selectedGovernorate == null ||
        _selectedRelationship == null) {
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
          relationship: _selectedRelationship!),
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
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: _orange.withValues(alpha: 0.10),
                    shape: BoxShape.circle),
                child: const Icon(Icons.person_add_rounded,
                    color: _orange, size: 20),
              ),
              const SizedBox(width: 12),
              const Text('Add Family Member',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A1A))),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
              controller: _nameCtrl,
              decoration: _dec('Full Name', Icons.badge_outlined),
              textCapitalization: TextCapitalization.words),
          const SizedBox(height: 12),
          TextField(
              controller: _phoneCtrl,
              decoration: _dec('Phone Number', Icons.phone_outlined),
              keyboardType: TextInputType.phone),
          const SizedBox(height: 12),

          // Relationship
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
                color: _fieldFill, borderRadius: BorderRadius.circular(12)),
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
                          child: Row(children: [
                            Icon(r.icon, color: _orange, size: 18),
                            const SizedBox(width: 10),
                            Text(r.label,
                                style: const TextStyle(fontSize: 14)),
                          ]),
                        ))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedRelationship = v),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Governorate
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
                color: _fieldFill, borderRadius: BorderRadius.circular(12)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _selectedGovernorate,
                hint: Row(children: [
                  const Icon(Icons.location_on_outlined,
                      color: _orange, size: 20),
                  const SizedBox(width: 10),
                  Text('Governorate',
                      style: TextStyle(color: Colors.grey[500], fontSize: 14)),
                ]),
                icon: Icon(Icons.keyboard_arrow_down_rounded,
                    color: Colors.grey[400]),
                items: _kLocations.keys
                    .map((g) => DropdownMenuItem(
                        value: g,
                        child: Text(g,
                            style: const TextStyle(fontSize: 14))))
                    .toList(),
                onChanged: (v) => setState(() {
                  _selectedGovernorate = v;
                  _selectedDistrict = null;
                }),
              ),
            ),
          ),

          // District
          if (_selectedGovernorate != null &&
              (_kLocations[_selectedGovernorate]?.isNotEmpty ?? false)) ...[
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                  color: _fieldFill, borderRadius: BorderRadius.circular(12)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedDistrict,
                  hint: Row(children: [
                    const Icon(Icons.location_city_outlined,
                        color: _orange, size: 20),
                    const SizedBox(width: 10),
                    Text('District',
                        style:
                            TextStyle(color: Colors.grey[500], fontSize: 14)),
                  ]),
                  icon: Icon(Icons.keyboard_arrow_down_rounded,
                      color: Colors.grey[400]),
                  items: _kLocations[_selectedGovernorate]!
                      .map((d) => DropdownMenuItem(
                          value: d,
                          child: Text(d,
                              style: const TextStyle(fontSize: 14))))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedDistrict = v),
                ),
              ),
            ),
          ],

          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!,
                style: const TextStyle(color: Colors.red, fontSize: 13)),
          ],
          const SizedBox(height: 20),

          GestureDetector(
            onTap: _submit,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFFF6A00), Color(0xFFFF3C00)]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: _orange.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: const Center(
                child: Text('Add Member',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
