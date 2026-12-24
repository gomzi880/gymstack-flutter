import 'dart:convert';

class WorkoutSplitExercise {
  final String name;
  final String sets;
  final String reps;

  const WorkoutSplitExercise({
    required this.name,
    required this.sets,
    required this.reps,
  });
}

class WorkoutSplitDay {
  final String dayName;
  final List<WorkoutSplitExercise> exercises;

  const WorkoutSplitDay({
    required this.dayName,
    required this.exercises,
  });
}

class HtmlUtils {
  HtmlUtils._();

  /// Parses structured JSON workout splits created in the Workout Builder.
  static List<WorkoutSplitDay> parseWorkoutSplits(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];
    final trimmed = raw.trim();
    if (!trimmed.startsWith('[')) return const [];
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! List) return const [];
      final days = <WorkoutSplitDay>[];
      for (final day in decoded) {
        if (day is Map) {
          final dayName = day['dayName']?.toString() ?? 'Workout Day';
          final rawExercises = day['exercises'];
          final exercises = <WorkoutSplitExercise>[];
          if (rawExercises is List) {
            for (final ex in rawExercises) {
              if (ex is Map) {
                exercises.add(
                  WorkoutSplitExercise(
                    name: ex['name']?.toString() ?? '',
                    sets: ex['sets']?.toString() ?? '-',
                    reps: ex['reps']?.toString() ?? '-',
                  ),
                );
              }
            }
          }
          days.add(WorkoutSplitDay(dayName: dayName, exercises: exercises));
        }
      }
      return days;
    } catch (_) {
      return const [];
    }
  }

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
        .replaceAll(RegExp(r'</h[1-6]>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'</ul>|</ol>', caseSensitive: false), '\n')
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
