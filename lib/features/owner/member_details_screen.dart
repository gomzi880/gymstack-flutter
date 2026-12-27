import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/html_utils.dart';
import '../../core/utils/image_url_helper.dart';
import '../../core/utils/whatsapp_helper.dart';
import '../../data/models/models.dart';
import '../shared/widgets/status_alert_dialog.dart';

/// Member Profile 360° screen matching `GYMSTACK — MEMBER PROFILE 360°` specification.
class MemberDetailsScreen extends StatefulWidget {
  final int memberId;
  final Member? initialMember;

  const MemberDetailsScreen({
    super.key,
    required this.memberId,
    this.initialMember,
  });

  @override
  State<MemberDetailsScreen> createState() => _MemberDetailsScreenState();
}

class _MemberDetailsScreenState extends State<MemberDetailsScreen> {
  final ImagePicker _picker = ImagePicker();

  Member? _member;
  List<MembershipPlan> _membershipPlans = [];
  List<WorkoutPlan> _workoutPlans = [];
  List<DietPlan> _dietPlans = [];
  List<MemberCheckInRecord> _checkIns = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _member = widget.initialMember;
    if (widget.initialMember?.checkIns != null) {
      _checkIns = widget.initialMember!.checkIns!;
    }
    _loadMemberDetails();
    _loadDialogData();
  }

  Future<void> _loadMemberDetails() async {
    if (_member == null) {
      setState(() => _loading = true);
    }
    try {
      final member = await ApiService.instance.getMemberDetails(widget.memberId);
      var checkIns = member.checkIns ?? [];
      if (checkIns.isEmpty) {
        try {
          checkIns = await ApiService.instance.getMemberCheckIns(widget.memberId);
        } catch (_) {
          // Gracefully degrade when older backend checkins endpoint omits filter
        }
      }
      if (!mounted) return;
      setState(() {
        _member = member;
        _checkIns = checkIns;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (_member == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Profile API Error: ${ApiService.extractError(e)}'),
          ),
        );
      }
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
      'Waist',
      'Hip',
      'Body Fat',
      'Muscle Mass',
      'Chest',
    ];
    String defaultUnitFor(String metric) {
      switch (metric) {
        case 'Body Fat':
          return '%';
        case 'Waist':
        case 'Hip':
        case 'Chest':
          return 'Inch';
        default:
          return 'kg';
      }
    }

    var selectedMetric = metrics.first;
    final valCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: defaultUnitFor(selectedMetric));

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
                        if (v != null) {
                          setDialogState(() {
                            selectedMetric = v;
                            unitCtrl.text = defaultUnitFor(v);
                          });
                        }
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
    final tabKey = index == 0
        ? 'dashboard'
        : index == 1
            ? 'members'
            : index == 2
                ? 'plans'
                : 'settings';
    Navigator.of(context).pop(tabKey);
  }

  // ---------------------------------------------------------------------------
  // 360° Helper Actions: Call, WhatsApp, Payment, Plan Preview, History, Check-In Log
  // ---------------------------------------------------------------------------

  Future<void> _callMember() async {
    final raw = _member?.mobile ?? _member?.phone;
    final digits = raw?.replaceAll(RegExp(r'[^0-9+]'), '') ?? '';
    if (digits.length < 7) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Valid phone number not available.')),
        );
      }
      return;
    }
    final uri = Uri(scheme: 'tel', path: digits);
    try {
      await launchUrl(uri);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dialer unavailable. Number: $digits')),
        );
      }
    }
  }

  Future<void> _whatsAppMember() async {
    final member = _member;
    if (member == null) return;
    final due = member.dueAmount ?? 0;
    final dueText = due > 0
        ? ' Your pending balance is ${AppDateUtils.formatINR(due, decimals: 0)}.'
        : '';
    final msg =
        'Hi ${member.name}, friendly update regarding your gym membership.$dueText';
    final ok = await WhatsAppHelper.sendMessage(
      phone: member.mobile ?? member.phone,
      message: msg,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Valid mobile number not available for WhatsApp.'),
        ),
      );
    }
  }

  Future<void> _showCollectPaymentDialog() async {
    final member = _member;
    if (member == null) return;
    final due = member.dueAmount ?? 0.0;
    final amountCtrl = TextEditingController(
      text: due > 0 ? due.toStringAsFixed(0) : '',
    );
    const modes = ['Cash', 'UPI / GPay / Paytm', 'Card', 'Bank Transfer'];
    var selectedMode = modes.first;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Collect Payment'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (due > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Pending Balance: ${AppDateUtils.formatINR(due, decimals: 2)}',
                      style: const TextStyle(
                        color: AppColors.errorRed,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                TextField(
                  controller: amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount Received (₹)',
                    hintText: '1500',
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: selectedMode,
                  decoration: const InputDecoration(labelText: 'Payment Mode'),
                  items: modes
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedMode = v);
                  },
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
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                minimumSize: const Size(96, 40),
              ),
              child: const Text('Record'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final parsed = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
    if (parsed <= 0) {
      await showStatusAlertDialog(
        context,
        title: 'Invalid Amount',
        message: 'Please enter a valid payment amount greater than zero.',
        isSuccess: false,
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.collectBalance(
        widget.memberId,
        amount: parsed,
        paymentMode: selectedMode,
      );
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: res.success ? 'Payment Recorded' : 'Payment Failed',
        message: res.message ??
            (res.success
                ? '${AppDateUtils.formatINR(parsed, decimals: 0)} recorded via $selectedMode.'
                : 'Could not record payment.'),
        isSuccess: res.success,
        onConfirm: res.success ? _loadMemberDetails : null,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showStatusAlertDialog(
        context,
        title: 'Payment Error',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  void _showWorkoutProtocolSheet() {
    final plan = _member?.workoutPlan;
    if (plan == null) {
      _showAssignWorkoutDialog();
      return;
    }
    final splits = HtmlUtils.parseWorkoutSplits(plan.exercises);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const Icon(Icons.fitness_center, color: AppColors.primaryBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    plan.name,
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _showAssignWorkoutDialog();
                  },
                  child: const Text('Change Plan'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${plan.level ?? 'All Levels'} • ${plan.duration ?? 'Daily'}',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            if (splits.isEmpty)
              Text(
                HtmlUtils.formatPlanContent(
                  plan.exercises,
                  fallback: 'No exercise details available.',
                ),
                style: const TextStyle(
                  color: AppColors.textMain,
                  fontSize: 13.5,
                  height: 1.5,
                ),
              )
            else
              ...splits.map(
                (day) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        day.dayName,
                        style: const TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...day.exercises.map(
                        (ex) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${ex.name} (${ex.sets} x ${ex.reps})',
                            style: const TextStyle(
                              color: AppColors.textMain,
                              fontSize: 12.5,
                            ),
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
    );
  }

  void _showDietProtocolSheet() {
    final plan = _member?.dietPlan;
    if (plan == null) {
      _showAssignDietDialog();
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.restaurant_menu, color: AppColors.successGreen),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    plan.name,
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _showAssignDietDialog();
                  },
                  child: const Text('Change Diet'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Target: ${plan.calorieTarget ?? 'Custom'}',
              style: const TextStyle(
                color: AppColors.successGreen,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: SingleChildScrollView(
                child: Text(
                  HtmlUtils.formatPlanContent(
                    plan.description,
                    fallback: 'No diet details available.',
                  ),
                  style: const TextStyle(
                    color: AppColors.textMain,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMeasurementHistorySheet() {
    final list = _member?.bodyMeasurements ?? [];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.85,
        builder: (_, ctrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Measurements History',
                      style: TextStyle(
                        color: AppColors.textMain,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _showAddMeasurementDialog();
                    },
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Log New'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 36),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: list.isEmpty
                  ? const Center(
                      child: Text(
                        'No measurement records logged yet.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  : ListView.separated(
                      controller: ctrl,
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 12),
                      itemBuilder: (_, i) {
                        final meas = list[i];
                        return Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                AppDateUtils.formatToDDMMYYYY(meas.date),
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                meas.metric,
                                style: const TextStyle(
                                  color: AppColors.textMain,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Text(
                              '${meas.value} ${meas.unit}',
                              style: const TextStyle(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAttendanceLogSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.85,
        builder: (_, ctrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Attendance History',
                      style: TextStyle(
                        color: AppColors.textMain,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      setState(() => _loading = true);
                      try {
                        final res = await ApiService.instance
                            .markMemberAttendance(widget.memberId);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              res.message ?? 'Check-in recorded!',
                            ),
                            backgroundColor: res.success
                                ? AppColors.successGreen
                                : AppColors.errorRed,
                          ),
                        );
                        await _loadMemberDetails();
                      } catch (e) {
                        if (!mounted) return;
                        setState(() => _loading = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(ApiService.extractError(e))),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Check In Now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.successGreen,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 36),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _checkIns.isEmpty
                  ? const Center(
                      child: Text(
                        'No attendance check-ins recorded yet.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  : ListView.separated(
                      controller: ctrl,
                      padding: const EdgeInsets.all(16),
                      itemCount: _checkIns.length,
                      separatorBuilder: (_, __) => const Divider(height: 12),
                      itemBuilder: (_, i) {
                        final item = _checkIns[i];
                        final allowed =
                            item.status.toLowerCase() == 'allowed';
                        return Row(
                          children: [
                            Icon(
                              allowed
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              size: 18,
                              color: allowed
                                  ? AppColors.successGreen
                                  : AppColors.errorRed,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _formatCheckInDateTime(item.checkInTime),
                                style: const TextStyle(
                                  color: AppColors.textMain,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: allowed
                                    ? AppColors.successSoftBg
                                    : const Color(0xFFFEF3F2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                item.status,
                                style: TextStyle(
                                  color: allowed
                                      ? AppColors.successGreen
                                      : AppColors.errorRed,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 360° Analytics & Date Computations
  // ---------------------------------------------------------------------------

  String _formatCheckInDateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'N/A';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw;
    return DateFormat('dd MMM yyyy, hh:mm a').format(parsed.toLocal());
  }

  String _formatJoinDate(Member? member) {
    String? candidate = member?.createdAt;
    if ((candidate == null || candidate.trim().isEmpty) &&
        (member?.memberMemberships?.isNotEmpty ?? false)) {
      candidate = member!.memberMemberships!.last.startDate;
    }
    if (candidate == null || candidate.trim().isEmpty) return 'N/A';
    final parsed = DateTime.tryParse(candidate.trim());
    if (parsed == null) return AppDateUtils.formatToDDMMYYYY(candidate);
    return DateFormat('dd MMM yyyy').format(parsed);
  }

  int? _computeAge(String? dobRaw) {
    if (dobRaw == null || dobRaw.trim().isEmpty) return null;
    final clean = dobRaw.trim().replaceAll('/', '-');
    DateTime? parsed = DateTime.tryParse(clean);
    if (parsed == null) {
      final parts = clean.split('-');
      if (parts.length == 3 && parts[2].length == 4) {
        parsed = DateTime.tryParse('${parts[2]}-${parts[1]}-${parts[0]}');
      }
    }
    if (parsed == null) return null;
    final now = DateTime.now();
    var age = now.year - parsed.year;
    if (now.month < parsed.month ||
        (now.month == parsed.month && now.day < parsed.day)) {
      age--;
    }
    return age >= 0 && age < 120 ? age : null;
  }

  Set<String> _allowedCheckInDateKeys() {
    final keys = <String>{};
    for (final c in _checkIns) {
      if (c.status.toLowerCase() != 'allowed' || c.checkInTime == null) {
        continue;
      }
      final dt = DateTime.tryParse(c.checkInTime!.trim());
      if (dt != null) {
        keys.add(DateFormat('yyyy-MM-dd').format(dt.toLocal()));
      } else if (c.checkInTime!.length >= 10) {
        keys.add(c.checkInTime!.substring(0, 10));
      }
    }
    return keys;
  }

  int _computeCurrentStreak(Set<String> allowedDates) {
    if (allowedDates.isEmpty) return 0;
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    final todayKey = DateFormat('yyyy-MM-dd').format(cursor);
    if (!allowedDates.contains(todayKey)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (allowedDates.contains(DateFormat('yyyy-MM-dd').format(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  String _summarizeWorkoutMeta(WorkoutPlan? plan) {
    if (plan == null) return 'No workout assigned yet';
    final splits = HtmlUtils.parseWorkoutSplits(plan.exercises);
    if (splits.isNotEmpty) {
      final exCount =
          splits.fold<int>(0, (sum, d) => sum + d.exercises.length);
      return '${splits.length} Days/Week • $exCount Exercises';
    }
    return '${plan.level ?? 'All Levels'} • ${plan.duration ?? 'Daily'}';
  }

  @override
  Widget build(BuildContext context) {
    final member = _member;
    final status = member?.status ?? 'Active';
    final isActive = status.toLowerCase() == 'active';
    final avatarUrl = ImageUrlHelper.resolve(member?.imagePath);
    final measurements = member?.bodyMeasurements ?? [];
    final invoices = member?.invoices ?? [];
    final activeMembership =
        (member?.memberMemberships?.isNotEmpty ?? false)
            ? member!.memberMemberships!.first
            : null;

    // 1. Attendance Analytics
    final allowedDateKeys = _allowedCheckInDateKeys();
    final now = DateTime.now();
    var attendedLast30 = 0;
    for (var i = 0; i < 30; i++) {
      final d = now.subtract(Duration(days: i));
      if (allowedDateKeys.contains(DateFormat('yyyy-MM-dd').format(d))) {
        attendedLast30++;
      }
    }
    final attendancePct = ((attendedLast30 / 21) * 100).round().clamp(0, 100);
    final streakDays = _computeCurrentStreak(allowedDateKeys);
    final daysLeft =
        math.max(0, AppDateUtils.daysUntil(member?.membershipEndDate) ?? 0);
    final pendingDue = member?.dueAmount ?? 0.0;

    // 2. Membership Timeline Progress
    final totalMonths = math.max(1, activeMembership?.durationMonths ?? 1);
    var completedMonths = 0;
    var progressRatio = 0.0;
    if (activeMembership?.startDate != null &&
        activeMembership?.endDate != null) {
      final start = DateTime.tryParse(activeMembership!.startDate!);
      final end = DateTime.tryParse(activeMembership.endDate!);
      if (start != null && end != null && end.isAfter(start)) {
        final totalDays = math.max(1, end.difference(start).inDays);
        final elapsedDays =
            now.difference(start).inDays.clamp(0, totalDays);
        progressRatio = (elapsedDays / totalDays).clamp(0.0, 1.0);
        completedMonths =
            (progressRatio * totalMonths).round().clamp(0, totalMonths);
      }
    } else if (member?.membershipEndDate != null) {
      final totalApproxDays = totalMonths * 30;
      final elapsed = math.max(0, totalApproxDays - daysLeft);
      progressRatio = (elapsed / totalApproxDays).clamp(0.0, 1.0);
      completedMonths =
          (progressRatio * totalMonths).round().clamp(0, totalMonths);
    }
    final progressPercent = (progressRatio * 100).round();

    // Latest payment/invoice tag
    final latestInvoice = invoices.isNotEmpty ? invoices.last : null;

    // 3. Weekly Mon-Sun Strip
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final todayDateOnly = DateTime(now.year, now.month, now.day);

    // 4. Body Measurements & Weight Trend Points
    String? latestMetric(List<String> names) {
      for (final m in measurements) {
        if (names.contains(m.metric.toLowerCase())) {
          return '${m.value} ${m.unit}';
        }
      }
      return null;
    }

    final weightRecords = measurements
        .where((m) => m.metric.toLowerCase() == 'weight')
        .toList();
    final weightNums = weightRecords
        .map((m) => double.tryParse(m.value.trim()))
        .whereType<double>()
        .toList()
        .reversed
        .toList(); // oldest -> newest
    String? weightDeltaText;
    if (weightNums.length >= 2) {
      final diff = weightNums.last - weightNums.first;
      final sign = diff > 0 ? '+' : '';
      weightDeltaText = '$sign${diff.toStringAsFixed(1)} kg vs base';
    }

    final weightVal = latestMetric(['weight']) ?? '--';
    final waistVal = latestMetric(['waist']) ?? '--';
    final hipVal = latestMetric(['hip']) ?? '--';
    final bodyFatVal = latestMetric(['body fat', 'fat percentage']) ?? '--';
    final latestMeas = measurements.isNotEmpty ? measurements.first : null;

    final age = _computeAge(member?.dob);
    final dobFormatted = AppDateUtils.formatToDDMMYYYY(member?.dob);
    final phoneText = (member?.mobile?.trim().isNotEmpty ?? false)
        ? member!.mobile!.trim()
        : ((member?.phone?.trim().isNotEmpty ?? false)
            ? member!.phone!.trim()
            : 'N/A');
    final emailText = (member?.email?.trim().isNotEmpty ?? false)
        ? member!.email!.trim()
        : 'N/A';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadMemberDetails,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 01. ACTION HEADER
                Row(
                  children: [
                    _HeaderSquareButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Member Profile 360°',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _HeaderSquareButton(
                      key: const Key('profile_header_call_btn'),
                      icon: Icons.call_rounded,
                      onTap: _callMember,
                    ),
                    const SizedBox(width: 6),
                    _HeaderSquareButton(
                      key: const Key('profile_header_whatsapp_btn'),
                      icon: Icons.chat_rounded,
                      iconColor: AppColors.successGreen,
                      onTap: _whatsAppMember,
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceWhite,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          size: 20,
                          color: AppColors.welcomeTextMain,
                        ),
                        onSelected: (value) {
                          if (value == 'edit') _showEditProfileDialog();
                          if (value == 'pay') _showCollectPaymentDialog();
                          if (value == 'renew') _showAssignMembershipDialog();
                          if (value == 'alert') _showSendAlertDialog();
                          if (value == 'measure') _showAddMeasurementDialog();
                          if (value == 'attendance') _showAttendanceLogSheet();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'edit', child: Text('Edit Profile')),
                          PopupMenuItem(
                              value: 'pay', child: Text('Collect Payment')),
                          PopupMenuItem(
                              value: 'renew', child: Text('Renew Membership')),
                          PopupMenuItem(
                              value: 'alert', child: Text('Send Alert')),
                          PopupMenuItem(
                              value: 'measure',
                              child: Text('Log Measurements')),
                          PopupMenuItem(
                              value: 'attendance',
                              child: Text('Attendance Log')),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 02. MEMBER CARD & STATUS
                _BentoCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: _pickAndUploadPhoto,
                            child: Stack(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.borderLight,
                                      width: 1.5,
                                    ),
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
                                              size: 32,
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
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? AppColors.successGreen
                                          : AppColors.primaryBlue,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Icon(
                                      isActive
                                          ? Icons.verified_rounded
                                          : Icons.camera_alt_rounded,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        member?.name ?? 'Loading...',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.welcomeTextMain,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 3.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? AppColors.successGreen
                                            : const Color(0xFFFEF3F2),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Text(
                                        status.toUpperCase(),
                                        style: TextStyle(
                                          color: isActive
                                              ? Colors.white
                                              : AppColors.errorRed,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Member ID: ${member?.memberId ?? 'GS-${widget.memberId}'}  •  Joined: ${_formatJoinDate(member)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.welcomeTextMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _InfoChip(
                                      icon: Icons.call_rounded,
                                      label: phoneText,
                                      onTap: _callMember,
                                    ),
                                    _InfoChip(
                                      icon: Icons.mail_outline_rounded,
                                      label: emailText,
                                    ),
                                    _InfoChip(
                                      label:
                                          'Group: ${member?.group ?? 'General'}',
                                    ),
                                    _InfoChip(
                                      label:
                                          '${age != null ? 'Age: $age ' : ''}(DOB: $dobFormatted) | ${member?.gender ?? 'N/A'}',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 11),
                        child: Divider(height: 1, color: Color(0x14000000)),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickContactPill(
                              icon: Icons.call_rounded,
                              label: 'Call Member',
                              onTap: _callMember,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _QuickContactPill(
                              icon: Icons.chat_bubble_outline_rounded,
                              label: 'WhatsApp Reminder',
                              iconColor: AppColors.successGreen,
                              onTap: _whatsAppMember,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _QuickContactPill(
                              icon: Icons.message_outlined,
                              label: 'Message',
                              onTap: _showSendAlertDialog,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 03. QUICK STATS STRIP (4 cards)
                Row(
                  children: [
                    Expanded(
                      child: _QuickStatMiniCard(
                        label: 'Attendance',
                        value: '$attendancePct%',
                        subLabel: '($attendedLast30/21 Days)',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickStatMiniCard(
                        label: 'Streak',
                        value: '$streakDays Days',
                        leadingIcon: Icons.local_fire_department_rounded,
                        leadingIconColor: const Color(0xFFEA580C),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickStatMiniCard(
                        label: 'Days Left',
                        value: '$daysLeft Days',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: _showCollectPaymentDialog,
                        borderRadius: BorderRadius.circular(12),
                        child: _QuickStatMiniCard(
                          label: 'Pending',
                          value: AppDateUtils.formatINR(pendingDue, decimals: 0),
                          valueColor: pendingDue > 0
                              ? AppColors.errorRed
                              : AppColors.successGreen,
                          showAlertDot: pendingDue > 0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 04. MEMBERSHIP & BILLING
                _BentoCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'MEMBERSHIP & BILLING',
                              style: TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.star_rounded,
                            size: 18,
                            color: AppColors.warningYellow,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(fontSize: 13.5),
                          children: [
                            const TextSpan(
                              text: 'Current Tier: ',
                              style: TextStyle(
                                color: AppColors.welcomeTextMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            TextSpan(
                              text: member?.membershipName ??
                                  activeMembership?.planName ??
                                  'No Active Subscription',
                              style: const TextStyle(
                                color: AppColors.warningYellow,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Next Billing: ${AppDateUtils.formatToDDMMYYYY(member?.membershipEndDate)}  •  Pending Balance: ${AppDateUtils.formatINR(pendingDue, decimals: 2)}',
                              style: const TextStyle(
                                color: AppColors.welcomeTextMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _showCollectPaymentDialog,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.welcomeTextMain,
                              side: const BorderSide(
                                color: AppColors.borderLight,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text(
                              'Collect Payment',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$completedMonths / $totalMonths Months completed',
                            style: const TextStyle(
                              color: AppColors.welcomeTextMuted,
                              fontSize: 11.5,
                            ),
                          ),
                          Text(
                            '$progressPercent%',
                            style: const TextStyle(
                              color: AppColors.welcomeTextMain,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progressRatio,
                          minHeight: 6,
                          backgroundColor: const Color(0xFFE2E8F0),
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.primaryBlue,
                          ),
                        ),
                      ),
                      if (latestInvoice != null &&
                          latestInvoice.paidAmount > 0) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pendingDue > 0
                                ? const Color(0xFFFEF3C7)
                                : AppColors.successSoftBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            pendingDue > 0
                                ? 'Partial Payment (${AppDateUtils.formatINR(latestInvoice.paidAmount, decimals: 0)} paid on ${latestInvoice.date ?? 'N/A'})'
                                : 'Paid (${AppDateUtils.formatINR(latestInvoice.paidAmount, decimals: 0)} on ${latestInvoice.date ?? 'N/A'})',
                            style: TextStyle(
                              color: pendingDue > 0
                                  ? const Color(0xFF92400E)
                                  : AppColors.successGreen,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 05. ATTENDANCE TRACKER (Mon-Sun weekly strip)
                _BentoCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ATTENDANCE TRACKER',
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: List.generate(7, (idx) {
                          final dayDate = weekStart.add(Duration(days: idx));
                          final dayKey =
                              DateFormat('yyyy-MM-dd').format(dayDate);
                          final isToday =
                              DateTime(dayDate.year, dayDate.month, dayDate.day) ==
                                  todayDateOnly;
                          final attended = allowedDateKeys.contains(dayKey);
                          final dayLabel = DateFormat('E').format(dayDate);

                          return Expanded(
                            child: Container(
                              margin: EdgeInsets.only(right: idx == 6 ? 0 : 5),
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              decoration: BoxDecoration(
                                color: attended
                                    ? AppColors.successSoftBg
                                    : (isToday
                                        ? AppColors.surfaceWhite
                                        : AppColors.backgroundLight),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isToday
                                      ? AppColors.primaryBlue
                                      : (attended
                                          ? AppColors.successSoftBorder
                                          : AppColors.borderLight),
                                  width: isToday ? 1.2 : 0.7,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    dayLabel,
                                    style: TextStyle(
                                      color: isToday
                                          ? AppColors.primaryBlue
                                          : AppColors.welcomeTextMuted,
                                      fontSize: 11,
                                      fontWeight: isToday
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  if (attended)
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 13,
                                      color: AppColors.successGreen,
                                    )
                                  else if (isToday)
                                    const Text(
                                      'Today',
                                      style: TextStyle(
                                        color: AppColors.primaryBlue,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  else
                                    const Text(
                                      '-',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 06. ACTIVE PROTOCOLS
                _BentoCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ACTIVE PROTOCOLS',
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.fitness_center_rounded,
                            size: 18,
                            color: AppColors.primaryBlue,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member?.workoutPlan?.name ??
                                      'Workout: Not Assigned',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.welcomeTextMain,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _summarizeWorkoutMeta(member?.workoutPlan),
                                  style: const TextStyle(
                                    color: AppColors.welcomeTextMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _showWorkoutProtocolSheet,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.welcomeTextMain,
                              side: const BorderSide(
                                color: AppColors.borderLight,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              member?.workoutPlan != null
                                  ? 'Edit / View Plan'
                                  : '+ Assign',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: Color(0x14000000)),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.restaurant_rounded,
                            size: 18,
                            color: AppColors.successGreen,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              member?.dietPlan != null
                                  ? 'Diet: ${member!.dietPlan!.name}'
                                  : 'Diet: Not Assigned',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          member?.dietPlan == null
                              ? ElevatedButton(
                                  onPressed: _showAssignDietDialog,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryBlue,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 7,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text(
                                    '+ Assign Diet Plan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              : OutlinedButton(
                                  onPressed: _showDietProtocolSheet,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.welcomeTextMain,
                                    side: const BorderSide(
                                      color: AppColors.borderLight,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Text(
                                    'Edit / View Plan',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 07. BODY MEASUREMENTS & PROGRESS
                _BentoCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'BODY MEASUREMENTS & PROGRESS',
                              style: TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: _showAddMeasurementDialog,
                            child: const Icon(
                              Icons.edit_rounded,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _MetricBox(
                                  label: 'Weight',
                                  value: weightVal,
                                  subDelta: weightDeltaText,
                                ),
                                _MetricBox(label: 'Waist', value: waistVal),
                                _MetricBox(label: 'Hip', value: hipVal),
                                _MetricBox(
                                  label: 'Body Fat',
                                  value: bodyFatVal,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          _WeightSparklineCard(weights: weightNums),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1, color: Color(0x14000000)),
                      InkWell(
                        onTap: _showAddMeasurementDialog,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                Icons.refresh_rounded,
                                size: 17,
                                color: AppColors.primaryBlue,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Update Measurements',
                                  style: TextStyle(
                                    color: AppColors.welcomeTextMain,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: Color(0x14000000)),
                      InkWell(
                        onTap: _showMeasurementHistorySheet,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 2),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.history_rounded,
                                size: 17,
                                color: AppColors.primaryBlue,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  latestMeas != null
                                      ? 'History Log (${latestMeas.date ?? 'N/A'}: ${latestMeas.value} ${latestMeas.unit})'
                                      : 'History Log (No logs yet)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.welcomeTextMain,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 08. PAYMENT HISTORY (Top 4 + View Full List Link)
                Builder(
                  builder: (_) {
                    final sortedInvoices = List<Invoice>.from(invoices)
                      ..sort((a, b) => b.id.compareTo(a.id));
                    final topInvoices = sortedInvoices.take(4).toList();
                    void openFullHistory() {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MemberPaymentHistoryScreen(
                            memberName: member?.name ?? 'Member',
                            invoices: sortedInvoices,
                          ),
                        ),
                      );
                    }

                    return _BentoCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'PAYMENT HISTORY',
                                  style: TextStyle(
                                    color: AppColors.welcomeTextMain,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              InkWell(
                                key: const Key('view_full_payment_history_link'),
                                onTap: openFullHistory,
                                borderRadius: BorderRadius.circular(6),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  child: Text(
                                    sortedInvoices.isEmpty
                                        ? 'View Details →'
                                        : 'View Full List (${sortedInvoices.length}) →',
                                    style: const TextStyle(
                                      color: Color(0xFF027A48),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (topInvoices.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: const Text(
                                'No payment transactions recorded yet.',
                                style: TextStyle(
                                  color: AppColors.welcomeTextMuted,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          else ...[
                            ...List.generate(topInvoices.length, (i) {
                              final inv = topInvoices[i];
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: i == topInvoices.length - 1 ? 0 : 8,
                                ),
                                child: _PaymentHistoryRow(invoice: inv),
                              );
                            }),
                            if (sortedInvoices.length > 4) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: TextButton(
                                  onPressed: openFullHistory,
                                  style: TextButton.styleFrom(
                                    backgroundColor: const Color(0xFFF8FAFC),
                                    foregroundColor: AppColors.welcomeTextMain,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side: const BorderSide(
                                        color: AppColors.borderLight,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    'Show All ${sortedInvoices.length} Payments →',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),

                // 09. ACTION GRID (2x4)
                _BentoCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'MEMBER MANAGEMENT ACTIONS',
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 42,
                              child: ElevatedButton.icon(
                                onPressed: _showAssignMembershipDialog,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryBlue,
                                  foregroundColor: AppColors.bottomNavActive,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(Icons.bolt_rounded, size: 16),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'RENEW MEMBERSHIP',
                                    style: TextStyle(
                                      color: AppColors.bottomNavActive,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SecondaryActionBtn(
                              icon: Icons.edit_outlined,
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
                              icon: Icons.fitness_center_rounded,
                              label: 'Assign Workout',
                              onTap: _showAssignWorkoutDialog,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SecondaryActionBtn(
                              icon: Icons.restaurant_menu_rounded,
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
                              icon: Icons.notifications_active_outlined,
                              label: 'Send Alert',
                              onTap: _showSendAlertDialog,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SecondaryActionBtn(
                              icon: Icons.show_chart_rounded,
                              label: 'Log Measurements',
                              onTap: _showAddMeasurementDialog,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _SecondaryActionBtn(
                              icon: Icons.credit_card_rounded,
                              label: 'Record Payment',
                              onTap: _showCollectPaymentDialog,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SecondaryActionBtn(
                              icon: Icons.fact_check_outlined,
                              label: 'Attendance Log',
                              onTap: _showAttendanceLogSheet,
                            ),
                          ),
                        ],
                      ),
                    ],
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
          selectedItemColor: AppColors.bottomNavActive,
          unselectedItemColor: AppColors.bottomNavInactive,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.groups_outlined),
              activeIcon: Icon(Icons.groups),
              label: 'Members',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.card_membership_outlined),
              activeIcon: Icon(Icons.card_membership),
              label: 'Plans',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderSquareButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _HeaderSquareButton({
    super.key,
    required this.icon,
    this.iconColor = AppColors.welcomeTextMain,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: iconColor),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final VoidCallback? onTap;

  const _InfoChip({this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: AppColors.welcomeTextMuted),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.welcomeTextMain,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return InkWell(onTap: onTap, child: child);
  }
}

class _QuickContactPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final VoidCallback onTap;

  const _QuickContactPill({
    required this.icon,
    required this.label,
    this.iconColor = AppColors.primaryBlue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.welcomeTextMain,
        side: const BorderSide(color: AppColors.borderLight),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickStatMiniCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subLabel;
  final Color valueColor;
  final IconData? leadingIcon;
  final Color? leadingIconColor;
  final bool showAlertDot;

  const _QuickStatMiniCard({
    required this.label,
    required this.value,
    this.subLabel,
    this.valueColor = AppColors.welcomeTextMain,
    this.leadingIcon,
    this.leadingIconColor,
    this.showAlertDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceWhite,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.borderLight, width: 0.7),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.welcomeTextMuted,
                      fontSize: 10.5,
                    ),
                  ),
                ),
                if (showAlertDot)
                  const CircleAvatar(
                    radius: 3.5,
                    backgroundColor: AppColors.errorRed,
                  ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon, size: 13, color: leadingIconColor),
                    const SizedBox(width: 2),
                  ],
                  Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      color: valueColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (subLabel != null) ...[
                    const SizedBox(width: 2),
                    Text(
                      subLabel!,
                      style: const TextStyle(
                        color: AppColors.welcomeTextMuted,
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightSparklineCard extends StatelessWidget {
  final List<double> weights;

  const _WeightSparklineCard({required this.weights});

  @override
  Widget build(BuildContext context) {
    final pts = weights.length >= 2
        ? weights
        : (weights.length == 1
            ? [weights.first, weights.first]
            : <double>[]);
    String fmtW(double w) =>
        w == w.roundToDouble() ? '${w.toInt()}kg' : '${w}kg';
    final startLabel = pts.isNotEmpty ? fmtW(pts.first) : '--';
    final endLabel = pts.isNotEmpty ? fmtW(pts.last) : '--';

    return Container(
      width: 88,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight, width: 0.7),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 38,
            width: double.infinity,
            child: pts.isEmpty
                ? const Center(
                    child: Icon(
                      Icons.show_chart_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                  )
                : CustomPaint(
                    painter: _SparklinePainter(pts),
                  ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    startLabel,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 8.5,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    endLabel,
                    style: const TextStyle(
                      color: AppColors.welcomeTextMain,
                      fontSize: 8.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> points;

  _SparklinePainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final minVal = points.reduce(math.min);
    final maxVal = points.reduce(math.max);
    final range = (maxVal - minVal).abs() < 0.01 ? 1.0 : (maxVal - minVal);

    final linePath = Path();
    final fillPath = Path();
    final offsets = <Offset>[];

    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final norm = (points[i] - minVal) / range;
      final y = size.height - 4 - norm * (size.height - 8);
      offsets.add(Offset(x, y));
    }

    linePath.moveTo(offsets.first.dx, offsets.first.dy);
    fillPath.moveTo(offsets.first.dx, size.height);
    fillPath.lineTo(offsets.first.dx, offsets.first.dy);

    for (var i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
      fillPath.lineTo(offsets[i].dx, offsets[i].dy);
    }
    fillPath.lineTo(offsets.last.dx, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x33162839), Color(0x05162839)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppColors.primaryBlue
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    canvas.drawCircle(
      offsets.last,
      2.5,
      Paint()..color = AppColors.primaryBlue,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.points != points;
}

class _BentoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _BentoCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.welcomeSurfaceLowest,
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderLight, width: 0.7),
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;
  final String? subDelta;

  const _MetricBox({
    required this.label,
    required this.value,
    this.subDelta,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 56),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderLight, width: 0.7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.welcomeTextMuted,
              fontSize: 9.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.welcomeTextMain,
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subDelta != null)
            Text(
              subDelta!,
              style: const TextStyle(
                color: AppColors.successGreen,
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _SecondaryActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SecondaryActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surfaceWhite,
          foregroundColor: AppColors.welcomeTextMain,
          side: const BorderSide(color: AppColors.borderLight),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: AppColors.primaryBlue),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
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

class _PaymentHistoryRow extends StatelessWidget {
  final Invoice invoice;

  const _PaymentHistoryRow({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final statusRaw = (invoice.status ?? 'Paid').trim();
    final lower = statusRaw.toLowerCase();
    final isPaid = lower == 'paid';
    final isPartial = lower == 'partial';

    final badgeBg = isPaid
        ? const Color(0xFFECFDF3)
        : (isPartial ? const Color(0xFFFFFAEB) : const Color(0xFFFEF3F2));
    final badgeFg = isPaid
        ? const Color(0xFF027A48)
        : (isPartial ? const Color(0xFFB54708) : const Color(0xFFB42318));

    final modeLabel = (invoice.paymentMode?.trim().isNotEmpty ?? false)
        ? invoice.paymentMode!.trim()
        : 'Cash / Desk';
    final dateText = AppDateUtils.formatToDDMMYYYY(invoice.date);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              isPaid
                  ? Icons.check_circle_outline_rounded
                  : Icons.receipt_long_outlined,
              size: 18,
              color: badgeFg,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#INV-${invoice.id} • $modeLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.welcomeTextMain,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Date: $dateText • Total ${AppDateUtils.formatINR(invoice.amount, decimals: 0)}',
                  style: const TextStyle(
                    color: AppColors.welcomeTextMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppDateUtils.formatINR(invoice.paidAmount, decimals: 0),
                style: const TextStyle(
                  color: AppColors.welcomeTextMain,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  invoice.balance > 0 && !isPaid
                      ? '$statusRaw (Due ${AppDateUtils.formatINR(invoice.balance, decimals: 0)})'
                      : statusRaw,
                  style: TextStyle(
                    color: badgeFg,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Full-screen chronological Payment History page opened from Member Profile 360.
class MemberPaymentHistoryScreen extends StatelessWidget {
  final String memberName;
  final List<Invoice> invoices;

  const MemberPaymentHistoryScreen({
    super.key,
    required this.memberName,
    required this.invoices,
  });

  @override
  Widget build(BuildContext context) {
    final totalBilled = invoices.fold<double>(0.0, (s, i) => s + i.amount);
    final totalPaid = invoices.fold<double>(0.0, (s, i) => s + i.paidAmount);
    final totalDue = invoices.fold<double>(
      0.0,
      (s, i) => s + (i.balance > 0 ? i.balance : 0.0),
    );

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('Payment History • $memberName'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                Expanded(
                  child: _SummaryPill(
                    label: 'Total Billed',
                    value: AppDateUtils.formatINR(totalBilled, decimals: 0),
                    fg: AppColors.welcomeTextMain,
                    bg: const Color(0xFFF1F5F9),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryPill(
                    label: 'Total Paid',
                    value: AppDateUtils.formatINR(totalPaid, decimals: 0),
                    fg: const Color(0xFF027A48),
                    bg: const Color(0xFFECFDF3),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryPill(
                    label: 'Pending Due',
                    value: AppDateUtils.formatINR(totalDue, decimals: 0),
                    fg: totalDue > 0
                        ? const Color(0xFFB42318)
                        : const Color(0xFF027A48),
                    bg: totalDue > 0
                        ? const Color(0xFFFEF3F2)
                        : const Color(0xFFECFDF3),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: invoices.isEmpty
                ? const Center(
                    child: Text(
                      'No payment records found for this member.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13.5,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: invoices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) =>
                        _PaymentHistoryRow(invoice: invoices[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final Color fg;
  final Color bg;

  const _SummaryPill({
    required this.label,
    required this.value,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: Color(0xFF475569),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
