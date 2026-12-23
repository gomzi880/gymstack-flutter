import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/member_cart_service.dart';
import '../../core/services/session_service.dart';
import '../auth/welcome_screen.dart';
import '../shared/contact_support_screen.dart';
import '../shared/widgets/change_password_dialog.dart';
import '../member/member_checkin_tab.dart';
import '../member/member_dashboard_tab.dart';
import '../member/member_diet_tab.dart';
import '../member/member_store_tab.dart';
import '../member/member_workout_tab.dart';
import '../owner/add_member_tab.dart';
import '../owner/diets_tab.dart';
import '../owner/members_tab.dart';
import '../owner/memberships_tab.dart';
import '../owner/overview_tab.dart';
import '../owner/owner_notifications_screen.dart';
import '../owner/pending_dues_screen.dart';
import '../owner/store_tab.dart';
import '../owner/workouts_tab.dart';

enum _OwnerTab {
  overview,
  members,
  addMember,
  memberships,
  store,
  workouts,
  diets,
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

  _OwnerTab _ownerTab = _OwnerTab.overview;
  _MemberTab _memberTab = _MemberTab.dashboard;
  int _ownerAlertCount = 0;
  Timer? _alertPollTimer;

  @override
  void initState() {
    super.initState();
    if (!widget.session.isMember) {
      _refreshOwnerAlerts();
      _alertPollTimer = Timer.periodic(
        const Duration(seconds: 20),
        (_) => _refreshOwnerAlerts(),
      );
    }
  }

  @override
  void dispose() {
    _alertPollTimer?.cancel();
    super.dispose();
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
        builder: (_) => ContactSupportScreen(session: widget.session),
      ),
    );
  }

  Future<void> _logout() async {
    if (!widget.session.isMember) {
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
    if (widget.session.isMember) {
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
          return 'Order Supplements';
      }
    } else {
      switch (_ownerTab) {
        case _OwnerTab.overview:
          return widget.session.gymName;
        case _OwnerTab.members:
          return 'Members Directory';
        case _OwnerTab.addMember:
          return 'Register Gym Member';
        case _OwnerTab.memberships:
          return 'Membership Plans';
        case _OwnerTab.store:
          return 'POS Product Catalog';
        case _OwnerTab.workouts:
          return 'Workout routine Templates';
        case _OwnerTab.diets:
          return 'Diet routine Templates';
      }
    }
  }

  int get _bottomNavIndex {
    if (widget.session.isMember) {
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
          return 2;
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
      }
    });
  }

  Widget _buildBody() {
    if (widget.session.isMember) {
      switch (_memberTab) {
        case _MemberTab.dashboard:
          return MemberDashboardTab(
            memberId: widget.session.memberId,
            initialMemberName: widget.session.userName,
            session: widget.session,
          );
        case _MemberTab.checkin:
          return MemberCheckinTab(
            memberId: widget.session.memberId,
            userName: widget.session.userName,
          );
        case _MemberTab.workout:
          return MemberWorkoutTab(memberId: widget.session.memberId);
        case _MemberTab.diet:
          return MemberDietTab(memberId: widget.session.memberId);
        case _MemberTab.store:
          return MemberStoreTab(memberId: widget.session.memberId);
      }
    } else {
      switch (_ownerTab) {
        case _OwnerTab.overview:
          return OverviewTab(
            gymName: widget.session.gymName,
            session: widget.session,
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
          return const MembershipsTab();
        case _OwnerTab.store:
          return const StoreTab();
        case _OwnerTab.workouts:
          return const WorkoutsTab();
        case _OwnerTab.diets:
          return const DietsTab();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMember = widget.session.isMember;

    return Scaffold(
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
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.white),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Text(
          _toolbarTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: isMember
            ? null
            : [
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
              // Navigation Drawer Header (nav_header_main.xml)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                color: AppColors.primaryBlue,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(
                      'assets/images/ic_gymstack_logo.png',
                      width: 140,
                      height: 40,
                      fit: BoxFit.contain,
                      alignment: Alignment.centerLeft,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: Color(0x20FFFFFF)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: AppColors.accentBlue,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person,
                            color: AppColors.primaryBlue,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.session.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isMember
                                    ? 'Gym Member Account'
                                    : 'Gym Owner / Admin',
                                style: const TextStyle(
                                  color: AppColors.warningYellow,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: isMember
                      ? [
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
                            label: 'Order Supplements',
                            selected: _memberTab == _MemberTab.store,
                            onTap: () {
                              Navigator.pop(context);
                              setState(() => _memberTab = _MemberTab.store);
                            },
                          ),
                          const Divider(color: Color(0x20FFFFFF)),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: Text(
                              'Account Actions',
                              style: TextStyle(
                                color: Color(0x99FFFFFF),
                                fontSize: 11,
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
                                session: widget.session,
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
                          const Divider(color: Color(0x20FFFFFF)),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: Text(
                              'Account Actions',
                              style: TextStyle(
                                color: Color(0x99FFFFFF),
                                fontSize: 11,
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
                                session: widget.session,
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
          selectedItemColor: AppColors.warningYellow,
          unselectedItemColor: Colors.white,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          iconSize: 20,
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
                  _logout();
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
                    icon: Icon(Icons.arrow_back),
                    label: 'Logout',
                  ),
                ],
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
    return ListTile(
      leading: Icon(icon, color: color, size: 22),
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 14,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
        ),
      ),
      selected: selected,
      selectedTileColor: const Color(0x14FFFFFF),
      onTap: onTap,
    );
  }
}
