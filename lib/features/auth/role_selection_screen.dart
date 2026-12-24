import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import 'login_screen.dart';

/// Exact Flutter replica of `RoleSelectionActivity.kt` & `activity_role_selection.xml`.
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  void _navigateToLogin(BuildContext context, String role, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoginScreen(role: role, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (Navigator.of(context).canPop())
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: AppColors.textMain,
                    ),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
              const SizedBox(height: 16),
              Image.asset(
                'assets/images/ic_gymstack_logo.png',
                width: 170,
                height: 48,
                fit: BoxFit.contain,
                color: AppColors.warningYellow,
              ),
              const SizedBox(height: 32),
              const Text(
                'Welcome to GymStack',
                style: TextStyle(
                  color: AppColors.textMain,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please select your account role to continue',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 32),
              _RoleCard(
                icon: Icons.admin_panel_settings,
                title: 'Gym Owner / Admin',
                description: 'Manage members, staff, payments, and analytics',
                onTap: () => _navigateToLogin(
                  context,
                  'owner',
                  'Gym Owner / Admin Login',
                ),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                icon: Icons.badge,
                title: 'Staff / Trainer',
                description: 'Track attendance, assign diets, and manage workouts',
                onTap: () => _navigateToLogin(
                  context,
                  'staff',
                  'Staff / Trainer Login',
                ),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                icon: Icons.fitness_center,
                title: 'Gym Member',
                description: 'View membership, check-in, workouts, and store',
                onTap: () => _navigateToLogin(
                  context,
                  'member',
                  'Gym Member Login',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.accentBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primaryBlue, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textMain,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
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
