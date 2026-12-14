import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_utils.dart';
import 'database_helper.dart';
import 'program_importer.dart';

/// Carga el programa Volleyball × Toji desde assets/program la primera vez
/// que se abre la v2 (instalación nueva o actualización).
class ProgramSeeder {
  ProgramSeeder._();

  static const csvAsset = 'assets/program/volleyball_toji.csv';

  static Future<void> ensureSeeded(SharedPreferences prefs) async {
    if (prefs.getBool(AppConstants.prefProgramSeeded) == true) return;
    final csv = await rootBundle.loadString(csvAsset);
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) => importToji(txn, csv,
        startDate: AppDateUtils.startOfWeek(AppDateUtils.today())));
    await prefs.setBool(AppConstants.prefProgramSeeded, true);
  }

  static Future<int> importToji(DatabaseExecutor txn, String csv,
          {required DateTime startDate}) =>
      ProgramImporter.import(
        txn,
        csv: csv,
        name: 'Volleyball × Toji',
        description: 'Bloque inicial de hipertrofia, fuerza y potencia. '
            'Hipertrofia con énfasis en torso, fuerza de piernas, salto de '
            'ataque y bloqueo, cardio y abdomen.',
        startDate: startDate,
        totalWeeks: 12,
        startWeight: 78,
        heightCm: 180,
        evalWeeks: const [0, 4, 8, 12],
        phases: ProgramImporter.tojiPhases,
        durations: ProgramImporter.tojiDurations,
      );
}
