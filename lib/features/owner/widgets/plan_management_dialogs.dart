import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/network/api_service.dart';
import '../../../core/utils/html_utils.dart';
import '../../../data/models/models.dart';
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

/// Modal dialog for creating a new Workout Plan or editing/customizing a template.
/// Editing a pre-built master template saves a gym-specific custom copy on the backend.
Future<bool> showWorkoutPlanEditorDialog(
  BuildContext context, {
  WorkoutPlan? existing,
}) async {
  final isEditing = existing != null;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final durationCtrl =
      TextEditingController(text: existing?.duration ?? '45 mins');
  final exercisesCtrl = TextEditingController(
    text: existing != null
        ? HtmlUtils.formatPlanContent(existing.exercises)
        : '',
  );

  const levels = ['Beginner', 'Intermediate', 'Advanced'];
  var selectedLevel =
      levels.contains(existing?.level) ? existing!.level! : levels.first;

  var saving = false;
  String? validationMsg;

  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final size = MediaQuery.of(ctx).size;
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> handleSubmit() async {
            final name = nameCtrl.text.trim();
            final duration = durationCtrl.text.trim();
            final exercises = exercisesCtrl.text.trim();

            if (name.isEmpty || duration.isEmpty || exercises.isEmpty) {
              setDialogState(() {
                validationMsg = 'Please fill in Name, Duration, and Exercises.';
              });
              return;
            }

            setDialogState(() {
              saving = true;
              validationMsg = null;
            });

            try {
              final draft = WorkoutPlan(
                id: existing?.id ?? 0,
                name: name,
                level: selectedLevel,
                duration: duration,
                exercises: exercises,
              );
              if (isEditing) {
                await ApiService.instance.updateWorkout(existing.id, draft);
              } else {
                await ApiService.instance.createWorkout(draft);
              }
              if (ctx.mounted) {
                Navigator.of(ctx).pop(true);
              }
            } catch (e) {
              if (ctx.mounted) {
                setDialogState(() {
                  saving = false;
                  validationMsg = ApiService.extractError(
                    e,
                    fallback: 'Could not save workout plan.',
                  );
                });
              }
            }
          }

          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 16,
            ),
            titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              isEditing
                  ? (existing.isMaster
                      ? 'Customize Master Workout'
                      : 'Edit Workout Plan')
                  : 'Add New Workout Plan',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            content: SizedBox(
              width: size.width,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: size.height * 0.7),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (existing?.isMaster == true) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCF9F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFEADFCD)),
                          ),
                          child: const Text(
                            'Saving edits creates your own custom copy for your gym without altering the global template.',
                            style: TextStyle(
                              color: AppColors.welcomePrimaryContainer,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (validationMsg != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFECDCA)),
                          ),
                          child: Text(
                            validationMsg!,
                            style: const TextStyle(
                              color: Color(0xFFB42318),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Workout Plan Name',
                          hintText: 'e.g., Lean Hypertrophy 4-Day Split',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: selectedLevel,
                        decoration: const InputDecoration(
                          labelText: 'Fitness Level',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                        items: levels
                            .map((lvl) => DropdownMenuItem<String>(
                                  value: lvl,
                                  child: Text(lvl),
                                ))
                            .toList(),
                        onChanged: saving
                            ? null
                            : (v) {
                                if (v != null) {
                                  setDialogState(() => selectedLevel = v);
                                }
                              },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: durationCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Session Duration',
                          hintText: 'e.g., 50 mins',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: exercisesCtrl,
                        minLines: 6,
                        maxLines: 11,
                        decoration: const InputDecoration(
                          labelText: 'Days, Exercises, Sets & Reps',
                          hintText:
                              'Day 1: Push Focus\n• Bench Press: 4 sets × 8-10 reps\n• Overhead Press: 3 sets × 10 reps',
                          alignLabelWithHint: true,
                          contentPadding: EdgeInsets.all(14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: saving ? null : handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.welcomePrimaryContainer,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(110, 42),
                ),
                child: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        isEditing
                            ? (existing.isMaster
                                ? 'Save Custom Copy'
                                : 'Save Changes')
                            : 'Create Plan',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          );
        },
      );
    },
  );

  nameCtrl.dispose();
  durationCtrl.dispose();
  exercisesCtrl.dispose();
  return saved == true;
}

