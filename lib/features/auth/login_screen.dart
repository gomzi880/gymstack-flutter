import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../shell/main_shell_screen.dart';
import 'register_screen.dart';

/// Exact Flutter replica of `LoginActivity.kt` & `activity_login.xml`.
class LoginScreen extends StatefulWidget {
  final String role;
  final String title;

  const LoginScreen({
    super.key,
    this.role = 'owner',
    this.title = 'Login to GymStack',
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _identifierError;
  String? _passwordError;
  bool _obscurePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _performLogin() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text.trim();

    setState(() {
      _identifierError = identifier.isEmpty ? 'Field cannot be empty' : null;
      _passwordError = password.isEmpty ? 'Password cannot be empty' : null;
    });

    if (identifier.isEmpty || password.isEmpty) return;

    setState(() => _loading = true);

    try {
      if (widget.role == 'member') {
        final res = await ApiService.instance.memberLogin(identifier, password);
        if (!mounted) return;
        setState(() => _loading = false);

        if (res.success && res.member != null) {
          final resolvedGymName = (res.gym?.name.trim().isNotEmpty ?? false)
              ? res.gym!.name.trim()
              : ((res.member!.gymName?.trim().isNotEmpty ?? false)
                  ? res.member!.gymName!.trim()
                  : 'GymStack');
          final resolvedGymLogo = (res.gym?.logo?.trim().isNotEmpty ?? false)
              ? res.gym!.logo!.trim()
              : res.member!.gymLogo;
          final session = UserSession(
            authToken: null,
            userName: res.member!.name.isNotEmpty ? res.member!.name : 'Member',
            userRole: 'member',
            gymName: resolvedGymName,
            memberId: res.member!.id,
            loginIdentifier: identifier,
            gymLogoUrl: resolvedGymLogo,
          );
          await SessionService.instance.saveSession(session);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Login Successful!')),
          );
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => MainShellScreen(session: session)),
            (_) => false,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                res.message ?? 'Invalid credentials. Please try again.',
              ),
            ),
          );
        }
      } else if (widget.role == 'trainer') {
        final res = await ApiService.instance.trainerLogin(identifier, password);
        if (!mounted) return;
        setState(() => _loading = false);

        if (res.accessToken != null &&
            res.accessToken!.isNotEmpty &&
            res.trainer != null) {
          final trn = res.trainer!;
          final session = UserSession(
            authToken: res.accessToken,
            userName: trn.name,
            userRole: 'trainer',
            gymName: res.gym?.name ?? 'GymStack',
            memberId: 0,
            trainerId: trn.id,
            trainerCode: trn.trainerCode,
            shiftName: trn.shiftName,
            shiftTiming: trn.shiftTiming,
            loginIdentifier: identifier,
            gymLogoUrl: res.gym?.logo,
          );
          await SessionService.instance.saveSession(session);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Trainer Login Successful!')),
          );
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => MainShellScreen(session: session)),
            (_) => false,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                res.message ?? 'Invalid trainer credentials.',
              ),
            ),
          );
        }
      } else {
        final res = await ApiService.instance.login(identifier, password);
        if (!mounted) return;
        setState(() => _loading = false);

        if (res.accessToken != null && res.accessToken!.isNotEmpty) {
          final session = UserSession(
            authToken: res.accessToken,
            userName: res.user?.name ?? 'User',
            userRole: res.role ?? widget.role,
            gymName: res.gym?.name ?? 'Gym Name',
            memberId: 0,
            loginIdentifier: identifier,
            gymLogoUrl: res.gym?.logo,
          );
          await SessionService.instance.saveSession(session);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Login Successful!')),
          );
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => MainShellScreen(session: session)),
            (_) => false,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid credentials. Please try again.'),
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMember = widget.role == 'member';
    final isTrainer = widget.role == 'trainer';
    final bgAsset = isMember
        ? 'assets/images/welcome_member_hero.png'
        : 'assets/images/welcome_owner_hero.png';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Role-perspective background photography (Member vs Gym Owner)
          Image.asset(
            bgAsset,
            key: ValueKey('login_bg_${widget.role}'),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          // Soft translucent gradient so header & form card remain crisp and legible
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xBFF6F8FC),
                  Color(0xE8F6F8FC),
                  Color(0xFAF6F8FC),
                ],
                stops: [0.0, 0.42, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Material(
                        color: const Color(0xE6FFFFFF),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppColors.borderLight),
                        ),
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(12),
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              size: 22,
                              color: AppColors.textMain,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isMember
                              ? AppColors.successSoftBg
                              : const Color(0xFFFCF6EC),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isMember
                                ? AppColors.successSoftBorder
                                : const Color(0xFFFDE68A),
                          ),
                        ),
                        child: Text(
                          isMember ? 'MEMBER PORTAL' : 'GYM OWNER PORTAL',
                          style: TextStyle(
                            color: isMember
                                ? AppColors.successGreen
                                : AppColors.warningYellow,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Enter your credentials to continue',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xF5FFFFFF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderLight),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                child: Column(
                  children: [
                    TextField(
                      controller: _identifierController,
                      keyboardType: isMember
                          ? TextInputType.text
                          : TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: isMember
                            ? 'Member ID or Phone'
                            : (isTrainer
                                ? 'Mobile, Email, or Trainer Code'
                                : 'Email or Phone Number'),
                        errorText: _identifierError,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: isMember ? 'Password / DOB (YYYYMMDD)' : 'Password',
                        helperText: isMember
                            ? 'Enter your DOB (YYYYMMDD) or your updated password'
                            : null,
                        errorText: _passwordError,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () {
                            setState(() => _obscurePassword = !_obscurePassword);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _performLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (_loading) ...[
                      const SizedBox(height: 16),
                      const CircularProgressIndicator(color: AppColors.primaryBlue),
                    ],
                  ],
                ),
              ),
              if (!isMember && !isTrainer) ...[
                const SizedBox(height: 24),
                Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RegisterScreen()),
                      );
                    },
                    child: const Text(
                      "Don't have a gym account? Register here",
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
        ],
      ),
    );
  }
}
