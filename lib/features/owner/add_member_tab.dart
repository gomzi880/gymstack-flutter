import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/models.dart';

/// Exact Flutter replica of `tab_add_member.xml` and `MainActivity.showAddMemberTab()`.
class AddMemberTab extends StatefulWidget {
  final VoidCallback onMemberSaved;

  const AddMemberTab({super.key, required this.onMemberSaved});

  @override
  State<AddMemberTab> createState() => _AddMemberTabState();
}

class _AddMemberTabState extends State<AddMemberTab> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _dobController = TextEditingController();
  final _startDateController = TextEditingController();
  final _payingAmountController = TextEditingController();
  final _bloodController = TextEditingController();
  final _addressController = TextEditingController();

  String? _gender;
  String? _group;
  MembershipPlan? _selectedPlan;
  String? _paymentMode;
  List<MembershipPlan> _plans = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _startDateController.text = AppDateUtils.todayDDMMYYYY();
    _loadPlans();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _dobController.dispose();
    _startDateController.dispose();
    _payingAmountController.dispose();
    _bloodController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadPlans() async {
    try {
      final list = await ApiService.instance.getMemberships();
      if (!mounted) return;
      setState(() => _plans = list);
    } catch (_) {}
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final mobile = _mobileController.text.trim();
    final dob = _dobController.text.trim();
    final gender = _gender ?? '';
    final group = _group ?? '';
    final blood = _bloodController.text.trim();
    final address = _addressController.text.trim();
    final startDate = _startDateController.text.trim();
    final payingAmt = _payingAmountController.text.trim();
    final paymentMode = _paymentMode ?? '';

    if (name.isEmpty ||
        mobile.isEmpty ||
        dob.isEmpty ||
        gender.isEmpty ||
        group.isEmpty ||
        _selectedPlan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all mandatory fields')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await ApiService.instance.createMember({
        'name': name,
        'email': email,
        'mobile': mobile,
        'dob': AppDateUtils.formatToYYYYMMDD(dob),
        'gender': gender,
        'group': group,
        'blood_group': blood,
        'address': address,
        'membership_plan_id': _selectedPlan!.id.toString(),
        'start_date': AppDateUtils.formatToYYYYMMDD(startDate),
        'paying_amount': payingAmt.isEmpty ? '0' : payingAmt,
        'payment_mode': paymentMode.isEmpty ? 'Offline' : paymentMode,
      });

      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Member Added Successfully!')),
      );
      widget.onMemberSaved();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('API Save Error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add Gym Member',
            style: TextStyle(
              color: AppColors.textMain,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Register a new member to the gym records',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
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
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email Address'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Mobile Number'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _dobController,
                  readOnly: true,
                  onTap: () =>
                      AppDateUtils.pickDateForController(context, _dobController),
                  decoration: const InputDecoration(
                    labelText: 'Date of Birth (DD-MM-YYYY)',
                    suffixIcon: Icon(Icons.calendar_today, size: 18),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _gender,
                  decoration: const InputDecoration(labelText: 'Gender'),
                  items: const ['Male', 'Female']
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) => setState(() => _gender = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _group,
                  decoration:
                      const InputDecoration(labelText: 'Preferred Group'),
                  items: const ['Morning', 'Afternoon', 'Evening']
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) => setState(() => _group = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<MembershipPlan>(
                  value: _selectedPlan,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Select Membership Plan',
                  ),
                  items: _plans
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text('${p.name} (₹${p.price.toInt()})'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedPlan = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _startDateController,
                  readOnly: true,
                  onTap: () => AppDateUtils.pickDateForController(
                    context,
                    _startDateController,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Start Date (DD-MM-YYYY)',
                    suffixIcon: Icon(Icons.calendar_today, size: 18),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _payingAmountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Paying Amount (INR)'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _paymentMode,
                  decoration: const InputDecoration(labelText: 'Payment Mode'),
                  items: const ['Offline', 'UPI', 'Cash', 'Card']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => _paymentMode = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bloodController,
                  decoration: const InputDecoration(labelText: 'Blood Group'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Save Member',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                if (_saving) ...[
                  const SizedBox(height: 16),
                  const CircularProgressIndicator(color: AppColors.primaryBlue),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
