import 'day.dart';
import 'phase.dart';

/// Rutina = programa. En v2 tiene fecha de inicio, duración en semanas,
/// fases de periodización y semanas de evaluación.
class Routine {
  final int? id;
  final String name;
  final String description;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Day> days;
  // v2
  final DateTime? startDate;
  final int totalWeeks;
  final bool isActive;
  final double? startWeight;
  final double? heightCm;
  final List<int> evalWeeks;
  final List<Phase> phases;

  const Routine({
    this.id,
    required this.name,
    this.description = '',
    required this.createdAt,
    required this.updatedAt,
    this.days = const [],
    this.startDate,
    this.totalWeeks = 12,
    this.isActive = false,
    this.startWeight,
    this.heightCm,
    this.evalWeeks = const [0, 4, 8, 12],
    this.phases = const [],
  });

  Routine copyWith({
    int? id,
    String? name,
    String? description,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<Day>? days,
    DateTime? startDate,
    int? totalWeeks,
    bool? isActive,
    double? startWeight,
    double? heightCm,
    List<int>? evalWeeks,
    List<Phase>? phases,
  }) =>
      Routine(
        id: id ?? this.id,
        name: name ?? this.name,
        description: description ?? this.description,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        days: days ?? this.days,
        startDate: startDate ?? this.startDate,
        totalWeeks: totalWeeks ?? this.totalWeeks,
        isActive: isActive ?? this.isActive,
        startWeight: startWeight ?? this.startWeight,
        heightCm: heightCm ?? this.heightCm,
        evalWeeks: evalWeeks ?? this.evalWeeks,
        phases: phases ?? this.phases,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Routine && other.id == id;
  @override
  int get hashCode => id.hashCode;
  @override
  String toString() => 'Routine($id, "$name", ${days.length} days)';
}
