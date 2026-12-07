import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../data/models/models.dart';
import 'pending_dues_screen.dart';

/// Exact Flutter replica of `tab_overview.xml` and `MainActivity.showOverviewTab()`.
class OverviewTab extends StatefulWidget {
  final VoidCallback onAddMemberTap;
  final VoidCallback onWorkoutsTap;
  final VoidCallback onDietsTap;
  final VoidCallback onSendAlertShortcutTap;
  final void Function(String tabKey)? onNavigateTab;

  const OverviewTab({
    super.key,
    required this.onAddMemberTap,
    required this.onWorkoutsTap,
    required this.onDietsTap,
    required this.onSendAlertShortcutTap,
    this.onNavigateTab,
  });

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  bool _loading = true;
  StatsDetails? _stats;
  List<MapEntry<String, int>> _mixEntries = [];
  int _mixTotal = 0;

  @override
  void initState() {
    super.initState();
    _loadOverviewStats();
  }

  Future<void> _loadOverviewStats() async {
    setState(() => _loading = true);
    try {
      final statsRes = await ApiService.instance.getDashboardStats();
      final members = await ApiService.instance.getAllMembers();

      final plans = members
          .map((m) => m.membershipName)
          .whereType<String>()
          .where((s) => s.trim().isNotEmpty)
          .toList();

      final counts = <String, int>{};
      for (final p in plans) {
        counts[p] = (counts[p] ?? 0) + 1;
      }
      final sorted = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      if (!mounted) return;
      setState(() {
        _stats = statsRes.stats;
        _mixEntries = sorted;
        _mixTotal = plans.length;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stats API error: ${ApiService.extractError(e)}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalMembers = _stats?.totalMembers ?? 0;
    final activeMembers = _stats?.activeMembers ?? 0;
    final monthlyRev = (_stats?.revenueCollected ?? 0).toInt();
    final pendingDues = ((_stats?.totalInvoiced ?? 0) - (_stats?.revenueCollected ?? 0)).toInt();

    return RefreshIndicator(
      onRefresh: _loadOverviewStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            const Text(
              "Good morning, Admin. Here's your GYM status.",
              style: TextStyle(
                color: AppColors.welcomeTextMuted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            // Header Action Buttons
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: widget.onAddMemberTap,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text(
                        'Add Member',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.welcomePrimaryContainer,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Report exported successfully!'),
                          ),
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.welcomeTextMain,
                        side: const BorderSide(
                          color: AppColors.welcomeTextMain,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Export Report',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Bento Grid 2x2 Metric Cards
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MetricCard(
                    title: 'Total Members',
                    badgeText: '+4% vs mo',
                    badgeColor: AppColors.successGreen,
                    value: '$totalMembers',
                    valueSize: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    title: 'Active Today',
                    badgeText: 'Active Now',
                    badgeColor: AppColors.welcomePrimary,
                    value: '$activeMembers',
                    valueSize: 26,
                    showProgress: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MetricCard(
                    title: 'Monthly Revenue',
                    value: '₹$monthlyRev',
                    valueSize: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final tabKey = await Navigator.of(context).push<String>(
                        MaterialPageRoute(
                          builder: (_) => const PendingDuesScreen(),
                        ),
                      );
                      if (tabKey != null && widget.onNavigateTab != null) {
                        widget.onNavigateTab!(tabKey);
                      }
                    },
                    child: _MetricCard(
                      title: 'Pending Dues',
                      value: '₹$pendingDues',
                      valueColor: AppColors.errorRed,
                      valueSize: 22,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Quick Actions Panel
            Material(
              color: AppColors.welcomeSurfaceLowest,
              elevation: 2,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'QUICK ACTIONS',
                      style: TextStyle(
                        color: AppColors.welcomePrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickActionTile(
                            icon: Icons.person_add_alt_1,
                            label: 'Add Member',
                            onTap: widget.onAddMemberTap,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickActionTile(
                            icon: Icons.fitness_center,
                            label: 'Add Workout',
                            onTap: widget.onWorkoutsTap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickActionTile(
                            icon: Icons.restaurant_menu,
                            label: 'Add Diet',
                            onTap: widget.onDietsTap,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickActionTile(
                            icon: Icons.send,
                            label: 'Send Alert',
                            onTap: widget.onSendAlertShortcutTap,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Membership Mix Panel
            Material(
              color: AppColors.welcomeSurfaceLowest,
              elevation: 2,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MEMBERSHIP MIX',
                      style: TextStyle(
                        color: AppColors.welcomeTextMain,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ..._buildMixRows(),
                  ],
                ),
              ),
            ),
            if (_loading) ...[
              const SizedBox(height: 24),
              const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildMixRows() {
    if (_mixTotal == 0) {
      return const [
        _MixRow(
          name: 'Premium Elite',
          percent: 0,
          barColor: AppColors.welcomePrimaryContainer,
        ),
        SizedBox(height: 12),
        _MixRow(
          name: 'Standard Growth',
          percent: 0,
          barColor: AppColors.welcomePrimary,
        ),
        SizedBox(height: 12),
        _MixRow(
          name: 'Weekend Warrior',
          percent: 0,
          barColor: AppColors.welcomeTextMuted,
        ),
      ];
    }

    final colors = [
      AppColors.welcomePrimaryContainer,
      AppColors.welcomePrimary,
      AppColors.welcomeTextMuted,
    ];

    final rows = <Widget>[];
    for (var i = 0; i < 3; i++) {
      if (i > 0) rows.add(const SizedBox(height: 12));
      if (i < _mixEntries.length) {
        final entry = _mixEntries[i];
        final pct = (entry.value * 100) ~/ _mixTotal;
        rows.add(_MixRow(name: entry.key, percent: pct, barColor: colors[i]));
      } else {
        rows.add(_MixRow(name: '-', percent: 0, barColor: colors[i]));
      }
    }
    return rows;
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String? badgeText;
  final Color? badgeColor;
  final String value;
  final Color valueColor;
  final double valueSize;
  final bool showProgress;

  const _MetricCard({
    required this.title,
    this.badgeText,
    this.badgeColor,
    required this.value,
    this.valueColor = AppColors.welcomeTextMain,
    this.valueSize = 24,
    this.showProgress = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.welcomeSurfaceLowest,
      elevation: 2,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.welcomeTextMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (badgeText != null)
                  Text(
                    badgeText!,
                    style: TextStyle(
                      color: badgeColor ?? AppColors.successGreen,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: valueSize,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (showProgress) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: const LinearProgressIndicator(
                  value: 0.65,
                  minHeight: 4,
                  backgroundColor: AppColors.accentBlue,
                  valueColor: AlwaysStoppedAnimation(
                    AppColors.welcomePrimaryContainer,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.welcomeBg,
      elevation: 1,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 80,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: AppColors.welcomePrimary),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.welcomeTextMain,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MixRow extends StatelessWidget {
  final String name;
  final int percent;
  final Color barColor;

  const _MixRow({
    required this.name,
    required this.percent,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  color: AppColors.welcomeTextMuted,
                  fontSize: 12,
                ),
              ),
            ),
            Text(
              '$percent%',
              style: const TextStyle(
                color: AppColors.welcomeTextMain,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: (percent.clamp(0, 100)) / 100.0,
            minHeight: 4,
            backgroundColor: AppColors.accentBlue,
            valueColor: AlwaysStoppedAnimation(barColor),
          ),
        ),
      ],
    );
  }
}
