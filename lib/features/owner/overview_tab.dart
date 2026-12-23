import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/session_service.dart';
import '../../data/models/models.dart';
import '../shared/widgets/change_password_dialog.dart';
import '../shared/widgets/need_help_card.dart';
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

class _OverviewTabState extends State<OverviewTab>
    with SingleTickerProviderStateMixin {
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();
  final TextEditingController _radiusController =
      TextEditingController(text: '50');

  late final AnimationController _blinkController;
  late final Animation<double> _blinkOpacity;

  bool _loading = true;
  bool _capturingGeo = false;
  bool _savingGeo = false;
  String? _resolvedGymName;
  StatsDetails? _stats;
  List<MapEntry<String, int>> _mixEntries = [];
  int _mixTotal = 0;
  List<NotificationItem> _ownerNotifications = [];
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
    _resolvedGymName = widget.gymName;
    _loadOverviewStats();
  }

  @override
  void dispose() {
    _blinkController.dispose();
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

      if (!mounted) return;
      if (gymDetails != null) {
        if (gymDetails.name.isNotEmpty) {
          _resolvedGymName = gymDetails.name;
        }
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
            // Professional Blinking Alert Count Card (count only, no inline list)
            _buildAlertCountCard(),
            const SizedBox(height: 16),
            // Gym Subscription Plan & Days Left Countdown Card
            _buildGymSubscriptionCard(),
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
            const SizedBox(height: 16),
            NeedHelpCard(session: widget.session),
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

  Widget _buildGymSubscriptionCard() {
    final sub = _subscription;
    final isActive = sub?.isActive ?? true;
    final daysLeft = sub?.remainingDays ?? 0;
    final planName = sub?.planName ?? 'Gym Owner License';
    final expiryText = sub != null
        ? _formatReadableDate(sub.expiresAt)
        : (_loading ? 'Checking expiry...' : 'Not set');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isActive
              ? const [Color(0xFF4B49AC), Color(0xFF3F3DA3)]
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
                            ? const Color(0xFF3F3DA3)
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
                                ? const Color(0xFF3F3DA3)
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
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
                        ? const Color(0xFF3F3DA3)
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
                        ? const Color(0xFF3F3DA3)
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
