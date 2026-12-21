import '../../../core/models/json_utils.dart';

/// One exercise of a workout day, e.g. "Przysiad 4 × 8–10, 60 kg".
class Exercise {
  const Exercise({
    this.id,
    required this.name,
    this.sets,
    this.reps,
    this.weightKg,
  });

  final int? id;
  final String name;
  final int? sets;

  /// Free text, so "8–10" or "30 s" work too.
  final String? reps;
  final double? weightKg;

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
    id: json['id'] as int?,
    name: json['name'] as String? ?? '',
    sets: json['sets'] as int?,
    reps: parseNullableString(json['reps']),
    weightKg: parseNullableDouble(json['weightKg']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'sets': sets,
    'reps': reps,
    'weightKg': weightKg,
  };

  /// Copy; [clearSets], [clearReps] and [clearWeight] empty those fields.
  Exercise copyWith({
    int? id,
    String? name,
    int? sets,
    String? reps,
    double? weightKg,
    bool clearSets = false,
    bool clearReps = false,
    bool clearWeight = false,
  }) => Exercise(
    id: id ?? this.id,
    name: name ?? this.name,
    sets: clearSets ? null : sets ?? this.sets,
    reps: clearReps ? null : reps ?? this.reps,
    weightKg: clearWeight ? null : weightKg ?? this.weightKg,
  );

  @override
  bool operator ==(Object other) =>
      other is Exercise &&
      other.id == id &&
      other.name == name &&
      other.sets == sets &&
      other.reps == reps &&
      other.weightKg == weightKg;

  @override
  int get hashCode => Object.hash(id, name, sets, reps, weightKg);

  @override
  String toString() => 'Exercise($id, $name)';
}

/// The workout planned on [weekday] of cycle week [week] (0 = A).
class WorkoutDay {
  const WorkoutDay({
    this.week = 0,
    required this.weekday,
    required this.name,
    this.exercises = const [],
  });

  /// Week of the cycle: 0 = A, 1 = B, 2 = C. Always 0 without a cycle.
  final int week;

  /// [DateTime.monday] .. [DateTime.sunday].
  final int weekday;
  final String name;
  final List<Exercise> exercises;

  factory WorkoutDay.fromJson(Map<String, dynamic> json) => WorkoutDay(
    week: json['week'] as int? ?? 0,
    weekday: json['weekday'] as int,
    name: json['name'] as String? ?? '',
    exercises: [
      for (final e in json['exercises'] as List? ?? const [])
        Exercise.fromJson((e as Map).cast<String, dynamic>()),
    ],
  );

  Map<String, dynamic> toJson() => {
    'week': week,
    'weekday': weekday,
    'name': name,
    'exercises': [for (final e in exercises) e.toJson()],
  };

  WorkoutDay copyWith({
    int? week,
    int? weekday,
    String? name,
    List<Exercise>? exercises,
  }) => WorkoutDay(
    week: week ?? this.week,
    weekday: weekday ?? this.weekday,
    name: name ?? this.name,
    exercises: exercises ?? this.exercises,
  );

  @override
  bool operator ==(Object other) =>
      other is WorkoutDay &&
      other.week == week &&
      other.weekday == weekday &&
      other.name == name &&
      _listEquals(other.exercises, exercises);

  @override
  int get hashCode =>
      Object.hash(week, weekday, name, Object.hashAll(exercises));

  @override
  String toString() => 'WorkoutDay($week, $weekday, $name)';
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Longest supported cycle (weeks A, B, C).
const maxCycleLength = 3;

/// Letter of cycle week [week]: A, B or C.
String weekLetter(int week) => String.fromCharCode(0x41 + week);

/// Rotating weeks: [length] 1 means no cycle (the same plan every week);
/// 2 = A/B, 3 = A/B/C. [anchor] is the Monday of a week A.
class TrainingCycle {
  const TrainingCycle({this.length = 1, this.anchor});

  static const none = TrainingCycle();

  final int length;
  final DateTime? anchor;

  bool get rotates => length > 1;

