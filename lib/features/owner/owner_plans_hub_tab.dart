import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import 'diets_tab.dart';
import 'memberships_tab.dart';
import 'workouts_tab.dart';

/// Unified Plans Hub tab for the 3rd Bottom Navigation item ("Plans"),
/// giving 1-tap switching across Membership Plans, Workout Plans, and Diet Plans.
class OwnerPlansHubTab extends StatefulWidget {
  final int initialSectionIndex;

  const OwnerPlansHubTab({
    super.key,
    this.initialSectionIndex = 0,
  });

  @override
  State<OwnerPlansHubTab> createState() => _OwnerPlansHubTabState();
}

class _OwnerPlansHubTabState extends State<OwnerPlansHubTab> {
  late int _sectionIndex;

  @override
  void initState() {
    super.initState();
    _sectionIndex = widget.initialSectionIndex.clamp(0, 2);
  }

  @override
  void didUpdateWidget(covariant OwnerPlansHubTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSectionIndex != oldWidget.initialSectionIndex) {
      setState(() => _sectionIndex = widget.initialSectionIndex.clamp(0, 2));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: AppColors.surfaceWhite,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              _SegmentTab(
                label: 'Memberships',
                selected: _sectionIndex == 0,
                onTap: () => setState(() => _sectionIndex = 0),
              ),
              const SizedBox(width: 8),
              _SegmentTab(
                label: 'Workouts',
                selected: _sectionIndex == 1,
                onTap: () => setState(() => _sectionIndex = 1),
              ),
              const SizedBox(width: 8),
              _SegmentTab(
                label: 'Diets',
                selected: _sectionIndex == 2,
                onTap: () => setState(() => _sectionIndex = 2),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0x14000000)),
        Expanded(
          child: IndexedStack(
            index: _sectionIndex,
            children: const [
              MembershipsTab(),
              WorkoutsTab(),
              DietsTab(),
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryBlue
                : AppColors.welcomeSurfaceContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? Colors.white : AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
