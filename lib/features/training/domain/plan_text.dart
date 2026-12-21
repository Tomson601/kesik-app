import '../../../core/strings.dart';
import 'workout.dart';

/// Kęsik's plain-text workout plan format, readable and easy to write by
/// hand:
///
/// ```
/// # comment
/// CYKL: 2
/// TYDZIEŃ A
/// PONIEDZIAŁEK: Push
/// - Wyciskanie sztangi | 4 x 8-10 | 60 kg
/// - Pompki | 3 serie
/// - Plank | x 45 s
/// ```
///
/// Keywords and day names ignore case and Polish letters, and days may be
/// shortened (`pon`, `wt`, `sr`...). Without `TYDZIEŃ` lines everything is
/// week A; without `CYKL` the cycle covers the weeks used.

/// A line of a plan file that cannot be read; [line] counts from 1.
class PlanTextException implements Exception {
  const PlanTextException(this.line, this.message);

  final int line;
  final String message;

  @override
  String toString() => 'PlanTextException($line: $message)';
}

const _dayNames = [
  'PONIEDZIAŁEK',
  'WTOREK',
  'ŚRODA',
  'CZWARTEK',
  'PIĄTEK',
  'SOBOTA',
  'NIEDZIELA',
];

/// Accepted spellings (without Polish letters) → weekday.
const _dayAliases = {
  'poniedzialek': 1,
  'pon': 1,
  'pn': 1,
  'wtorek': 2,
  'wt': 2,
  'sroda': 3,
  'sr': 3,
  'czwartek': 4,
  'czw': 4,
  'cz': 4,
  'piatek': 5,
  'pt': 5,
  'pia': 5,
  'sobota': 6,
  'sob': 6,
  'so': 6,
  'niedziela': 7,
  'niedz': 7,
  'nd': 7,
  'nie': 7,
};

/// Lower case without Polish letters.
String _fold(String s) {
  const from = 'ąćęłńóśźż';
  const to = 'acelnoszz';
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    out.write(i == -1 ? ch : to[i]);
  }
  return out.toString();
}

/// The plan as text: header comments, the cycle, then each week's days in
/// order. Only weeks within the cycle are written.
String encodePlanText(WorkoutPlan plan) {
  final out = StringBuffer();
  for (final line in S.planTextHeader) {
    out.writeln('# $line');
  }
  out
    ..writeln()
    ..writeln('CYKL: ${plan.cycle.length}');
  for (var w = 0; w < plan.cycle.length; w++) {
    final days = plan.days.where((d) => d.week == w).toList();
    out.writeln();
    if (plan.cycle.rotates) out.writeln('TYDZIEŃ ${weekLetter(w)}');
    if (days.isEmpty) out.writeln('# ${S.planTextNoDays}');
    for (final day in days) {
      out.writeln('${_dayNames[day.weekday - 1]}: ${_clean(day.name)}');
      for (final e in day.exercises) {
        out.writeln(['- ${_clean(e.name)}', ..._details(e)].join(' | '));
      }
    }
  }
  return out.toString();
}

/// Names cannot contain the field separator or line breaks.
String _clean(String s) =>
    s.replaceAll('|', '/').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

List<String> _details(Exercise e) => [
  if (e.sets != null && e.reps != null)
    '${e.sets} x ${_clean(e.reps!)}'
  else if (e.sets != null)
    S.setsCount(e.sets!)
  else if (e.reps != null)
    'x ${_clean(e.reps!)}',
  if (e.weightKg != null) S.weightKg(e.weightKg!),
];

final _cycleLine = RegExp(r'^cykl\s*:?\s*(\d+)$');
final _weekLine = RegExp(r'^tydz(?:ien|\.)?\s*([a-z])$');
final _dayLine = RegExp(r'^([a-z]+)\.?\s*:\s*(.*)$');
final _weight = RegExp(r'^(\d+(?:[.,]\d+)?)\s*kg$');
final _setsReps = RegExp(r'^(\d+)\s*[x×]\s*(.*)$');
final _repsOnly = RegExp(r'^[x×]\s*(.+)$');
final _setsWord = RegExp(r'^(\d+)\s*seri\w*$');

