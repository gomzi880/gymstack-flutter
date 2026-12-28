import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../core/services/session_service.dart';
import '../../data/models/models.dart';
import '../auth/welcome_screen.dart';
import 'pt_session_recorder_screen.dart';

/// Isolated Trainer Workspace Screen — exposes ONLY the trainer's shift,
/// their own assigned PT members, and the PT Session Recorder.
class TrainerDashboardScreen extends StatefulWidget {
  final UserSession session;

  const TrainerDashboardScreen({super.key, required this.session});

  @override
  State<TrainerDashboardScreen> createState() => _TrainerDashboardScreenState();
}

class _TrainerDashboardScreenState extends State<TrainerDashboardScreen> {
  TrainerDashboardResponse? _dashboard;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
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

  @override
  Widget build(BuildContext context) {
    final trainer = _dashboard?.trainer;
    final assigned = _dashboard?.assignedMembers ?? [];
    final recent = _dashboard?.recentSessions ?? [];
    final shiftName =
        trainer?.shiftName ?? widget.session.shiftName ?? 'Morning Shift';
    final shiftTiming =
        trainer?.shiftTiming ?? widget.session.shiftTiming ?? 'As scheduled';

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.welcomeTextMain,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _dashboard?.gym?.name ?? widget.session.gymName,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            Text(
              'Trainer Portal • ${trainer?.trainerCode ?? widget.session.trainerCode ?? ''}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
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
              child:
                  CircularProgressIndicator(color: AppColors.welcomeTextMain),
            )
          : RefreshIndicator(
              onRefresh: _loadDashboard,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
                children: [
                  // My Shift Hero Card
                  Container(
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
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x33CC8915),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppColors.warningYellow,
                                ),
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
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _StatPill(
                              label: 'PT Members',
                              value: '${assigned.length}',
                            ),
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
                  ),
                  const SizedBox(height: 18),

                  // Assigned Members List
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
                  if (assigned.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: const Text(
                        'No members assigned to your Personal Training roster yet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  else
                    ...assigned.map((sub) {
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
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
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF9EC),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFF4D38A),
                                    ),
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
                                const Spacer(),
                                if (sub.memberMobile != null &&
                                    sub.memberMobile!.isNotEmpty)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.phone_outlined,
                                      color: Color(0xFF027A48),
                                    ),
                                    tooltip: 'Call Member',
                                    onPressed: () {
                                      launchUrl(
                                        Uri.parse('tel:${sub.memberMobile}'),
                                      );
                                    },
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
                    }),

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
                    ...recent.take(10).map(
                          (log) => Container(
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        log.memberName ?? 'Member',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.welcomeTextMain,
                                        ),
                                      ),
                                      Text(
                                        '${log.sessionDate ?? ''}${log.notes != null && log.notes!.isNotEmpty ? ' • ${log.notes}' : ''}',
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
                          ),
                        ),
                  ],
                ],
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
