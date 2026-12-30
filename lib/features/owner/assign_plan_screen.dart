import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/renewal_rollover.dart';
import '../../data/models/models.dart';

/// Full-screen modal for assigning either a Gym Membership (`GYM`) or a
/// Personal Training (`PT`) package to a member cleanly with Back navigation.
class AssignPlanScreen extends StatefulWidget {
  final int memberId;
  final String memberName;
  final String initialPlanType;
  final List<MembershipPlan> plans;
  final List<MemberMembershipRecord> existingPlans;

  const AssignPlanScreen({
    super.key,
    required this.memberId,
    required this.memberName,
    this.initialPlanType = 'GYM',
    required this.plans,
    this.existingPlans = const [],
  });

  @override
  State<AssignPlanScreen> createState() => _AssignPlanScreenState();
}

class _AssignPlanScreenState extends State<AssignPlanScreen> {
  late String _planType;
  MembershipPlan? _selectedPlan;
  List<TrainerProfile> _trainers = [];
  int? _selectedTrainerId;
  late TextEditingController _startDateCtrl;
  late TextEditingController _payingCtrl;
  late TextEditingController _sessionsCtrl;
  String _paymentMode = 'Offline';
  bool _loadingTrainers = false;
  bool _saving = false;
  String? _errorMsg;

  static const _paymentModes = ['Offline', 'UPI', 'Cash', 'Card'];

  @override
  void initState() {
    super.initState();
    _planType = widget.initialPlanType.toUpperCase() == 'PT' ? 'PT' : 'GYM';
    _startDateCtrl = TextEditingController(text: AppDateUtils.todayDDMMYYYY());
    _payingCtrl = TextEditingController();
    _sessionsCtrl = TextEditingController(text: '12');
    _startDateCtrl.addListener(_onRolloverFieldChanged);
    _sessionsCtrl.addListener(_onRolloverFieldChanged);
    _syncDefaultPlan();
    _loadTrainers();
  }

  void _onRolloverFieldChanged() {
    if (mounted) setState(() {});
  }

  RenewalRolloverSummary? _computeRolloverSummary() {
    final plan = _selectedPlan;
    if (plan == null) return null;
    final parsedSessions =
        int.tryParse(_sessionsCtrl.text.trim()) ?? (plan.totalSessions ?? 0);
    return RenewalRolloverHelper.calculate(
      existingPlans: widget.existingPlans,
      planType: _planType,
      startDateText: _startDateCtrl.text.trim(),
      durationMonths: plan.durationMonths,
      baseSessions: _planType == 'PT' ? parsedSessions : 0,
    );
  }

  void _syncDefaultPlan() {
    final matching = widget.plans
        .where((p) => p.planType.toUpperCase() == _planType)
        .toList();
    final chosen = matching.isNotEmpty
        ? matching.first
        : (widget.plans.isNotEmpty ? widget.plans.first : null);
    _selectedPlan = chosen;
    if (chosen != null) {
      _payingCtrl.text = chosen.price.toInt().toString();
      if (chosen.totalSessions != null) {
        _sessionsCtrl.text = '${chosen.totalSessions}';
      }
      if (chosen.trainerId != null) {
        _selectedTrainerId = chosen.trainerId;
      }
    }
  }

