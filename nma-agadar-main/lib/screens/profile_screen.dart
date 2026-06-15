import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../providers/user_provider.dart';
import '../services/language_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageService>(
      builder: (context, lang, _) {
        return Scaffold(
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
                                builder: (context) =>
                                    const LoginScreen()),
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
                    // Profile Header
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
                          bottom: Radius.circular(
                              AppTheme.borderRadiusMedium),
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
                              color: Colors.white
                                  .withValues(alpha: 0.3),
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

                    // Account Information
                    Padding(
                      padding: const EdgeInsets.all(AppTheme.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr('account_information'),
                            style: AppTextStyles.headline3,
                          ),
                          const SizedBox(height: AppTheme.md),
                          _buildInfoCard(
                            icon: Icons.email,
                            label: lang.tr('email'),
                            value: user.email,
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _buildInfoCard(
                            icon: Icons.phone,
                            label: lang.tr('phone'),
                            value: user.phone ??
                                lang.tr('not_provided'),
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _buildInfoCard(
                            icon: Icons.location_on,
                            label: lang.tr('location'),
                            value: user.location ??
                                lang.tr('not_provided'),
                          ),
                          const SizedBox(height: AppTheme.sm),
                          _buildInfoCard(
                            icon: Icons.calendar_today,
                            label: lang.tr('member_since'),
                            value:
                                '${user.createdAt.year}-${user.createdAt.month}-${user.createdAt.day}',
                          ),
                          const SizedBox(height: AppTheme.lg),

                          // Preferences
                          Text(
                            lang.tr('preferences'),
                            style: AppTextStyles.headline3,
                          ),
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
                            (value) =>
                                userProvider.updateUserProfile(
                              enableLocationTracking: value,
                            ),
                          ),
                          const SizedBox(height: AppTheme.lg),

                          // Alert Categories
                          Text(
                            lang.tr('alert_categories'),
                            style: AppTextStyles.headline3,
                          ),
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
                              final isSubscribed = user
                                  .subscribedCategories
                                  .contains(key);
                              return GestureDetector(
                                onTap: () {
                                  final categories =
                                      List<String>.from(
                                          user.subscribedCategories);
                                  if (isSubscribed) {
                                    categories.remove(key);
                                  } else {
                                    categories.add(key);
                                  }
                                  userProvider
                                      .updateSubscribedCategories(
                                          categories);
                                },
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(
                                    horizontal: AppTheme.md,
                                    vertical: AppTheme.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSubscribed
                                        ? AppTheme.primaryColor
                                        : Colors.transparent,
                                    borderRadius:
                                        BorderRadius.circular(
                                      AppTheme.borderRadiusSmall,
                                    ),
                                    border: Border.all(
                                      color: AppTheme.primaryColor,
                                    ),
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

                          // Language
                          Text(lang.tr('language'),
                              style: AppTextStyles.headline3),
                          const SizedBox(height: AppTheme.md),
                          Row(
                            children: [
                              Expanded(
                                child: _LanguageButton(
                                  label: lang.tr('english'),
                                  isSelected: lang.isEnglish,
                                  onTap: () => lang.setLanguage(
                                      AppLanguage.english),
                                ),
                              ),
                              const SizedBox(width: AppTheme.sm),
                              Expanded(
                                child: _LanguageButton(
                                  label: lang.tr('kurdish'),
                                  isSelected: lang.isKurdish,
                                  onTap: () => lang.setLanguage(
                                      AppLanguage.kurdish),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.lg),

                          // Sign Out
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

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius:
            BorderRadius.circular(AppTheme.borderRadiusMedium),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primaryColor),
          const SizedBox(width: AppTheme.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              const SizedBox(height: 4),
              Text(value, style: AppTextStyles.body1),
            ],
          ),
        ],
      ),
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
        borderRadius:
            BorderRadius.circular(AppTheme.borderRadiusMedium),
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
