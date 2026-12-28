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
    final isOwner = _selectedRole == 'owner';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      (constraints.maxHeight - 32).clamp(0, double.infinity),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 10),
                      // GymStack Logo tinted Gold Accent
                      Image.asset(
                        'assets/images/ic_gymstack_logo.png',
                        width: 220,
                        height: 74,
                        fit: BoxFit.contain,
                        color: AppColors.warningYellow,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'CHOOSE YOUR ACCOUNT TYPE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.welcomeTextMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Account Type Segmented Switch
                      Container(
                        height: 48,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.welcomeSurfaceContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _RoleToggleButton(
                                key: const Key('role_toggle_member'),
                                icon: Icons.person_outline_rounded,
                                label: 'Gym Member',
                                isSelected: !isOwner,
                                onTap: () =>
                                    setState(() => _selectedRole = 'member'),
                              ),
                            ),
                            Expanded(
                              child: _RoleToggleButton(
                                key: const Key('role_toggle_owner'),
                                icon: Icons.badge_outlined,
                                label: 'Gym Owner',
                                isSelected: isOwner,
                                onTap: () =>
                                    setState(() => _selectedRole = 'owner'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Hero Image with Overlapping Floating Card (switches cleanly per role)
                      SizedBox(
                        height: 300,
                        width: double.infinity,
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                child: Image.asset(
                                  isOwner
                                      ? 'assets/images/welcome_owner_hero.png'
                                      : 'assets/images/welcome_member_hero.png',
                                  key: ValueKey(_selectedRole),
                                  width: double.infinity,
                                  height: 252,
                                  fit: BoxFit.cover,
                                  alignment: Alignment.topCenter,
                                ),
                              ),
                            ),
                            Positioned(
                              left: 14,
                              right: 14,
                              bottom: 4,
                              child: Material(
                                color: AppColors.welcomeSurfaceLowest,
                                elevation: 6,
                                shadowColor: const Color(0x26000000),
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: isOwner
                                              ? AppColors.warningYellow
                                              : AppColors.successGreen,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          isOwner
                                              ? Icons.trending_up_rounded
                                              : Icons.qr_code_scanner_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              isOwner
                                                  ? 'Live Gym Analytics'
                                                  : 'Your Fitness Portal',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color:
                                                    AppColors.welcomeTextMain,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              isOwner
                                                  ? 'Peak Performance • 98% Capacity'
                                                  : 'Workouts & Diets • 100% Synced',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color:
                                                    AppColors.welcomeTextMuted,
                                                fontSize: 11,
                                              ),
                                            ),
                                            Text(
                                              isOwner
                                                  ? 'Live Attendance Tracking'
                                                  : 'QR & GPS Quick Check-In',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color:
                                                    AppColors.welcomeTextMuted,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      SizedBox(
                                        width: 68,
                                        height: 32,
                                        child: CustomPaint(
                                          painter: _HeroWavePainter(
                                            color: isOwner
                                                ? AppColors.warningYellow
                                                : AppColors.successGreen,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          isOwner
                              ? 'Manage memberships, track live attendance, and scale your fitness business from one dashboard.'
                              : 'Track your daily workouts, follow personalized diet plans, and check in effortlessly at your gym.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.welcomeTextMuted,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 18),
                      // Primary Gold CTA
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _onJoinMovement,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.warningYellow,
                            foregroundColor: Colors.white,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isOwner
                                    ? 'Register Your Gym'
                                    : 'Gym Member Info',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Secondary Outlined CTA
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton(
                          onPressed: _onLogin,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surfaceWhite,
                            foregroundColor: AppColors.welcomeTextMain,
                            side: const BorderSide(
                              color: AppColors.welcomeTextMain,
                              width: 1.6,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Login to Your Account',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedRole = isOwner ? 'member' : 'owner';
                          });
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          isOwner
                              ? 'Are you a gym member? Tap here to switch'
                              : 'Are you a gym owner? Tap here to switch',
                          style: const TextStyle(
                            color: AppColors.welcomeTextMuted,
                            fontSize: 12.5,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        key: const Key('trainer_login_link'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(
                                role: 'trainer',
                                title: 'Personal Trainer Login',
                              ),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: const Icon(
                          Icons.badge_outlined,
                          size: 16,
                          color: AppColors.warningYellow,
                        ),
                        label: const Text(
                          'Trainer Login',
                          style: TextStyle(
                            color: AppColors.welcomeTextMain,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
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
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleToggleButton({
    super.key,
    required this.icon,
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
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppColors.borderLight),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              )
            : null,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(icon, size: 16, color: AppColors.welcomeTextMain),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? AppColors.welcomeTextMain
                    : AppColors.welcomeTextMuted,
                fontSize: 13.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroWavePainter extends CustomPainter {
  final Color color;

  const _HeroWavePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[
      Offset(0, size.height * 0.78),
      Offset(size.width * 0.25, size.height * 0.84),
      Offset(size.width * 0.45, size.height * 0.42),
      Offset(size.width * 0.65, size.height * 0.52),
      Offset(size.width * 0.85, size.height * 0.14),
      Offset(size.width, size.height * 0.22),
    ];

    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final mid = Offset(
        (pts[i].dx + pts[i + 1].dx) / 2,
        (pts[i].dy + pts[i + 1].dy) / 2,
      );
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withOpacity(0.24),
          color.withOpacity(0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _HeroWavePainter oldDelegate) =>
      oldDelegate.color != color;
}
