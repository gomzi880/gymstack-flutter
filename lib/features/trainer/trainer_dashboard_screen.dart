import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../data/models/models.dart';
import '../auth/welcome_screen.dart';
import '../shared/contact_support_screen.dart';
import '../shared/widgets/gym_logo_avatar.dart';
import 'pt_session_recorder_screen.dart';

enum _TrainerTab {
  dashboard,
  members,
  calendar,
  shiftInfo,
}

/// Isolated Trainer Workspace with Side Menu Bar, Bottom Navigation Bar,
/// Member Search/Filter, Session Recorder, and Member-Wise PT Calendar.
class TrainerDashboardScreen extends StatefulWidget {
  final UserSession session;

  const TrainerDashboardScreen({super.key, required this.session});

  @override
  State<TrainerDashboardScreen> createState() => _TrainerDashboardScreenState();
}

class _TrainerDashboardScreenState extends State<TrainerDashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  TrainerDashboardResponse? _dashboard;
  bool _loading = true;
  _TrainerTab _activeTab = _TrainerTab.dashboard;

  // Search & filter state
  String _searchQuery = '';
  String _statusFilter = 'ALL'; // ALL, ACTIVE, LOW

  // Member-wise PT Calendar state
  int? _calendarMemberId;
  late DateTime _calendarMonth;
  String? _selectedCalendarDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _calendarMonth = DateTime(now.year, now.month, 1);
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.instance.getTrainerDashboard();
      if (!mounted) return;
      setState(() {
        _dashboard = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiService.extractError(e))),
      );
    }
  }

  Future<void> _logout() async {
    await SessionService.instance.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  Future<void> _openRecorder([TrainerAssignedSub? target]) async {
    final members = _dashboard?.assignedMembers ?? [];
    if (members.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No assigned PT members to record.')),
      );
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PtSessionRecorderScreen(
          assignedMembers: members,
          initialSubId: target?.id,
          isTrainerPortal: true,
        ),
      ),
    );
    if (saved == true && mounted) {
      _loadDashboard();
    }
  }

  List<TrainerAssignedSub> _filteredMembers(List<TrainerAssignedSub> all) {
    final q = _searchQuery.trim().toLowerCase();
    return all.where((sub) {
      final st = sub.status.toLowerCase();
      final matchesFilter = _statusFilter == 'ALL' ||
          (_statusFilter == 'ACTIVE' && st == 'active') ||
          (_statusFilter == 'LOW' &&
              sub.remainingSessions != null &&
              sub.remainingSessions! < 3);
      if (!matchesFilter) return false;
      if (q.isEmpty) return true;
      return sub.memberName.toLowerCase().contains(q) ||
          (sub.memberMobile ?? '').toLowerCase().contains(q) ||
          sub.planName.toLowerCase().contains(q);
    }).toList();
  }

  String _toIsoDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final s = raw.trim();
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return s;
    final dt = DateTime.tryParse(s);
    if (dt != null) return DateFormat('yyyy-MM-dd').format(dt.toLocal());
    return s.length >= 10 ? s.substring(0, 10) : '';
  }

  @override
  Widget build(BuildContext context) {
    final trainer = _dashboard?.trainer;
    final assigned = _dashboard?.assignedMembers ?? [];
    final recent = _dashboard?.recentSessions ?? [];
    final shiftName =
        trainer?.shiftName ?? widget.session.shiftName ?? 'Morning Shift';
    final shiftTiming =
        trainer?.shiftTiming ?? widget.session.shiftTiming ?? 'As scheduled';
    final gymName = _dashboard?.gym?.name ?? widget.session.gymName;
    final logoUrl = _dashboard?.gym?.logo ?? widget.session.gymLogoUrl;

    String toolbarTitle = gymName;
    switch (_activeTab) {
      case _TrainerTab.dashboard:
        toolbarTitle = gymName;
        break;
      case _TrainerTab.members:
        toolbarTitle = 'Assigned Members';
        break;
      case _TrainerTab.calendar:
        toolbarTitle = 'PT Session Calendar';
        break;
      case _TrainerTab.shiftInfo:
        toolbarTitle = 'My Shift & Profile';
        break;
    }

    return WillPopScope(
      onWillPop: () async {
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.of(context).pop();
          return false;
        }
        if (_activeTab != _TrainerTab.dashboard) {
          setState(() => _activeTab = _TrainerTab.dashboard);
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
          leading: IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            tooltip: 'Menu',
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          titleSpacing: 4,
          title: Row(
            children: [
              GymLogoAvatar(
                logoPath: logoUrl,
                size: 30,
                borderRadius: 7,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      toolbarTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Trainer • ${trainer?.trainerCode ?? widget.session.trainerCode ?? ''}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.playlist_add_check_rounded),
              tooltip: 'Record PT Session',
              onPressed: () => _openRecorder(),
            ),
          ],
        ),
        drawer: _buildTrainerDrawer(gymName, logoUrl, trainer, shiftName),
        floatingActionButton: _activeTab == _TrainerTab.shiftInfo
            ? null
            : FloatingActionButton.extended(
                backgroundColor: AppColors.warningYellow,
                foregroundColor: Colors.white,
                onPressed: () => _openRecorder(),
                icon: const Icon(Icons.playlist_add_check_rounded),
                label: const Text(
                  'Session Recorder',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.welcomeTextMain,
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadDashboard,
                child: _buildActiveBody(
                  trainer: trainer,
                  assigned: assigned,
                  recent: recent,
                  shiftName: shiftName,
                  shiftTiming: shiftTiming,
                ),
              ),
        bottomNavigationBar: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
          child: BottomNavigationBar(
            currentIndex: _activeTab.index,
            type: BottomNavigationBarType.fixed,
            backgroundColor: AppColors.primaryBlue,
            selectedItemColor: AppColors.bottomNavActive,
            unselectedItemColor: AppColors.bottomNavInactive,
            selectedFontSize: 11.5,
            unselectedFontSize: 11,
            iconSize: 21,
            onTap: (index) {
              setState(() => _activeTab = _TrainerTab.values[index]);
            },
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.groups_outlined),
                activeIcon: Icon(Icons.groups),
                label: 'Members',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.calendar_month_outlined),
                activeIcon: Icon(Icons.calendar_month),
                label: 'Calendar',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.schedule_outlined),
                activeIcon: Icon(Icons.schedule),
                label: 'Shift Info',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrainerDrawer(
    String gymName,
    String? logoUrl,
    TrainerProfile? trainer,
    String shiftName,
  ) {
    return Drawer(
      backgroundColor: AppColors.headerPrimary,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
              child: Row(
                children: [
                  GymLogoAvatar(
                    logoPath: logoUrl,
                    size: 48,
                    borderRadius: 12,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          gymName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          trainer?.name ?? widget.session.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xCCFFFFFF),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${trainer?.trainerCode ?? widget.session.trainerCode ?? 'TRAINER'} • $shiftName',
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
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0x20FFFFFF)),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _TrainerDrawerItem(
                    icon: Icons.dashboard_outlined,
                    label: 'Trainer Dashboard',
                    selected: _activeTab == _TrainerTab.dashboard,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _activeTab = _TrainerTab.dashboard);
                    },
                  ),
                  _TrainerDrawerItem(
                    icon: Icons.groups_outlined,
                    label: 'Assigned PT Members',
                    selected: _activeTab == _TrainerTab.members,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _activeTab = _TrainerTab.members);
                    },
                  ),
                  _TrainerDrawerItem(
                    icon: Icons.calendar_month_outlined,
                    label: 'Member PT Calendar',
                    selected: _activeTab == _TrainerTab.calendar,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _activeTab = _TrainerTab.calendar);
                    },
                  ),
                  _TrainerDrawerItem(
                    icon: Icons.playlist_add_check_rounded,
                    label: 'Record PT Session',
                    selected: false,
                    onTap: () {
                      Navigator.pop(context);
                      _openRecorder();
                    },
                  ),
                  _TrainerDrawerItem(
                    icon: Icons.schedule_outlined,
                    label: 'My Shift & Profile',
                    selected: _activeTab == _TrainerTab.shiftInfo,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _activeTab = _TrainerTab.shiftInfo);
                    },
                  ),
                  const Divider(color: Color(0x20FFFFFF), height: 12),
                  _TrainerDrawerItem(
                    icon: Icons.logout_rounded,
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
            _TrainerDrawerItem(
              icon: Icons.support_agent_outlined,
              label: 'Need Help?',
              selected: false,
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        ContactSupportScreen(session: widget.session),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveBody({
    required TrainerProfile? trainer,
    required List<TrainerAssignedSub> assigned,
    required List<PtSessionLog> recent,
    required String shiftName,
    required String shiftTiming,
  }) {
    switch (_activeTab) {
      case _TrainerTab.dashboard:
        final filtered = _filteredMembers(assigned);
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
          children: [
            _buildShiftHeroCard(
              trainer: trainer,
              assigned: assigned,
              shiftName: shiftName,
              shiftTiming: shiftTiming,
            ),
            const SizedBox(height: 16),
            _buildSearchAndFilterBar(assigned.length),
            const SizedBox(height: 14),
            const Text(
              'ASSIGNED PT MEMBERS',
              style: TextStyle(
                color: AppColors.welcomeTextMain,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            if (filtered.isEmpty)
              _buildEmptyMembersCard(assigned.isEmpty)
            else
              ...filtered.map(_buildMemberCard),
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'RECENT SESSION LOGS',
                style: TextStyle(
                  color: AppColors.welcomeTextMain,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              ...recent.take(10).map(_buildLogRow),
            ],
          ],
        );

      case _TrainerTab.members:
        final filtered = _filteredMembers(assigned);
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
          children: [
            _buildSearchAndFilterBar(assigned.length),
            const SizedBox(height: 12),
            Text(
              '${filtered.length} Assigned Member${filtered.length == 1 ? '' : 's'}',
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (filtered.isEmpty)
              _buildEmptyMembersCard(assigned.isEmpty)
            else
              ...filtered.map(_buildMemberCard),
          ],
        );

      case _TrainerTab.calendar:
        return _buildMemberCalendarView(assigned, recent);

      case _TrainerTab.shiftInfo:
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _buildShiftHeroCard(
              trainer: trainer,
              assigned: assigned,
              shiftName: shiftName,
              shiftTiming: shiftTiming,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TRAINER DETAILS',
                    style: TextStyle(
                      color: AppColors.welcomeTextMain,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _InfoLine('Trainer Code',
                      trainer?.trainerCode ?? widget.session.trainerCode ?? '-'),
                  _InfoLine('Shift Name', shiftName),
                  _InfoLine('Shift Timings', shiftTiming),
                  _InfoLine('Mobile', trainer?.mobile ?? '-'),
                  if (trainer?.email != null && trainer!.email!.isNotEmpty)
                    _InfoLine('Email', trainer.email!),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _logout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB42318),
                  side: const BorderSide(color: Color(0xFFFECDCA)),
                  backgroundColor: const Color(0xFFFEF3F2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text(
                  'Logout from Trainer Account',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildShiftHeroCard({
    required TrainerProfile? trainer,
    required List<TrainerAssignedSub> assigned,
    required String shiftName,
    required String shiftTiming,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.welcomeTextMain,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0x33CC8915),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.warningYellow),
                ),
                child: const Text(
                  'MY SHIFT',
                  style: TextStyle(
                    color: AppColors.warningYellow,
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                trainer?.name ?? widget.session.userName,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            shiftName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            shiftTiming,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _StatPill(label: 'PT Members', value: '${assigned.length}'),
              const SizedBox(width: 10),
              _StatPill(
                label: 'Active Sessions',
                value: '${trainer?.activeSessionsLeft ?? 0}',
              ),
              const SizedBox(width: 10),
              _StatPill(
                label: 'Done / Mo',
                value: '${trainer?.completedSessionsMonth ?? 0}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterBar(int totalCount) {
    return Column(
      children: [
        TextField(
          key: const Key('trainer_member_search_field'),
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: const InputDecoration(
            hintText: 'Search assigned member by name, phone, or plan...',
            prefixIcon: Icon(Icons.search_rounded),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final item in const [
              ('ALL', 'All'),
              ('ACTIVE', 'Active'),
              ('LOW', 'Low (< 3)'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(item.$2),
                  selected: _statusFilter == item.$1,
                  selectedColor: AppColors.welcomeTextMain,
                  labelStyle: TextStyle(
                    color: _statusFilter == item.$1
                        ? Colors.white
                        : AppColors.welcomeTextMain,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  onSelected: (_) => setState(() => _statusFilter = item.$1),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyMembersCard(bool noAssigned) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Text(
        noAssigned
            ? 'No members assigned to your Personal Training roster yet.'
            : 'No assigned members match "$_searchQuery".',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textMuted),
      ),
    );
  }

  Widget _buildMemberCard(TrainerAssignedSub sub) {
    final active = sub.status.toLowerCase() == 'active';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sub.memberName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.welcomeTextMain,
                      ),
                    ),
                    Text(
                      '${sub.planName} • Exp: ${sub.endDate ?? '-'}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFFECFDF3)
                      : const Color(0xFFFEF3F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  sub.status,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: active
                        ? const Color(0xFF027A48)
                        : const Color(0xFFB42318),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF9EC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFF4D38A)),
                ),
                child: Text(
                  sub.remainingSessions != null
                      ? '${sub.remainingSessions} / ${sub.totalSessions ?? sub.remainingSessions} Sessions Left'
                      : 'Duration Plan',
                  style: const TextStyle(
                    color: Color(0xFF8A5A08),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (sub.memberMobile != null && sub.memberMobile!.isNotEmpty)
                IconButton(
                  icon: const Icon(
                    Icons.phone_outlined,
                    color: Color(0xFF027A48),
                    size: 20,
                  ),
                  tooltip: 'Call Member',
                  onPressed: () {
                    launchUrl(Uri.parse('tel:${sub.memberMobile}'));
                  },
                ),
              OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _calendarMemberId = sub.memberId;
                    _selectedCalendarDate = null;
                    _activeTab = _TrainerTab.calendar;
                  });
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF8A5A08),
                  side: const BorderSide(color: Color(0xFFF4D38A)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.calendar_month_outlined, size: 14),
                label: const Text('Calendar', style: TextStyle(fontSize: 11)),
              ),
              ElevatedButton(
                onPressed: () => _openRecorder(sub),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.welcomeTextMain,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Record Session',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogRow(PtSessionLog log) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.memberName ?? 'Member',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.welcomeTextMain,
                  ),
                ),
                Text(
                  '${_toIsoDate(log.sessionDate)}${log.notes != null && log.notes!.isNotEmpty ? ' • ${log.notes}' : ''}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Text(
            log.status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: log.status == 'COMPLETED'
                  ? const Color(0xFF027A48)
                  : const Color(0xFFB42318),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberCalendarView(
    List<TrainerAssignedSub> assigned,
    List<PtSessionLog> allLogs,
  ) {
    final seenIds = <int>{};
    final uniqueMembers = <TrainerAssignedSub>[];
    for (final s in assigned) {
      if (s.memberId > 0 && seenIds.add(s.memberId)) {
        uniqueMembers.add(s);
      }
    }

    final filteredLogs = _calendarMemberId == null
        ? allLogs
        : allLogs.where((l) => l.memberId == _calendarMemberId).toList();

    final daysInMonth =
        DateUtils.getDaysInMonth(_calendarMonth.year, _calendarMonth.month);
    final leadingBlanks = _calendarMonth.weekday - 1;
    final monthPrefix = DateFormat('yyyy-MM').format(_calendarMonth);

    final completedByDate = <String, int>{};
    final logsByDate = <String, List<PtSessionLog>>{};
    for (final log in filteredLogs) {
      final k = _toIsoDate(log.sessionDate);
      if (k.isEmpty) continue;
      logsByDate.putIfAbsent(k, () => []).add(log);
      if (log.status.toUpperCase() == 'COMPLETED') {
        completedByDate[k] = (completedByDate[k] ?? 0) + 1;
      }
    }

    final monthCompletedCount = filteredLogs
        .where((l) =>
            _toIsoDate(l.sessionDate).startsWith(monthPrefix) &&
            l.status.toUpperCase() == 'COMPLETED')
        .length;

    final selectedLogs = _selectedCalendarDate != null
        ? (logsByDate[_selectedCalendarDate!] ?? const <PtSessionLog>[])
        : const <PtSessionLog>[];

    const weekHeaders = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Member-Wise PT Calendar',
                      style: TextStyle(
                        color: AppColors.welcomeTextMain,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF9EC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFF4D38A)),
                    ),
                    child: Text(
                      '$monthCompletedCount Completed',
                      style: const TextStyle(
                        color: Color(0xFF8A5A08),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                value: uniqueMembers.any((m) => m.memberId == _calendarMemberId)
                    ? _calendarMemberId
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Select Member',
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All Assigned Members'),
                  ),
                  ...uniqueMembers.map(
                    (m) => DropdownMenuItem<int?>(
                      value: m.memberId,
                      child: Text(m.memberName),
                    ),
                  ),
                ],
                onChanged: (v) {
                  setState(() {
                    _calendarMemberId = v;
                    _selectedCalendarDate = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () {
                      setState(() {
                        _calendarMonth = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month - 1,
                          1,
                        );
                      });
                    },
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_calendarMonth),
                    style: const TextStyle(
                      color: AppColors.welcomeTextMain,
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () {
                      setState(() {
                        _calendarMonth = DateTime(
                          _calendarMonth.year,
                          _calendarMonth.month + 1,
                          1,
                        );
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: weekHeaders
                    .map(
                      (d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: leadingBlanks + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (_, idx) {
                  if (idx < leadingBlanks) return const SizedBox.shrink();
                  final day = idx - leadingBlanks + 1;
                  final cellDate =
                      DateTime(_calendarMonth.year, _calendarMonth.month, day);
                  final key = DateFormat('yyyy-MM-dd').format(cellDate);
                  final completed = completedByDate[key] ?? 0;
                  final isSelected = _selectedCalendarDate == key;

                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setState(() {
                        _selectedCalendarDate = isSelected ? null : key;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: completed > 0
                            ? const Color(0xFFFEF3C7)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.welcomeTextMain
                              : (completed > 0
                                  ? AppColors.warningYellow
                                  : const Color(0xFFE2E8F0)),
                          width: (completed > 0 || isSelected) ? 1.5 : 0.8,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: completed > 0
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: completed > 0
                                  ? const Color(0xFF8A5A08)
                                  : AppColors.textMain,
                            ),
                          ),
                          if (completed > 0)
                            Container(
                              margin: const EdgeInsets.only(top: 2),
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.warningYellow,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (_selectedCalendarDate != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Sessions on $_selectedCalendarDate',
                  style: const TextStyle(
                    color: AppColors.welcomeTextMain,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                if (selectedLogs.isEmpty)
                  const Text(
                    'No PT sessions logged on this date.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  )
                else
                  ...selectedLogs.map(_buildLogRow),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'MONTH SESSIONS',
          style: TextStyle(
            color: AppColors.welcomeTextMain,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        ...filteredLogs
            .where((l) => _toIsoDate(l.sessionDate).startsWith(monthPrefix))
            .map(_buildLogRow),
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12.5,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.welcomeTextMain,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainerDrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TrainerDrawerItem({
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14.5,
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

class _StatPill extends StatelessWidget {
  final String label;
  final String value;

  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0x1AFFFFFF),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
