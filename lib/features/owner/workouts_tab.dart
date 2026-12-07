import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/image_url_helper.dart';
import '../../data/models/models.dart';
import '../shared/widgets/plan_details_dialog.dart';

/// Exact Flutter replica of `tab_workouts.xml` + `item_workout.xml` + `WorkoutsAdapter.kt`.
class WorkoutsTab extends StatefulWidget {
  const WorkoutsTab({super.key});

  @override
  State<WorkoutsTab> createState() => _WorkoutsTabState();
}

class _WorkoutsTabState extends State<WorkoutsTab> {
  List<WorkoutPlan> _allWorkouts = [];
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

  List<WorkoutPlan> get _filteredWorkouts {
    if (_activeFilter == 'All') return _allWorkouts;
    return _allWorkouts
        .where((w) => (w.level ?? '').toLowerCase() == _activeFilter.toLowerCase())
        .toList();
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
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Design and configure client workout routine templates',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: 'All',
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
                  label: 'Advanced',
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
                                    SizedBox(
                                      width: double.infinity,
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
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                        ),
                                        child: const Text(
                                          'VIEW PLAN',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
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
