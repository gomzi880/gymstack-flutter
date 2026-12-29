import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_service.dart';
import '../../data/models/models.dart';

/// Interactive monthly Attendance & Completed PT Calendar widget for members.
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
  String? _selectedDateKey;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  String _toDateKey(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final s = raw.trim();
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s)) return s;
    final dt = DateTime.tryParse(s);
    if (dt != null) {
      return DateFormat('yyyy-MM-dd').format(dt.toLocal());
    }
    return s.length >= 10 ? s.substring(0, 10) : '';
  }

  Set<String> get _presentDateKeys {
    final keys = <String>{};
    for (final c in widget.checkIns) {
      if (c.status.toLowerCase() != 'allowed') continue;
      final k = _toDateKey(c.checkInTime);
      if (k.isNotEmpty) keys.add(k);
    }
    return keys;
  }

  Set<String> get _ptDateKeys {
    final keys = <String>{};
    for (final p in widget.ptSessionLogs) {
      if (p.status.toUpperCase() != 'COMPLETED') continue;
      final k = _toDateKey(p.sessionDate);
      if (k.isNotEmpty) keys.add(k);
    }
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    final presentKeys = _presentDateKeys;
    final ptKeys = _ptDateKeys;
    final daysInMonth =
        DateUtils.getDaysInMonth(_visibleMonth.year, _visibleMonth.month);
    final leadingBlanks = _visibleMonth.weekday - 1;
    final now = DateTime.now();
    final todayKey = DateFormat('yyyy-MM-dd').format(now);
    final monthPrefix = DateFormat('yyyy-MM').format(_visibleMonth);
    final presentThisMonth =
        presentKeys.where((k) => k.startsWith(monthPrefix)).length;
    final ptThisMonth = ptKeys.where((k) => k.startsWith(monthPrefix)).length;

    const weekHeaders = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final selectedCheckIns = _selectedDateKey == null
        ? const <MemberCheckInRecord>[]
        : widget.checkIns
            .where((c) => _toDateKey(c.checkInTime) == _selectedDateKey)
            .toList();
    final selectedPtLogs = _selectedDateKey == null
        ? const <PtSessionLog>[]
        : widget.ptSessionLogs
            .where((p) => _toDateKey(p.sessionDate) == _selectedDateKey)
            .toList();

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
                      'Gym visits & completed PT sessions',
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
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA6F4C5)),
                ),
                child: Text(
                  '$presentThisMonth Present',
                  style: const TextStyle(
                    color: Color(0xFF027A48),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (ptThisMonth > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF9EC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF4D38A)),
                  ),
                  child: Text(
                    '$ptThisMonth PT',
                    style: const TextStyle(
                      color: Color(0xFF8A5A08),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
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
              final isSelected = _selectedDateKey == key;

              final BoxDecoration cellDecoration;
              if (isPresent && isPt) {
                cellDecoration = BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: [0.5, 0.5],
                    colors: [Color(0xFFDCFCE7), Color(0xFFFEF3C7)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.welcomeTextMain
                        : AppColors.warningYellow,
                    width: isSelected ? 2 : 1.5,
                  ),
                );
              } else {
                cellDecoration = BoxDecoration(
                  color: isPt
                      ? const Color(0xFFFEF3C7)
                      : (isPresent
                          ? const Color(0xFFECFDF3)
                          : (isToday
                              ? const Color(0xFFF1F5F9)
                              : Colors.white)),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.welcomeTextMain
                        : (isPt
                            ? AppColors.warningYellow
                            : (isPresent
                                ? const Color(0xFF027A48)
                                : (isToday
                                    ? AppColors.primaryBlue
                                    : const Color(0xFFE2E8F0)))),
                    width: (isPresent || isPt || isToday || isSelected)
                        ? 1.5
                        : 0.8,
                  ),
                );
              }

              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  setState(() {
                    _selectedDateKey = isSelected ? null : key;
                  });
                },
                child: Container(
                  decoration: cellDecoration,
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
                          color: (isPresent && isPt)
                              ? AppColors.welcomeTextMain
                              : (isPt
                                  ? const Color(0xFF8A5A08)
                                  : (isPresent
                                      ? const Color(0xFF027A48)
                                      : (isToday
                                          ? AppColors.primaryBlue
                                          : AppColors.textMain))),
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
                bg: Color(0xFFFEF3C7),
                label: 'PT Session',
                splitGreenGold: true,
              ),
              _CalendarLegendDot(
                color: AppColors.primaryBlue,
                bg: Color(0xFFF1F5F9),
                label: 'Today',
              ),
            ],
          ),
          if (_selectedDateKey != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Activity on $_selectedDateKey',
                    style: const TextStyle(
                      color: AppColors.welcomeTextMain,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (selectedCheckIns.isEmpty && selectedPtLogs.isEmpty)
                    const Text(
                      'No gym visits or PT sessions recorded.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    )
                  else ...[
                    ...selectedCheckIns.map(
                      (c) => Text(
                        '• Gym Check-In (${c.status})',
                        style: const TextStyle(
                          color: Color(0xFF027A48),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    ...selectedPtLogs.map(
                      (p) => Text(
                        '• PT Session (${p.status})${p.trainerName != null && p.trainerName!.isNotEmpty ? ' — ${p.trainerName}' : ''}${p.notes != null && p.notes!.isNotEmpty ? ': ${p.notes}' : ''}',
                        style: const TextStyle(
                          color: Color(0xFF8A5A08),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CalendarLegendDot extends StatelessWidget {
  final Color color;
  final Color bg;
  final String label;
  final bool splitGreenGold;

  const _CalendarLegendDot({
    required this.color,
    required this.bg,
    required this.label,
    this.splitGreenGold = false,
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
            color: splitGreenGold ? null : bg,
            gradient: splitGreenGold
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: [0.5, 0.5],
                    colors: [Color(0xFFDCFCE7), Color(0xFFFEF3C7)],
                  )
                : null,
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

/// Dedicated full-screen Attendance & Completed Session Calendar opened from Side Menu.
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
    final totalPtCompleted = _ptSessionLogs
        .where((p) => p.status.toUpperCase() == 'COMPLETED')
        .length;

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
                                  '$totalAllowed gym visits • $totalPtCompleted completed PT sessions',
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
                    if (_ptSessionLogs.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'COMPLETED PT SESSION LOGS',
                        style: TextStyle(
                          color: AppColors.welcomeTextMain,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._ptSessionLogs.take(20).map(
                            (log) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: AppColors.borderLight),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          log.trainerName != null &&
                                                  log.trainerName!.isNotEmpty
                                              ? 'Trainer: ${log.trainerName}'
                                              : 'Personal Training Session',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.welcomeTextMain,
                                          ),
                                        ),
                                        Text(
                                          '${log.sessionDate ?? ''}${log.notes != null && log.notes!.isNotEmpty ? ' • ${log.notes}' : ''}',
                                          style: const TextStyle(
                                            fontSize: 12,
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
            ),
    );
  }
}
