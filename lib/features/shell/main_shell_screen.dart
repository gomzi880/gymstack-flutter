import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/member_cart_service.dart';
import '../../core/services/push_notification_service.dart';
import '../../core/services/session_service.dart';
import '../auth/welcome_screen.dart';
import '../owner/gym_profile_screen.dart';
import '../shared/contact_support_screen.dart';
import '../shared/member_payment_history_screen.dart';
import '../shared/widgets/change_password_dialog.dart';
import '../shared/widgets/gym_logo_avatar.dart';
import '../member/member_attendance_calendar_screen.dart';
import '../member/member_checkin_tab.dart';
import '../member/member_dashboard_tab.dart';
import '../member/member_diet_tab.dart';
import '../member/member_order_history_screen.dart';
import '../member/member_store_tab.dart';
import '../member/member_workout_tab.dart';
import '../owner/add_member_tab.dart';
import '../owner/diets_tab.dart';
import '../owner/gym_geo_fence_screen.dart';
import '../owner/members_tab.dart';
import '../owner/overview_tab.dart';
import '../owner/owner_attendance_screen.dart';
import '../owner/owner_notifications_screen.dart';
import '../owner/owner_plans_hub_tab.dart';
import '../owner/owner_settings_tab.dart';
import '../owner/pending_dues_screen.dart';
import '../owner/store_tab.dart';
import '../owner/trainers_screen.dart';
import '../owner/workouts_tab.dart';
import '../trainer/trainer_dashboard_screen.dart';

enum _OwnerTab {
  overview,
  members,
  addMember,
  memberships,
  store,
  workouts,
  diets,
  settings,
}

enum _MemberTab {
  dashboard,
  checkin,
  workout,
  diet,
  store,
}

/// Exact Flutter replica of `MainActivity.kt`, `activity_main.xml`,
/// `nav_header_main.xml`, `drawer_menu.xml`, `member_drawer_menu.xml`,
/// `bottom_owner_menu.xml`, and `bottom_member_menu.xml`.
class MainShellScreen extends StatefulWidget {
  final UserSession session;

  const MainShellScreen({super.key, required this.session});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late UserSession _session;
  _OwnerTab _ownerTab = _OwnerTab.overview;
  _MemberTab _memberTab = _MemberTab.dashboard;
  int _ownerAlertCount = 0;
  Timer? _alertPollTimer;
  StreamSubscription? _pushSub;

  void _onSessionChanged() {
    final latest = SessionService.instance.sessionNotifier.value;
    if (latest != null && mounted) {
      setState(() => _session = latest);
    }
  }

