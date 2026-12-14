import 'package:sqflite/sqflite.dart';
import '../../core/constants/db_constants.dart';
import '../../core/utils/calculation_utils.dart';
import '../../core/utils/date_utils.dart';
import '../database/database_helper.dart';

/// Punto de e1RM: mejor serie de una sesión.
class E1rmPoint {
  final DateTime date;
  final double e1rm;
  final double weight;
  final int reps;
  const E1rmPoint(this.date, this.e1rm, this.weight, this.reps);
}

/// Mejor serie histórica de un ejercicio clave.
class RecordEntry {
  final String exercise;
  final double weight;
  final int reps;
  final double e1rm;
  final DateTime date;
  const RecordEntry(this.exercise, this.weight, this.reps, this.e1rm, this.date);
}

/// Consultas de agregados para el dashboard de progreso.
class StatsRepository {
  final DatabaseHelper _db;
  StatsRepository(this._db);

  Future<Database> get _database => _db.database;

  /// Series completadas (con fecha y grupo muscular) entre dos días.
  Future<List<({DateTime date, String exercise, String muscle, String kind,
      double weight, int reps})>> completedSets(DateTime from, DateTime to) async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT ws.${DbConstants.colSessDate} AS d,
             sl.${DbConstants.colSetExName} AS name,
             COALESCE(e.${DbConstants.colExMuscle}, '') AS muscle,
             COALESCE(e.${DbConstants.colExKind}, 'strength') AS kind,
             sl.${DbConstants.colSetWeight} AS w,
             sl.${DbConstants.colSetReps} AS r
      FROM ${DbConstants.tableSetLogs} sl
      JOIN ${DbConstants.tableWorkoutSessions} ws
        ON sl.${DbConstants.colSetSessionId} = ws.${DbConstants.colId}
      LEFT JOIN ${DbConstants.tableExercises} e
        ON sl.${DbConstants.colSetExerciseId} = e.${DbConstants.colId}
      WHERE sl.${DbConstants.colSetCompleted} = 1
        AND ws.${DbConstants.colSessCompleted} = 1
        AND substr(ws.${DbConstants.colSessDate}, 1, 10) BETWEEN ? AND ?
    ''', [AppDateUtils.toIso(from), AppDateUtils.toIso(to)]);
    return rows
        .map((r) => (
              date: DateTime.parse(r['d'] as String),
              exercise: r['name'] as String,
              muscle: r['muscle'] as String,
              kind: r['kind'] as String,
              weight: (r['w'] as num).toDouble(),
              reps: r['r'] as int,
            ))
        .toList();
  }

  /// Series completadas por grupo muscular en la semana del lunes [monday].
  Future<Map<String, int>> weeklySetsByMuscle(DateTime monday) async {
    final sets = await completedSets(monday, monday.add(const Duration(days: 6)));
    final out = <String, int>{};
    for (final s in sets) {
      if (s.kind != 'strength' || s.muscle.isEmpty) continue;
      out[s.muscle] = (out[s.muscle] ?? 0) + 1;
    }
    return out;
  }

  /// Mejor e1RM por sesión para un ejercicio (por nombre).
  Future<List<E1rmPoint>> e1rmHistory(String exerciseName) async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT ws.${DbConstants.colSessDate} AS d,
             sl.${DbConstants.colSetWeight} AS w,
             sl.${DbConstants.colSetReps} AS r,
             sl.${DbConstants.colSetSessionId} AS sid
      FROM ${DbConstants.tableSetLogs} sl
      JOIN ${DbConstants.tableWorkoutSessions} ws
        ON sl.${DbConstants.colSetSessionId} = ws.${DbConstants.colId}
      WHERE sl.${DbConstants.colSetExName} = ? AND sl.${DbConstants.colSetCompleted} = 1
        AND ws.${DbConstants.colSessCompleted} = 1
        AND sl.${DbConstants.colSetWeight} > 0 AND sl.${DbConstants.colSetReps} > 0
      ORDER BY ws.${DbConstants.colSessDate} ASC
    ''', [exerciseName]);
    final best = <int, E1rmPoint>{};
    for (final r in rows) {
      final w = (r['w'] as num).toDouble();
      final reps = r['r'] as int;
      final e = CalculationUtils.estimate1RM(w, reps);
      final sid = r['sid'] as int;
      if (!best.containsKey(sid) || best[sid]!.e1rm < e) {
        best[sid] = E1rmPoint(DateTime.parse(r['d'] as String), e, w, reps);
      }
    }
    final list = best.values.toList()..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  /// Récord (mejor e1RM) de cada ejercicio de [names].
  Future<List<RecordEntry>> records(List<String> names) async {
    final out = <RecordEntry>[];
    for (final n in names) {
      final hist = await e1rmHistory(n);
      if (hist.isEmpty) continue;
      final best = hist.reduce((a, b) => a.e1rm >= b.e1rm ? a : b);
      out.add(RecordEntry(n, best.weight, best.reps, best.e1rm, best.date));
    }
    return out;
  }

  /// Nombres de ejercicio con historial (para el selector de gráficas).
  Future<List<String>> loggedExerciseNames() async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT ${DbConstants.colSetExName} AS n FROM ${DbConstants.tableSetLogs}
      WHERE ${DbConstants.colSetCompleted} = 1 AND ${DbConstants.colSetExName} != ''
      ORDER BY n
    ''');
    return rows.map((r) => r['n'] as String).toList();
  }

  /// Días (yyyy-MM-dd) con sesión de gimnasio completada en el rango.
  Future<Set<String>> trainedDays(DateTime from, DateTime to) async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT substr(${DbConstants.colSessDate}, 1, 10) AS d
      FROM ${DbConstants.tableWorkoutSessions}
      WHERE ${DbConstants.colSessCompleted} = 1
        AND substr(${DbConstants.colSessDate}, 1, 10) BETWEEN ? AND ?
    ''', [AppDateUtils.toIso(from), AppDateUtils.toIso(to)]);
    return rows.map((r) => r['d'] as String).toSet();
  }

  /// Días con cardio o voleibol registrado en el rango.
  Future<Set<String>> cardioDays(DateTime from, DateTime to) async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT DISTINCT substr(${DbConstants.colClDate}, 1, 10) AS d
      FROM ${DbConstants.tableCardioLogs}
      WHERE substr(${DbConstants.colClDate}, 1, 10) BETWEEN ? AND ?
    ''', [AppDateUtils.toIso(from), AppDateUtils.toIso(to)]);
    return rows.map((r) => r['d'] as String).toSet();
  }

  /// Volumen total (kg) y series de una sesión.
  Future<({double volume, int sets, Duration? duration})> sessionSummary(
      int sessionId) async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT COUNT(*) AS n,
             COALESCE(SUM(${DbConstants.colSetWeight} * ${DbConstants.colSetReps}), 0) AS v
      FROM ${DbConstants.tableSetLogs}
      WHERE ${DbConstants.colSetSessionId} = ? AND ${DbConstants.colSetCompleted} = 1
    ''', [sessionId]);
    final s = await db.query(DbConstants.tableWorkoutSessions,
        columns: [DbConstants.colSessDuration],
        where: '${DbConstants.colId} = ?',
        whereArgs: [sessionId]);
    final dur = s.isEmpty ? null : s.first[DbConstants.colSessDuration] as int?;
    return (
      volume: (rows.first['v'] as num).toDouble(),
      sets: rows.first['n'] as int,
      duration: dur == null ? null : Duration(seconds: dur),
    );
  }
}
