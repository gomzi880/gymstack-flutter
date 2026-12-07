import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/utils/html_utils.dart';

/// Exact Flutter replica of `tab_member_diet.xml` and `MainActivity.showMemberDietTab()`.
class MemberDietTab extends StatefulWidget {
  final int memberId;

  const MemberDietTab({super.key, required this.memberId});

  @override
  State<MemberDietTab> createState() => _MemberDietTabState();
}

class _MemberDietTabState extends State<MemberDietTab> {
  String _name = 'Loading diet plan...';
  String _calories = '';
  String _description = '';

  @override
  void initState() {
    super.initState();
    _loadDiet();
  }

  Future<void> _loadDiet() async {
    if (widget.memberId <= 0) return;
    try {
      final profile =
          await ApiService.instance.getMemberProfile(widget.memberId);
      if (!mounted) return;
      final plan = profile.dietPlan;
      if (plan != null) {
        setState(() {
          _name = plan.name;
          _calories =
              'Target: ${plan.calorieTarget ?? "2,000"} kcal per day';
          _description = HtmlUtils.formatPlanContent(
            plan.description,
            fallback: 'No diet details added yet.',
          );
        });
      } else {
        setState(() {
          _name = 'No Diet Plan Assigned';
          _calories = 'Schedule not assigned yet';
          _description =
              'Please contact your trainer to assign a nutrition routine.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _name = 'Diet Routine';
        _calories = 'Offline Mode';
        _description =
            'Could not load the latest diet program: ${ApiService.extractError(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadDiet,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Diet Plan',
              style: TextStyle(
                color: AppColors.textMain,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Calorie targets and meal guidance',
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
                  if (_calories.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      _calories,
                      style: const TextStyle(
                        color: AppColors.primaryBlue,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                  if (_description.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      _description,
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