  @override
  void initState() {
    super.initState();
    _session = widget.session;
    SessionService.instance.sessionNotifier.addListener(_onSessionChanged);
    PushNotificationService.instance.syncSession(_session);
    _pushSub = PushNotificationService.instance.onForegroundMessage.listen((_) {
      if (!_session.isMember && !_session.isTrainer && mounted) {
        _refreshOwnerAlerts();
      }
    });
    if (!_session.isMember && !_session.isTrainer) {
      _refreshOwnerAlerts();
      _refreshOwnerBranding();
      _alertPollTimer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => _refreshOwnerAlerts(),
      );
    }
  }

  @override
  void dispose() {
    SessionService.instance.sessionNotifier.removeListener(_onSessionChanged);
    _pushSub?.cancel();
    _alertPollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshOwnerBranding() async {
    if (_session.authToken == null || _session.authToken!.isEmpty) return;
    try {
      final profile = await ApiService.instance.getUserProfile();
      if (!mounted) return;
      final gym = profile.gym;
      final user = profile.user;
      final nextGymName = (gym?.name.trim().isNotEmpty ?? false)
          ? gym!.name.trim()
          : _session.gymName;
      final nextUserName = (user?.name.trim().isNotEmpty ?? false)
          ? user!.name.trim()
          : _session.userName;
      final nextLogo = (gym?.logo?.trim().isNotEmpty ?? false)
          ? gym!.logo!.trim()
          : _session.gymLogoUrl;

      if (nextGymName != _session.gymName ||
          nextUserName != _session.userName ||
          nextLogo != _session.gymLogoUrl) {
        final updated = _session.copyWith(
          gymName: nextGymName,
          userName: nextUserName,
          gymLogoUrl: nextLogo,
        );
        setState(() => _session = updated);
        await SessionService.instance.saveSession(updated);
      }
    } catch (_) {
      // Ignore transient network errors when refreshing branding.
    }
  }

  Future<void> _refreshOwnerAlerts() async {
    try {
      final alerts = await ApiService.instance.getOwnerNotifications();
      if (!mounted) return;
      setState(() => _ownerAlertCount = alerts.length);
    } catch (_) {
      // Ignore transient network errors
    }
  }

  Future<void> _openOwnerAlerts() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const OwnerNotificationsScreen()),
    );
    if (mounted) {
      _refreshOwnerAlerts();
    }
  }

  void _openContactSupport() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ContactSupportScreen(session: _session),
      ),
    );
  }

  Future<void> _openGymProfile() async {
    final result = await Navigator.of(context).push<UserSession>(
      MaterialPageRoute(
        builder: (_) => GymProfileScreen(session: _session),
      ),
    );
    if (result != null && mounted) {
      setState(() => _session = result);
    }
  }

  void _openGeoFenceSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GymGeoFenceScreen(gymName: _session.gymName),
      ),
    );
  }

  void _openAttendanceScanner() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const OwnerAttendanceScreen(),
      ),
    );
  }

  Future<void> _logout() async {
    try {
      await PushNotificationService.instance.unregisterSession(_session);
    } catch (_) {}
    if (!_session.isMember) {
      try {
        await ApiService.instance.logout();
      } catch (_) {
        // Proceed with local session clear even if offline or token already expired.
      }
    }
    MemberCartService.instance.clear();
    await SessionService.instance.clearSession();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logged out successfully')),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  String get _toolbarTitle {
    if (_session.isMember) {
      switch (_memberTab) {
        case _MemberTab.dashboard:
          return 'Member Dashboard';
        case _MemberTab.checkin:
          return 'Gym Check-in Pass';
        case _MemberTab.workout:
          return 'My Workouts';
        case _MemberTab.diet:
          return 'My Diet Plan';
        case _MemberTab.store:
          return 'Online Store';
      }
    } else {
      switch (_ownerTab) {
        case _OwnerTab.overview:
          return _session.gymName;
        case _OwnerTab.members:
          return 'Members Directory';
        case _OwnerTab.addMember:
          return 'Register Gym Member';
        case _OwnerTab.memberships:
          return 'Plans & Templates';
        case _OwnerTab.store:
          return 'POS Product Catalog';
        case _OwnerTab.workouts:
          return 'Workout Templates';
        case _OwnerTab.diets:
          return 'Diet Templates';
        case _OwnerTab.settings:
          return 'Settings';
      }
    }
  }

  int get _bottomNavIndex {
    if (_session.isMember) {
      switch (_memberTab) {
        case _MemberTab.dashboard:
          return 0;
        case _MemberTab.checkin:
          return 1;
        case _MemberTab.workout:
          return 2;
        case _MemberTab.diet:
          return 3;
        case _MemberTab.store:
          return 0;
      }
    } else {
      switch (_ownerTab) {
        case _OwnerTab.overview:
          return 0;
        case _OwnerTab.members:
        case _OwnerTab.addMember:
          return 1;
        case _OwnerTab.memberships:
        case _OwnerTab.workouts:
        case _OwnerTab.diets:
          return 2;
        case _OwnerTab.settings:
          return 3;
        default:
          return 0;
      }
    }
  }

  void _handleReturnedTabKey(String tabKey) {
    setState(() {
      if (tabKey == 'dashboard') {
        _ownerTab = _OwnerTab.overview;
      } else if (tabKey == 'members') {
        _ownerTab = _OwnerTab.members;
      } else if (tabKey == 'plans') {
        _ownerTab = _OwnerTab.memberships;
      } else if (tabKey == 'settings') {
        _ownerTab = _OwnerTab.settings;
      }
    });
  }

  Widget _buildBody() {
    if (_session.isMember) {
      switch (_memberTab) {
        case _MemberTab.dashboard:
          return MemberDashboardTab(
            memberId: _session.memberId,
            initialMemberName: _session.userName,
            session: _session,
          );
        case _MemberTab.checkin:
          return MemberCheckinTab(
            memberId: _session.memberId,
            userName: _session.userName,
          );
        case _MemberTab.workout:
          return MemberWorkoutTab(memberId: _session.memberId);
        case _MemberTab.diet:
          return MemberDietTab(memberId: _session.memberId);
        case _MemberTab.store:
          return MemberStoreTab(memberId: _session.memberId);
      }
    } else {
      switch (_ownerTab) {
        case _OwnerTab.overview:
          return OverviewTab(
            gymName: _session.gymName,
            session: _session,
            onAddMemberTap: () =>
                setState(() => _ownerTab = _OwnerTab.addMember),
            onWorkoutsTap: () =>
                setState(() => _ownerTab = _OwnerTab.workouts),
            onDietsTap: () => setState(() => _ownerTab = _OwnerTab.diets),
            onSendAlertShortcutTap: () =>
                setState(() => _ownerTab = _OwnerTab.members),
            onNavigateTab: _handleReturnedTabKey,
            onNotificationsUpdated: (count) {
              if (mounted && count != _ownerAlertCount) {
                setState(() => _ownerAlertCount = count);
              }
            },
          );
        case _OwnerTab.members:
          return MembersTab(
            onAddMemberTap: () =>
                setState(() => _ownerTab = _OwnerTab.addMember),
            onNavigateTab: _handleReturnedTabKey,
          );
        case _OwnerTab.addMember:
          return AddMemberTab(
            onMemberSaved: () => setState(() => _ownerTab = _OwnerTab.members),
          );
        case _OwnerTab.memberships:
          return const OwnerPlansHubTab(initialSectionIndex: 0);
        case _OwnerTab.store:
          return const StoreTab();
        case _OwnerTab.workouts:
          return const WorkoutsTab();
        case _OwnerTab.diets:
          return const DietsTab();
        case _OwnerTab.settings:
          return OwnerSettingsTab(
            session: _session,
            onLogoutTap: _logout,
            onSessionUpdated: (updated) {
              if (mounted) setState(() => _session = updated);
            },
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_session.isTrainer) {
      return TrainerDashboardScreen(session: _session);
    }
    final isMember = _session.isMember;
    final isDrawerSubPage = isMember
        ? _memberTab == _MemberTab.store
        : (_ownerTab == _OwnerTab.addMember ||
            _ownerTab == _OwnerTab.store ||
            _ownerTab == _OwnerTab.workouts ||
            _ownerTab == _OwnerTab.diets);
    final isAtHomeTab = isMember
        ? _memberTab == _MemberTab.dashboard
        : _ownerTab == _OwnerTab.overview;

    return WillPopScope(
      onWillPop: () async {
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.of(context).pop();
          return false;
        }
        if (!isAtHomeTab) {
          setState(() {
            if (isMember) {
              _memberTab = _MemberTab.dashboard;
            } else {
              _ownerTab = _OwnerTab.overview;
            }
          });
          return false;
        }
        return true;
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.backgroundLight,
        appBar: AppBar(
          backgroundColor: AppColors.headerPrimary,
          foregroundColor: Colors.white,
          elevation: 2,
          systemOverlayStyle: const SystemUiOverlayStyle(
            statusBarColor: AppColors.headerPrimary,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
          ),
          leading: isDrawerSubPage
              ? IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  tooltip: 'Back to Dashboard',
                  onPressed: () {
                    setState(() {
                      if (isMember) {
                        _memberTab = _MemberTab.dashboard;
                      } else {
                        _ownerTab = _OwnerTab.overview;
                      }
                    });
                  },
                )
              : IconButton(
                  icon: const Icon(Icons.menu, color: Colors.white),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                ),
        titleSpacing: isMember ? NavigationToolbar.kMiddleSpacing : 4,
        title: isMember
            ? Text(
                _toolbarTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              )
            : Row(
                children: [
                  GymLogoAvatar(
                    key: const Key('header_gym_logo'),
                    logoPath: _session.gymLogoUrl,
                    size: 30,
                    borderRadius: 7,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _toolbarTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
        actions: isMember
            ? null
            : [
                IconButton(
                  key: const Key('header_qr_scanner_btn'),
                  tooltip: 'QR Attendance Scanner',
                  onPressed: _openAttendanceScanner,
                  icon: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: Colors.white,
                  ),
                ),
                IconButton(
                  tooltip: 'Alerts & Notifications',
                  onPressed: _openOwnerAlerts,
                  icon: Badge(
                    isLabelVisible: _ownerAlertCount > 0,
                    backgroundColor: AppColors.errorRed,
                    textColor: Colors.white,
                    label: Text(
                      '$_ownerAlertCount',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: Icon(
                      _ownerAlertCount > 0
                          ? Icons.notifications_active
                          : Icons.notifications_outlined,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
      ),
      drawer: Drawer(
        backgroundColor: AppColors.primaryBlue,
        child: SafeArea(
          child: Column(
            children: [
              // Compact Drawer Header with Clickable Fixed-Size Gym Logo
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                color: AppColors.primaryBlue,
                child: Row(
                  children: [
                    InkWell(
                      key: const Key('drawer_gym_logo'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: isMember
                          ? null
                          : () {
                              Navigator.pop(context);
                              _openGymProfile();
                            },
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          GymLogoAvatar(
                            logoPath: _session.gymLogoUrl,
                            size: 46,
                            borderRadius: 10,
                          ),
                          if (!isMember)
                            Positioned(
                              right: -3,
                              bottom: -3,
                              child: Container(
                                width: 17,
                                height: 17,
                                decoration: BoxDecoration(
                                  color: AppColors.welcomePrimaryContainer,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.primaryBlue,
                                    width: 1.5,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit,
                                  size: 9,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: isMember
                            ? null
                            : () {
                                Navigator.pop(context);
                                _openGymProfile();
                              },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _session.gymName.trim().isNotEmpty
                                  ? _session.gymName
                                  : 'GymStack',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _session.userName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xCCFFFFFF),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              isMember
                                  ? 'Gym Member Account'
                                  : 'Gym Owner / Admin · Edit Profile',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.warningYellow,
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
              const Divider(height: 1, color: Color(0x20FFFFFF)),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: isMember
                      ? [
                          _DrawerItem(
                            icon: Icons.dashboard_outlined,
                            label: 'Member Dashboard',
                            selected: _memberTab == _MemberTab.dashboard,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _memberTab = _MemberTab.dashboard);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.qr_code_2,
                            label: 'QR Check-in Pass',
                            selected: _memberTab == _MemberTab.checkin,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _memberTab = _MemberTab.checkin);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.calendar_month_outlined,
                            label: 'Attendance Calendar',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      MemberAttendanceCalendarScreen(
                                    memberId: _session.memberId,
                                    memberName: _session.userName,
                                  ),
                                ),
                              );
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.fitness_center,
                            label: 'My Workouts',
                            selected: _memberTab == _MemberTab.workout,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _memberTab = _MemberTab.workout);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.restaurant,
                            label: 'My Diet Plan',
                            selected: _memberTab == _MemberTab.diet,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _memberTab = _MemberTab.diet);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.storefront,
                            label: 'Online Store',
                            selected: _memberTab == _MemberTab.store,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _memberTab = _MemberTab.store);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.receipt_long_outlined,
                            label: 'Payment History',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MemberPaymentHistoryScreen(
                                    memberName: _session.userName,
                                    memberId: _session.memberId,
                                  ),
                                ),
                              );
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.shopping_bag_outlined,
                            label: 'Order History',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MemberOrderHistoryScreen(
                                    memberId: _session.memberId,
                                    memberName: _session.userName,
                                  ),
                                ),
                              );
                            },
                          ),
                          const Divider(color: Color(0x20FFFFFF), height: 8),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(14, 6, 14, 3),
                            child: Text(
                              'Account Actions',
                              style: TextStyle(
                                color: Color(0x99FFFFFF),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          _DrawerItem(
                            icon: Icons.lock_outline,
                            label: 'Change Password',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              showChangePasswordDialog(
                                context,
                                session: _session,
                              );
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.arrow_back,
                            label: 'Logout',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              _logout();
                            },
                          ),
                        ]
                      : [
                          _DrawerItem(
                            icon: Icons.dashboard,
                            label: 'Overview Stats',
                            selected: _ownerTab == _OwnerTab.overview,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _ownerTab = _OwnerTab.overview);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.notifications_active_outlined,
                            label: _ownerAlertCount > 0
                                ? 'Alerts & Notifications ($_ownerAlertCount)'
                                : 'Alerts & Notifications',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              _openOwnerAlerts();
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.groups,
                            label: 'Members List',
                            selected: _ownerTab == _OwnerTab.members,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _ownerTab = _OwnerTab.members);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.payments_outlined,
                            label: 'Pending Dues',
                            selected: false,
                            onTap: () async {
                              Navigator.pop(context);
                              final tabKey =
                                  await Navigator.of(context).push<String>(
                                MaterialPageRoute(
                                  builder: (_) => const PendingDuesScreen(),
                                ),
                              );
                              if (tabKey != null) {
                                _handleReturnedTabKey(tabKey);
                              }
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.person_add,
                            label: 'Add Gym Member',
                            selected: _ownerTab == _OwnerTab.addMember,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _ownerTab = _OwnerTab.addMember);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.badge_outlined,
                            label: 'Trainers & PT Staff',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const TrainersScreen(),
                                ),
                              );
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.card_membership,
                            label: 'Membership Plans',
                            selected: _ownerTab == _OwnerTab.memberships,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _ownerTab = _OwnerTab.memberships);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.storefront,
                            label: 'POS Store Catalog',
                            selected: _ownerTab == _OwnerTab.store,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _ownerTab = _OwnerTab.store);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.fitness_center,
                            label: 'Workout Templates',
                            selected: _ownerTab == _OwnerTab.workouts,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _ownerTab = _OwnerTab.workouts);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.restaurant_menu,
                            label: 'Diet Templates',
                            selected: _ownerTab == _OwnerTab.diets,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _ownerTab = _OwnerTab.diets);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.location_on_outlined,
                            label: 'Geo-Fence Location',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              _openGeoFenceSettings();
                            },
                          ),
                          const Divider(color: Color(0x20FFFFFF), height: 8),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(14, 6, 14, 3),
                            child: Text(
                              'Account Actions',
                              style: TextStyle(
                                color: Color(0x99FFFFFF),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          _DrawerItem(
                            icon: Icons.settings_outlined,
                            label: 'Settings',
                            selected: _ownerTab == _OwnerTab.settings,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _ownerTab = _OwnerTab.settings);
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.lock_outline,
                            label: 'Change Password',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              showChangePasswordDialog(
                                context,
                                session: _session,
                              );
                            },
                          ),
                          _DrawerItem(
                            icon: Icons.arrow_back,
                            label: 'Logout',
                            selected: false,
                            onTap: () {
                              Navigator.pop(context);
                              _logout();
                            },
                          ),
                        ],
                ),
              ),
              const Divider(color: Color(0x20FFFFFF), height: 1),
              _DrawerItem(
                icon: Icons.support_agent_outlined,
                label: 'Need Help?',
                selected: false,
                onTap: () {
                  Navigator.pop(context);
                  _openContactSupport();
                },
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        child: BottomNavigationBar(
          currentIndex: _bottomNavIndex,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.primaryBlue,
          selectedItemColor: AppColors.bottomNavActive,
          unselectedItemColor: AppColors.bottomNavInactive,
          selectedFontSize: 11.5,
          unselectedFontSize: 11,
          iconSize: 21,
          onTap: (index) {
            if (isMember) {
              switch (index) {
                case 0:
                  setState(() => _memberTab = _MemberTab.dashboard);
                  break;
                case 1:
                  setState(() => _memberTab = _MemberTab.checkin);
                  break;
                case 2:
                  setState(() => _memberTab = _MemberTab.workout);
                  break;
                case 3:
                  setState(() => _memberTab = _MemberTab.diet);
                  break;
                case 4:
                  _logout();
                  break;
              }
            } else {
              switch (index) {
                case 0:
                  setState(() => _ownerTab = _OwnerTab.overview);
                  break;
                case 1:
                  setState(() => _ownerTab = _OwnerTab.members);
                  break;
                case 2:
                  setState(() => _ownerTab = _OwnerTab.memberships);
                  break;
                case 3:
                  setState(() => _ownerTab = _OwnerTab.settings);
                  break;
              }
            }
          },
          items: isMember
              ? const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.dashboard),
                    label: 'Dashboard',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.person),
                    label: 'Check-in',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.fitness_center),
                    label: 'Workouts',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.restaurant),
                    label: 'Diets',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.arrow_back),
                    label: 'Logout',
                  ),
                ]
              : const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.admin_panel_settings),
                    label: 'Dashboard',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.groups),
                    label: 'Members',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.card_membership),
                    label: 'Plans',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.settings_rounded),
                    label: 'Settings',
                  ),
                ],
        ),
      ),
    ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.warningYellow : Colors.white;
    return Material(
      color: selected ? const Color(0x14FFFFFF) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
