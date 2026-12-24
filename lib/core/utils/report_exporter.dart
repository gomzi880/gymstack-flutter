import 'dart:convert';
import 'dart:io';

import '../../data/models/models.dart';
import 'date_utils.dart';

/// Generated Gym Owner report bundle (UTF-8 BOM Excel-compatible `.csv`).
class GeneratedReportResult {
  final String fileName;
  final String csvContent;
  final String? savedFilePath;
  final String summaryText;

  const GeneratedReportResult({
    required this.fileName,
    required this.csvContent,
    required this.savedFilePath,
    required this.summaryText,
  });
}

/// Builds and saves Excel-compatible CSV reports from live gym dashboard data.
class ReportExporter {
  ReportExporter._();

  /// Escapes a value cleanly for RFC-4180 CSV.
  static String escapeCsvCell(Object? value) {
    final raw = (value ?? '').toString();
    final escaped = raw.replaceAll('"', '""');
    if (escaped.contains(',') ||
        escaped.contains('"') ||
        escaped.contains('\n') ||
        escaped.contains('\r')) {
      return '"$escaped"';
    }
    return escaped;
  }

  /// Generates a complete Gym Executive & Member Status CSV report.
  static String buildGymReportCsv({
    required String gymName,
    required StatsDetails stats,
    required List<Member> members,
    required double memberGrowthPct,
    required int todayCheckins,
    DateTime? generatedAt,
  }) {
    final now = generatedAt ?? DateTime.now();
    final dateStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final pendingFromStats = (stats.totalInvoiced - stats.revenueCollected);
    final pendingFromMembers = members.fold<double>(
      0.0,
      (sum, m) => sum + ((m.dueAmount ?? 0.0) > 0 ? (m.dueAmount ?? 0.0) : 0.0),
    );
    final effectivePending =
        pendingFromStats > 0 ? pendingFromStats : pendingFromMembers;

    final buffer = StringBuffer();
    void writeRow(List<Object?> cols) {
      buffer.writeln(cols.map(escapeCsvCell).join(','));
    }

    writeRow(['GymStack Executive Report']);
    writeRow(['Gym Name', gymName.isEmpty ? 'My Gym' : gymName]);
    writeRow(['Generated At', dateStr]);
    writeRow([]);

    writeRow(['KPI Summary', 'Value']);
    writeRow(['Total Members', stats.totalMembers]);
    writeRow([
      'Member Growth vs Last Month',
      '${memberGrowthPct >= 0 ? '+' : ''}${memberGrowthPct.toStringAsFixed(0)}%',
    ]);
    writeRow(['Active Members', stats.activeMembers]);
    writeRow(['Today Check-ins', todayCheckins]);
    writeRow(['Revenue Collected (INR)', AppDateUtils.formatINR(stats.revenueCollected)]);
    writeRow(['Total Invoiced (INR)', AppDateUtils.formatINR(stats.totalInvoiced)]);
    writeRow(['Total Expenses (INR)', AppDateUtils.formatINR(stats.totalExpenses)]);
    writeRow(['Net Profit (INR)', AppDateUtils.formatINR(stats.netProfit)]);
    writeRow(['Pending Dues (INR)', AppDateUtils.formatINR(effectivePending)]);
    writeRow(['Expiring Soon Count', stats.expiringMemberships]);
    writeRow([]);

    writeRow([
      'Member ID',
      'Full Name',
      'Phone',
      'Email',
      'Status',
      'Membership Plan',
      'Due Amount (INR)',
      'Created / Join Date',
      'Expiry Date',
    ]);

    if (members.isEmpty) {
      writeRow(['--', 'No members added yet', '--', '--', '--', '--', '0', '--', '--']);
    } else {
      for (final m in members) {
        final phone = (m.mobile != null && m.mobile!.isNotEmpty)
            ? m.mobile!
            : (m.phone ?? '');
        writeRow([
          m.memberId ?? 'GS-${m.id}',
          m.name,
          phone,
          m.email ?? '',
          m.status ?? 'Active',
          m.membershipName ?? 'Standard Plan',
          (m.dueAmount ?? 0.0).toStringAsFixed(2),
          m.createdAt ?? '',
          m.membershipEndDate ?? '',
        ]);
      }
    }

    return buffer.toString();
  }

  /// Saves the CSV with UTF-8 BOM so Microsoft Excel / Google Sheets opens cleanly.
  static Future<GeneratedReportResult> generateAndSaveReport({
    required String gymName,
    required StatsDetails stats,
    required List<Member> members,
    required double memberGrowthPct,
    required int todayCheckins,
    Directory? overrideDirectory,
  }) async {
    final csv = buildGymReportCsv(
      gymName: gymName,
      stats: stats,
      members: members,
      memberGrowthPct: memberGrowthPct,
      todayCheckins: todayCheckins,
    );

    final slug = (gymName.isEmpty ? 'gymstack' : gymName)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final dateTag = AppDateUtils.todayYYYYMMDD().replaceAll('-', '');
    final fileName = '${slug.isEmpty ? 'gymstack' : slug}_report_$dateTag.csv';

    final bytes = <int>[0xEF, 0xBB, 0xBF, ...utf8.encode(csv)];

    String? savedPath;
    final candidates = <Directory>[
      if (overrideDirectory != null) overrideDirectory,
      if (Platform.isAndroid) Directory('/storage/emulated/0/Download'),
      Directory.systemTemp,
    ];

    for (final dir in candidates) {
      try {
        if (!await dir.exists()) {
          continue;
        }
        final file = File('${dir.path}${Platform.pathSeparator}$fileName');
        await file.writeAsBytes(bytes, flush: true);
        savedPath = file.path;
        break;
      } catch (_) {
        // Fallback to next writable directory if scoped storage denies Download.
      }
    }

    final pendingFromStats = (stats.totalInvoiced - stats.revenueCollected);
    final pendingFromMembers = members.fold<double>(
      0.0,
      (sum, m) => sum + ((m.dueAmount ?? 0.0) > 0 ? (m.dueAmount ?? 0.0) : 0.0),
    );
    final effectivePending =
        pendingFromStats > 0 ? pendingFromStats : pendingFromMembers;

    final summaryText =
        'GymStack Executive Report (${gymName.isEmpty ? 'My Gym' : gymName})\n'
        'Total Members: ${stats.totalMembers} | Active: ${stats.activeMembers}\n'
        'Revenue: ${AppDateUtils.formatINR(stats.revenueCollected)} | Pending Dues: ${AppDateUtils.formatINR(effectivePending)}\n'
        'Today Check-ins: $todayCheckins';

    return GeneratedReportResult(
      fileName: fileName,
      csvContent: csv,
      savedFilePath: savedPath,
      summaryText: summaryText,
    );
  }
}
