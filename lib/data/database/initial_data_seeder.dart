import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/db_constants.dart';

/// Inserta la biblioteca de ejercicios y los recordatorios por defecto en una
/// instalación nueva. El programa se carga aparte desde el CSV
/// (ver ProgramSeeder). Se llama una vez (SharedPreferences prefSeededDb).
class InitialDataSeeder {
  const InitialDataSeeder._();

  static Future<void> seed(Database db) async {
    await db.transaction((txn) async {
      await _seedExerciseLibrary(txn);
      await _seedReminders(txn);
    });
  }

  // ── Biblioteca de ejercicios (65 ejercicios) ──────────────────────────────
  static Future<void> _seedExerciseLibrary(Transaction txn) async {
    final exercises = [
      // Pecho
      _lib('Press banca barra',            AppConstants.muscleChest,     compound: true),
      _lib('Press banca inclinado barra',  AppConstants.muscleChest,     compound: true),
      _lib('Press banca declinado barra',  AppConstants.muscleChest,     compound: true),
      _lib('Press banca mancuernas',       AppConstants.muscleChest,     compound: true),
      _lib('Press inclinado mancuernas',   AppConstants.muscleChest,     compound: true),
      _lib('Aperturas mancuernas',         AppConstants.muscleChest),
      _lib('Cruces en polea',              AppConstants.muscleChest),
      _lib('Pullover polea',               AppConstants.muscleChest),
      // Espalda
      _lib('Remo barra',                   AppConstants.muscleBack,      compound: true),
      _lib('Remo mancuerna',               AppConstants.muscleBack,      compound: true),
      _lib('Remo polea baja',              AppConstants.muscleBack,      compound: true),
      _lib('Jalón al pecho',               AppConstants.muscleBack,      compound: true),
      _lib('Dominadas',                    AppConstants.muscleBack,      compound: true),
      _lib('Dominadas lastradas',          AppConstants.muscleBack,      compound: true),
      _lib('Peso muerto convencional',     AppConstants.muscleBack,      compound: true),
      _lib('Rack pull',                    AppConstants.muscleBack,      compound: true),
      _lib('Remo en máquina',              AppConstants.muscleBack),
      _lib('Remo Pendlay',                 AppConstants.muscleBack,      compound: true),
      // Hombros
      _lib('Press militar barra',          AppConstants.muscleShoulders, compound: true),
      _lib('Press militar mancuernas',     AppConstants.muscleShoulders, compound: true),
      _lib('Press Arnold',                 AppConstants.muscleShoulders, compound: true),
      _lib('Elevaciones laterales',        AppConstants.muscleShoulders),
      _lib('Elevaciones frontales',        AppConstants.muscleShoulders),
      _lib('Face pulls',                   AppConstants.muscleShoulders),
      _lib('Pájaros',                      AppConstants.muscleShoulders),
      // Bíceps
      _lib('Curl barra',                   AppConstants.muscleBiceps),
      _lib('Curl mancuernas',              AppConstants.muscleBiceps),
      _lib('Curl martillo',                AppConstants.muscleBiceps),
      _lib('Curl concentrado',             AppConstants.muscleBiceps),
      _lib('Curl araña',                   AppConstants.muscleBiceps),
      _lib('Curl predicador',              AppConstants.muscleBiceps),
      _lib('Curl en polea',                AppConstants.muscleBiceps),
      // Tríceps
      _lib('Extensión tríceps polea',      AppConstants.muscleTriceps),
      _lib('Fondos paralelas',             AppConstants.muscleTriceps,   compound: true),
      _lib('Press francés',                AppConstants.muscleTriceps),
      _lib('Extensión sobre cabeza',       AppConstants.muscleTriceps),
      _lib('Kickback mancuerna',           AppConstants.muscleTriceps),
      _lib('Rompecráneos',                 AppConstants.muscleTriceps),
      _lib('Press banca agarre cerrado',   AppConstants.muscleTriceps,   compound: true),
      // Piernas
      _lib('Sentadilla trasera',           AppConstants.muscleLegs,      compound: true),
      _lib('Sentadilla frontal',           AppConstants.muscleLegs,      compound: true),
      _lib('Sentadilla goblet',            AppConstants.muscleLegs,      compound: true),
      _lib('Peso muerto rumano',           AppConstants.muscleLegs,      compound: true),
      _lib('Peso muerto sumo',             AppConstants.muscleLegs,      compound: true),
      _lib('Prensa inclinada',             AppConstants.muscleLegs,      compound: true),
      _lib('Hack o prensa',                AppConstants.muscleLegs,      compound: true),
      _lib('Zancadas búlgaras',            AppConstants.muscleLegs,      compound: true),
      _lib('Zancadas caminando',           AppConstants.muscleLegs,      compound: true),
      _lib('Extensión cuádriceps',         AppConstants.muscleLegs),
      _lib('Curl femoral tumbado',         AppConstants.muscleLegs),
      _lib('Curl femoral sentado',         AppConstants.muscleLegs),
      _lib('Good morning',                 AppConstants.muscleLegs,      compound: true),
      // Glúteos
      _lib('Hip thrust',                   AppConstants.muscleGlutes,    compound: true),
      _lib('Hip thrust mancuerna',         AppConstants.muscleGlutes),
      _lib('Puente de glúteo',             AppConstants.muscleGlutes),
      _lib('Abducción en polea',           AppConstants.muscleGlutes),
      // Gemelos
      _lib('Gemelo de pie',                AppConstants.muscleCalves),
      _lib('Gemelo sentado',               AppConstants.muscleCalves),
      _lib('Gemelo en prensa',             AppConstants.muscleCalves),
      // Core
      _lib('Plancha',                      AppConstants.muscleCore),
      _lib('Plancha lateral',              AppConstants.muscleCore),
      _lib('Abs en polea',                 AppConstants.muscleCore),
      _lib('Rueda abdominal',              AppConstants.muscleCore),
      _lib('Elevación de piernas',         AppConstants.muscleCore),
      _lib('Russian twist',                AppConstants.muscleCore),
    ];

    for (final ex in exercises) {
      await txn.insert(DbConstants.tableExerciseLibrary, ex);
    }
  }

