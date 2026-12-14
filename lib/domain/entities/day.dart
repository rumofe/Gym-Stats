import 'exercise.dart';

class Day {
  final int? id;
  final int routineId;
  final String name;
  final int orderIndex;
  final List<Exercise> exercises;
  // v2
  /// 1 = lunes … 7 = domingo. Null si el día no tiene día fijo.
  final int? weekday;
  final String durationText;
  /// Día flexible: el voleibol puede sustituirlo (jueves).
  final bool isFlexible;
  /// Día de pierna: en adaptación se limita a 2 series.
  final bool isLegDay;

  const Day({
    this.id,
    required this.routineId,
    required this.name,
    this.orderIndex = 0,
    this.exercises = const [],
    this.weekday,
    this.durationText = '',
    this.isFlexible = false,
    this.isLegDay = false,
  });

  Day copyWith({
    int? id,
    int? routineId,
    String? name,
    int? orderIndex,
    List<Exercise>? exercises,
    int? weekday,
    String? durationText,
    bool? isFlexible,
    bool? isLegDay,
  }) =>
      Day(
        id: id ?? this.id,
        routineId: routineId ?? this.routineId,
        name: name ?? this.name,
        orderIndex: orderIndex ?? this.orderIndex,
        exercises: exercises ?? this.exercises,
        weekday: weekday ?? this.weekday,
        durationText: durationText ?? this.durationText,
        isFlexible: isFlexible ?? this.isFlexible,
        isLegDay: isLegDay ?? this.isLegDay,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Day && other.id == id;
  @override
  int get hashCode => id.hashCode;
  @override
  String toString() => 'Day($id, "$name", ${exercises.length} ex)';
}
