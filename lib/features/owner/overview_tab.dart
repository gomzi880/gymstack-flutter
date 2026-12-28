import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/report_exporter.dart';
import '../../core/utils/whatsapp_helper.dart';
import '../../data/models/models.dart';
import 'member_details_screen.dart';
import 'owner_attendance_screen.dart';
import 'owner_notifications_screen.dart';
import 'pending_dues_screen.dart';

/// Exact Flutter replica of `tab_overview.xml` and `MainActivity.showOverviewTab()`.
class OverviewTab extends StatefulWidget {
  final VoidCallback onAddMemberTap;
  final VoidCallback onWorkoutsTap;
  final VoidCallback onDietsTap;
  final VoidCallback onSendAlertShortcutTap;
  final void Function(String tabKey)? onNavigateTab;
  final void Function(int unreadCount)? onNotificationsUpdated;
  final String gymName;
  final UserSession? session;

  const OverviewTab({
    super.key,
    required this.onAddMemberTap,
    required this.onWorkoutsTap,
    required this.onDietsTap,
    required this.onSendAlertShortcutTap,
    this.onNavigateTab,
    this.onNotificationsUpdated,
    this.gymName = 'Gym',
    this.session,
  });

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blinkController;
  late final Animation<double> _blinkOpacity;

  bool _loading = true;
  bool _exporting = false;
  StatsDetails? _stats;
  List<Member> _members = [];
  double _computedGrowthPct = 0.0;
  List<MapEntry<String, int>> _mixEntries = [];
  int _mixTotal = 0;
  List<NotificationItem> _ownerNotifications = [];
  List<Member> _expiringMembers = [];
  List<PtLowSessionAlert> _ptAlerts = [];
  SubscriptionSummary? _subscription;

  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..repeat(reverse: true);
    _blinkOpacity = Tween<double>(begin: 0.25, end: 1.0).animate(
      CurvedAnimation(parent: _blinkController, curve: Curves.easeInOut),
    );
    _loadOverviewStats();
  }

  @override
  void dispose() {
    _blinkController.dispose();
    super.dispose();
  }

  Future<void> _loadOverviewStats() async {
    setState(() => _loading = true);
    try {
      final statsRes = await ApiService.instance.getDashboardStats();
      final members = await ApiService.instance.getAllMembers();
      GymDetails? gymDetails;
      User? userDetails;
      try {
        final profile = await ApiService.instance.getUserProfile();
        gymDetails = profile.gym;
        userDetails = profile.user;
      } catch (_) {
        // Ignore if user profile endpoint is unavailable or offline.
      }

      SubscriptionSummary? subscriptionSummary;
      try {
        subscriptionSummary = await ApiService.instance.getOwnerSubscription();
      } catch (_) {
        // Fall back to user profile expiry if available.
      }
      if ((subscriptionSummary == null || subscriptionSummary.expiresAt == null) &&
          userDetails?.subscriptionExpiresAt != null) {
        final exp = userDetails!.subscriptionExpiresAt!;
        final rem = SubscriptionSummary.computeRemainingDays(exp);
        final active = (userDetails.status?.toLowerCase() ?? 'active') == 'active' &&
            rem > 0;
        subscriptionSummary = SubscriptionSummary(
          planName: subscriptionSummary?.planName ?? 'Gym Owner License',
          status: userDetails.status ?? (active ? 'active' : 'expired'),
          isActive: active,
          expiresAt: exp,
          remainingDays: rem,
        );
      }

      List<NotificationItem> ownerAlerts = [];
      try {
        ownerAlerts = await ApiService.instance.getOwnerNotifications();
        ownerAlerts.sort((a, b) {
          final aIsReq = a.type == 'product_request' ? 0 : 1;
          final bIsReq = b.type == 'product_request' ? 0 : 1;
          if (aIsReq != bIsReq) return aIsReq.compareTo(bIsReq);
          return b.id.compareTo(a.id);
        });
      } catch (_) {
        // Ignore if notifications endpoint fails cleanly.
      }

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

      final expiring = members.where((m) {
        final days = AppDateUtils.daysUntil(m.membershipEndDate);
        return days != null && days >= 0 && days <= 7;
      }).toList()
        ..sort((a, b) {
          final da = AppDateUtils.daysUntil(a.membershipEndDate) ?? 99;
          final db = AppDateUtils.daysUntil(b.membershipEndDate) ?? 99;
          return da.compareTo(db);
        });

      if (!mounted) return;
      if (gymDetails != null) {
        if (widget.session != null &&
            (gymDetails.name.isNotEmpty ||
                (gymDetails.logo != null && gymDetails.logo!.isNotEmpty))) {
          final currentSession = widget.session!;
          final nextName = gymDetails.name.trim().isNotEmpty
              ? gymDetails.name.trim()
              : currentSession.gymName;
          final nextOwner = (userDetails?.name.trim().isNotEmpty ?? false)
              ? userDetails!.name.trim()
              : currentSession.userName;
          final nextLogo = (gymDetails.logo?.trim().isNotEmpty ?? false)
              ? gymDetails.logo!.trim()
              : currentSession.gymLogoUrl;
          if (nextName != currentSession.gymName ||
              nextOwner != currentSession.userName ||
              nextLogo != currentSession.gymLogoUrl) {
            SessionService.instance.saveSession(
              currentSession.copyWith(
                gymName: nextName,
                userName: nextOwner,
                gymLogoUrl: nextLogo,
              ),
            );
          }
        }
      }
      final computedGrowth = _resolveMemberGrowthPct(statsRes.stats, members);

      setState(() {
        _stats = statsRes.stats;
        _members = members;
        _computedGrowthPct = computedGrowth;
        _mixEntries = sorted;
        _mixTotal = plans.length;
        _ownerNotifications = ownerAlerts;
        _expiringMembers = expiring;
        _ptAlerts = statsRes.ptLowSessionAlerts;
        if (subscriptionSummary != null) {
          _subscription = subscriptionSummary;
        }
        _loading = false;
      });
      widget.onNotificationsUpdated?.call(ownerAlerts.length);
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

  static double _resolveMemberGrowthPct(
    StatsDetails? stats,
    List<Member> members,
  ) {
    final total = stats?.totalMembers ?? members.length;
    if (total <= 0 || members.isEmpty) {
      return 0.0;
    }
    if (stats != null && stats.memberGrowthPct != 0.0) {
      return stats.memberGrowthPct;
    }

    final now = DateTime.now();
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final prevMonthStart = DateTime(now.year, now.month - 1, 1);
    int thisMonthCount = 0;
    int prevMonthCount = 0;
    for (final m in members) {
      final raw = m.createdAt;
      if (raw == null || raw.isEmpty) continue;
      final dt = DateTime.tryParse(raw);
      if (dt == null) continue;
      if (!dt.isBefore(thisMonthStart)) {
        thisMonthCount++;
      } else if (!dt.isBefore(prevMonthStart)) {
        prevMonthCount++;
      }
    }
    if (prevMonthCount == 0) {
      return thisMonthCount > 0 ? 100.0 : 0.0;
    }
    return ((thisMonthCount - prevMonthCount) / prevMonthCount) * 100.0;
  }

  Future<void> _handleExportReport() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final stats = _stats ?? StatsDetails();
      final result = await ReportExporter.generateAndSaveReport(
        gymName: widget.gymName,
        stats: stats,
        members: _members,
        memberGrowthPct: _computedGrowthPct,
        todayCheckins: stats.todayCheckins > 0
            ? stats.todayCheckins
            : stats.activeMembers,
      );
      if (!mounted) return;
      setState(() => _exporting = false);
      await _showExportReportSheet(result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not export report: $e'),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  Future<void> _showExportReportSheet(GeneratedReportResult result) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            24 + MediaQuery.of(sheetCtx).padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.successSoftBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.table_chart_outlined,
                      color: AppColors.successGreen,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Excel CSV Report Ready',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.welcomeTextMain,
                          ),
                        ),
                        Text(
                          'Format: UTF-8 CSV (Opens in Excel & Google Sheets)',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.welcomeTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'File: ${result.fileName}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.welcomeTextMain,
                      ),
                    ),
                    if (result.savedFilePath != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Saved to: ${result.savedFilePath}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.welcomeTextMuted,
                        ),
                      ),
                    ],
                    const Divider(height: 16),
                    Text(
                      result.summaryText,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: result.csvContent),
                        );
                        if (!mounted) return;
                        Navigator.of(sheetCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Full CSV report copied to clipboard!'),
                            backgroundColor: AppColors.successGreen,
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_all_outlined, size: 17),
                      label: const Text('Copy CSV'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.welcomeTextMain,
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final navigator = Navigator.of(sheetCtx);
                        final subject = Uri.encodeComponent(
                          'GymStack Report - ${widget.gymName}',
                        );
                        final body = Uri.encodeComponent(
                          '${result.summaryText}\n\n--- CSV DATA ---\n${result.csvContent}',
                        );
                        final mailUri = Uri.parse('mailto:?subject=$subject&body=$body');
                        await launchUrl(
                          mailUri,
                          mode: LaunchMode.externalApplication,
                        );
                        if (!mounted) return;
                        navigator.pop();
                      },
                      icon: const Icon(Icons.email_outlined, size: 17),
                      label: const Text('Email Report'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.welcomeTextMain,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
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
            const SizedBox(height: 6),
            // Greeting Row + Compact Tappable License Pill
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good morning, Admin.',
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        "Here's your GYM status.",
                        style: TextStyle(
                          color: AppColors.welcomeTextMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  key: const Key('dashboard_license_pill'),
                  onTap: _showSubscriptionDetailsDialog,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: (_subscription?.isActive ?? true)
                          ? AppColors.successSoftBg
                          : const Color(0xFFFEF3F2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: (_subscription?.isActive ?? true)
                            ? AppColors.successSoftBorder
                            : const Color(0xFFFECDCA),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          (_subscription?.isActive ?? true)
                              ? Icons.check_circle_outline_rounded
                              : Icons.error_outline_rounded,
                          size: 13,
                          color: (_subscription?.isActive ?? true)
                              ? AppColors.successGreen
                              : AppColors.errorRed,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _subscription == null && _loading
                              ? 'License: Checking...'
                              : 'License: ${_subscription?.remainingDays ?? 0} Days Left',
                          style: TextStyle(
                            color: (_subscription?.isActive ?? true)
                                ? AppColors.successGreen
                                : AppColors.errorRed,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
                      onPressed: _exporting ? null : _handleExportReport,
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
                      child: _exporting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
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
                    value: '$totalMembers',
                    valueSize: 26,
                    inlineGrowthPill: totalMembers == 0
                        ? '0% vs last mo'
                        : '${_computedGrowthPct >= 0 ? '+' : ''}${_computedGrowthPct.toStringAsFixed(0)}% vs last mo',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    title: 'Active Today',
                    value: '$activeMembers',
                    valueSize: 26,
                    showActiveNowIndicator: true,
                    activeRatio: totalMembers > 0
                        ? (activeMembers / totalMembers).clamp(0.0, 1.0)
                        : 0.0,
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
                    value: AppDateUtils.formatINR(monthlyRev, decimals: 0),
                    valueSize: 22,
                    trailingIcon: Icons.trending_up_rounded,
                    subtitle:
                        'Gym: ${AppDateUtils.formatINR(_stats?.monthlyGymRevenue ?? _stats?.gymRevenue ?? 0, decimals: 0)} • PT: ${AppDateUtils.formatINR(_stats?.monthlyPtRevenue ?? _stats?.ptRevenue ?? 0, decimals: 0)}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    key: const Key('pending_dues_kpi_card'),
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
                      if (mounted) _loadOverviewStats();
                    },
                    child: _MetricCard(
                      title: 'Pending Dues',
                      value: AppDateUtils.formatINR(pendingDues, decimals: 0),
                      valueColor: AppColors.errorRed,
                      valueSize: 22,
                      actionPillText: 'Collect Dues →',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Professional Blinking Alert Count Card (count only, no inline list)
            _buildAlertCountCard(),
            const SizedBox(height: 16),
            // Gym Subscription Plan & Days Left Countdown Card
            _buildGymSubscriptionCard(),
            const SizedBox(height: 16),
            // Quick Actions Panel (2x2 Grid without duplicate Add Member)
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
                            icon: Icons.how_to_reg_outlined,
                            label: 'Mark Attendance',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const OwnerAttendanceScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickActionTile(
                            icon: Icons.currency_rupee_rounded,
                            label: 'Add Payment',
                            onTap: () async {
                              final tabKey =
                                  await Navigator.of(context).push<String>(
                                MaterialPageRoute(
                                  builder: (_) => const PendingDuesScreen(),
                                ),
                              );
                              if (tabKey != null &&
                                  widget.onNavigateTab != null) {
                                widget.onNavigateTab!(tabKey);
                              }
                              if (mounted) _loadOverviewStats();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickActionTile(
                            icon: Icons.fitness_center,
                            label: 'Add Workout',
                            onTap: widget.onWorkoutsTap,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickActionTile(
                            icon: Icons.restaurant_menu,
                            label: 'Add Diet',
                            onTap: widget.onDietsTap,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Expiring Soon (Next 7 Days) Card
            _buildExpiringSoonCard(),
            const SizedBox(height: 16),
            // PT Expiring / Low Sessions (< 3 Left) Alert Card
            _buildPtLowSessionAlertsCard(),
            const SizedBox(height: 16),
            // Membership Mix Panel (Dynamic, hides empty placeholders)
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

  String _formatReadableDate(String? rawDate) {
    if (rawDate == null || rawDate.trim().isEmpty) return 'Active License';
    final parsed = DateTime.tryParse(rawDate.trim());
    if (parsed == null) return rawDate.trim();
    return DateFormat('dd MMM yyyy').format(parsed);
  }

  void _showSubscriptionDetailsDialog() {
    final sub = _subscription;
    final isActive = sub?.isActive ?? true;
    final daysLeft = sub?.remainingDays ?? 0;
    final planName = sub?.planName ?? 'Gym Owner License';
    final expiryText = sub != null
        ? _formatReadableDate(sub.expiresAt)
        : (_loading ? 'Checking expiry...' : 'Not set');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              isActive
                  ? Icons.verified_user_rounded
                  : Icons.warning_amber_rounded,
              color: isActive
                  ? AppColors.successGreen
                  : const Color(0xFFB42318),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Gym Subscription Details',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plan: $planName',
              style: const TextStyle(
                color: AppColors.welcomeTextMain,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Status: ${isActive ? 'Active License' : 'Inactive / Expired'}',
              style: TextStyle(
                color: isActive
                    ? AppColors.successGreen
                    : const Color(0xFFB42318),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Expiry Date: $expiryText',
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 6),
            Text(
              'Validity Remaining: $daysLeft ${daysLeft == 1 ? 'Day Left' : 'Days Left'}',
              style: const TextStyle(
                color: AppColors.primaryBlue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildGymSubscriptionCard() {
    final sub = _subscription;
    final isActive = sub?.isActive ?? true;
    final daysLeft = sub?.remainingDays ?? 0;
    final planName = sub?.planName ?? 'Gym Owner License';
    final expiryText = sub != null
        ? _formatReadableDate(sub.expiresAt)
        : (_loading ? 'Checking expiry...' : 'Not set');

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _showSubscriptionDetailsDialog,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isActive
                  ? const [AppColors.primaryBlue, AppColors.primaryBlueDark]
                  : const [Color(0xFF7A271A), Color(0xFF912018)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F162839),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isActive
                                ? Icons.verified_user_rounded
                                : Icons.warning_amber_rounded,
                            size: 13,
                            color: isActive
                                ? AppColors.successGreen
                                : const Color(0xFFB42318),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              isActive
                                  ? 'Active Gym Owner License'
                                  : 'License Inactive / Expired',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isActive
                                    ? AppColors.primaryBlue
                                    : const Color(0xFFB42318),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Gym Subscription',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      planName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Expiry Date: $expiryText',
                      style: const TextStyle(
                        color: Color(0xE6FFFFFF),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 84, maxWidth: 118),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Validity Remaining',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub == null && _loading ? '--' : '$daysLeft',
                        style: TextStyle(
                          color: isActive
                              ? AppColors.primaryBlue
                              : const Color(0xFFB42318),
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        daysLeft == 1 ? 'Day Left' : 'Days Left',
                        style: TextStyle(
                          color: isActive
                              ? AppColors.primaryBlue
                              : const Color(0xFFB42318),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpiringSoonCard() {
    return Material(
      color: AppColors.welcomeSurfaceLowest,
      elevation: 2,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'EXPIRING SOON (NEXT 7 DAYS)',
                    style: TextStyle(
                      color: AppColors.welcomeTextMain,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                if (_expiringMembers.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_expiringMembers.length}',
                      style: const TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_expiringMembers.isEmpty)
              const Text(
                'No memberships expiring within the next 7 days.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              )
            else
              ..._expiringMembers.take(5).map((member) {
                final days =
                    AppDateUtils.daysUntil(member.membershipEndDate) ?? 0;
                final expiryLabel = days == 0
                    ? 'Expires today'
                    : (days == 1
                        ? 'Expires in 1 day'
                        : 'Expires in $days days');
                final due = member.dueAmount ?? 0.0;
                final dueText = due > 0
                    ? ' • ${AppDateUtils.formatINR(due, decimals: 0)}'
                    : '';

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFFB42318),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${member.name} • $expiryLabel$dueText',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final ok = await WhatsAppHelper.sendMessage(
                                phone: member.mobile ?? member.phone,
                                message:
                                    'Hi ${member.name}, your gym membership at ${widget.gymName} $expiryLabel. Please renew to keep uninterrupted access.',
                              );
                              if (!ok && mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Valid mobile number not available for WhatsApp.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 13,
                              color: AppColors.successGreen,
                            ),
                            label: const Text(
                              'WhatsApp Reminder',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.successGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.successSoftBg,
                              side: const BorderSide(
                                color: AppColors.successSoftBorder,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MemberDetailsScreen(
                                    memberId: member.id,
                                  ),
                                ),
                              );
                              if (mounted) {
                                _loadOverviewStats();
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Renew',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildPtLowSessionAlertsCard() {
    return Material(
      color: AppColors.welcomeSurfaceLowest,
      elevation: 2,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.fitness_center_rounded,
                  size: 18,
                  color: AppColors.warningYellow,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'PT EXPIRING / LOW SESSIONS (< 3)',
                    style: TextStyle(
                      color: AppColors.welcomeTextMain,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                if (_ptAlerts.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECDCA)),
                    ),
                    child: Text(
                      '${_ptAlerts.length}',
                      style: const TextStyle(
                        color: Color(0xFFB42318),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_ptAlerts.isEmpty)
              const Text(
                'All PT members have 3+ sessions and valid dates.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              )
            else
              ..._ptAlerts.take(5).map((item) {
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            MemberDetailsScreen(memberId: item.memberId),
                      ),
                    );
                    if (mounted) _loadOverviewStats();
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDF5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF4D38A)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.memberName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.welcomeTextMain,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${item.planName} • Trainer: ${item.trainerName ?? 'Unassigned'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3F2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.alertReason ?? 'Low PT',
                            style: const TextStyle(
                              color: Color(0xFFB42318),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertCountCard() {
    final unreadCount = _ownerNotifications.length;
    final hasAlerts = unreadCount > 0;

    return Material(
      color: hasAlerts ? const Color(0xFFFEF3F2) : AppColors.welcomeSurfaceLowest,
      elevation: 2,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const OwnerNotificationsScreen(),
            ),
          );
          if (mounted) _loadOverviewStats();
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasAlerts
                  ? const Color(0xFFFECDCA)
                  : const Color(0xFFEAECF0),
            ),
          ),
          child: Row(
            children: [
              FadeTransition(
                opacity: hasAlerts
                    ? _blinkOpacity
                    : const AlwaysStoppedAnimation(1.0),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: hasAlerts
                        ? const Color(0xFFB42318)
                        : const Color(0xFFECFDF3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '$unreadCount',
                      style: TextStyle(
                        color: hasAlerts
                            ? Colors.white
                            : const Color(0xFF027A48),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (hasAlerts)
                          FadeTransition(
                            opacity: _blinkOpacity,
                            child: Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: const BoxDecoration(
                                color: Color(0xFFB42318),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        Flexible(
                          child: FadeTransition(
                            opacity: hasAlerts
                                ? _blinkOpacity
                                : const AlwaysStoppedAnimation(1.0),
                            child: Text(
                              hasAlerts
                                  ? '$unreadCount UNREAD ${unreadCount == 1 ? 'ALERT' : 'ALERTS'}'
                                  : '0 UNREAD ALERTS',
                              style: TextStyle(
                                color: hasAlerts
                                    ? const Color(0xFFB42318)
                                    : const Color(0xFF027A48),
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hasAlerts
                          ? 'New alerts waiting for your review'
                          : 'All purchase & gym alerts are caught up',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: hasAlerts
                      ? AppColors.welcomePrimaryContainer
                      : AppColors.backgroundLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Alert List →',
                  style: TextStyle(
                    color: hasAlerts ? Colors.white : AppColors.textMain,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMixRows() {
    final activeEntries = _mixEntries.where((e) => e.value > 0).toList();
    if (_mixTotal == 0 || activeEntries.isEmpty) {
      return [
        const Text(
          'No active membership plans assigned yet.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => widget.onNavigateTab?.call('plans'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 32),
            ),
            child: const Text(
              'Add More Plans →',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ];
    }

    final colors = [
      AppColors.primaryBlue,
      AppColors.successGreen,
      AppColors.welcomePrimaryContainer,
      AppColors.textMuted,
    ];

    final rows = <Widget>[];
    final count = activeEntries.length > 4 ? 4 : activeEntries.length;
    for (var i = 0; i < count; i++) {
      if (i > 0) rows.add(const SizedBox(height: 12));
      final entry = activeEntries[i];
      final pct = (entry.value * 100) ~/ _mixTotal;
      rows.add(_MixRow(name: entry.key, percent: pct, barColor: colors[i]));
    }

    if (activeEntries.length == 1) {
      rows.add(const SizedBox(height: 10));
      rows.add(
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => widget.onNavigateTab?.call('plans'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 30),
            ),
            child: const Text(
              'Add More Plans →',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      );
    }
    return rows;
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final Color valueColor;
  final double valueSize;
  final String? inlineGrowthPill;
  final bool showActiveNowIndicator;
  final double activeRatio;
  final IconData? trailingIcon;
  final String? actionPillText;
  final String? subtitle;

  const _MetricCard({
    required this.title,
    required this.value,
    this.valueColor = AppColors.welcomeTextMain,
    this.valueSize = 24,
    this.inlineGrowthPill,
    this.showActiveNowIndicator = false,
    this.activeRatio = 0.72,
    this.trailingIcon,
    this.actionPillText,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.welcomeSurfaceLowest,
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderLight, width: 0.7),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.welcomeTextMuted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: showActiveNowIndicator
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: TextStyle(
                        color: valueColor,
                        fontSize: valueSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                if (inlineGrowthPill != null) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    flex: 3,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successSoftBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          inlineGrowthPill!,
                          maxLines: 1,
                          style: const TextStyle(
                            color: AppColors.successGreen,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (showActiveNowIndicator) ...[
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 3.5,
                            backgroundColor: AppColors.successGreen,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Active Now',
                            style: TextStyle(
                              color: AppColors.welcomeTextMuted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      SizedBox(
                        width: 68,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: activeRatio,
                            minHeight: 5.5,
                            backgroundColor: const Color(0xFFE5E7EB),
                            valueColor: const AlwaysStoppedAnimation(
                              AppColors.successGreen,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (trailingIcon != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    trailingIcon,
                    color: AppColors.textMuted,
                    size: 16,
                  ),
                ],
                if (actionPillText != null) ...[
                  const SizedBox(width: 4),
                  Flexible(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCF6EC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        actionPillText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.welcomePrimaryContainer,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.welcomeTextMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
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
