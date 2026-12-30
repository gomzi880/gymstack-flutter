import '../../data/models/models.dart';

class RenewalRolloverSummary {
  final String planType;
  final int durationDays;
  final int carriedDays;
  final int carriedSessions;
  final DateTime startDate;
  final DateTime endDate;
  final int? baseSessions;
  final int? finalSessions;

  const RenewalRolloverSummary({
    required this.planType,
    required this.durationDays,
    required this.carriedDays,
    required this.carriedSessions,
    required this.startDate,
    required this.endDate,
    this.baseSessions,
    this.finalSessions,
  });

  bool get hasRollover => carriedDays > 0 || carriedSessions > 0;
}

class RenewalRolloverHelper {
  RenewalRolloverHelper._();

  static DateTime? parseDateOnly(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
    if (isoMatch != null) {
      return DateTime(
        int.parse(isoMatch.group(1)!),
        int.parse(isoMatch.group(2)!),
        int.parse(isoMatch.group(3)!),
      );
    }
    final dmyMatch = RegExp(r'^(\d{2})-(\d{2})-(\d{4})').firstMatch(trimmed);
    if (dmyMatch != null) {
      return DateTime(
        int.parse(dmyMatch.group(3)!),
        int.parse(dmyMatch.group(2)!),
        int.parse(dmyMatch.group(1)!),
      );
    }
    final dt = DateTime.tryParse(trimmed);
    return dt == null ? null : DateTime(dt.year, dt.month, dt.day);
  }

  static String formatYYYYMMDD(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String formatDDMMYYYY(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$d-$m-$y';
  }

  static RenewalRolloverSummary calculate({
    required List<MemberMembershipRecord> existingPlans,
    required String planType,
    required String startDateText,
    int durationMonths = 1,
    int? durationDaysOverride,
    int? baseSessions,
    DateTime? referenceDate,
  }) {
    final normalizedType = planType.toUpperCase() == 'PT' ? 'PT' : 'GYM';
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startDate = parseDateOnly(startDateText) ?? today;
    final durationDays = (durationDaysOverride != null && durationDaysOverride > 0)
        ? durationDaysOverride
        : (durationMonths < 1 ? 1 : durationMonths) * 30;

    DateTime? latestEnd;
    var carriedSessions = 0;

    for (final plan in existingPlans) {
      final status = (plan.status ?? 'Active').trim();
      if (status != 'Active') continue;

      final matchesType = normalizedType == 'PT' ? plan.isPt : !plan.isPt;
      if (!matchesType) continue;

      final prevEnd = parseDateOnly(plan.endDate);
      if (prevEnd != null && prevEnd.isAfter(today)) {
        if (latestEnd == null || prevEnd.isAfter(latestEnd)) {
          latestEnd = prevEnd;
        }
      }

      if (normalizedType == 'PT' && (prevEnd == null || !prevEnd.isBefore(today))) {
        final rem = plan.remainingSessions ?? 0;
        if (rem > 0) {
          carriedSessions += rem;
        }
      }
    }

    final carriedDays =
        latestEnd != null ? latestEnd.difference(today).inDays : 0;
    final endDate = startDate.add(Duration(days: durationDays + carriedDays));

    final resolvedBaseSessions =
        normalizedType == 'PT' ? (baseSessions ?? 0).clamp(0, 100000) : null;
    final finalSessions = normalizedType == 'PT'
        ? (resolvedBaseSessions! + carriedSessions)
        : null;

    return RenewalRolloverSummary(
      planType: normalizedType,
      durationDays: durationDays,
      carriedDays: carriedDays < 0 ? 0 : carriedDays,
      carriedSessions: carriedSessions,
      startDate: startDate,
      endDate: endDate,
      baseSessions: resolvedBaseSessions,
      finalSessions: finalSessions,
    );
  }
}
