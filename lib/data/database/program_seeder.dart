import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/db_constants.dart';
import '../../core/utils/date_utils.dart';
import 'database_helper.dart';
import 'program_importer.dart';

/// Carga el programa «Toji · hipertrofia estética» desde assets/program.
///
/// Si ya había un programa activo (el antiguo Volleyball × Toji), el nuevo
/// conserva su fecha de inicio para no reiniciar la cuenta de semanas. El
/// antiguo queda inactivo; las sesiones y series se conservan y el historial
/// de cada ejercicio va por nombre, así que no se pierde nada.
class ProgramSeeder {
  ProgramSeeder._();

  static const csvAsset = 'assets/program/toji_estetico.csv';
  static const programName = 'Toji · hipertrofia estética';

  static Future<void> ensureSeeded(SharedPreferences prefs) async {
    if (prefs.getBool(AppConstants.prefProgramSeeded) == true) return;
    final csv = await rootBundle.loadString(csvAsset);
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final start = await activeStartDate(txn) ??
          AppDateUtils.startOfWeek(AppDateUtils.today());
      await importToji(txn, csv, startDate: start);
    });
    await prefs.setBool(AppConstants.prefProgramSeeded, true);
  }

  /// Fecha de inicio del programa activo, si lo hay.
  static Future<DateTime?> activeStartDate(DatabaseExecutor txn) async {
    final rows = await txn.query(DbConstants.tableRoutines,
        columns: [DbConstants.colRoutineStartDate],
        where: '${DbConstants.colRoutineActive} = 1',
        limit: 1);
    final iso = rows.isEmpty ? null : rows.first[DbConstants.colRoutineStartDate];
    return iso is String && iso.isNotEmpty ? DateTime.tryParse(iso) : null;
  }

  static Future<int> importToji(DatabaseExecutor txn, String csv,
      {required DateTime startDate}) async {
    final id = await ProgramImporter.import(
      txn,
      csv: csv,
      name: programName,
      description: 'Bloque de 12 semanas de hipertrofia estética: hombros '
          'anchos, espalda en V, pecho superior, brazos y abdomen, con '
          'piernas proporcionadas. Recomposición corporal.',
      startDate: startDate,
      totalWeeks: 12,
      startWeight: 77.4,
      heightCm: 180,
      evalWeeks: const [0, 4, 8, 12],
      phases: ProgramImporter.tojiPhases,
      durations: ProgramImporter.tojiDurations,
    );
    // Alternativa al rumano para el día que no apetezca o esté lleno
    await ProgramImporter.ensureInLibrary(
        txn, 'Hiperextensión 45°', AppConstants.muscleHams);
    return id;
  }
}
