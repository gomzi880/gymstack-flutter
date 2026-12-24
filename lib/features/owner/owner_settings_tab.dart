import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../data/models/models.dart';
import '../shared/widgets/change_password_dialog.dart';
import '../shared/widgets/gym_logo_avatar.dart';
import '../shared/widgets/need_help_card.dart';
import 'gym_geo_fence_screen.dart';
import 'gym_profile_screen.dart';
import 'owner_attendance_screen.dart';

/// Owner Settings Tab (4th Bottom Nav tab).
/// Consolidates Gym Profile & Branding, Subscription Status, Geo-Fence Setup,
/// Account Security (Change Password), Need Help (Customer Service), and Logout.
class OwnerSettingsTab extends StatefulWidget {
  final UserSession session;
  final VoidCallback onLogoutTap;
  final void Function(UserSession updated)? onSessionUpdated;

  const OwnerSettingsTab({
    super.key,
    required this.session,
    required this.onLogoutTap,
    this.onSessionUpdated,
  });

  @override
  State<OwnerSettingsTab> createState() => _OwnerSettingsTabState();
}

class _OwnerSettingsTabState extends State<OwnerSettingsTab> {
  SubscriptionSummary? _subscription;
  bool _loadingSub = true;

  @override
  void initState() {
    super.initState();
    _loadSubscription();
  }

  Future<void> _loadSubscription() async {
    try {
      final sub = await ApiService.instance.getOwnerSubscription();
      if (!mounted) return;
      setState(() {
        _subscription = sub;
        _loadingSub = false;
      });
    } catch (_) {
      try {
        final profile = await ApiService.instance.getUserProfile();
        final exp = profile.user?.subscriptionExpiresAt;
        if (exp != null && mounted) {
          final rem = SubscriptionSummary.computeRemainingDays(exp);
          final active =
              (profile.user?.status?.toLowerCase() ?? 'active') == 'active' &&
                  rem > 0;
          setState(() {
            _subscription = SubscriptionSummary(
              planName: 'Gym Owner License',
              status: profile.user?.status ?? (active ? 'active' : 'expired'),
              isActive: active,
              expiresAt: exp,
              remainingDays: rem,
            );
            _loadingSub = false;
          });
          return;
        }
      } catch (_) {}
      if (mounted) {
        setState(() => _loadingSub = false);
      }
    }
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Active License';
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw.trim();
    return DateFormat('dd MMM yyyy').format(parsed);
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Logout Confirmation',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Are you sure you want to log out of your Gym Owner account?',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              foregroundColor: Colors.white,
              minimumSize: const Size(88, 40),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      widget.onLogoutTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sub = _subscription;
    final isActive = sub?.isActive ?? true;
    final daysLeft = sub?.remainingDays ?? 0;

    return RefreshIndicator(
      onRefresh: _loadSubscription,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Gym Settings & Utilities',
            style: TextStyle(
              color: AppColors.textMain,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Manage gym branding, license, geo-fencing, security & support',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 16),

          // Gym Profile & Branding Card
          Material(
            color: AppColors.surfaceWhite,
            elevation: 1,
            borderRadius: BorderRadius.circular(14),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: GymLogoAvatar(
                logoPath: widget.session.gymLogoUrl,
                size: 46,
                borderRadius: 10,
                borderColor: AppColors.borderLight,
              ),
              title: Text(
                widget.session.gymName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMain,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                '${widget.session.userName} · Edit logo, name, phone & address',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: AppColors.primaryBlue,
              ),
              onTap: () async {
                final updated = await Navigator.of(context).push<UserSession>(
                  MaterialPageRoute(
                    builder: (_) => GymProfileScreen(session: widget.session),
                  ),
                );
                if (updated != null) {
                  widget.onSessionUpdated?.call(updated);
                }
              },
            ),
          ),
          const SizedBox(height: 12),

          // Gym Subscription Card (Unified Dark Navy)
          Container(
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
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successSoftBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isActive
                              ? 'Active Gym Owner License'
                              : 'License Inactive',
                          style: TextStyle(
                            color: isActive
                                ? AppColors.successGreen
                                : AppColors.errorRed,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        sub?.planName ?? 'Gym Owner License',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Expiry: ${sub != null ? _formatDate(sub.expiresAt) : (_loadingSub ? 'Checking...' : 'Not set')}',
                        style: const TextStyle(
                          color: Color(0xCCFFFFFF),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _loadingSub && sub == null ? '--' : '$daysLeft',
                        style: TextStyle(
                          color: isActive
                              ? AppColors.primaryBlue
                              : AppColors.errorRed,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const Text(
                        'Days Left',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Geo-Fence & Attendance Desk Shortcuts
          Material(
            color: AppColors.surfaceWhite,
            elevation: 1,
            borderRadius: BorderRadius.circular(14),
            child: Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.accentBlue,
                    child: Icon(
                      Icons.location_on_outlined,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Gym Geo-Fence Location',
                    style: TextStyle(
                      color: AppColors.textMain,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'GPS coordinates & check-in radius',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          GymGeoFenceScreen(gymName: widget.session.gymName),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.accentBlue,
                    child: Icon(
                      Icons.qr_code_scanner_rounded,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'QR & Desk Attendance',
                    style: TextStyle(
                      color: AppColors.textMain,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'Verify member QR passes or mark presence',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const OwnerAttendanceScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Account Security (Moved from Dashboard)
          Material(
            color: AppColors.surfaceWhite,
            elevation: 1,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                      color: AppColors.primaryBlue,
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
                            color: AppColors.textMain,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Change your Gym Owner login password',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => showChangePasswordDialog(
                      context,
                      session: widget.session,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 40),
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
          const SizedBox(height: 12),

          // Need Help? Customer Service (Moved from Dashboard)
          NeedHelpCard(session: widget.session),
          const SizedBox(height: 16),

          // Safe Logout Button
          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _confirmLogout,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.errorRed,
                side: const BorderSide(color: Color(0xFFFECDCA)),
                backgroundColor: const Color(0xFFFEF3F2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text(
                'Logout from Gym Owner Account',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
