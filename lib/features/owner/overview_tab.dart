import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/session_service.dart';
import '../../data/models/models.dart';
import '../shared/widgets/change_password_dialog.dart';
import '../shared/widgets/status_alert_dialog.dart';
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

class _OverviewTabState extends State<OverviewTab> {
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();
  final TextEditingController _radiusController =
      TextEditingController(text: '50');

  bool _loading = true;
  bool _capturingGeo = false;
  bool _savingGeo = false;
  String? _resolvedGymName;
  StatsDetails? _stats;
  List<MapEntry<String, int>> _mixEntries = [];
  int _mixTotal = 0;
  List<NotificationItem> _ownerNotifications = [];

  @override
  void initState() {
    super.initState();
    _resolvedGymName = widget.gymName;
    _loadOverviewStats();
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  Future<void> _captureGymLocation() async {
    if (_capturingGeo) return;
    setState(() => _capturingGeo = true);
    try {
      final point = await LocationService.instance.getCurrentLocation();
      if (!mounted) return;
      _latController.text = point.latitude.toString();
      _lngController.text = point.longitude.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('GPS Location captured successfully!')),
      );
    } on LocationServiceException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          action: e.permanentlyDenied
              ? SnackBarAction(
                  label: 'Settings',
                  onPressed: () => LocationService.instance.openAppSettings(),
                )
              : null,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _capturingGeo = false);
      }
    }
  }

  Future<void> _saveGymLocation() async {
    if (_savingGeo) return;
    final lat = _latController.text.trim();
    final lng = _lngController.text.trim();
    final radius = _radiusController.text.trim();

    if (lat.isEmpty || lng.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter or capture Latitude and Longitude'),
        ),
      );
      return;
    }

    if (double.tryParse(lat) == null || double.tryParse(lng) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid numeric GPS coordinates'),
        ),
      );
      return;
    }

    setState(() => _savingGeo = true);
    try {
      final effectiveRadius = radius.isNotEmpty ? radius : '50';
      final response = await ApiService.instance.updateGym({
        'name': (_resolvedGymName != null && _resolvedGymName!.isNotEmpty)
            ? _resolvedGymName!
            : widget.gymName,
        'latitude': lat,
        'longitude': lng,
        'allowed_radius': effectiveRadius,
      });
      if (!mounted) return;
      if (response.success) {
        await showStatusAlertDialog(
          context,
          title: 'Geo-Fence Saved',
          message:
              'Gym location settings updated successfully! Allowed check-in radius: ${effectiveRadius}m',
          isSuccess: true,
        );
      } else {
        await showStatusAlertDialog(
          context,
          title: 'Update Failed',
          message:
              response.message ?? 'Failed to update location settings.',
          isSuccess: false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error saving settings: ${ApiService.extractError(e)}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _savingGeo = false);
      }
    }
  }

  Future<void> _loadOverviewStats() async {
    setState(() => _loading = true);
    try {
      final statsRes = await ApiService.instance.getDashboardStats();
      final members = await ApiService.instance.getAllMembers();
      GymDetails? gymDetails;
      try {
        final profile = await ApiService.instance.getUserProfile();
        gymDetails = profile.gym;
      } catch (_) {
        // Ignore if user profile endpoint is unavailable or offline.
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

      if (!mounted) return;
      if (gymDetails != null) {
        if (gymDetails.name.isNotEmpty) {
          _resolvedGymName = gymDetails.name;
        }
        if (gymDetails.latitude != null &&
            gymDetails.latitude!.isNotEmpty &&
            _latController.text.isEmpty) {
          _latController.text = gymDetails.latitude!;
        }
        if (gymDetails.longitude != null &&
            gymDetails.longitude!.isNotEmpty &&
            _lngController.text.isEmpty) {
          _lngController.text = gymDetails.longitude!;
        }
        if (gymDetails.allowedRadius != null) {
          _radiusController.text = gymDetails.allowedRadius.toString();
        }
      }
      setState(() {
        _stats = statsRes.stats;
        _mixEntries = sorted;
        _mixTotal = plans.length;
        _ownerNotifications = ownerAlerts;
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
            // Prominent Purchase Requests & Alerts Card (above fold)
            Material(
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
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _ownerNotifications.isNotEmpty
                                ? const Color(0xFFECFDF3)
                                : AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.notifications_active_outlined,
                            color: _ownerNotifications.isNotEmpty
                                ? const Color(0xFF027A48)
                                : AppColors.textMuted,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'PURCHASE ALERTS & NOTIFICATIONS',
                                style: TextStyle(
                                  color: AppColors.welcomeTextMain,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                _ownerNotifications.isEmpty
                                    ? 'No unread alerts right now'
                                    : '${_ownerNotifications.length} unread alert(s)',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const OwnerNotificationsScreen(),
                              ),
                            );
                            if (mounted) _loadOverviewStats();
                          },
                          child: const Text(
                            'Alert List →',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_ownerNotifications.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ..._ownerNotifications.take(3).map(
                        (n) => Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: n.type == 'product_request'
                                ? const Color(0xFFECFDF3)
                                : AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: n.type == 'product_request'
                                  ? const Color(0xFFA6F4C5)
                                  : const Color(0xFFEAECF0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      n.title,
                                      style: const TextStyle(
                                        color: AppColors.textMain,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (n.createdAt != null &&
                                      n.createdAt!.isNotEmpty)
                                    Text(
                                      n.createdAt!,
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 10,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                n.message,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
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
            const SizedBox(height: 16),
            // Gym Geo-Fence Location Settings Card
            Material(
              color: AppColors.welcomeSurfaceLowest,
              elevation: 2,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Gym Geo-Fence Location Settings',
                      style: TextStyle(
                        color: AppColors.welcomeTextMain,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      "Set your gym's GPS coordinates and allowed check-in radius.",
                      style: TextStyle(
                        color: AppColors.welcomeTextMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Latitude',
                                style: TextStyle(
                                  color: AppColors.welcomeTextMuted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 4),
                              TextField(
                                controller: _latController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                decoration: const InputDecoration(
                                  hintText: '28.6139',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                ),
                                style: const TextStyle(
                                  color: AppColors.welcomeTextMain,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Longitude',
                                style: TextStyle(
                                  color: AppColors.welcomeTextMuted,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 4),
                              TextField(
                                controller: _lngController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                ),
                                decoration: const InputDecoration(
                                  hintText: '77.2090',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                ),
                                style: const TextStyle(
                                  color: AppColors.welcomeTextMain,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Allowed Check-In Radius (Meters)',
                      style: TextStyle(
                        color: AppColors.welcomeTextMuted,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _radiusController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: '50',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      style: const TextStyle(
                        color: AppColors.welcomeTextMain,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed:
                                  _capturingGeo ? null : _captureGymLocation,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.welcomePrimary,
                                side: const BorderSide(
                                  color: AppColors.welcomePrimary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: _capturingGeo
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.my_location, size: 16),
                              label: const Text(
                                'Capture Location',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: ElevatedButton(
                              onPressed: _savingGeo ? null : _saveGymLocation,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.welcomePrimary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: _savingGeo
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Save Settings',
                                      style: TextStyle(
                                        fontSize: 12,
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
            ),
            if (widget.session != null) ...[
              const SizedBox(height: 16),
              Material(
                color: AppColors.welcomeSurfaceLowest,
                elevation: 2,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.accentBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.lock_outline,
                          color: AppColors.welcomePrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Account Security',
                              style: TextStyle(
                                color: AppColors.welcomeTextMain,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Change your Gym Owner login password',
                              style: TextStyle(
                                color: AppColors.welcomeTextMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => showChangePasswordDialog(
                          context,
                          session: widget.session!,
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.welcomePrimary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 42),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Change Password',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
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
