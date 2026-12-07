import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  static String formatToDDMMYYYY(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return 'N/A';
    try {
      final parsed = DateFormat('yyyy-MM-dd').parseStrict(dateStr.trim());
      return DateFormat('dd-MM-yyyy').format(parsed);
    } catch (_) {
      try {
        final parsed = DateTime.parse(dateStr.trim());
        return DateFormat('dd-MM-yyyy').format(parsed);
      } catch (_) {
        return dateStr;
      }
    }
  }

  static String formatToYYYYMMDD(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return '';
    try {
      final parsed = DateFormat('dd-MM-yyyy').parseStrict(dateStr.trim());
      return DateFormat('yyyy-MM-dd').format(parsed);
    } catch (_) {
      return dateStr;
    }
  }

  static String todayDDMMYYYY() {
    return DateFormat('dd-MM-yyyy').format(DateTime.now());
  }

  static String todayYYYYMMDD() {
    return DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  static int? daysUntil(String? yyyyMmDd) {
    if (yyyyMmDd == null || yyyyMmDd.trim().isEmpty) return null;
    try {
      final endDate = DateFormat('yyyy-MM-dd').parseStrict(yyyyMmDd.trim());
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final target = DateTime(endDate.year, endDate.month, endDate.day);
      return target.difference(today).inDays;
    } catch (_) {
      return null;
    }
  }

  static int overdueSortWeight(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return 1 << 62;
    try {
      final parsed = DateFormat('yyyy-MM-dd').parseStrict(dateStr.trim());
      return parsed.millisecondsSinceEpoch;
    } catch (_) {
      return 1 << 62;
    }
  }

  static String formatINR(num amount, {int decimals = 2}) {
    final pattern = decimals == 0 ? '#,##0' : '#,##0.00';
    return '₹${NumberFormat(pattern, 'en_IN').format(amount)}';
  }

  static Future<void> pickDateForController(
    BuildContext context,
    TextEditingController controller,
  ) async {
    DateTime initial = DateTime.now();
    final currentText = controller.text.trim();
    if (currentText.isNotEmpty) {
      try {
        initial = DateFormat('dd-MM-yyyy').parseStrict(currentText);
      } catch (_) {
        try {
          initial = DateFormat('yyyy-MM-dd').parseStrict(currentText);
        } catch (_) {}
      }
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1940),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      controller.text = DateFormat('dd-MM-yyyy').format(picked);
    }
  }
}
