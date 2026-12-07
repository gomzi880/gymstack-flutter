import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Exact Flutter replica of `WelcomeActivity.kt` & `activity_welcome.xml`.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String _selectedRole = 'owner'; // Default selected vantage point

  void _onJoinMovement() {
    if (_selectedRole == 'owner') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const RegisterScreen()),
      );
    } else {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Gym Member Account'),
          content: const Text(
            'Gym Member profiles are registered directly by Gym Owners.\n\n'
            'Please request your Gym Owner or Coach to register you first, and then login.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  void _onLogin() {
    final title = _selectedRole == 'owner'
        ? 'Gym Owner / Admin Login'
        : 'Gym Member Login';
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoginScreen(role: _selectedRole, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.welcomeBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 24),
                      // GymStack Logo tinted Gold Accent
                      Image.asset(
                        'assets/images/ic_gymstack_logo.png',
                        width: 240,
                        height: 80,
                        fit: BoxFit.contain,
                        color: AppColors.warningYellow,
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'CHOOSE YOUR VANTAGE POINT',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.welcomeTextMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.55,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Role Vantage Segmented Switch
                      Container(
                        height: 52,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.welcomeSurfaceContainer,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _RoleToggleButton(
                                label: 'Gym Member',
                                isSelected: _selectedRole == 'member',
                                onTap: () => setState(() => _selectedRole = 'member'),
                              ),
                            ),
                            Expanded(
                              child: _RoleToggleButton(
                                label: 'Gym Owner',
                                isSelected: _selectedRole == 'owner',
                                onTap: () => setState(() => _selectedRole = 'owner'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      // Hero Image with Overlapping Floating Analytics Card
                      SizedBox(
                        height: 320,
                        width: double.infinity,
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.asset(
                                'assets/images/welcome_hero.png',
                                width: double.infinity,
                                height: 260,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 8,
                              child: Material(
                                color: AppColors.welcomeSurfaceLowest,
                                elevation: 6,
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: const BoxDecoration(
                                          color: AppColors.welcomePrimaryContainer,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.show_chart,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Peak Performance',
                                              style: TextStyle(
                                                color: AppColors.welcomeTextMain,
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            Text(
                                              'Live Analytics Tracking',
                                              style: TextStyle(
                                                color: AppColors.welcomeTextMuted,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '98%',
                                            style: TextStyle(
                                              color: AppColors.welcomePrimary,
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            'Intensity',
                                            style: TextStyle(
                                              color: AppColors.welcomeTextMuted,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      // Action Buttons
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _onJoinMovement,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.welcomePrimaryContainer,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Register Your Gym',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton(
                          onPressed: _onLogin,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.welcomeTextMain,
                            side: const BorderSide(
                              color: AppColors.welcomeTextMain,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RoleToggleButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleToggleButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: double.infinity,
        alignment: Alignment.center,
        decoration: isSelected
            ? BoxDecoration(
                color: AppColors.welcomeSurfaceLowest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderLight),
              )
            : null,
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? AppColors.welcomeTextMain
                : AppColors.welcomeTextMuted,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