  static Map<String, dynamic> _lib(String name, String muscle,
      {bool compound = false}) =>
      {
        DbConstants.colLibName: name,
        DbConstants.colLibMuscle: muscle,
        DbConstants.colLibCompound: compound ? 1 : 0,
        DbConstants.colLibCustom: 0,
      };

  // ── Recordatorios por defecto (horario de diciembre de 2026) ──────────────
  static Future<void> _seedReminders(Transaction txn) async {
    const workDays = AppConstants.dayMonday | AppConstants.dayTuesday |
        AppConstants.dayWednesday | AppConstants.dayThursday |
        AppConstants.dayFriday | AppConstants.daySaturday;
    final reminders = [
      // Gym de 23 a 00: aviso a las 22:30 de lunes a sábado
      _rem(AppConstants.reminderGym, '22:30', workDays,
          AppConstants.personalitySarcastic),
      // Pesaje al levantarse, todos los días
      _rem(AppConstants.reminderWeigh, '11:00', AppConstants.dayAllWeek,
          AppConstants.personalityFriendly),
      // Cintura: lunes
      _rem(AppConstants.reminderMeasure, '11:15', AppConstants.dayMonday,
          AppConstants.personalityFriendly),
    ];
    for (final r in reminders) {
      await txn.insert(DbConstants.tableReminders, r);
    }
  }

  /// Recordatorio de estiramientos (00:20 todos los días). Se añade también
  /// a instalaciones existentes, una sola vez.
  static Future<void> ensureStretchReminder(Database db, SharedPreferences prefs) async {
    if (prefs.getBool(AppConstants.prefStretchSeeded) == true) return;
    final exists = await db.query(DbConstants.tableReminders,
        where: '${DbConstants.colRemType} = ?',
        whereArgs: [AppConstants.reminderStretch]);
    if (exists.isEmpty) {
      await db.insert(
          DbConstants.tableReminders,
          _rem(AppConstants.reminderStretch, '00:20', AppConstants.dayAllWeek,
              AppConstants.personalitySarcastic));
    }
    await prefs.setBool(AppConstants.prefStretchSeeded, true);
  }

  static Map<String, dynamic> _rem(
          String type, String time, int days, String personality) =>
      {
        DbConstants.colRemType: type,
        DbConstants.colRemTime: time,
        DbConstants.colRemDays: days,
        DbConstants.colRemActive: 1,
        DbConstants.colRemPersonality: personality,
        DbConstants.colRemPostpone: 0,
      };
}
