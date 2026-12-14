import 'package:sqflite/sqflite.dart';
import '../../core/constants/db_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/tracking.dart';
import '../database/database_helper.dart';

/// Saltos, medidas corporales, fotos, cardio libre y hábitos diarios.
class TrackingRepository {
  final DatabaseHelper _db;
  TrackingRepository(this._db);

  Future<Database> get _database => _db.database;

  // ── Saltos ────────────────────────────────────────────────────────────────
  Future<List<JumpTest>> getJumpTests() async {
    final db = await _database;
    final rows = await db.query(DbConstants.tableJumpTests,
        orderBy: '${DbConstants.colJtDate} ASC, ${DbConstants.colId} ASC');
    return rows.map(JumpTest.fromMap).toList();
  }

  Future<int> saveJumpTest(JumpTest t) async {
    final db = await _database;
    if (t.id != null) {
      await db.update(DbConstants.tableJumpTests, t.toMap(),
          where: '${DbConstants.colId} = ?', whereArgs: [t.id]);
      return t.id!;
    }
    return db.insert(DbConstants.tableJumpTests, t.toMap());
  }

  Future<void> deleteJumpTest(int id) async {
    final db = await _database;
    await db.delete(DbConstants.tableJumpTests,
        where: '${DbConstants.colId} = ?', whereArgs: [id]);
  }

  // ── Medidas ───────────────────────────────────────────────────────────────
  /// Guarda (o sustituye) la medida de ese día y tipo.
  Future<void> saveMetric(BodyMetric m) async {
    final db = await _database;
    await db.insert(DbConstants.tableBodyMetrics, m.toMap()..remove(DbConstants.colId),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteMetric(int id) async {
    final db = await _database;
    await db.delete(DbConstants.tableBodyMetrics,
        where: '${DbConstants.colId} = ?', whereArgs: [id]);
  }

  Future<List<BodyMetric>> getMetrics(BodyMetricType type) async {
    final db = await _database;
    final rows = await db.query(DbConstants.tableBodyMetrics,
        where: '${DbConstants.colBmType} = ?',
        whereArgs: [type.name],
        orderBy: '${DbConstants.colBmDate} ASC');
    return rows.map(BodyMetric.fromMap).toList();
  }

  Future<Map<BodyMetricType, BodyMetric>> getLatestMetrics() async {
    final db = await _database;
    final rows = await db.rawQuery('''
      SELECT m.* FROM ${DbConstants.tableBodyMetrics} m
      JOIN (SELECT ${DbConstants.colBmType} t, MAX(${DbConstants.colBmDate}) d
            FROM ${DbConstants.tableBodyMetrics} GROUP BY ${DbConstants.colBmType}) x
        ON m.${DbConstants.colBmType} = x.t AND m.${DbConstants.colBmDate} = x.d
    ''');
    return {for (final r in rows.map(BodyMetric.fromMap)) r.type: r};
  }

  // ── Fotos ─────────────────────────────────────────────────────────────────
  Future<List<BodyPhoto>> getPhotos() async {
    final db = await _database;
    final rows = await db.query(DbConstants.tableBodyPhotos,
        orderBy: '${DbConstants.colBpDate} DESC, ${DbConstants.colId} ASC');
    return rows.map(BodyPhoto.fromMap).toList();
  }

  Future<int> insertPhoto(BodyPhoto p) async {
    final db = await _database;
    return db.insert(DbConstants.tableBodyPhotos, p.toMap());
  }

  Future<void> deletePhoto(int id) async {
    final db = await _database;
    await db.delete(DbConstants.tableBodyPhotos,
        where: '${DbConstants.colId} = ?', whereArgs: [id]);
  }

  // ── Cardio ────────────────────────────────────────────────────────────────
  Future<int> insertCardio(CardioLog c) async {
    final db = await _database;
    return db.insert(DbConstants.tableCardioLogs, c.toMap());
  }

  Future<void> deleteCardio(int id) async {
    final db = await _database;
    await db.delete(DbConstants.tableCardioLogs,
        where: '${DbConstants.colId} = ?', whereArgs: [id]);
  }

  Future<void> deleteCardioForSession(int sessionId) async {
    final db = await _database;
    await db.delete(DbConstants.tableCardioLogs,
        where: '${DbConstants.colClSessionId} = ?', whereArgs: [sessionId]);
  }

  /// Cardio cuyo día está entre [from] y [to] (ambos incluidos).
  Future<List<CardioLog>> getCardioInRange(DateTime from, DateTime to) async {
    final db = await _database;
    final rows = await db.query(DbConstants.tableCardioLogs,
        where: 'substr(${DbConstants.colClDate}, 1, 10) BETWEEN ? AND ?',
        whereArgs: [AppDateUtils.toIso(from), AppDateUtils.toIso(to)],
        orderBy: '${DbConstants.colClDate} DESC');
    return rows.map(CardioLog.fromMap).toList();
  }

  Future<List<CardioLog>> getRecentCardio({int limit = 50}) async {
    final db = await _database;
    final rows = await db.query(DbConstants.tableCardioLogs,
        orderBy: '${DbConstants.colClDate} DESC', limit: limit);
    return rows.map(CardioLog.fromMap).toList();
  }

  // ── Hábitos ───────────────────────────────────────────────────────────────
  Future<DailyLog> getDaily(DateTime day) async {
    final db = await _database;
    final rows = await db.query(DbConstants.tableDailyLogs,
        where: '${DbConstants.colDlDate} = ?',
        whereArgs: [AppDateUtils.toIso(day)],
        limit: 1);
    if (rows.isEmpty) return DailyLog(date: day);
    return DailyLog.fromMap(rows.first);
  }

  Future<void> saveDaily(DailyLog d) async {
    final db = await _database;
    await db.insert(DbConstants.tableDailyLogs, d.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<DailyLog>> getDailyInRange(DateTime from, DateTime to) async {
    final db = await _database;
    final rows = await db.query(DbConstants.tableDailyLogs,
        where: '${DbConstants.colDlDate} BETWEEN ? AND ?',
        whereArgs: [AppDateUtils.toIso(from), AppDateUtils.toIso(to)],
        orderBy: '${DbConstants.colDlDate} ASC');
    return rows.map(DailyLog.fromMap).toList();
  }
}