  /// Cycle week (0 = A) of the week containing [date].
  int weekFor(DateTime date) {
    final a = anchor;
    if (!rotates || a == null) return 0;
    // UTC dates: whole days even across daylight saving changes.
    final monday = mondayOf(date);
    final days = DateTime.utc(
      monday.year,
      monday.month,
      monday.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
    return (days ~/ 7) % length;
  }

  /// A cycle where the week of [today] is [week].
  static TrainingCycle withCurrentWeek(int length, int week, DateTime today) {
    final monday = mondayOf(today);
    return TrainingCycle(
      length: length,
      anchor: DateTime(monday.year, monday.month, monday.day - 7 * week),
    );
  }

  /// Same anchor, new [length]; sets the anchor (this week = A) if needed.
  TrainingCycle withLength(int length, DateTime today) =>
      anchor == null && length > 1
      ? withCurrentWeek(length, 0, today)
      : TrainingCycle(length: length, anchor: anchor);

  @override
  bool operator ==(Object other) =>
      other is TrainingCycle &&
      other.length == length &&
      other.anchor == anchor;

  @override
  int get hashCode => Object.hash(length, anchor);

  @override
  String toString() => 'TrainingCycle($length, $anchor)';
}

/// Monday of the week containing [date] (date only).
DateTime mondayOf(DateTime date) =>
    DateTime(date.year, date.month, date.day - (date.weekday - 1));

/// The workout plan: at most one workout per weekday and cycle week; rest
/// days are missing. Days of weeks beyond the cycle are kept but unused.
class WorkoutPlan {
  const WorkoutPlan(this.allDays, {this.cycle = TrainingCycle.none});

  static const empty = WorkoutPlan([]);

  /// Every stored day, also of weeks beyond the cycle (at most 21, so
  /// lookups simply scan the list).
  final List<WorkoutDay> allDays;
  final TrainingCycle cycle;

  /// Days of the weeks in the cycle, by week and weekday.
  List<WorkoutDay> get days =>
      allDays.where((d) => d.week < cycle.length).toList()..sort(
        (a, b) => a.week != b.week
            ? a.week.compareTo(b.week)
            : a.weekday.compareTo(b.weekday),
      );

  bool get isEmpty => !allDays.any((d) => d.week < cycle.length);

  WorkoutDay? forWeekday(int weekday, {int week = 0}) {
    for (final d in allDays) {
      if (d.week == week && d.weekday == weekday) return d;
    }
    return null;
  }

  /// Cycle week (0 = A) of [date].
  int weekOf(DateTime date) => cycle.weekFor(date);

  WorkoutDay? forDate(DateTime date) =>
      forWeekday(date.weekday, week: weekOf(date));

  WorkoutPlan copyWith({TrainingCycle? cycle}) =>
      WorkoutPlan(allDays, cycle: cycle ?? this.cycle);

  @override
  bool operator ==(Object other) =>
      other is WorkoutPlan &&
      other.cycle == cycle &&
      other.allDays.length == allDays.length &&
      allDays.every((d) => other.forWeekday(d.weekday, week: d.week) == d);

  @override
  int get hashCode => Object.hash(cycle, Object.hashAllUnordered(allDays));
}

/// Ticked exercises of a planned day.
class WorkoutProgress {
  const WorkoutProgress({required this.done, required this.total});

  final int done;
  final int total;

  bool get complete => total > 0 && done >= total;
  bool get started => done > 0;
  double get fraction => total == 0 ? 0 : done / total;

  /// Progress of [day] given the ticked exercise ids; ids of exercises no
  /// longer in the plan are ignored.
  static WorkoutProgress of(WorkoutDay day, Set<int> checked) =>
      WorkoutProgress(
        done: day.exercises.where((e) => checked.contains(e.id)).length,
        total: day.exercises.length,
      );

  @override
  bool operator ==(Object other) =>
      other is WorkoutProgress && other.done == done && other.total == total;

  @override
  int get hashCode => Object.hash(done, total);

  @override
  String toString() => 'WorkoutProgress($done/$total)';
}
