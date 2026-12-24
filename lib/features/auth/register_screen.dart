import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/indian_locations.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../core/utils/password_strength.dart';
import '../../data/models/models.dart';
import '../shell/main_shell_screen.dart';

/// Register Gym Owner screen with working Indian State/City selector,
/// Email Verification OTP gate, Google Gmail registration + required password setup,
/// live Password Strength meter, and Confirm Password validation.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _gymNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _phoneController = TextEditingController();
  final _customCityController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  List<String> _states = IndianLocations.states;
  List<String> _cities = [];
  String? _selectedState;
  String? _selectedCity;
  bool _loadingCities = false;

  bool _isGmailMode = false;
  bool _otpSending = false;
  bool _otpVerifying = false;
  bool _otpSent = false;
  bool _emailVerified = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadStates();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _gymNameController.dispose();
    _ownerNameController.dispose();
    _emailController.dispose();
    _otpController.dispose();
    _phoneController.dispose();
    _customCityController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _loadStates() async {
    try {
      final list = await ApiService.instance.getStates();
      if (!mounted) return;
      final apiNames = list
          .map((e) => e.name.trim())
          .where((s) => s.isNotEmpty)
          .toSet()
          .toList();
      if (apiNames.isNotEmpty) {
        setState(() => _states = apiNames);
      }
    } catch (_) {
      // Keep IndianLocations.states fallback cleanly
    }
  }

  Future<void> _loadCities(String state) async {
    setState(() {
      _loadingCities = true;
      _selectedCity = null;
      _cities = [];
    });

    List<String> resolved = [];
    try {
      final list = await ApiService.instance.getCities(state);
      resolved = list
          .map((e) => e.name.trim())
          .where((c) => c.isNotEmpty)
          .toSet()
          .toList();
    } catch (_) {
      // Fallback below handles live server HTTP 500 or offline gracefully
    }

    if (resolved.isEmpty) {
      resolved = IndianLocations.citiesFor(state);
    }
    if (!resolved.contains(IndianLocations.otherCityOption)) {
      resolved.add(IndianLocations.otherCityOption);
    }

    if (!mounted) return;
    setState(() {
      _cities = resolved;
      _loadingCities = false;
    });
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  }

  bool _isGmailAddress(String email) {
    final lower = email.toLowerCase();
    return lower.endsWith('@gmail.com') || lower.endsWith('@googlemail.com');
  }

  void _showSnack(String msg, {Color? bg}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: bg,
      ),
    );
  }

  Future<void> _sendEmailVerificationCode() async {
    final email = _emailController.text.trim();
    final ownerName = _ownerNameController.text.trim();
    final phone = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (!_isValidEmail(email)) {
      _showSnack('Please enter a valid email address first.');
      return;
    }
    if (_isGmailMode && !_isGmailAddress(email)) {
      _showSnack('Please enter a valid @gmail.com email address.');
      return;
    }

    setState(() => _otpSending = true);
    try {
      if (!_isGmailMode) {
        try {
          final check = await ApiService.instance.checkEmail(email);
          if (check['exists'] == true) {
            if (!mounted) return;
            setState(() => _otpSending = false);
            _showSnack(
              'This email is already registered. Please sign in instead.',
              bg: AppColors.errorRed,
            );
            return;
          }
        } catch (_) {
          // Proceed if check-email transient error
        }
      }

      final res = await ApiService.instance.sendRegistrationOtp(
        email: email,
        name: ownerName.isNotEmpty ? ownerName : 'Gym Owner',
        phone: phone,
      );
      if (!mounted) return;
      setState(() {
        _otpSending = false;
        if (res.success) {
          _otpSent = true;
          _emailVerified = false;
        }
      });

      if (res.success) {
        _startResendCooldown();
        _showSnack(
          res.message ?? 'Verification code sent to $email!',
          bg: AppColors.successGreen,
        );
      } else {
        _showSnack(
          res.message ?? 'Could not send verification code.',
          bg: AppColors.errorRed,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _otpSending = false);
      _showSnack(ApiService.extractError(e), bg: AppColors.errorRed);
    }
  }

  Future<void> _verifyEmailCode() async {
    final email = _emailController.text.trim();
    final otp = _otpController.text.trim();

    if (!_isValidEmail(email)) {
      _showSnack('Please enter a valid email address.');
      return;
    }
    if (otp.length != 6 || int.tryParse(otp) == null) {
      _showSnack('Please enter the 6-digit verification code from your email.');
      return;
    }

    setState(() => _otpVerifying = true);
    try {
      final res = await ApiService.instance.verifyEmailOtp(
        email: email,
        otp: otp,
      );
      if (!mounted) return;
      setState(() {
        _otpVerifying = false;
        _emailVerified = res.success;
      });
      if (res.success) {
        _showSnack(
          res.message ?? 'Email address verified successfully!',
          bg: AppColors.successGreen,
        );
      } else {
        _showSnack(
          res.message ?? 'Invalid or expired verification code.',
          bg: AppColors.errorRed,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _otpVerifying = false);
      _showSnack(ApiService.extractError(e), bg: AppColors.errorRed);
    }
  }

  Future<void> _performRegistration() async {
    final gymName = _gymNameController.text.trim();
    final ownerName = _ownerNameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final state = _selectedState ?? '';
    final pickedCity = _selectedCity ?? '';
    final resolvedCity = pickedCity == IndianLocations.otherCityOption
        ? _customCityController.text.trim()
        : pickedCity;
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;
    final otp = _otpController.text.trim();

    if (gymName.isEmpty || ownerName.isEmpty || email.isEmpty) {
      _showSnack('Please fill in Gym Name, Owner Name, and Email.');
      return;
    }
    if (!_isValidEmail(email)) {
      _showSnack('Please enter a valid email address.');
      return;
    }
    if (_isGmailMode && !_isGmailAddress(email)) {
      _showSnack('Please use a valid @gmail.com address for Gmail sign-up.');
      return;
    }
    if (phone.length < 10 || phone.length > 15) {
      _showSnack('Please enter a valid 10 to 15 digit phone number.');
      return;
    }
    if (state.isEmpty || resolvedCity.isEmpty) {
      _showSnack('Please select both State and City.');
      return;
    }
    if (!_emailVerified) {
      _showSnack(
        'Please verify your email address with the 6-digit code before registering.',
        bg: AppColors.errorRed,
      );
      return;
    }
    if (password.length < 6) {
      _showSnack('Password must be at least 6 characters.');
      return;
    }
    if (password != confirmPassword) {
      _showSnack('Password and Confirm Password must match.');
      return;
    }

    setState(() => _loading = true);
    final payload = <String, String>{
      'email': email,
      'otp': otp,
      'name': ownerName,
      'password': password,
      'gym_name': gymName,
      'gym_phone': phone,
      'gym_address': '$resolvedCity, $state',
      'state': state,
      'city': resolvedCity,
    };

    try {
      LoginResponse res;
      try {
        res = await ApiService.instance.verifyOtpAndRegister(payload);
      } catch (primaryError) {
        final msg = ApiService.extractError(primaryError).toLowerCase();
        if (_isGmailMode && msg.contains('already registered')) {
          res = await ApiService.instance.completeGoogleSetup(payload);
        } else {
          rethrow;
        }
      }

      if (!mounted) return;
      setState(() => _loading = false);

      if (res.accessToken != null && res.accessToken!.isNotEmpty) {
        final session = UserSession(
          authToken: res.accessToken,
          userName: res.user?.name ?? ownerName,
          userRole: 'owner',
          gymName: res.gym?.name ?? gymName,
          memberId: 0,
          loginIdentifier: email,
          gymLogoUrl: res.gym?.logo,
        );
        await SessionService.instance.saveSession(session);
        if (!mounted) return;
        _showSnack(
          _isGmailMode
              ? 'Gmail verified, password set, and Gym registered!'
              : 'Email verified and Gym registered successfully!',
          bg: AppColors.successGreen,
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => MainShellScreen(session: session)),
          (_) => false,
        );
      } else {
        _showSnack(
          'Registration could not be completed. Please try again.',
          bg: AppColors.errorRed,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showSnack(ApiService.extractError(e), bg: AppColors.errorRed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = evaluatePasswordStrength(_passwordController.text);
    final pwd = _passwordController.text;
    final confirmPwd = _confirmPasswordController.text;
    final passwordsMatch =
        pwd.isNotEmpty && confirmPwd.isNotEmpty && pwd == confirmPwd;
    final showMismatch = confirmPwd.isNotEmpty && pwd != confirmPwd;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(16),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    size: 28,
                    color: AppColors.textMain,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Register Your Gym',
                style: TextStyle(
                  color: AppColors.textMain,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Verify your email & set a strong owner password to get started',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 18),

              // Register by Google Gmail ID Toggle Card
              Material(
                color: _isGmailMode
                    ? AppColors.successSoftBg
                    : AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  key: const Key('gmail_register_btn'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    setState(() {
                      _isGmailMode = !_isGmailMode;
                      _emailVerified = false;
                      _otpSent = false;
                    });
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isGmailMode
                            ? AppColors.successSoftBorder
                            : AppColors.borderLight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: const Text(
                            'G',
                            style: TextStyle(
                              color: Color(0xFFDB4437),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isGmailMode
                                    ? 'Google Gmail Mode Active'
                                    : 'Register with Google Gmail ID',
                                style: TextStyle(
                                  color: _isGmailMode
                                      ? AppColors.successGreen
                                      : AppColors.textMain,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                _isGmailMode
                                    ? 'Verify your @gmail.com code & set your own password below'
                                    : 'Fast sign-up using your Gmail ID + mandatory password setup',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          _isGmailMode
                              ? Icons.check_circle_rounded
                              : Icons.arrow_forward_ios_rounded,
                          size: _isGmailMode ? 20 : 14,
                          color: _isGmailMode
                              ? AppColors.successGreen
                              : AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _gymNameController,
                      decoration: const InputDecoration(labelText: 'Gym Name'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _ownerNameController,
                      decoration:
                          const InputDecoration(labelText: 'Owner Full Name'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(15),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Phone Number (10-15 digits)',
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Email Address + Send Code Gate
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            onChanged: (_) {
                              if (_emailVerified || _otpSent) {
                                setState(() {
                                  _emailVerified = false;
                                  _otpSent = false;
                                  _otpController.clear();
                                });
                              }
                            },
                            decoration: InputDecoration(
                              labelText: _isGmailMode
                                  ? 'Google Gmail Address (@gmail.com)'
                                  : 'Email Address',
                              suffixIcon: _emailVerified
                                  ? const Icon(
                                      Icons.verified_rounded,
                                      color: AppColors.successGreen,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            key: const Key('send_email_otp_btn'),
                            onPressed: (_otpSending || _resendSeconds > 0)
                                ? null
                                : _sendEmailVerificationCode,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: _otpSending
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _resendSeconds > 0
                                        ? '${_resendSeconds}s'
                                        : (_otpSent
                                            ? 'Resend'
                                            : 'Send Code'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),

                    if (_otpSent && !_emailVerified) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const Key('email_otp_input'),
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              decoration: const InputDecoration(
                                labelText: '6-Digit Email Code',
                                hintText: '123456',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              key: const Key('verify_email_otp_btn'),
                              onPressed:
                                  _otpVerifying ? null : _verifyEmailCode,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.successGreen,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: _otpVerifying
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Verify',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    if (_emailVerified) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successSoftBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.successSoftBorder,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 16,
                              color: AppColors.successGreen,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Email Verified — ready to complete registration',
                              style: TextStyle(
                                color: AppColors.successGreen,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    // State Dropdown
                    DropdownButtonFormField<String>(
                      key: const Key('register_state_dropdown'),
                      value: _states.contains(_selectedState)
                          ? _selectedState
                          : null,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Select State'),
                      items: _states
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                      onChanged: (val) {
                        setState(() => _selectedState = val);
                        if (val != null) _loadCities(val);
                      },
                    ),
                    const SizedBox(height: 12),

                    // City Dropdown (works offline & after API error)
                    DropdownButtonFormField<String>(
                      key: const Key('register_city_dropdown'),
                      value: _cities.contains(_selectedCity)
                          ? _selectedCity
                          : null,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: _selectedState == null
                            ? 'Select State first'
                            : (_loadingCities
                                ? 'Loading Cities...'
                                : 'Select City'),
                      ),
                      items: _cities
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: _cities.isEmpty
                          ? null
                          : (val) => setState(() => _selectedCity = val),
                    ),

                    if (_selectedCity == IndianLocations.otherCityOption) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _customCityController,
                        decoration: const InputDecoration(
                          labelText: 'Enter City Name',
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),
                    if (_isGmailMode)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCF6EC),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFFFDE68A),
                            ),
                          ),
                          child: const Text(
                            'Gmail Sign-Up Security: Set & update a password below for your Gym Owner account.',
                            style: TextStyle(
                              color: Color(0xFF92400E),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),

                    TextField(
                      key: const Key('register_password_input'),
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                        ),
                      ),
                    ),

                    // Live Password Strength Indicator
                    if (pwd.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: strength.progress,
                                minHeight: 6,
                                backgroundColor: const Color(0xFFE2E8F0),
                                valueColor:
                                    AlwaysStoppedAnimation(strength.color),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            strength.label,
                            style: TextStyle(
                              color: strength.color,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Use 8+ chars with uppercase, lowercase, number & symbol',
                        style: TextStyle(
                          color: strength.score >= 3
                              ? AppColors.successGreen
                              : AppColors.textMuted,
                          fontSize: 10.5,
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('register_confirm_password_input'),
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        errorText:
                            showMismatch ? 'Passwords do not match' : null,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () {
                            setState(
                              () => _obscureConfirmPassword =
                                  !_obscureConfirmPassword,
                            );
                          },
                        ),
                      ),
                    ),
                    if (passwordsMatch) ...[
                      const SizedBox(height: 5),
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 14,
                            color: AppColors.successGreen,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Passwords match',
                            style: TextStyle(
                              color: AppColors.successGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        key: const Key('register_submit_btn'),
                        onPressed: _loading ? null : _performRegistration,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _emailVerified
                              ? AppColors.primaryBlue
                              : AppColors.textMuted,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          _emailVerified
                              ? (_isGmailMode
                                  ? 'Complete Gmail Registration'
                                  : 'Register Gym Account')
                              : 'Verify Email Code First',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (_loading) ...[
                      const SizedBox(height: 16),
                      const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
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
