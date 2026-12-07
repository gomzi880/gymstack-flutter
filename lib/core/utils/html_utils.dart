import 'dart:convert';

class HtmlUtils {
  HtmlUtils._();

  /// Converts HTML or structured JSON workout split arrays into clean readable text.
  static String formatPlanContent(String? raw, {String fallback = ''}) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    final trimmed = raw.trim();

    // Handle structured JSON workout splits created in the web Workout Builder
    if (trimmed.startsWith('[')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is List) {
          final buffer = StringBuffer();
          for (final day in decoded) {
            if (day is Map) {
              final dayName = day['dayName']?.toString() ?? 'Workout Day';
              buffer.writeln(dayName.toUpperCase());
              final exercises = day['exercises'];
              if (exercises is List && exercises.isNotEmpty) {
                for (final ex in exercises) {
                  if (ex is Map) {
                    final name = ex['name']?.toString() ?? '';
                    final sets = ex['sets']?.toString() ?? '-';
                    final reps = ex['reps']?.toString() ?? '-';
                    final rest = ex['rest']?.toString();
                    final type = ex['type']?.toString();
                    final prog = ex['progression']?.toString();
                    buffer.write('• $name: $sets sets × $reps reps');
                    if (rest != null && rest.isNotEmpty) {
                      buffer.write(' (${rest}s rest)');
                    }
                    if (type != null && type.isNotEmpty && type != 'Normal') {
                      buffer.write(' [$type]');
                    }
                    buffer.writeln();
                    if (prog != null && prog.isNotEmpty) {
                      buffer.writeln('   Note: $prog');
                    }
                  }
                }
              } else {
                buffer.writeln('• Rest / Active Recovery');
              }
              buffer.writeln();
            }
          }
          final result = buffer.toString().trim();
          if (result.isNotEmpty) return result;
        }
      } catch (_) {
        // Fall through to HTML stripping
      }
    }

    return stripHtml(trimmed);
  }

  static String stripHtml(String htmlString) {
    var text = htmlString
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'</li>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }
}
