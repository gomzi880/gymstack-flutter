import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../shell/main_shell_screen.dart';

/// Exact Flutter replica of `RegisterActivity.kt` & `activity_register.xml`.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const List<String> _fallbackStates = [
    'Andhra Pradesh',
    'Assam',
    'Bihar',
    'Chhattisgarh',
    'Delhi',
    'Goa',
    'Gujarat',
    'Haryana',
    'Himachal Pradesh',
    'Jharkhand',
    'Karnataka',
    'Kerala',
    'Madhya Pradesh',
    'Maharashtra',
    'Odisha',
    'Punjab',
    'Rajasthan',
    'Tamil Nadu',
    'Telangana',
    'Uttar Pradesh',
    'West Bengal',
  ];

  final _gymNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  List<String> _states = List.from(_fallbackStates);
  List<String> _cities = [];
  String? _selectedState;
  String? _selectedCity;
  bool _obscurePassword = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadStates();
  }

  @override
  void dispose() {
    _gymNameController.dispose();
    _ownerNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadStates() async {
    try {
      final list = await ApiService.instance.getStates();
      if (!mounted) return;
      if (list.isNotEmpty) {
        setState(() => _states = list.map((e) => e.name).toList());
      }
    } catch (_) {
      // Keep fallback states
    }
  }

  Future<void> _loadCities(String state) async {
    try {
      final list = await ApiService.instance.getCities(state);
      if (!mounted) return;
      setState(() {
        _cities = list.map((e) => e.name).toList();
        _selectedCity = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cities = [];
        _selectedCity = null;
      });
    }
  }

  Future<void> _performRegistration() async {
    final gymName = _gymNameController.text.trim();
    final ownerName = _ownerNameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final state = _selectedState ?? '';
    final city = _selectedCity ?? '';
    final password = _passwordController.text.trim();

    if (gymName.isEmpty ||
        ownerName.isEmpty ||
        email.isEmpty ||
        password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final res = await ApiService.instance.register({
        'gym_name': gymName,
        'name': ownerName,
        'email': email,
        'phone': phone,
        'state': state,
        'city': city,
        'password': password,
      });

      if (!mounted) return;
      setState(() => _loading = false);

      if (res.accessToken != null && res.accessToken!.isNotEmpty) {
        final session = UserSession(
          authToken: res.accessToken,
          userName: ownerName,
          userRole: 'owner',
          gymName: gymName,
          memberId: 0,
          loginIdentifier: email,
        );
        await SessionService.instance.saveSession(session);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration Successful!')),
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => MainShellScreen(session: session)),
          (_) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration failed. Email/phone already in use.'),
          ),
        );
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
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(16),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.arrow_back,
                    size: 28,
                    color: AppColors.textMain,
                  ),
                ),
              ),
              const SizedBox(height: 24),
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
                'Create your gym owner account and start managing',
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
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration:
                          const InputDecoration(labelText: 'Email Address'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration:
                          const InputDecoration(labelText: 'Phone Number'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedState,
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
                    DropdownButtonFormField<String>(
                      value: _selectedCity,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Select City'),
                      items: _cities
                          .map(
                            (c) => DropdownMenuItem(value: c, child: Text(c)),
                          )
                          .toList(),
                      onChanged: (val) => setState(() => _selectedCity = val),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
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
                                () => _obscurePassword = !_obscurePassword);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _performRegistration,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Register Gym Account',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (_loading) ...[
                      const SizedBox(height: 16),
                      const CircularProgressIndicator(
                          color: AppColors.primaryBlue),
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
