import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/models.dart';

/// Gym Owner Membership Plans management screen (View, Create, Edit, Delete).
class MembershipsTab extends StatefulWidget {
  const MembershipsTab({super.key});

  @override
  State<MembershipsTab> createState() => _MembershipsTabState();
}

class _MembershipsTabState extends State<MembershipsTab> {
  List<MembershipPlan> _plans = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() => _loading = true);
    try {
      final plans = await ApiService.instance.getMemberships();
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Membership load error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  Future<void> _openPlanEditor({MembershipPlan? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        fullscreenDialog: true,
        builder: (_) => MembershipPlanEditorScreen(existing: existing),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing != null
                ? 'Membership plan updated!'
                : 'Custom membership plan created!',
          ),
          backgroundColor: const Color(0xFF027A48),
        ),
      );
      _loadPlans();
    }
  }

  Future<void> _deletePlan(MembershipPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Membership Plan?'),
        content: Text(
          "Delete '${plan.name}' (${AppDateUtils.formatINR(plan.price, decimals: 0)} / ${plan.durationMonths} mo)?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ApiService.instance.deleteMembership(plan.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Membership plan deleted.'),
          backgroundColor: Color(0xFF027A48),
        ),
      );
      _loadPlans();
    } catch (e) {
      if (!mounted) return;
      final errMsg = ApiService.extractError(e);
      if (errMsg.toLowerCase().contains('active') ||
          errMsg.toLowerCase().contains('confirm')) {
        final forceDelete = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Plan In Use'),
            content: Text('$errMsg\n\nDo you still want to delete this plan?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB42318),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Delete Anyway'),
              ),
            ],
          ),
        );
        if (forceDelete == true) {
          try {
            await ApiService.instance.deleteMembership(plan.id, confirm: true);
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Membership plan deleted.'),
                backgroundColor: Color(0xFF027A48),
              ),
            );
            _loadPlans();
          } catch (e2) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ApiService.extractError(e2)),
                backgroundColor: const Color(0xFFB42318),
              ),
            );
          }
        }
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errMsg),
          backgroundColor: const Color(0xFFB42318),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Membership Plans',
                      style: TextStyle(
                        color: AppColors.textMain,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_plans.length} configured tier${_plans.length == 1 ? '' : 's'} for member billing',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openPlanEditor(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.welcomeTextMain,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'Add Plan',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.welcomeTextMain,
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadPlans,
                    child: _plans.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 80),
                              Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.card_membership_outlined,
                                      size: 46,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'No custom membership plans yet.',
                                      style: TextStyle(
                                        color: AppColors.textMain,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tap + Add Plan to create custom tiers with price & duration.',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            itemCount: _plans.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final p = _plans[i];
                              final desc = p.description?.trim() ?? '';
                              final isMaster = p.isMasterPlan;
                              return Material(
                                color: AppColors.surfaceWhite,
                                elevation: 1,
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Wrap(
                                                  spacing: 8,
                                                  runSpacing: 4,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Text(
                                                      p.name,
                                                      style: const TextStyle(
                                                        color: AppColors.textMain,
                                                        fontSize: 16,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: isMaster
                                                            ? const Color(0xFF344054)
                                                            : const Color(0xFFECFDF3),
                                                        borderRadius:
                                                            BorderRadius.circular(6),
                                                        border: isMaster
                                                            ? null
                                                            : Border.all(
                                                                color: const Color(
                                                                    0xFFA6F4C5),
                                                              ),
                                                      ),
                                                      child: Text(
                                                        isMaster
                                                            ? 'MASTER'
                                                            : 'CUSTOM',
                                                        style: TextStyle(
                                                          color: isMaster
                                                              ? Colors.white
                                                              : const Color(
                                                                  0xFF027A48),
                                                          fontSize: 9.5,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 5),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 9,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                        0xFFF1F5F9),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                  child: Text(
                                                    '${p.durationMonths} ${p.durationMonths == 1 ? 'Month' : 'Months'} Validity',
                                                    style: const TextStyle(
                                                      color: Color(0xFF334155),
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 11,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFECFDF3),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              border: Border.all(
                                                color: const Color(0xFFA6F4C5),
                                              ),
                                            ),
                                            child: Text(
                                              AppDateUtils.formatINR(
                                                p.price,
                                                decimals: 0,
                                              ),
                                              style: const TextStyle(
                                                color: Color(0xFF027A48),
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (desc.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Text(
                                          desc,
                                          style: const TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 12.5,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 12),
                                      if (isMaster)
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8FAFC),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: const Row(
                                            children: [
                                              Icon(
                                                Icons.lock_outline_rounded,
                                                size: 14,
                                                color: Color(0xFF475569),
                                              ),
                                              SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  'Master Plan • Read-only (cannot be deleted)',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: Color(0xFF475569),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      else
                                        Row(
                                          children: [
                                            Expanded(
                                              child: SizedBox(
                                                height: 36,
                                                child: OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _openPlanEditor(existing: p),
                                                  style: OutlinedButton.styleFrom(
                                                    foregroundColor:
                                                        AppColors.welcomeTextMain,
                                                    side: const BorderSide(
                                                      color: Color(0xFFCBD5E1),
                                                    ),
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                    ),
                                                  ),
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                    size: 15,
                                                  ),
                                                  label: const Text(
                                                    'Edit Plan',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            SizedBox(
                                              height: 36,
                                              child: OutlinedButton.icon(
                                                onPressed: () => _deletePlan(p),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      const Color(0xFFB42318),
                                                  backgroundColor:
                                                      const Color(0xFFFEF3F2),
                                                  side: const BorderSide(
                                                    color: Color(0xFFFECDCA),
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(8),
                                                  ),
                                                ),
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  size: 15,
                                                ),
                                                label: const Text(
                                                  'Delete',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen Add / Edit Custom Membership Plan page with explicit Back button.
class MembershipPlanEditorScreen extends StatefulWidget {
  final MembershipPlan? existing;

  const MembershipPlanEditorScreen({super.key, this.existing});

  @override
  State<MembershipPlanEditorScreen> createState() =>
      _MembershipPlanEditorScreenState();
}

class _MembershipPlanEditorScreenState
    extends State<MembershipPlanEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _sessionsCtrl;
  late final TextEditingController _featuresCtrl;
  String _planType = 'GYM';
  List<TrainerProfile> _trainers = [];
  int? _selectedTrainerId;
  bool _saving = false;
  String? _errorMsg;

  static const List<int> _quickDurations = [1, 3, 6, 12];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _planType = e?.planType ?? 'GYM';
    _selectedTrainerId = e?.trainerId;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _priceCtrl = TextEditingController(
      text: e != null ? e.price.toStringAsFixed(0) : '',
    );
    _durationCtrl = TextEditingController(
      text: e != null ? '${e.durationMonths}' : '1',
    );
    _sessionsCtrl = TextEditingController(
      text: e?.totalSessions != null ? '${e!.totalSessions}' : '12',
    );
    _featuresCtrl = TextEditingController(text: e?.description ?? '');
    _loadTrainers();
  }

  Future<void> _loadTrainers() async {
    try {
      final list = await ApiService.instance.getTrainers();
      if (!mounted) return;
      setState(() {
        _trainers =
            list.where((t) => t.status.toUpperCase() == 'ACTIVE').toList();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _durationCtrl.dispose();
    _sessionsCtrl.dispose();
    _featuresCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameCtrl.text.trim();
    final price = double.tryParse(_priceCtrl.text.trim()) ?? -1;
    final duration = int.tryParse(_durationCtrl.text.trim()) ?? 1;
    final sessions =
        _planType == 'PT' ? int.tryParse(_sessionsCtrl.text.trim()) : null;
    final features = _featuresCtrl.text.trim();

    if (price < 0 || duration < 1) {
      setState(() {
        _errorMsg = 'Please enter a valid price and duration (>= 1 month).';
      });
      return;
    }

    setState(() {
      _saving = true;
      _errorMsg = null;
    });

    try {
      final payload = MembershipPlan(
        name: name,
        planType: _planType,
        trainerId: _planType == 'PT' ? _selectedTrainerId : null,
        totalSessions: sessions,
        price: price,
        durationMonths: duration,
        description: features.isEmpty ? null : features,
      );
      if (widget.existing != null) {
        await ApiService.instance.updateMembership(widget.existing!.id, payload);
      } else {
        await ApiService.instance.createMembership(payload);
      }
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
    final isEditing = widget.existing != null;
    final currentDuration = int.tryParse(_durationCtrl.text.trim()) ?? 0;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(false),
        ),
        title: Text(
          isEditing ? 'Edit Membership Plan' : 'Create Membership Plan',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_errorMsg != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECDCA)),
                  ),
                  child: Text(
                    _errorMsg!,
                    style: const TextStyle(
                      color: Color(0xFFB42318),
                      fontSize: 12.5,
                    ),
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
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const SizedBox(
                                width: double.infinity,
                                child: Text(
                                  'Gym Membership (GYM)',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12),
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
                              onSelected: (_) =>
                                  setState(() => _planType = 'GYM'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              label: const SizedBox(
                                width: double.infinity,
                                child: Text(
                                  'Personal Training (PT)',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12),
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
                              onSelected: (_) =>
                                  setState(() => _planType = 'PT'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          labelText: 'Plan Name *',
                          hintText: _planType == 'PT'
                              ? 'e.g., 24-Session Personal Training'
                              : 'e.g., Gold Quarterly, VIP Transformation',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Plan name is required'
                            : null,
                      ),
                      if (_planType == 'PT') ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _sessionsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Total PT Sessions *',
                            hintText: 'e.g., 12, 24, 36',
                          ),
                          validator: (v) {
                            if (_planType != 'PT') return null;
                            final s = int.tryParse(v?.trim() ?? '');
                            if (s == null || s < 1) {
                              return 'Enter total PT sessions (>= 1)';
                            }
                            return null;
                          },
                        ),
                        if (_trainers.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          DropdownButtonFormField<int?>(
                            value: _trainers.any((t) => t.id == _selectedTrainerId)
                                ? _selectedTrainerId
                                : null,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Default Trainer (Optional)',
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Any Active Trainer'),
                              ),
                              ..._trainers.map(
                                (t) => DropdownMenuItem<int?>(
                                  value: t.id,
                                  child: Text('${t.name} (${t.trainerCode})'),
                                ),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => _selectedTrainerId = v),
                          ),
                        ],
                      ],
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _priceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Price (₹ INR) *',
                          hintText: 'e.g., 2500',
                          prefixText: '₹ ',
                        ),
                        validator: (v) {
                          final parsed = double.tryParse(v?.trim() ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'Enter a valid price';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Quick Select Duration',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF344054),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _quickDurations.map((months) {
                          final selected = currentDuration == months;
                          return ChoiceChip(
                            label: Text(
                              '$months ${months == 1 ? 'Month' : 'Months'}',
                            ),
                            selected: selected,
                            selectedColor: AppColors.welcomeTextMain,
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : AppColors.textMain,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            onSelected: (_) {
                              setState(() {
                                _durationCtrl.text = '$months';
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _durationCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Duration / Validity (Months) *',
                          hintText: 'Enter number of months (e.g. 1, 3, 6, 12)',
                        ),
                        validator: (v) {
                          final m = int.tryParse(v?.trim() ?? '');
                          if (m == null || m < 1) {
                            return 'Enter at least 1 month';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _featuresCtrl,
                        minLines: 4,
                        maxLines: 7,
                        decoration: const InputDecoration(
                          labelText: 'Features & Benefits (Optional)',
                          hintText:
                              'e.g., Full gym floor access, locker room, 2 body composition scans/month',
                          alignLabelWithHint: true,
                        ),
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
                    backgroundColor: AppColors.welcomeTextMain,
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
                      : const Icon(Icons.save_outlined, size: 19),
                  label: Text(
                    isEditing ? 'Save Plan Changes' : 'Create Membership Plan',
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
      ),
    );
  }
}
