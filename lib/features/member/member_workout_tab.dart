import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/html_utils.dart';

/// Exact Flutter replica of `tab_member_workout.xml` and `MainActivity.showMemberWorkoutTab()`.
class MemberWorkoutTab extends StatefulWidget {
  final int memberId;

  const MemberWorkoutTab({super.key, required this.memberId});

  @override
  State<MemberWorkoutTab> createState() => _MemberWorkoutTabState();
}

class _MemberWorkoutTabState extends State<MemberWorkoutTab> {
  String _name = 'Loading workout routine...';
  String _level = '';
  String _exercises = '';

  @override
  void initState() {
    super.initState();
    _loadWorkout();
  }

  Future<void> _loadWorkout() async {
    if (widget.memberId <= 0) return;
    try {
      final profile =
          await ApiService.instance.getMemberProfile(widget.memberId);
      if (!mounted) return;
      final plan = profile.workoutPlan;
      if (plan != null) {
        setState(() {
          _name = plan.name;
          _level =
              'Level: ${plan.level ?? "Beginner"} | Duration: ${plan.duration ?? "60 min"}';
          _exercises = HtmlUtils.formatPlanContent(
            plan.exercises,
            fallback: 'No exercise routines added yet.',
          );
        });
      } else {
        setState(() {
          _name = 'No Workout Plan Assigned';
          _level = 'Templates not assigned yet';
          _exercises =
              'Please contact your trainer to assign a workout routine.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _name = 'Workout Routine';
        _level = 'Offline Mode';
        _exercises =
            'Could not load the latest routine: ${ApiService.extractError(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadWorkout,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Workout Routine',
              style: TextStyle(
                color: AppColors.textMain,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              "Follow your trainer's assigned fitness roadmap",
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 24),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _name,
                    style: const TextStyle(
                      color: AppColors.textMain,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_level.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      _level,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                  if (_exercises.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      _exercises,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                        height: 1.5,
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
