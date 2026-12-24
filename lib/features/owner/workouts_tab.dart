import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/image_url_helper.dart';
import '../../data/models/models.dart';
import '../shared/widgets/plan_details_dialog.dart';
import 'widgets/plan_management_dialogs.dart';

/// Exact Flutter replica of `tab_workouts.xml` + `item_workout.xml` + `WorkoutsAdapter.kt`.
class WorkoutsTab extends StatefulWidget {
  const WorkoutsTab({super.key});

  @override
  State<WorkoutsTab> createState() => _WorkoutsTabState();
}

class _WorkoutsTabState extends State<WorkoutsTab> {
  List<WorkoutPlan> _allWorkouts = [];
  String _activeSourceFilter = 'All'; // All | Default | Custom
  String _activeFilter = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadWorkouts();
  }

  Future<void> _loadWorkouts() async {
    setState(() => _loading = true);
    try {
      final list = await ApiService.instance.getWorkouts();
      if (!mounted) return;
      setState(() {
        _allWorkouts = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Workouts templates error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  Future<void> _openCreateWorkout() async {
    final created = await showWorkoutPlanEditorDialog(context);
    if (created && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Workout plan created successfully!'),
          backgroundColor: Color(0xFF027A48),
        ),
      );
      _loadWorkouts();
    }
  }

  Future<void> _openEditWorkout(WorkoutPlan plan) async {
    final saved = await showWorkoutPlanEditorDialog(context, existing: plan);
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            plan.isMaster
                ? 'Saved as your custom gym workout plan!'
                : 'Workout plan updated!',
          ),
          backgroundColor: const Color(0xFF027A48),
        ),
      );
      _loadWorkouts();
    }
  }

  Future<void> _confirmAndDeleteWorkout(WorkoutPlan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Custom Workout Plan?'),
        content: Text(
          "Delete '${plan.name}'? Members currently assigned to this plan will have it cleared.",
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
      await ApiService.instance.deleteWorkout(plan.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Custom workout plan deleted.'),
          backgroundColor: Color(0xFF027A48),
        ),
      );
      _loadWorkouts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ApiService.extractError(e)),
          backgroundColor: const Color(0xFFB42318),
        ),
      );
    }
  }

  List<WorkoutPlan> get _filteredWorkouts {
    return _allWorkouts.where((w) {
      if (_activeSourceFilter == 'Default' && !w.isMaster) return false;
      if (_activeSourceFilter == 'Custom' && w.isMaster) return false;
      if (_activeFilter != 'All' &&
          (w.level ?? '').toLowerCase() != _activeFilter.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredWorkouts;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Workout Templates',
            style: TextStyle(
              color: AppColors.textMain,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Pre-built & custom workout plans ready to assign',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton.icon(
              onPressed: _openCreateWorkout,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.welcomePrimaryContainer,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'Add New Workout Plan',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Default Templates vs My Custom Gym Plans filter
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: 'All (${_allWorkouts.length})',
                  selected: _activeSourceFilter == 'All',
                  leftRounded: true,
                  onTap: () => setState(() => _activeSourceFilter = 'All'),
                ),
                const SizedBox(width: 4),
                _FilterPill(
                  label:
                      'Default Templates (${_allWorkouts.where((w) => w.isMaster).length})',
                  selected: _activeSourceFilter == 'Default',
                  onTap: () => setState(() => _activeSourceFilter = 'Default'),
                ),
                const SizedBox(width: 4),
                _FilterPill(
                  label:
                      'My Custom Gym Plans (${_allWorkouts.where((w) => !w.isMaster).length})',
                  selected: _activeSourceFilter == 'Custom',
                  rightRounded: true,
                  onTap: () => setState(() => _activeSourceFilter = 'Custom'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Level Filter (Beginner, Intermediate, Professional / Advanced)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: 'All Levels',
                  selected: _activeFilter == 'All',
                  leftRounded: true,
                  onTap: () => setState(() => _activeFilter = 'All'),
                ),
                const SizedBox(width: 4),
                _FilterPill(
                  label: 'Beginner',
                  selected: _activeFilter == 'Beginner',
                  onTap: () => setState(() => _activeFilter = 'Beginner'),
                ),
                const SizedBox(width: 4),
                _FilterPill(
                  label: 'Intermediate',
                  selected: _activeFilter == 'Intermediate',
                  onTap: () => setState(() => _activeFilter = 'Intermediate'),
                ),
                const SizedBox(width: 4),
                _FilterPill(
                  label: 'Professional',
                  selected: _activeFilter == 'Advanced',
                  rightRounded: true,
                  onTap: () => setState(() => _activeFilter = 'Advanced'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.primaryBlue),
                  )
                : RefreshIndicator(
                    onRefresh: _loadWorkouts,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final w = filtered[index];
                        final level = w.level ?? 'Beginner';
                        final bannerUrl = ImageUrlHelper.workoutBannerUrl(
                          level,
                          name: w.name,
                        );
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceWhite,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borderLight),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0D000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: 120,
                                width: double.infinity,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CachedNetworkImage(
                                      imageUrl: bannerUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Image.asset(
                                        'assets/images/welcome_hero.png',
                                        fit: BoxFit.cover,
                                      ),
                                      errorWidget: (_, __, ___) => Image.asset(
                                        'assets/images/welcome_hero.png',
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 12,
                                      left: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: const BoxDecoration(
                                          color: AppColors.primaryBlue,
                                          borderRadius: BorderRadius.only(
                                            topRight: Radius.circular(16),
                                            bottomRight: Radius.circular(16),
                                          ),
                                        ),
                                        child: Text(
                                          level.toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 12,
                                      right: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: w.isMaster
                                              ? const Color(0xE6344054)
                                              : const Color(0xFF027A48),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          w.isMaster ? 'MASTER' : 'CUSTOM',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      w.name,
                                      style: const TextStyle(
                                        color: AppColors.textMain,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star,
                                          size: 14,
                                          color: AppColors.warningYellow,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          level,
                                          style: const TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                        Container(
                                          width: 1,
                                          height: 10,
                                          color: AppColors.borderLight,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                        ),
                                        const Icon(
                                          Icons.calendar_today,
                                          size: 13,
                                          color: AppColors.warningYellow,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          w.duration ?? '45 mins',
                                          style: const TextStyle(
                                            color: AppColors.textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: SizedBox(
                                            height: 36,
                                            child: ElevatedButton(
                                              onPressed: () {
                                                showPlanDetailsDialog(
                                                  context,
                                                  title: w.name,
                                                  badge: level,
                                                  contentHtml: w.exercises ??
                                                      'No exercises details provided.',
                                                );
                                              },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.warningYellow,
                                                foregroundColor: Colors.white,
                                                elevation: 0,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                              child: const Text(
                                                'VIEW',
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
                                          flex: 3,
                                          child: SizedBox(
                                            height: 36,
                                            child: OutlinedButton.icon(
                                              onPressed: () =>
                                                  _openEditWorkout(w),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: AppColors
                                                    .welcomePrimaryContainer,
                                                side: const BorderSide(
                                                  color: AppColors
                                                      .welcomePrimaryContainer,
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 14,
                                              ),
                                              label: const Text(
                                                'EDIT',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (!w.isMaster) ...[
                                          const SizedBox(width: 6),
                                          SizedBox(
                                            height: 36,
                                            child: OutlinedButton(
                                              onPressed: () =>
                                                  _confirmAndDeleteWorkout(w),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    const Color(0xFFB42318),
                                                backgroundColor:
                                                    const Color(0xFFFEF3F2),
                                                side: const BorderSide(
                                                  color: Color(0xFFFECDCA),
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.delete_outline,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(width: 8),
                                        Expanded(
                                          flex: 4,
                                          child: SizedBox(
                                            height: 36,
                                            child: ElevatedButton.icon(
                                              onPressed: () =>
                                                  showAssignPlanToMemberDialog(
                                                context,
                                                planId: w.id,
                                                planName: w.name,
                                                isWorkout: true,
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    AppColors.primaryBlue,
                                                foregroundColor: Colors.white,
                                                elevation: 0,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.person_add_alt_1_outlined,
                                                size: 14,
                                              ),
                                              label: const Text(
                                                'ASSIGN',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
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

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool leftRounded;
  final bool rightRounded;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    this.leftRounded = false,
    this.rightRounded = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.only(
      topLeft: leftRounded ? const Radius.circular(16) : Radius.zero,
      bottomLeft: leftRounded ? const Radius.circular(16) : Radius.zero,
      topRight: rightRounded ? const Radius.circular(16) : Radius.zero,
      bottomRight: rightRounded ? const Radius.circular(16) : Radius.zero,
    );
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryBlue
              : AppColors.welcomeSurfaceLowest,
          borderRadius: radius,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.mutedIconGrey,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
