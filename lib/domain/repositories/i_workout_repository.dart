import '../entities/workout_session.dart';
import '../entities/set_log.dart';
import '../entities/exercise_swap.dart';

/// Una sesión con las series de un ejercicio concreto (para el historial).
class ExerciseHistoryEntry {
  final WorkoutSession session;
  final List<SetLog> sets;
  const ExerciseHistoryEntry(this.session, this.sets);
}

abstract interface class IWorkoutRepository {
  Future<WorkoutSession?> getSessionById(int id);
  Future<WorkoutSession?> getSessionWithLogs(int id);
  Future<List<WorkoutSession>> getSessionsForDay(int dayId, {int limit = 50});
  /// Sesiones completadas cuyo día (fecha local) está entre [from] y [to],
  /// ambos incluidos.
  Future<List<WorkoutSession>> getSessionsInRange(DateTime from, DateTime to);
  Future<List<WorkoutSession>> getRecentSessions({int limit = 30});
  Future<int> insertSession(WorkoutSession session);
  Future<void> updateSession(WorkoutSession session);
  Future<void> deleteSession(int id);

  /// Sesión sin terminar de este día empezada hace menos de [within].
  Future<WorkoutSession?> getOpenSession({int? dayId, Duration within});

  Future<List<SetLog>> getLogsForSession(int sessionId);
  Future<List<SetLog>> getLastLogsForExercise(int exerciseId, {int limit = 5});
  /// Series completadas de la última sesión terminada que incluyó
  /// [exerciseName] (excluyendo [excludeSessionId]).
  Future<List<SetLog>> getLastSessionSets(String exerciseName,
      {int? excludeSessionId});
  /// Historial completo de un ejercicio por nombre, de más reciente a más antiguo.
  Future<List<ExerciseHistoryEntry>> getExerciseHistory(String exerciseName,
      {int limit = 30});
  Future<int> insertSetLog(SetLog log);
  Future<void> updateSetLog(SetLog log);
  Future<void> deleteSetLog(int id);
  Future<void> upsertSetLogs(List<SetLog> logs);

  Future<List<ExerciseSwap>> getSwapsForSession(int sessionId);
  Future<int> insertExerciseSwap(ExerciseSwap swap);

  Future<SetLog?> getBestSetForExercise(int exerciseId);

  /// Sesiones completadas en la semana (lunes-domingo) que contiene [date].
  Future<int> countSessionsInWeek(DateTime date);

  /// Racha actual: días consecutivos con sesión completada hasta hoy.
  Future<int> getCurrentStreak();
}