/// Modal dialog for creating a new Diet Plan or editing/customizing a template.
/// Editing a pre-built master template saves a gym-specific custom copy on the backend.
Future<bool> showDietPlanEditorDialog(
  BuildContext context, {
  DietPlan? existing,
}) async {
  final isEditing = existing != null;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final caloriesCtrl =
      TextEditingController(text: existing?.calorieTarget ?? '2000 kcal');
  final descCtrl = TextEditingController(
    text: existing != null
        ? HtmlUtils.stripHtml(existing.description ?? '')
        : '',
  );

  const presets = <String, String>{
    'Weight Loss': '1600 kcal',
    'Fat Loss & Toning': '1750 kcal',
    'Maintenance': '2200 kcal',
    'Weight Gain': '3000 kcal',
  };

  var saving = false;
  String? validationMsg;

  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final size = MediaQuery.of(ctx).size;
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> handleSubmit() async {
            final name = nameCtrl.text.trim();
            final calories = caloriesCtrl.text.trim();
            final description = descCtrl.text.trim();

            if (name.isEmpty || calories.isEmpty || description.isEmpty) {
              setDialogState(() {
                validationMsg =
                    'Please fill in Plan Name, Calorie Target, and Meal Details.';
              });
              return;
            }

            setDialogState(() {
              saving = true;
              validationMsg = null;
            });

            try {
              final draft = DietPlan(
                id: existing?.id ?? 0,
                name: name,
                calorieTarget: calories,
                description: description,
              );
              if (isEditing) {
                await ApiService.instance.updateDiet(existing.id, draft);
              } else {
                await ApiService.instance.createDiet(draft);
              }
              if (ctx.mounted) {
                Navigator.of(ctx).pop(true);
              }
            } catch (e) {
              if (ctx.mounted) {
                setDialogState(() {
                  saving = false;
                  validationMsg = ApiService.extractError(
                    e,
                    fallback: 'Could not save diet plan.',
                  );
                });
              }
            }
          }

          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 16,
            ),
            titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              isEditing
                  ? (existing.isMaster
                      ? 'Customize Master Diet'
                      : 'Edit Diet Plan')
                  : 'Add New Diet Plan',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            content: SizedBox(
              width: size.width,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: size.height * 0.7),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (existing?.isMaster == true) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCF9F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFEADFCD)),
                          ),
                          child: const Text(
                            'Saving edits creates your own custom copy for your gym without altering the global template.',
                            style: TextStyle(
                              color: AppColors.welcomePrimaryContainer,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (validationMsg != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFECDCA)),
                          ),
                          child: Text(
                            validationMsg!,
                            style: const TextStyle(
                              color: Color(0xFFB42318),
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Diet Plan Name',
                          hintText: 'e.g., Weight Loss High Protein 1700',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Quick Goal Preset',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: presets.entries.map((entry) {
                          return ActionChip(
                            label: Text(
                              entry.key,
                              style: const TextStyle(fontSize: 11),
                            ),
                            backgroundColor: const Color(0xFFFCF9F2),
                            side: const BorderSide(color: Color(0xFFEADFCD)),
                            onPressed: saving
                                ? null
                                : () {
                                    caloriesCtrl.text = entry.value;
                                  },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: caloriesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Daily Calorie Target',
                          hintText: 'e.g., 1750 kcal or 3000 kcal',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: descCtrl,
                        minLines: 6,
                        maxLines: 11,
                        decoration: const InputDecoration(
                          labelText: 'Meal Schedule, Timings & Macros',
                          hintText:
                              'Breakfast (8:30 AM): 4 egg whites + oats\nLunch (1:30 PM): Grilled chicken/paneer + rice + salad\nDinner (8:00 PM): Stir-fried protein + greens',
                          alignLabelWithHint: true,
                          contentPadding: EdgeInsets.all(14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: saving ? null : handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.welcomePrimaryContainer,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(110, 42),
                ),
                child: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        isEditing
                            ? (existing.isMaster
                                ? 'Save Custom Copy'
                                : 'Save Changes')
                            : 'Create Plan',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          );
        },
      );
    },
  );

  nameCtrl.dispose();
  caloriesCtrl.dispose();
  descCtrl.dispose();
  return saved == true;
}
