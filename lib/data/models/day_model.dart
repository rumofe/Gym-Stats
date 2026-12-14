import '../../domain/entities/day.dart';
import '../../core/constants/db_constants.dart';
import 'exercise_model.dart';

class DayModel extends Day {
  const DayModel({
    super.id,
    required super.routineId,
    required super.name,
    super.orderIndex,
    super.exercises,
    super.weekday,
    super.durationText,
    super.isFlexible,
    super.isLegDay,
  });

  factory DayModel.fromMap(Map<String, dynamic> map,
      {List<ExerciseModel> exercises = const []}) {
    return DayModel(
      id: map[DbConstants.colId] as int?,
      routineId: map[DbConstants.colDayRoutineId] as int,
      name: map[DbConstants.colDayName] as String,
      orderIndex: (map[DbConstants.colDayOrder] as int?) ?? 0,
      exercises: exercises,
      weekday: map[DbConstants.colDayWeekday] as int?,
      durationText: (map[DbConstants.colDayDuration] as String?) ?? '',
      isFlexible: ((map[DbConstants.colDayFlexible] as int?) ?? 0) == 1,
      isLegDay: ((map[DbConstants.colDayLegDay] as int?) ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) DbConstants.colId: id,
        DbConstants.colDayRoutineId: routineId,
        DbConstants.colDayName: name,
        DbConstants.colDayOrder: orderIndex,
        DbConstants.colDayWeekday: weekday,
        DbConstants.colDayDuration: durationText,
        DbConstants.colDayFlexible: isFlexible ? 1 : 0,
        DbConstants.colDayLegDay: isLegDay ? 1 : 0,
      };

  factory DayModel.fromEntity(Day d) => DayModel(
        id: d.id,
        routineId: d.routineId,
        name: d.name,
        orderIndex: d.orderIndex,
        exercises: d.exercises,
        weekday: d.weekday,
        durationText: d.durationText,
        isFlexible: d.isFlexible,
        isLegDay: d.isLegDay,
      );
}
