import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../models/user_model.dart';
import '../providers/user_provider.dart';
import '../services/language_service.dart';
import 'login_screen.dart';

const _orange = Color(0xFFFF3C00);
const _fieldFill = Color(0xFFF5F5F7);

IconData _relationshipIcon(String rel) {
  switch (rel) {
    case 'Dad':
      return Icons.man_rounded;
    case 'Mom':
      return Icons.woman_rounded;
    case 'Brother':
      return Icons.boy_rounded;
    case 'Sister':
      return Icons.girl_rounded;
    case 'Son':
    case 'Daughter':
      return Icons.child_care_rounded;
    case 'Spouse':
      return Icons.favorite_rounded;
    default:
      return Icons.people_alt_rounded;
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF7F7F9),
          appBar: AppBar(
            title: Text(lang.tr('profile')),
            elevation: 0,
          ),
          body: Consumer<UserProvider>(
            builder: (context, userProvider, child) {
              final user = userProvider.currentUser;

              if (user == null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person_outline,
                          size: 64, color: AppTheme.textLight),
                      const SizedBox(height: AppTheme.md),
                      Text(
                        lang.tr('no_user_logged_in'),
                        style: AppTextStyles.headline3,
                      ),
                      const SizedBox(height: AppTheme.md),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                                builder: (context) => const LoginScreen()),
                          );
                        },
                        child: Text(lang.tr('sign_in')),
                      ),
                    ],
                  ),
                );
              }

              return SingleChildScrollView(
                child: Column(
                  children: [
                    // ── Profile Header ───────────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppTheme.lg),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primaryColor,
                            AppTheme.accentColor,
                          ],
                        ),
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(AppTheme.borderRadiusMedium),
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(
                                color: AppTheme.accentColor,
                                width: 3,
                              ),
                            ),
                            child: user.photoUrl != null
                                ? ClipOval(
                                    child: Image.network(
                                      user.photoUrl!,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : Icon(
                                    user.isAdmin
                                        ? Icons.admin_panel_settings
                                        : Icons.person,
                                    size: 50,
                                    color: AppTheme.primaryColor,
                                  ),
                          ),
                          const SizedBox(height: AppTheme.md),
                          Text(
                            user.displayName ?? 'User',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.md,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(
                                  AppTheme.borderRadiusSmall),
                            ),
                            child: Text(
                              user.isAdmin
                                  ? lang.tr('administrator')
                                  : lang.tr('regular_user'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(AppTheme.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Account Information ──────────────────────────
                          _sectionHeader(lang.tr('account_information')),
                          const SizedBox(height: AppTheme.md),
                          _InfoCard(
                            icon: Icons.person_outline_rounded,
                            label: lang.tr('full_name'),
                            value: user.displayName ?? lang.tr('not_provided'),
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _InfoCard(
                            icon: Icons.email_outlined,
                            label: lang.tr('email'),
                            value: user.email,
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _InfoCard(
                            icon: Icons.phone_outlined,
                            label: lang.tr('phone'),
                            value: user.phone ?? lang.tr('not_provided'),
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _InfoCard(
                            icon: Icons.location_on_outlined,
                            label: lang.tr('location'),
                            value: user.location ?? lang.tr('not_provided'),
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _InfoCard(
                            icon: Icons.cake_outlined,
                            label: lang.tr('date_of_birth'),
                            value: user.dateOfBirth != null
                                ? '${user.dateOfBirth!.year}-'
                                    '${user.dateOfBirth!.month.toString().padLeft(2, '0')}-'
                                    '${user.dateOfBirth!.day.toString().padLeft(2, '0')}'
                                : lang.tr('not_provided'),
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _InfoCard(
                            icon: Icons.calendar_today_outlined,
                            label: lang.tr('member_since'),
                            value:
                                '${user.createdAt.year}-${user.createdAt.month.toString().padLeft(2, '0')}-${user.createdAt.day.toString().padLeft(2, '0')}',
                          ),
                          const SizedBox(height: AppTheme.lg),

                          // ── Family Members ───────────────────────────────
                          _sectionHeader(lang.tr('family_members_section')),
                          const SizedBox(height: AppTheme.md),
                          if (user.familyMembers.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: _fieldFill,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: Colors.grey.shade200, width: 1),
                              ),
                              child: Column(
                                children: [
                                  Icon(Icons.people_outline_rounded,
                                      size: 36,
                                      color: Colors.grey.shade400),
                                  const SizedBox(height: 8),
                                  Text(
                                    lang.tr('no_family_members'),
                                    style: TextStyle(
                                        color: Colors.grey.shade500,
                                        fontSize: 13),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...user.familyMembers.map(
                              (m) => Padding(
                                padding:
                                    const EdgeInsets.only(bottom: AppTheme.sm),
                                child: _FamilyMemberCard(member: m),
                              ),
                            ),
                          const SizedBox(height: AppTheme.lg),

                          // ── Preferences ──────────────────────────────────
                          _sectionHeader(lang.tr('preferences')),
                          const SizedBox(height: AppTheme.md),
                          _buildToggleOption(
                            lang.tr('receive_notifications'),
                            user.receiveNotifications,
                            (value) => userProvider
                                .updateNotificationPreferences(value),
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _buildToggleOption(
                            lang.tr('enable_location'),
                            user.enableLocationTracking,
                            (value) => userProvider.updateUserProfile(
                              enableLocationTracking: value,
                            ),
                          ),
                          const SizedBox(height: AppTheme.lg),

                          // ── Alert Categories ─────────────────────────────
                          _sectionHeader(lang.tr('alert_categories')),
                          const SizedBox(height: AppTheme.md),
                          Wrap(
                            spacing: AppTheme.sm,
                            runSpacing: AppTheme.sm,
                            children: [
                              'earthquake',
                              'flood',
                              'fire',
                              'weather',
                              'accident',
                            ].map((key) {
                              final isSubscribed =
                                  user.subscribedCategories.contains(key);
                              return GestureDetector(
                                onTap: () {
                                  final categories = List<String>.from(
                                      user.subscribedCategories);
                                  if (isSubscribed) {
                                    categories.remove(key);
                                  } else {
                                    categories.add(key);
                                  }
                                  userProvider
                                      .updateSubscribedCategories(categories);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppTheme.md,
                                    vertical: AppTheme.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSubscribed
                                        ? AppTheme.primaryColor
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.borderRadiusSmall),
                                    border: Border.all(
                                        color: AppTheme.primaryColor),
                                  ),
                                  child: Text(
                                    lang.tr(key),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isSubscribed
                                          ? Colors.white
                                          : AppTheme.primaryColor,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: AppTheme.lg),

                          // ── Language ─────────────────────────────────────
                          _sectionHeader(lang.tr('language')),
                          const SizedBox(height: AppTheme.md),
                          Row(
                            children: [
                              Expanded(
                                child: _LanguageButton(
                                  label: lang.tr('english'),
                                  isSelected: lang.isEnglish,
                                  onTap: () =>
                                      lang.setLanguage(AppLanguage.english),
                                ),
                              ),
                              const SizedBox(width: AppTheme.sm),
                              Expanded(
                                child: _LanguageButton(
                                  label: lang.tr('kurdish'),
                                  isSelected: lang.isKurdish,
                                  onTap: () =>
                                      lang.setLanguage(AppLanguage.kurdish),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.lg),

                          // ── Sign Out ──────────────────────────────────────
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.errorColor,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _showSignOutDialog(
                                  context, userProvider, lang),
                              icon: const Icon(Icons.logout),
                              label: Text(lang.tr('sign_out')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _sectionHeader(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _orange,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A1A1A),
          ),
        ),
      ],
    );
  }

  Widget _buildToggleOption(
    String label,
    bool value,
    Function(bool) onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.md,
        vertical: AppTheme.sm,
      ),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.body1),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog(
    BuildContext context,
    UserProvider userProvider,
    LanguageService lang,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.tr('sign_out')),
        content: Text(lang.tr('sign_out_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              userProvider.logout();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                    builder: (context) => const LoginScreen()),
              );
            },
            child: Text(lang.tr('sign_out')),
          ),
        ],
      ),
    );
  }
}

// ── Info card row ──────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _fieldFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _orange, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Family member card ─────────────────────────────────────────────────────

class _FamilyMemberCard extends StatelessWidget {
  const _FamilyMemberCard({required this.member});
  final FamilyMember member;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _fieldFill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _orange.withValues(alpha: 0.20),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _relationshipIcon(member.relationship),
              color: _orange,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      member.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: _orange.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        member.relationship,
                        style: const TextStyle(
                          fontSize: 11,
                          color: _orange,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.phone_outlined,
                        size: 12, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(
                      member.phone,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.location_on_outlined,
                        size: 12, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        member.location,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Language toggle button ─────────────────────────────────────────────────

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : Colors.transparent,
          borderRadius:
              BorderRadius.circular(AppTheme.borderRadiusMedium),
          border: Border.all(color: AppTheme.primaryColor),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppTheme.primaryColor,
            ),
          ),
        ),
      ),
    );
  }
}
