import '../../domain/entities/routine.dart';
import '../../core/constants/db_constants.dart';
import 'day_model.dart';

class RoutineModel extends Routine {
  const RoutineModel({
    super.id,
    required super.name,
    super.description,
    required super.createdAt,
    required super.updatedAt,
    super.days,
    super.startDate,
    super.totalWeeks,
    super.isActive,
    super.startWeight,
    super.heightCm,
    super.evalWeeks,
    super.phases,
  });

  factory RoutineModel.fromMap(Map<String, dynamic> map,
      {List<DayModel> days = const []}) {
    final start = map[DbConstants.colRoutineStartDate] as String?;
    final evals = (map[DbConstants.colRoutineEvalWeeks] as String?) ?? '0,4,8,12';
    return RoutineModel(
      id: map[DbConstants.colId] as int?,
      name: map[DbConstants.colRoutineName] as String,
      description: (map[DbConstants.colRoutineDescription] as String?) ?? '',
      createdAt: DateTime.parse(map[DbConstants.colCreatedAt] as String),
      updatedAt: DateTime.parse(map[DbConstants.colRoutineUpdatedAt] as String),
      days: days,
      startDate: start == null ? null : DateTime.parse(start),
      totalWeeks: (map[DbConstants.colRoutineTotalWeeks] as int?) ?? 12,
      isActive: ((map[DbConstants.colRoutineActive] as int?) ?? 0) == 1,
      startWeight: (map[DbConstants.colRoutineStartWeight] as num?)?.toDouble(),
      heightCm: (map[DbConstants.colRoutineHeight] as num?)?.toDouble(),
      evalWeeks: evals
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) DbConstants.colId: id,
        DbConstants.colRoutineName: name,
        DbConstants.colRoutineDescription: description,
        DbConstants.colCreatedAt: createdAt.toIso8601String(),
        DbConstants.colRoutineUpdatedAt: updatedAt.toIso8601String(),
        DbConstants.colRoutineStartDate: startDate?.toIso8601String(),
        DbConstants.colRoutineTotalWeeks: totalWeeks,
        DbConstants.colRoutineActive: isActive ? 1 : 0,
        DbConstants.colRoutineStartWeight: startWeight,
        DbConstants.colRoutineHeight: heightCm,
        DbConstants.colRoutineEvalWeeks: evalWeeks.join(','),
      };

  factory RoutineModel.fromEntity(Routine r) => RoutineModel(
        id: r.id,
        name: r.name,
        description: r.description,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
        days: r.days,
        startDate: r.startDate,
        totalWeeks: r.totalWeeks,
        isActive: r.isActive,
        startWeight: r.startWeight,
        heightCm: r.heightCm,
        evalWeeks: r.evalWeeks,
        phases: r.phases,
      );
}