  Future<void> _loadTrainers() async {
    setState(() => _loadingTrainers = true);
    try {
      final list = await ApiService.instance.getTrainers();
      if (!mounted) return;
      setState(() {
        _trainers =
            list.where((t) => t.status.toUpperCase() == 'ACTIVE').toList();
        if (_selectedTrainerId == null && _trainers.isNotEmpty) {
          _selectedTrainerId = _trainers.first.id;
        }
        _loadingTrainers = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingTrainers = false);
    }
  }

  @override
  void dispose() {
    _startDateCtrl.dispose();
    _payingCtrl.dispose();
    _sessionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedPlan == null) {
      setState(() => _errorMsg = 'Please select a plan first.');
      return;
    }
    if (_planType == 'PT' && _selectedTrainerId == null) {
      setState(() => _errorMsg = 'Please select a trainer for the PT plan.');
      return;
    }
    final startDate = _startDateCtrl.text.trim();
    if (startDate.isEmpty) {
      setState(() => _errorMsg = 'Start Date is required.');
      return;
    }

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      final paying = _payingCtrl.text.trim();
      final payload = <String, String>{
        'membership_id': _selectedPlan!.id.toString(),
        'plan_type': _planType,
        'start_date': AppDateUtils.formatToYYYYMMDD(startDate),
        'paying_amount': paying.isEmpty ? '0' : paying,
        'payment_mode': _paymentMode,
      };
      if (_planType == 'PT') {
        if (_selectedTrainerId != null) {
          payload['trainer_id'] = _selectedTrainerId.toString();
        }
        final sess = int.tryParse(_sessionsCtrl.text.trim());
        if (sess != null && sess > 0) {
          payload['total_sessions'] = '$sess';
        }
      }

      await ApiService.instance.assignMembership(widget.memberId, payload);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorMsg = ApiService.extractError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final matching = widget.plans
        .where((p) => p.planType.toUpperCase() == _planType)
        .toList();
    final dropdownPlans = matching.isNotEmpty ? matching : widget.plans;
    if (_selectedPlan != null &&
        !dropdownPlans.any((p) => p.id == _selectedPlan!.id)) {
      _selectedPlan = dropdownPlans.isNotEmpty ? dropdownPlans.first : null;
    }

    final totalPrice = _selectedPlan?.price.toInt() ?? 0;
    final payingInt = int.tryParse(_payingCtrl.text.trim()) ?? 0;
    final pending = (totalPrice - payingInt).clamp(0, totalPrice);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(false),
        ),
        title: Text(
          _planType == 'PT' ? 'Assign PT Plan' : 'Assign Membership',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Member: ${widget.memberName}',
              style: const TextStyle(
                color: AppColors.welcomeTextMain,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const SizedBox(
                      width: double.infinity,
                      child: Text(
                        'Gym Membership',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    selected: _planType == 'GYM',
                    selectedColor: AppColors.welcomeTextMain,
                    labelStyle: TextStyle(
                      color: _planType == 'GYM'
                          ? Colors.white
                          : AppColors.welcomeTextMain,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _planType = 'GYM';
                        _syncDefaultPlan();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const SizedBox(
                      width: double.infinity,
                      child: Text(
                        'Personal Training (PT)',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    selected: _planType == 'PT',
                    selectedColor: AppColors.warningYellow,
                    labelStyle: TextStyle(
                      color: _planType == 'PT'
                          ? Colors.white
                          : AppColors.welcomeTextMain,
                      fontWeight: FontWeight.bold,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _planType = 'PT';
                        _syncDefaultPlan();
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (_errorMsg != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECDCA)),
                ),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: Color(0xFFB42318)),
                ),
              ),
            Material(
              color: Colors.white,
              elevation: 1,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<MembershipPlan>(
                      value: _selectedPlan,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: _planType == 'PT'
                            ? 'Select PT Plan *'
                            : 'Select Gym Plan *',
                      ),
                      items: dropdownPlans
                          .map(
                            (p) => DropdownMenuItem(
                              value: p,
                              child: Text(
                                '${p.name} (₹${p.price.toInt()}${p.totalSessions != null ? ' • ${p.totalSessions} sess' : ''})',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _selectedPlan = v;
                            _payingCtrl.text = v.price.toInt().toString();
                            if (v.totalSessions != null) {
                              _sessionsCtrl.text = '${v.totalSessions}';
                            }
                            if (v.trainerId != null) {
                              _selectedTrainerId = v.trainerId;
                            }
                          });
                        }
                      },
                    ),
                    if (_planType == 'PT') ...[
                      const SizedBox(height: 14),
                      if (_loadingTrainers)
                        const LinearProgressIndicator()
                      else
                        DropdownButtonFormField<int>(
                          value: _trainers.any((t) => t.id == _selectedTrainerId)
                              ? _selectedTrainerId
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Assign Trainer *',
                          ),
                          items: _trainers
                              .map(
                                (t) => DropdownMenuItem(
                                  value: t.id,
                                  child: Text(
                                    '${t.name} (${t.trainerCode} • ${t.shiftName ?? 'Morning'})',
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _selectedTrainerId = v),
                        ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _sessionsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Total PT Sessions (e.g. 12, 24, 36)',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextField(
                      controller: _startDateCtrl,
                      readOnly: true,
                      onTap: () => AppDateUtils.pickDateForController(
                        context,
                        _startDateCtrl,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Start Date (DD-MM-YYYY)',
                        suffixIcon: Icon(Icons.calendar_today, size: 18),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Builder(
                      builder: (context) {
                        final summary = _computeRolloverSummary();
                        if (summary == null) return const SizedBox.shrink();
                        final hasRollover = summary.hasRollover;
                        final bg = hasRollover
                            ? const Color(0xFFECFDF3)
                            : const Color(0xFFF8FAFC);
                        final border = hasRollover
                            ? const Color(0xFFABEFC6)
                            : const Color(0xFFE2E8F0);
                        final titleColor = hasRollover
                            ? const Color(0xFF027A48)
                            : AppColors.welcomeTextMain;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    hasRollover
                                        ? Icons.event_available_rounded
                                        : Icons.calendar_month_rounded,
                                    size: 16,
                                    color: titleColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      hasRollover
                                          ? 'Renewal Rollover Summary'
                                          : 'Calculated Plan Validity',
                                      style: TextStyle(
                                        color: titleColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  if (hasRollover)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0F8F70),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        summary.planType == 'PT' &&
                                                summary.carriedSessions > 0
                                            ? '+${summary.carriedDays} Days • +${summary.carriedSessions} Sessions'
                                            : '+${summary.carriedDays} Days',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Final Start Date',
                                          style: TextStyle(
                                            color: AppColors.welcomeTextMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          RenewalRolloverHelper.formatDDMMYYYY(
                                            summary.startDate,
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.welcomeTextMain,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Final End Date',
                                          style: TextStyle(
                                            color: AppColors.welcomeTextMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          RenewalRolloverHelper.formatDDMMYYYY(
                                            summary.endDate,
                                          ),
                                          style: const TextStyle(
                                            color: Color(0xFF0F8F70),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Carried Days',
                                          style: TextStyle(
                                            color: AppColors.welcomeTextMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${summary.carriedDays} Days',
                                          style: TextStyle(
                                            color: summary.carriedDays > 0
                                                ? const Color(0xFF0F8F70)
                                                : AppColors.welcomeTextMain,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (summary.planType == 'PT')
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Final PT Sessions',
                                            style: TextStyle(
                                              color: AppColors.welcomeTextMuted,
                                              fontSize: 11,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            summary.carriedSessions > 0
                                                ? '${summary.finalSessions} (${summary.baseSessions} + ${summary.carriedSessions} carried)'
                                                : '${summary.finalSessions ?? 0}',
                                            style: const TextStyle(
                                              color: Color(0xFFCC8814),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    TextField(
                      controller: _payingCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Paying Amount (₹) • Total ₹$totalPrice',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pending Balance: ₹$pending',
                      style: TextStyle(
                        color: pending > 0
                            ? const Color(0xFFB42318)
                            : const Color(0xFF027A48),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: _paymentMode,
                      decoration:
                          const InputDecoration(labelText: 'Payment Mode'),
                      items: _paymentModes
                          .map((m) =>
                              DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _paymentMode = v);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _planType == 'PT'
                      ? AppColors.warningYellow
                      : AppColors.welcomeTextMain,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _planType == 'PT'
                      ? 'Assign Personal Training Plan'
                      : 'Assign Gym Membership',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
