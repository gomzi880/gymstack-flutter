import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/image_url_helper.dart';
import '../../data/models/models.dart';
import '../auth/welcome_screen.dart';
import '../shared/widgets/status_alert_dialog.dart';

/// Exact Flutter replica of `MemberDetailsActivity.kt`, `activity_member_details.xml`,
/// `DialogPlansAdapter.kt`, `dialog_assign_plan.xml`, `item_dialog_plan.xml`,
/// `dialog_edit_profile.xml`, `dialog_assign_membership.xml`,
/// `dialog_send_alert.xml`, and `dialog_add_measurement.xml`.
class MemberDetailsScreen extends StatefulWidget {
  final int memberId;

  const MemberDetailsScreen({super.key, required this.memberId});

  @override
  State<MemberDetailsScreen> createState() => _MemberDetailsScreenState();
}

class _MemberDetailsScreenState extends State<MemberDetailsScreen> {
  final ImagePicker _picker = ImagePicker();

  Member? _member;
  List<MembershipPlan> _membershipPlans = [];
  List<WorkoutPlan> _workoutPlans = [];
  List<DietPlan> _dietPlans = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMemberDetails();
    _loadDialogData();
  }

  Future<void> _loadMemberDetails() async {
    setState(() => _loading = true);
    try {
      final member = await ApiService.instance.getMemberDetails(widget.memberId);
      if (!mounted) return;
      setState(() {
        _member = member;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile API Error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  Future<void> _loadDialogData() async {
    try {
      final plans = await ApiService.instance.getMemberships();
      final workouts = await ApiService.instance.getWorkouts();
      final diets = await ApiService.instance.getDiets();
      if (!mounted) return;
      setState(() {
        _membershipPlans = plans;
        _workoutPlans = workouts;
        _dietPlans = diets;
      });
    } catch (_) {}
  }

  Future<void> _pickAndUploadPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85);
      if (picked == null) return;

      setState(() => _loading = true);
      await ApiService.instance.updateMemberPhoto(
        widget.memberId,
        picked.path,
        picked.name,
      );
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Upload Success',
        message: 'Photo uploaded successfully!',
        isSuccess: true,
        onConfirm: _loadMemberDetails,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Upload Failed',
        message: ApiService.extractError(e, fallback: 'Unknown network failure.'),
        isSuccess: false,
      );
    }
  }

  Future<void> _showEditProfileDialog() async {
    final member = _member;
    if (member == null) return;

    final nameCtrl = TextEditingController(text: member.name);
    final mobileCtrl =
        TextEditingController(text: member.mobile ?? member.phone ?? '');
    final emailCtrl = TextEditingController(text: member.email ?? '');
    final dobCtrl = TextEditingController(
      text: AppDateUtils.formatToDDMMYYYY(member.dob),
    );
    final addressCtrl = TextEditingController(text: member.address ?? '');

    const genders = ['Male', 'Female'];
    const groups = ['Morning', 'Afternoon', 'Evening'];
    const statuses = ['Active', 'Inactive'];

    var gender =
        genders.contains(member.gender) ? member.gender! : genders.first;
    var group = groups.contains(member.group) ? member.group! : groups.first;
    var status =
        statuses.contains(member.status) ? member.status! : statuses.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final screenSize = MediaQuery.of(ctx).size;
        const fieldPadding = EdgeInsets.symmetric(horizontal: 14, vertical: 14);
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              key: const Key('edit_member_profile_dialog'),
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 14,
              ),
              titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Edit Member Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: screenSize.width,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: screenSize.height * 0.72,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 4),
                        TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            contentPadding: fieldPadding,
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: mobileCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Mobile',
                            contentPadding: fieldPadding,
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            contentPadding: fieldPadding,
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: dobCtrl,
                          readOnly: true,
                          onTap: () =>
                              AppDateUtils.pickDateForController(ctx, dobCtrl),
                          decoration: const InputDecoration(
                            labelText: 'DOB (DD-MM-YYYY)',
                            contentPadding: fieldPadding,
                            suffixIcon: Icon(Icons.calendar_today, size: 18),
                          ),
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<String>(
                          value: gender,
                          decoration: const InputDecoration(
                            labelText: 'Gender',
                            contentPadding: fieldPadding,
                          ),
                          items: genders
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => gender = v);
                          },
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<String>(
                          value: group,
                          decoration: const InputDecoration(
                            labelText: 'Schedule Shift Group',
                            contentPadding: fieldPadding,
                          ),
                          items: groups
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => group = v);
                          },
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: addressCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Address',
                            contentPadding: fieldPadding,
                          ),
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<String>(
                          value: status,
                          decoration: const InputDecoration(
                            labelText: 'Status',
                            contentPadding: fieldPadding,
                          ),
                          items: statuses
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => status = v);
                          },
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(96, 42),
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved != true || !mounted) return;

    final name = nameCtrl.text.trim();
    final mobile = mobileCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final dob = dobCtrl.text.trim();
    final address = addressCtrl.text.trim();

    if (name.isEmpty || mobile.isEmpty || dob.isEmpty) {
      await showStatusAlertDialog(
        context,
        title: 'Required Fields',
        message: 'Name, Mobile, and DOB are required.',
        isSuccess: false,
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final request = <String, dynamic>{
        'name': name,
        'mobile': mobile,
        'dob': AppDateUtils.formatToYYYYMMDD(dob),
        'gender': gender,
        'group': group,
        'address': address,
        'status': status,
      };
      if (email.isNotEmpty) {
        request['email'] = email;
      }
      await ApiService.instance.updateMember(widget.memberId, request);
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Profile Updated',
        message: 'Client profile details updated successfully.',
        isSuccess: true,
        onConfirm: _loadMemberDetails,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Update Failed',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  Future<void> _showAssignMembershipDialog() async {
    if (_membershipPlans.isEmpty) {
      await showStatusAlertDialog(
        context,
        title: 'No Plans',
        message: 'No membership plans found in the database.',
        isSuccess: false,
      );
      return;
    }

    var selectedPlan = _membershipPlans.first;
    final startDateCtrl =
        TextEditingController(text: AppDateUtils.todayDDMMYYYY());
    final payingCtrl =
        TextEditingController(text: selectedPlan.price.toInt().toString());
    const paymentModes = ['Offline', 'UPI', 'Cash', 'Card'];
    var paymentMode = paymentModes.first;

    final assigned = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final totalPrice = selectedPlan.price.toInt();
            final payingInt = int.tryParse(payingCtrl.text.trim()) ?? 0;
            final pending = (totalPrice - payingInt).clamp(0, totalPrice);

            return AlertDialog(
              title: const Text('Assign Membership Plan'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<MembershipPlan>(
                        value: selectedPlan,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Select Membership Plan',
                        ),
                        items: _membershipPlans
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text('${p.name} (₹${p.price.toInt()})'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() {
                              selectedPlan = v;
                              payingCtrl.text = v.price.toInt().toString();
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Total Plan Price:',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                      Text(
                        '₹$totalPrice',
                        style: const TextStyle(
                          color: AppColors.textMain,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: startDateCtrl,
                        readOnly: true,
                        onTap: () => AppDateUtils.pickDateForController(
                          ctx,
                          startDateCtrl,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Start Date (DD-MM-YYYY)',
                          suffixIcon: Icon(Icons.calendar_today, size: 18),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: payingCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setDialogState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Paying Amount (INR)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Pending Balance Due:',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                      Text(
                        '₹$pending',
                        style: const TextStyle(
                          color: AppColors.errorRed,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: paymentMode,
                        decoration:
                            const InputDecoration(labelText: 'Payment Mode'),
                        items: paymentModes
                            .map((m) =>
                                DropdownMenuItem(value: m, child: Text(m)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => paymentMode = v);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(90, 40),
                  ),
                  child: const Text('Assign'),
                ),
              ],
            );
          },
        );
      },
    );

    if (assigned != true || !mounted) return;

    final startDate = startDateCtrl.text.trim();
    final payingAmt = payingCtrl.text.trim();
    if (startDate.isEmpty) {
      await showStatusAlertDialog(
        context,
        title: 'Required Field',
        message: 'Start Date is required.',
        isSuccess: false,
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiService.instance.assignMembership(widget.memberId, {
        'membership_id': selectedPlan.id.toString(),
        'start_date': AppDateUtils.formatToYYYYMMDD(startDate),
        'paying_amount': payingAmt.isEmpty ? '0' : payingAmt,
        'payment_mode': paymentMode,
      });
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Plan Assigned',
        message: 'Membership plan assigned successfully.',
        isSuccess: true,
        onConfirm: _loadMemberDetails,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Assignment Failed',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  Future<void> _showAssignWorkoutDialog() async {
    if (_workoutPlans.isEmpty) {
      await showStatusAlertDialog(
        context,
        title: 'No Templates',
        message: 'There are no workout templates available at this time.',
        isSuccess: false,
      );
      return;
    }

    final items = _workoutPlans
        .map((plan) => _DialogPlanChoice(
              name: plan.name,
              meta: '${plan.level ?? "Beginner"} | ${plan.duration ?? "45 mins"}',
              imageUrl: ImageUrlHelper.workoutBannerUrl(
                plan.level,
                name: plan.name,
              ),
            ))
        .toList();

    final index = await _showPlanPickerModal(
      title: 'Assign Workout Plan',
      subtitle: 'Choose a training routine to assign',
      items: items,
    );
    if (index == null || !mounted) return;

    final selectedWorkout = _workoutPlans[index];
    setState(() => _loading = true);
    try {
      await ApiService.instance.updateMember(
        widget.memberId,
        {'workout_plan_id': selectedWorkout.id.toString()},
      );
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Workout Plan Assigned',
        message:
            "Successfully bound '${selectedWorkout.name}' to this member's profile.",
        isSuccess: true,
        onConfirm: _loadMemberDetails,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Assignment Failed',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  Future<void> _showAssignDietDialog() async {
    if (_dietPlans.isEmpty) {
      await showStatusAlertDialog(
        context,
        title: 'No Templates',
        message: 'There are no diet templates available at this time.',
        isSuccess: false,
      );
      return;
    }

    final items = _dietPlans.map((plan) {
      final calText = plan.calorieTarget ?? '2000';
      final calories = ImageUrlHelper.parseCalories(calText);
      final category = ImageUrlHelper.dietCategory(calories);
      return _DialogPlanChoice(
        name: plan.name,
        meta: '$category | $calText kcal',
        imageUrl: ImageUrlHelper.dietBannerUrl(calories),
      );
    }).toList();

    final index = await _showPlanPickerModal(
      title: 'Assign Diet Plan',
      subtitle: 'Choose a nutritional model to assign',
      items: items,
    );
    if (index == null || !mounted) return;

    final selectedDiet = _dietPlans[index];
    setState(() => _loading = true);
    try {
      await ApiService.instance.updateMember(
        widget.memberId,
        {'diet_plan_id': selectedDiet.id.toString()},
      );
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Diet Plan Assigned',
        message:
            "Successfully bound '${selectedDiet.name}' to this member's profile.",
        isSuccess: true,
        onConfirm: _loadMemberDetails,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Assignment Failed',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  /// Mirrors `dialog_assign_plan.xml` + `item_dialog_plan.xml`.
  Future<int?> _showPlanPickerModal({
    required String title,
    required String subtitle,
    required List<_DialogPlanChoice> items,
  }) {
    return showDialog<int>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(8),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.borderLight),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  color: AppColors.slateDeep,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 280,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: AppColors.surfaceWhite,
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppColors.borderLight),
                          ),
                          child: InkWell(
                            onTap: () => Navigator.of(ctx).pop(index),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: CachedNetworkImage(
                                      imageUrl: item.imageUrl,
                                      width: 64,
                                      height: 64,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Image.asset(
                                        'assets/images/welcome_hero.png',
                                        width: 64,
                                        height: 64,
                                        fit: BoxFit.cover,
                                      ),
                                      errorWidget: (_, __, ___) => Image.asset(
                                        'assets/images/welcome_hero.png',
                                        width: 64,
                                        height: 64,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: const TextStyle(
                                            color: AppColors.textMain,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          item.meta,
                                          style: const TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.only(right: 8),
                                    child: Icon(
                                      Icons.play_arrow_rounded,
                                      color: AppColors.goldMetallic,
                                      size: 26,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  width: double.infinity,
                  color: AppColors.sectionHeaderBg,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(null),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Color(0xFF475569),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showSendAlertDialog() async {
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();

    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send CRM Feed Warning Alert'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alert Warning Title',
                  hintText: 'Fee Due Notice',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: msgCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Alert Warning Message',
                  hintText:
                      'Please clear your pending fee balance as soon as possible.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(80, 40)),
            child: const Text('Send'),
          ),
        ],
      ),
    );

    if (send != true || !mounted) return;
    final title = titleCtrl.text.trim();
    final message = msgCtrl.text.trim();
    if (title.isEmpty || message.isEmpty) {
      await showStatusAlertDialog(
        context,
        title: 'Required Fields',
        message: 'Both title and message are required.',
        isSuccess: false,
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiService.instance.sendAlert(
        widget.memberId,
        {'title': title, 'message': message},
      );
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Alert Sent',
        message: "Feed warning alert successfully sent to member's CRM.",
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Failed to Send',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  Future<void> _showAddMeasurementDialog() async {
    const metrics = [
      'Weight',
      'Fat Percentage',
      'Muscle Mass',
      'Chest',
      'Waist',
    ];
    var selectedMetric = metrics.first;
    final valCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'kg');

    final logged = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Log Body Measurement'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedMetric,
                      decoration:
                          const InputDecoration(labelText: 'Select Metric'),
                      items: metrics
                          .map(
                              (m) => DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedMetric = v);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: valCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Measurement Value',
                        hintText: '78.5',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: unitCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Unit (e.g. kg, %)',
                        hintText: 'kg',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(80, 40),
                  ),
                  child: const Text('Log'),
                ),
              ],
            );
          },
        );
      },
    );

    if (logged != true || !mounted) return;
    final valStr = valCtrl.text.trim();
    final unitStr = unitCtrl.text.trim();
    if (valStr.isEmpty) {
      await showStatusAlertDialog(
        context,
        title: 'Required Value',
        message: 'Measurement value is required.',
        isSuccess: false,
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await ApiService.instance.createBodyMeasurement(
        BodyMeasurement(
          memberId: widget.memberId,
          metric: selectedMetric,
          value: valStr,
          unit: unitStr.isEmpty ? 'kg' : unitStr,
          date: AppDateUtils.todayYYYYMMDD(),
        ),
      );
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Measurement Logged',
        message: 'Body measurement logged successfully.',
        isSuccess: true,
        onConfirm: _loadMemberDetails,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Failed to Log',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  Future<void> _onBottomNavTap(int index) async {
    if (index == 3) {
      await SessionService.instance.clearSession();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logged out successfully')),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (_) => false,
      );
      return;
    }
    final tabKey = index == 0
        ? 'dashboard'
        : index == 1
            ? 'members'
            : 'plans';
    Navigator.of(context).pop(tabKey);
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    final status = member?.status ?? 'Active';
    final isActive = status == 'Active';
    final avatarUrl = ImageUrlHelper.resolve(member?.imagePath);
    final measurements = member?.bodyMeasurements ?? [];
    final invoices = member?.invoices ?? [];

    final weightVal = measurements
        .where((m) => m.metric.toLowerCase() == 'weight')
        .map((m) => '${m.value} ${m.unit}')
        .firstOrNull ??
        '68.5 kg';
    final waistVal = measurements
        .where((m) => m.metric.toLowerCase() == 'waist')
        .map((m) => '${m.value} ${m.unit}')
        .firstOrNull ??
        '34 Inch';
    final hipVal = measurements
        .where((m) => m.metric.toLowerCase() == 'hip')
        .map((m) => '${m.value} ${m.unit}')
        .firstOrNull ??
        '52 Inch';

    return Scaffold(
      backgroundColor: AppColors.welcomeBg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadMemberDetails,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Back Navigation
                Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(16),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.arrow_back,
                          size: 28,
                          color: AppColors.welcomeTextMain,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Text(
                      'Member Profile 360°',
                      style: TextStyle(
                        color: AppColors.welcomeTextMain,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Member Hero Card
                _BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryBlue,
                                  shape: BoxShape.circle,
                                ),
                                child: ClipOval(
                                  child: avatarUrl != null
                                      ? CachedNetworkImage(
                                          imageUrl: avatarUrl,
                                          fit: BoxFit.cover,
                                          placeholder: (_, __) => Image.asset(
                                            'assets/images/welcome_hero.png',
                                            fit: BoxFit.cover,
                                          ),
                                          errorWidget: (_, __, ___) =>
                                              const Icon(
                                            Icons.person,
                                            size: 36,
                                            color: AppColors.primaryBlue,
                                          ),
                                        )
                                      : Image.asset(
                                          'assets/images/welcome_hero.png',
                                          fit: BoxFit.cover,
                                        ),
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _pickAndUploadPhoto,
                                  child: Container(
                                    width: 26,
                                    height: 26,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryBlue,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black26,
                                          blurRadius: 3,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member?.name ?? 'Loading...',
                                  style: const TextStyle(
                                    color: AppColors.welcomeTextMain,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Member ID: ${member?.memberId ?? "GS-${widget.memberId}"}',
                                  style: const TextStyle(
                                    color: AppColors.welcomeTextMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.badgeActiveBg
                                  : AppColors.badgeExpiredBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                color: isActive
                                    ? AppColors.badgeActiveText
                                    : AppColors.errorRed,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(height: 1, color: Color(0x18000000)),
                      ),
                      Text(
                        'Mobile: ${member?.mobile ?? member?.phone ?? "N/A"} | Email: ${member?.email ?? "N/A"}',
                        style: const TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Gender: ${member?.gender ?? "N/A"} | DOB: ${AppDateUtils.formatToDDMMYYYY(member?.dob)} | Group: ${member?.group ?? "N/A"}',
                        style: const TextStyle(
                          color: AppColors.welcomeTextMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Address: ${member?.address ?? "N/A"}',
                        style: const TextStyle(
                          color: AppColors.welcomeTextMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Bento Card 1: Plan Details
                _BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Plan Details',
                              style: TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.star,
                            size: 18,
                            color: AppColors.welcomePrimary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        color: AppColors.welcomeBg,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'CURRENT TIER',
                              style: TextStyle(
                                color: AppColors.welcomeTextMuted,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              member?.membershipName ??
                                  'No Active Subscription',
                              style: const TextStyle(
                                color: AppColors.welcomePrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Next Billing Date',
                              style: TextStyle(
                                color: AppColors.welcomeTextMuted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Text(
                            AppDateUtils.formatToDDMMYYYY(
                              member?.membershipEndDate,
                            ),
                            style: const TextStyle(
                              color: AppColors.welcomeTextMain,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Pending Balance',
                              style: TextStyle(
                                color: AppColors.welcomeTextMuted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Text(
                            '₹${member?.dueAmount?.toInt() ?? 0}.00',
                            style: const TextStyle(
                              color: AppColors.errorRed,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: const LinearProgressIndicator(
                                value: 0.75,
                                minHeight: 6,
                                backgroundColor: AppColors.accentBlue,
                                valueColor: AlwaysStoppedAnimation(
                                  AppColors.welcomePrimary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            '9/12 Months',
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
                const SizedBox(height: 16),
                // Bento Card 2: Payment History
                _BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Payment History',
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (invoices.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'No payment records found.',
                            style: TextStyle(
                              color: AppColors.mutedIconGrey,
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        ...invoices.map(
                          (inv) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 10,
                                  child: Text(
                                    inv.date ?? 'N/A',
                                    style: const TextStyle(
                                      color: AppColors.welcomeTextMain,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const Expanded(
                                  flex: 12,
                                  child: Text(
                                    'Renewal Fee',
                                    style: TextStyle(
                                      color: AppColors.welcomeTextMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 8,
                                  child: Text(
                                    '₹${inv.amount}',
                                    style: const TextStyle(
                                      color: AppColors.welcomeTextMain,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  color: const Color(0x154E6700),
                                  child: Text(
                                    inv.status ?? 'Paid',
                                    style: const TextStyle(
                                      color: AppColors.welcomePrimary,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Bento Card 3: Routine Status
                _BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Routine Status',
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        color: AppColors.welcomeBg,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'WORKOUT PROTOCOL',
                              style: TextStyle(
                                color: AppColors.welcomeTextMuted,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              member?.workoutPlan?.name ??
                                  'Workout: Not Assigned',
                              style: const TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        color: AppColors.welcomeBg,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'DIET REGIMEN',
                              style: TextStyle(
                                color: AppColors.welcomeTextMuted,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              member?.dietPlan?.name ?? 'Diet: Not Assigned',
                              style: const TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Bento Card 4: Body Measurements
                _BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Body Measurements',
                              style: TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: _showAddMeasurementDialog,
                            child: const Icon(
                              Icons.edit,
                              size: 18,
                              color: AppColors.welcomePrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricBox(label: 'Weight', value: weightVal),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _MetricBox(label: 'Waist', value: waistVal),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _MetricBox(label: 'Hip', value: hipVal),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 36,
                        child: OutlinedButton(
                          onPressed: _showAddMeasurementDialog,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.welcomePrimary,
                            side: const BorderSide(color: Color(0x33000000)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Update Measurements',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Bento Card 5: Measurements History
                _BentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Measurements History',
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (measurements.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'No measurement records logged.',
                            style: TextStyle(
                              color: AppColors.mutedIconGrey,
                              fontSize: 12,
                            ),
                          ),
                        )
                      else
                        ...measurements.map(
                          (meas) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    meas.date ?? 'N/A',
                                    style: const TextStyle(
                                      color: AppColors.welcomeTextMain,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    meas.metric,
                                    style: const TextStyle(
                                      color: AppColors.welcomeTextMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${meas.value} ${meas.unit}',
                                  style: const TextStyle(
                                    color: AppColors.welcomePrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Member Management Actions
                const Text(
                  'Member Management Actions',
                  style: TextStyle(
                    color: AppColors.welcomeTextMain,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: _showAssignMembershipDialog,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'RENEW MEMBERSHIP',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SecondaryActionBtn(
                        label: 'Edit Profile',
                        onTap: _showEditProfileDialog,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _SecondaryActionBtn(
                        label: 'Assign Workout',
                        onTap: _showAssignWorkoutDialog,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SecondaryActionBtn(
                        label: 'Assign Diet',
                        onTap: _showAssignDietDialog,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _SecondaryActionBtn(
                        label: 'Send Alert',
                        onTap: _showSendAlertDialog,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SecondaryActionBtn(
                        label: 'Log Measurement',
                        onTap: _showAddMeasurementDialog,
                      ),
                    ),
                  ],
                ),
                if (_loading) ...[
                  const SizedBox(height: 16),
                  const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primaryBlue),
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        child: BottomNavigationBar(
          currentIndex: 1,
          onTap: _onBottomNavTap,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.primaryBlue,
          selectedItemColor: AppColors.warningYellow,
          unselectedItemColor: Colors.white,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.admin_panel_settings),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups),
              label: 'Members',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.card_membership),
              label: 'Plans',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.arrow_back),
              label: 'Logout',
            ),
          ],
        ),
      ),
    );
  }
}

class _BentoCard extends StatelessWidget {
  final Widget child;
  const _BentoCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.welcomeSurfaceLowest,
      elevation: 2,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;

  const _MetricBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      color: AppColors.welcomeBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.welcomeTextMuted,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.welcomeTextMain,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _SecondaryActionBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SecondaryActionBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.welcomeSurfaceLowest,
          foregroundColor: AppColors.welcomeTextMain,
          side: const BorderSide(color: Color(0x33000000)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 11),
        ),
      ),
    );
  }
}

class _DialogPlanChoice {
  final String name;
  final String meta;
  final String imageUrl;

  _DialogPlanChoice({
    required this.name,
    required this.meta,
    required this.imageUrl,
  });
}

extension _IterableFirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