/// Reads a plan file. The cycle anchor is not part of the file, so the
/// result has none. Throws [PlanTextException] at the first bad line.
WorkoutPlan decodePlanText(String text) {
  int? cycle;
  var week = 0;
  var maxWeek = 0;
  WorkoutDay? current;
  final days = <WorkoutDay>[];
  final seen = <(int, int)>{};

  void close() {
    if (current != null) days.add(current!);
    current = null;
  }

  final lines = text.replaceFirst('﻿', '').split(RegExp(r'\r\n|\r|\n'));
  for (var i = 0; i < lines.length; i++) {
    final n = i + 1;
    final raw = lines[i].trim();
    if (raw.isEmpty || raw.startsWith('#')) continue;
    final folded = _fold(raw);

    if (_cycleLine.firstMatch(folded) case final m?) {
      final length = int.parse(m[1]!);
      if (length < 1 || length > maxCycleLength) {
        throw PlanTextException(n, S.planTextBadCycle);
      }
      cycle = length;
      continue;
    }

    if (_weekLine.firstMatch(folded) case final m?) {
      final w = m[1]!.codeUnitAt(0) - 'a'.codeUnitAt(0);
      if (w < 0 || w >= maxCycleLength) {
        throw PlanTextException(n, S.planTextBadWeek(raw));
      }
      close();
      week = w;
      if (w > maxWeek) maxWeek = w;
      continue;
    }

    if (raw.startsWith('-') || raw.startsWith('*') || raw.startsWith('•')) {
      final day = current;
      if (day == null) throw PlanTextException(n, S.planTextExerciseFirst);
      current = day.copyWith(
        exercises: [...day.exercises, _parseExercise(raw.substring(1), n)],
      );
      continue;
    }

    if (_dayLine.firstMatch(folded) case final m?) {
      final weekday = _dayAliases[m[1]!];
      if (weekday == null) {
        throw PlanTextException(n, S.planTextUnknownDay(raw.split(':').first));
      }
      if (!seen.add((week, weekday))) {
        throw PlanTextException(n, S.planTextDuplicateDay);
      }
      close();
      final name = raw.substring(raw.indexOf(':') + 1).trim();
      current = WorkoutDay(
        week: week,
        weekday: weekday,
        name: name.isEmpty ? S.training : name,
      );
      continue;
    }

    throw PlanTextException(n, S.planTextUnknownLine);
  }
  close();

  if (days.isEmpty) throw const PlanTextException(0, S.planTextEmpty);
  final length = cycle ?? maxWeek + 1;
  if (maxWeek >= length) {
    throw PlanTextException(0, S.planTextWeekBeyondCycle(length));
  }
  return WorkoutPlan(days, cycle: TrainingCycle(length: length));
}

Exercise _parseExercise(String text, int line) {
  final parts = text.split('|').map((p) => p.trim()).toList();
  final name = parts.first;
  if (name.isEmpty) throw PlanTextException(line, S.planTextNoExerciseName);
  int? sets;
  String? reps;
  double? weight;
  for (final part in parts.skip(1)) {
    if (part.isEmpty) continue;
    final folded = _fold(part);
    if (_weight.firstMatch(folded) case final m?) {
      weight = double.parse(m[1]!.replaceAll(',', '.'));
    } else if (_setsReps.firstMatch(folded) case final m?) {
      sets = int.parse(m[1]!);
      final r = part.substring(part.indexOf(RegExp('[x×Xx]')) + 1).trim();
      reps = r.isEmpty ? null : r;
    } else if (_repsOnly.firstMatch(folded) != null) {
      reps = part.substring(1).trim();
    } else if (_setsWord.firstMatch(folded) case final m?) {
      sets = int.parse(m[1]!);
    } else if (int.tryParse(part) case final n?) {
      sets = n;
    } else {
      reps = part;
    }
  }
  return Exercise(
    name: name,
    sets: sets != null && sets > 0 ? sets : null,
    reps: reps,
    weightKg: weight != null && weight > 0 ? weight : null,
  );
}
