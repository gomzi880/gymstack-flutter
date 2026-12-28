import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../data/models/models.dart';

/// Interactive monthly Attendance Calendar widget for members.
class MemberAttendanceCalendarCard extends StatefulWidget {
  final List<MemberCheckInRecord> checkIns;
  final List<PtSessionLog> ptSessionLogs;

  const MemberAttendanceCalendarCard({
    super.key,
    required this.checkIns,
    this.ptSessionLogs = const [],
  });

  @override
  State<MemberAttendanceCalendarCard> createState() =>
      _MemberAttendanceCalendarCardState();
}

class _MemberAttendanceCalendarCardState
    extends State<MemberAttendanceCalendarCard> {
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  Set<String> get _presentDateKeys {
    final keys = <String>{};
    for (final c in widget.checkIns) {
      if (c.status.toLowerCase() != 'allowed') continue;
      final raw = c.checkInTime?.trim();
      if (raw == null || raw.isEmpty) continue;
      final dt = DateTime.tryParse(raw);
      if (dt != null) {
        keys.add(DateFormat('yyyy-MM-dd').format(dt.toLocal()));
      } else if (raw.length >= 10) {
        keys.add(raw.substring(0, 10));
      }
    }
    return keys;
  }

  Set<String> get _ptDateKeys {
    final keys = <String>{};
    for (final p in widget.ptSessionLogs) {
      if (p.status.toUpperCase() != 'COMPLETED') continue;
      final raw = p.sessionDate?.trim();
      if (raw == null || raw.isEmpty) continue;
      final dt = DateTime.tryParse(raw);
      if (dt != null) {
        keys.add(DateFormat('yyyy-MM-dd').format(dt.toLocal()));
      } else if (raw.length >= 10) {
        keys.add(raw.substring(0, 10));
      }
    }
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    final presentKeys = _presentDateKeys;
    final ptKeys = _ptDateKeys;
    final daysInMonth =
        DateUtils.getDaysInMonth(_visibleMonth.year, _visibleMonth.month);
    // Monday = 1 ... Sunday = 7 -> leading empty cells 0..6
    final leadingBlanks = _visibleMonth.weekday - 1;
    final now = DateTime.now();
    final todayKey = DateFormat('yyyy-MM-dd').format(now);
    final monthPrefix = DateFormat('yyyy-MM').format(_visibleMonth);
    final presentThisMonth =
        presentKeys.where((k) => k.startsWith(monthPrefix)).length;

    const weekHeaders = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Attendance Calendar',
                      style: TextStyle(
                        color: AppColors.welcomeTextMain,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Monthly gym check-in history',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA6F4C5)),
                ),
                child: Text(
                  '$presentThisMonth Present',
                  style: const TextStyle(
                    color: Color(0xFF027A48),
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Month switcher
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Previous Month',
                  onPressed: () {
                    setState(() {
                      _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month - 1,
                        1,
                      );
                    });
                  },
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_visibleMonth),
                  style: const TextStyle(
                    color: AppColors.welcomeTextMain,
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Next Month',
                  onPressed: () {
                    setState(() {
                      _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month + 1,
                        1,
                      );
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
              if (idx < leadingBlanks) {
                return const SizedBox.shrink();
              }
              final day = idx - leadingBlanks + 1;
              final cellDate =
                  DateTime(_visibleMonth.year, _visibleMonth.month, day);
              final key = DateFormat('yyyy-MM-dd').format(cellDate);
              final isPresent = presentKeys.contains(key);
              final isPt = ptKeys.contains(key);
              final isToday = key == todayKey;

              return Container(
                decoration: BoxDecoration(
                  color: isPt
                      ? const Color(0xFFFEF9EC)
                      : (isPresent
                          ? const Color(0xFFECFDF3)
                          : (isToday
                              ? const Color(0xFFF1F5F9)
                              : Colors.white)),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isPt
                        ? AppColors.warningYellow
                        : (isPresent
                            ? const Color(0xFF027A48)
                            : (isToday
                                ? AppColors.primaryBlue
                                : const Color(0xFFE2E8F0))),
                    width: (isPresent || isPt || isToday) ? 1.4 : 0.8,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      '$day',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: (isPresent || isPt || isToday)
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isPt
                            ? const Color(0xFF8A5A08)
                            : (isPresent
                                ? const Color(0xFF027A48)
                                : (isToday
                                    ? AppColors.primaryBlue
                                    : AppColors.textMain)),
                      ),
                    ),
                    if (isPresent || isPt)
                      Positioned(
                        right: 3,
                        bottom: 3,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isPresent)
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF027A48),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            if (isPresent && isPt) const SizedBox(width: 2),
                            if (isPt)
                              Container(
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
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _CalendarLegendDot(
                color: Color(0xFF027A48),
                bg: Color(0xFFECFDF3),
                label: 'Gym Visit',
              ),
              _CalendarLegendDot(
                color: AppColors.warningYellow,
                bg: Color(0xFFFEF9EC),
                label: 'PT Session',
              ),
              _CalendarLegendDot(
                color: AppColors.primaryBlue,
                bg: Color(0xFFF1F5F9),
                label: 'Today',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalendarLegendDot extends StatelessWidget {
  final Color color;
  final Color bg;
  final String label;

  const _CalendarLegendDot({
    required this.color,
    required this.bg,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color, width: 1.2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Dedicated full-screen Attendance Calendar opened from the Member Side Menu.
class MemberAttendanceCalendarScreen extends StatefulWidget {
  final int memberId;
  final String memberName;
  final List<MemberCheckInRecord>? initialCheckIns;
  final List<PtSessionLog>? initialPtSessionLogs;

  const MemberAttendanceCalendarScreen({
    super.key,
    required this.memberId,
    required this.memberName,
    this.initialCheckIns,
    this.initialPtSessionLogs,
  });

  @override
  State<MemberAttendanceCalendarScreen> createState() =>
      _MemberAttendanceCalendarScreenState();
}

class _MemberAttendanceCalendarScreenState
    extends State<MemberAttendanceCalendarScreen> {
  List<MemberCheckInRecord> _checkIns = [];
  List<PtSessionLog> _ptSessionLogs = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _checkIns = List<MemberCheckInRecord>.from(widget.initialCheckIns ?? []);
    _ptSessionLogs =
        List<PtSessionLog>.from(widget.initialPtSessionLogs ?? []);
    if (widget.initialCheckIns == null && widget.memberId > 0) {
      _loadAttendance();
    }
  }

  Future<void> _loadAttendance() async {
    setState(() => _loading = true);
    try {
      final profile =
          await ApiService.instance.getMemberProfile(widget.memberId);
      if (!mounted) return;
      final logs = profile.checkIns.isNotEmpty
          ? profile.checkIns
          : (profile.member?.checkIns ?? []);
      setState(() {
        _checkIns = logs;
        _ptSessionLogs = profile.ptSessionLogs;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not load attendance logs: ${ApiService.extractError(e)}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalAllowed =
        _checkIns.where((c) => c.status.toLowerCase() == 'allowed').length;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Attendance Calendar'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            )
          : RefreshIndicator(
              onRefresh: _loadAttendance,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.welcomeTextMain,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.memberName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '$totalAllowed recorded check-ins in history',
                                  style: const TextStyle(
                                    color: Color(0xCCFFFFFF),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    MemberAttendanceCalendarCard(
                      checkIns: _checkIns,
                      ptSessionLogs: _ptSessionLogs,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
