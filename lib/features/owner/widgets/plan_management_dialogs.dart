import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/network/api_service.dart';
import '../../../data/models/models.dart';
import '../../shared/widgets/rich_text_editor_field.dart';
import '../../shared/widgets/status_alert_dialog.dart';

/// Shared member picker modal so gym owners can assign any Workout or Diet plan
/// directly from the Workout Templates / Diet Templates tabs.
Future<void> showAssignPlanToMemberDialog(
  BuildContext context, {
  required int planId,
  required String planName,
  required bool isWorkout,
}) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _AssignPlanToMemberDialog(
      planId: planId,
      planName: planName,
      isWorkout: isWorkout,
    ),
  );
}

class _AssignPlanToMemberDialog extends StatefulWidget {
  final int planId;
  final String planName;
  final bool isWorkout;

  const _AssignPlanToMemberDialog({
    required this.planId,
    required this.planName,
    required this.isWorkout,
  });

  @override
  State<_AssignPlanToMemberDialog> createState() =>
      _AssignPlanToMemberDialogState();
}

class _AssignPlanToMemberDialogState extends State<_AssignPlanToMemberDialog> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Member> _members = [];
  bool _loading = true;
  bool _assigning = false;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      final list = await ApiService.instance.getAllMembers();
      if (!mounted) return;
      setState(() {
        _members = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiService.extractError(e, fallback: 'Unable to load members.');
        _loading = false;
      });
    }
  }

  Future<void> _assignToMember(Member member) async {
    if (_assigning) return;
    setState(() => _assigning = true);
    try {
      await ApiService.instance.updateMember(
        member.id,
        widget.isWorkout
            ? {'workout_plan_id': widget.planId.toString()}
            : {'diet_plan_id': widget.planId.toString()},
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      await showStatusAlertDialog(
        context,
        title: widget.isWorkout ? 'Workout Assigned' : 'Diet Plan Assigned',
        message: "Successfully assigned '${widget.planName}' to ${member.name}.",
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _assigning = false);
      await showStatusAlertDialog(
        context,
        title: 'Assignment Failed',
        message: ApiService.extractError(e),
        isSuccess: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = _members.where((m) {
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          (m.mobile ?? '').toLowerCase().contains(q) ||
          (m.memberId ?? '').toLowerCase().contains(q);
    }).toList();

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      contentPadding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isWorkout ? 'Assign Workout Plan' : 'Assign Diet Plan',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            widget.planName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.welcomePrimaryContainer,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: 360,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              )
            : _error != null
                ? Center(
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.errorRed,
                        fontSize: 13,
                      ),
                    ),
                  )
                : _members.isEmpty
                    ? const Center(
                        child: Text(
                          'No members found. Add a member first.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _query = v),
                            decoration: const InputDecoration(
                              hintText: 'Search member by name or phone...',
                              prefixIcon: Icon(Icons.search, size: 19),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_assigning)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 8),
                              child: LinearProgressIndicator(
                                color: AppColors.welcomePrimaryContainer,
                              ),
                            ),
                          Expanded(
                            child: filtered.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No matching members.',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, __) =>
                                        const Divider(height: 1),
                                    itemBuilder: (_, i) {
                                      final m = filtered[i];
                                      return ListTile(
                                        dense: true,
                                        enabled: !_assigning,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 2,
                                        ),
                                        leading: CircleAvatar(
                                          radius: 17,
                                          backgroundColor:
                                              const Color(0xFFFCF9F2),
                                          child: Text(
                                            m.name.isNotEmpty
                                                ? m.name[0].toUpperCase()
                                                : 'M',
                                            style: const TextStyle(
                                              color: AppColors
                                                  .welcomePrimaryContainer,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        title: Text(
                                          m.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        subtitle: Text(
                                          m.mobile ??
                                              m.memberId ??
                                              'Member #${m.id}',
                                          style: const TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                        trailing: const Icon(
                                          Icons.chevron_right,
                                          size: 18,
                                          color: AppColors.textMuted,
                                        ),
                                        onTap: () => _assignToMember(m),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
      ),
      actions: [
        TextButton(
          onPressed: _assigning ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

/// Opens the full-screen Workout Plan editor page with rich text formatting.
/// Editing a pre-built master template saves a gym-specific custom copy.
Future<bool> showWorkoutPlanEditorDialog(
  BuildContext context, {
  WorkoutPlan? existing,
}) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => WorkoutPlanEditorScreen(existing: existing),
    ),
  );
  return saved == true;
}

class WorkoutPlanEditorScreen extends StatefulWidget {
  final WorkoutPlan? existing;

  const WorkoutPlanEditorScreen({super.key, this.existing});

  @override
  State<WorkoutPlanEditorScreen> createState() =>
      _WorkoutPlanEditorScreenState();
}

class _WorkoutPlanEditorScreenState extends State<WorkoutPlanEditorScreen> {
  static const List<String> _levels = ['Beginner', 'Intermediate', 'Advanced'];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _exercisesCtrl;
  late String _selectedLevel;
  bool _saving = false;
  String? _validationMsg;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _durationCtrl = TextEditingController(text: existing?.duration ?? '45 mins');
    _exercisesCtrl = TextEditingController(
      text: existing?.exercises ?? '',
    );
    _selectedLevel =
        _levels.contains(existing?.level) ? existing!.level! : _levels.first;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _durationCtrl.dispose();
    _exercisesCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final name = _nameCtrl.text.trim();
    final duration = _durationCtrl.text.trim();
    final exercises = _exercisesCtrl.text.trim();

    if (name.isEmpty || duration.isEmpty || exercises.isEmpty) {
      setState(() {
        _validationMsg = 'Please fill in Name, Duration, and Exercises.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _validationMsg = null;
    });

    try {
      final payload = WorkoutPlan(
        name: name,
        level: _selectedLevel,
        duration: duration,
        exercises: exercises,
      );
      if (_isEditing) {
        await ApiService.instance.updateWorkout(widget.existing!.id, payload);
      } else {
        await ApiService.instance.createWorkout(payload);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _validationMsg = ApiService.extractError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final titleText = _isEditing
        ? (existing!.isMaster ? 'Customize Workout Plan' : 'Edit Workout Plan')
        : 'Add New Workout Plan';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(false),
        ),
        title: Text(titleText),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton(
              onPressed: _saving ? null : _handleSubmit,
              child: Text(
                _saving ? 'Saving...' : 'Save',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isEditing && existing!.isMaster)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA6F4C5)),
                ),
                child: const Text(
                  'Saving edits to a pre-built Master Template creates a separate custom copy under your gym without changing the global default.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF027A48),
                    height: 1.4,
                  ),
                ),
              ),
            if (_validationMsg != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECDCA)),
                ),
                child: Text(
                  _validationMsg!,
                  style: const TextStyle(color: Color(0xFFB42318), fontSize: 12.5),
                ),
              ),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Workout Plan Title *',
                        hintText: 'e.g., Hypertrophy Upper/Lower Split',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedLevel,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Fitness Level',
                            ),
                            items: _levels
                                .map((l) =>
                                    DropdownMenuItem(value: l, child: Text(l)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _selectedLevel = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _durationCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Duration *',
                              hintText: 'e.g., 55 mins',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    RichTextEditorField(
                      controller: _exercisesCtrl,
                      label: 'Workout Structure & Exercises *',
                      hintText:
                          'Example:\nWarmup: 5 mins treadmill\nSquats: 4 sets x 8-10 reps\nBench Press: 3 sets x 10 reps',
                      minLines: 11,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _handleSubmit,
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
                    : const Icon(Icons.check_circle_outline, size: 19),
                label: Text(
                  _isEditing
                      ? (existing!.isMaster
                          ? 'Save as Custom Gym Plan'
                          : 'Save Workout Changes')
                      : 'Create Workout Plan',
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

/// Opens the full-screen Diet Plan editor page with rich text formatting.
/// Editing a pre-built master template saves a gym-specific custom copy.
Future<bool> showDietPlanEditorDialog(
  BuildContext context, {
  DietPlan? existing,
}) async {
  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => DietPlanEditorScreen(existing: existing),
    ),
  );
  return saved == true;
}

class DietPlanEditorScreen extends StatefulWidget {
  final DietPlan? existing;

  const DietPlanEditorScreen({super.key, this.existing});

  @override
  State<DietPlanEditorScreen> createState() => _DietPlanEditorScreenState();
}

class _DietPlanEditorScreenState extends State<DietPlanEditorScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _caloriesCtrl;
  late final TextEditingController _descCtrl;
  bool _saving = false;
  String? _validationMsg;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _caloriesCtrl =
        TextEditingController(text: existing?.calorieTarget ?? '2200 kcal');
    _descCtrl = TextEditingController(
      text: existing?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _caloriesCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final name = _nameCtrl.text.trim();
    final calories = _caloriesCtrl.text.trim();
    final description = _descCtrl.text.trim();

    if (name.isEmpty || calories.isEmpty || description.isEmpty) {
      setState(() {
        _validationMsg =
            'Please fill in Plan Name, Calorie Target, and Meal Details.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _validationMsg = null;
    });

    try {
      final payload = DietPlan(
        name: name,
        calorieTarget: calories,
        description: description,
      );
      if (_isEditing) {
        await ApiService.instance.updateDiet(widget.existing!.id, payload);
      } else {
        await ApiService.instance.createDiet(payload);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _validationMsg = ApiService.extractError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final titleText = _isEditing
        ? (existing!.isMaster ? 'Customize Diet Plan' : 'Edit Diet Plan')
        : 'Add New Diet Plan';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: _saving ? null : () => Navigator.of(context).maybePop(false),
        ),
        title: Text(titleText),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: TextButton(
              onPressed: _saving ? null : _handleSubmit,
              child: Text(
                _saving ? 'Saving...' : 'Save',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isEditing && existing!.isMaster)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA6F4C5)),
                ),
                child: const Text(
                  'Saving edits to a pre-built Master Template creates a separate custom copy under your gym without changing the global default.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF027A48),
                    height: 1.4,
                  ),
                ),
              ),
            if (_validationMsg != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3F2),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFECDCA)),
                ),
                child: Text(
                  _validationMsg!,
                  style: const TextStyle(color: Color(0xFFB42318), fontSize: 12.5),
                ),
              ),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Diet Plan Name *',
                        hintText: 'e.g., Lean Fat Loss Vegetarian Diet',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _caloriesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Daily Calorie & Macro Target *',
                        hintText: 'e.g., 1800 kcal | P: 130g C: 160g F: 55g',
                      ),
                    ),
                    const SizedBox(height: 18),
                    RichTextEditorField(
                      controller: _descCtrl,
                      label: 'Meals, Timings & Nutrition Notes *',
                      hintText:
                          'Example:\n07:30 AM Breakfast: 40g Oats + 25g Whey + Almonds\n01:30 PM Lunch: 150g Paneer / Chicken + 150g Rice + Salad',
                      minLines: 11,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _handleSubmit,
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
                    : const Icon(Icons.check_circle_outline, size: 19),
                label: Text(
                  _isEditing
                      ? (existing!.isMaster
                          ? 'Save as Custom Gym Plan'
                          : 'Save Diet Changes')
                      : 'Create Diet Plan',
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
