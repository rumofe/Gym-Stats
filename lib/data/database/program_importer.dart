import 'package:csv/csv.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/db_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/exercise.dart';

/// Convierte el CSV del programa (dia, sesion, orden, ejercicio, series,
/// repeticiones, RIR_o_intensidad, notas) en rutina + días + ejercicios +
/// fases. El CSV no trae grupo muscular ni tipo: se deducen del nombre.
class ProgramImporter {
  ProgramImporter._();

  static const _weekdays = {
    'lunes': 1, 'martes': 2, 'miércoles': 3, 'miercoles': 3,
    'jueves': 4, 'viernes': 5, 'sábado': 6, 'sabado': 6, 'domingo': 7,
  };

  /// Duración prevista por día del calendario semanal del programa.
  static const tojiDurations = {
    1: '75-85 min', 2: '60-70 min', 3: '75-85 min',
    5: '65-75 min', 6: '80-90 min',
  };

  /// Fases del bloque de 12 semanas.
  static const tojiPhases = <PhaseSeed>[
    PhaseSeed(1, 2, 'Adaptación', rir: '2-3', legSetsCap: 2, guidance:
        'Dos series en la mayoría de ejercicios de pierna\n'
        'Coger la técnica del hack squat y del rumano con poco peso\n'
        'Establecer todas las marcas iniciales'),
    PhaseSeed(3, 5, 'Progresión', guidance:
        'Volumen completo: RIR 1-2 en compuestos, 0-1 en máquinas\n'
        'Doble progresión: tope del rango en todas las series → subir peso\n'
        'Pésate 4-7 días por semana y mide la cintura cada semana'),
    PhaseSeed(6, 6, 'Descarga', rir: '3-4', setFactor: 0.5, guidance:
        'La mitad de las series con el mismo peso\n'
        'No llegar al fallo\n'
        'Si un músculo iba justo de recuperación, aquí se pone al día'),
    PhaseSeed(7, 10, 'Desarrollo', guidance:
        'Doble progresión\n'
        'Si vas sobrado y progresando: +1 serie en hombro, espalda o pecho superior\n'
        'Si pierdes repeticiones dos sesiones seguidas: −1 serie de ese músculo'),
    PhaseSeed(11, 11, 'Consolidación', guidance:
        'Mantener las cargas\n'
        'No acumular fatiga innecesaria\n'
        'Preparar la evaluación final'),
    PhaseSeed(12, 12, 'Evaluación', rir: '2-3', setFactor: 0.6, guidance:
        'Reducir el volumen\n'
        'Fotos y medidas con la misma luz y postura\n'
        'Comparar fuerza, cintura y peso medio con el inicio\n'
        'Decidir el siguiente bloque'),
  ];

  /// Ejercicios cuyos récords se siguen con e1RM.
  static const _keyLifts = [
    'press inclinado con mancuernas', 'press de pecho en máquina',
    'dominadas o jalón al pecho', 'remo con pecho apoyado',
    'prensa inclinada', 'sentadilla goblet', 'hack squat',
    'peso muerto rumano', 'peso muerto rumano con mancuernas', 'hip thrust',
  ];

  /// Importa el programa dentro de [txn]. Desactiva los demás programas y
  /// deja este como activo. Devuelve el id de la rutina.
  static Future<int> import(
    DatabaseExecutor txn, {
    required String csv,
    required String name,
    required String description,
    required DateTime startDate,
    int totalWeeks = 12,
    double? startWeight,
    double? heightCm,
    List<int> evalWeeks = const [0, 4, 8, 12],
    List<PhaseSeed> phases = const [],
    Map<int, String> durations = const {},
  }) async {
    final rows = const CsvToListConverter(eol: '\n', shouldParseNumbers: false)
        .convert(csv.replaceAll('﻿', '').replaceAll('\r\n', '\n'))
        .where((r) => r.length >= 8 && r.first.toString().trim().isNotEmpty)
        .toList();
    if (rows.isEmpty) throw const FormatException('CSV vacío');
    final header = rows.first.map((c) => c.toString().toLowerCase()).toList();
    final data = header.first == 'dia' ? rows.skip(1) : rows;

    final now = DateTime.now().toIso8601String();
    await txn.update(DbConstants.tableRoutines,
        {DbConstants.colRoutineActive: 0});
    final routineId = await txn.insert(DbConstants.tableRoutines, {
      DbConstants.colRoutineName: name,
      DbConstants.colRoutineDescription: description,
      DbConstants.colCreatedAt: now,
      DbConstants.colRoutineUpdatedAt: now,
      DbConstants.colRoutineStartDate: AppDateUtils.toIso(startDate),
      DbConstants.colRoutineTotalWeeks: totalWeeks,
      DbConstants.colRoutineActive: 1,
      DbConstants.colRoutineStartWeight: startWeight,
      DbConstants.colRoutineHeight: heightCm,
      DbConstants.colRoutineEvalWeeks: evalWeeks.join(','),
    });

    for (final p in phases) {
      await txn.insert(DbConstants.tablePhases, {
        DbConstants.colPhRoutineId: routineId,
        DbConstants.colPhWeekFrom: p.from,
        DbConstants.colPhWeekTo: p.to,
        DbConstants.colPhName: p.name,
        DbConstants.colPhRir: p.rir,
        DbConstants.colPhSetFactor: p.setFactor,
        DbConstants.colPhLegSetsCap: p.legSetsCap,
        DbConstants.colPhGuidance: p.guidance,
      });
    }

    // Agrupar filas por día conservando el orden del CSV
    final dayIds = <String, int>{};
    final library = {
      for (final r in await txn.query(DbConstants.tableExerciseLibrary))
        (r[DbConstants.colLibName] as String).toLowerCase(): r[DbConstants.colId] as int,
    };

    for (final r in data) {
      final c = r.map((v) => v.toString().trim()).toList();
      final dayName = c[0];
      final session = c[1];
      final key = '$dayName|$session';
      final weekday = _weekdays[dayName.toLowerCase()];

      if (!dayIds.containsKey(key)) {
        dayIds[key] = await txn.insert(DbConstants.tableDays, {
          DbConstants.colDayRoutineId: routineId,
          DbConstants.colDayName: session,
          DbConstants.colDayOrder: dayIds.length,
          DbConstants.colDayWeekday: weekday,
          DbConstants.colDayDuration: durations[weekday] ?? '',
          DbConstants.colDayFlexible:
              session.toLowerCase().contains('voleibol') ? 1 : 0,
          DbConstants.colDayLegDay: session.toLowerCase().startsWith('legs') ||
                  session.toLowerCase().startsWith('piernas')
              ? 1
              : 0,
        });
      }

      final ex = parseExercise(
        dayId: dayIds[key]!,
        order: int.tryParse(c[2]) ?? 0,
        name: c[3],
        sets: int.tryParse(c[4]) ?? 3,
        reps: c[5],
        rir: c[6],
        notes: c[7],
      );

      var libId = library[ex.name.toLowerCase()];
      if (libId == null && !ex.isCardio && !ex.isMobility) {
        libId = await txn.insert(DbConstants.tableExerciseLibrary, {
          DbConstants.colLibName: ex.name,
          DbConstants.colLibMuscle: ex.muscleGroup,
          DbConstants.colLibCompound: ex.isCompound ? 1 : 0,
          DbConstants.colLibCustom: 0,
        });
        library[ex.name.toLowerCase()] = libId;
      }

      await txn.insert(DbConstants.tableExercises, {
        DbConstants.colExDayId: ex.dayId,
        DbConstants.colExName: ex.name,
        DbConstants.colExMuscle: ex.muscleGroup,
        DbConstants.colExSets: ex.targetSets,
        DbConstants.colExRepMin: ex.repRangeMin,
        DbConstants.colExRepMax: ex.repRangeMax,
        DbConstants.colExRir: ex.rirTarget,
        DbConstants.colExNotes: ex.notes,
        DbConstants.colExOrder: ex.orderIndex,
        DbConstants.colExRest: ex.restSeconds,
        DbConstants.colExCompound: ex.isCompound ? 1 : 0,
        DbConstants.colExLibraryId: libId,
        DbConstants.colExKind: ex.kind,
        DbConstants.colExRepsText: ex.repsText,
        DbConstants.colExRirText: ex.rirText,
        DbConstants.colExKeyLift: ex.isKeyLift ? 1 : 0,
        DbConstants.colExOptional: ex.isOptional ? 1 : 0,
      });
    }
    return routineId;
  }

  /// Añade [name] a la biblioteca de ejercicios si no está.
  static Future<void> ensureInLibrary(
      DatabaseExecutor txn, String name, String muscle) async {
    final found = await txn.query(DbConstants.tableExerciseLibrary,
        where: 'LOWER(${DbConstants.colLibName}) = ?',
        whereArgs: [name.toLowerCase()],
        limit: 1);
    if (found.isNotEmpty) return;
    await txn.insert(DbConstants.tableExerciseLibrary, {
      DbConstants.colLibName: name,
      DbConstants.colLibMuscle: muscle,
      DbConstants.colLibCompound: 0,
      DbConstants.colLibCustom: 0,
    });
  }

  /// Interpreta una fila del CSV. Público para poder testearlo.
  static Exercise parseExercise({
    required int dayId,
    required int order,
    required String name,
    required int sets,
    required String reps,
    required String rir,
    required String notes,
  }) {
    final n = name.toLowerCase();
    final r = reps.toLowerCase();
    final notesL = notes.toLowerCase();

    // ── Tipo ──
    String kind = ExerciseKind.strength;
    if (r.contains('min') || n.startsWith('cardio') || n.startsWith('cinta')) {
      kind = ExerciseKind.cardio;
    } else if (n.startsWith('salto')) {
      kind = ExerciseKind.jump;
    } else if (n.startsWith('movilidad')) {
      kind = ExerciseKind.mobility;
    }

    // ── Reps ──
    final nums = RegExp(r'\d+').allMatches(r).map((m) => int.parse(m[0]!)).toList();
    final repMin = nums.isNotEmpty ? nums.first : 0;
    final repMax = nums.length > 1 ? nums[1] : repMin;
    String repsText = '';
    if (r.contains('pierna')) {
      repsText = '$repMin/pierna';
    } else if (r.contains('lado')) {
      repsText = '$repMin/lado';
    } else if (r.contains('min')) {
      repsText = reps;
    }

    // ── RIR ──
    final rirNums = RegExp(r'\d+').allMatches(rir).map((m) => int.parse(m[0]!)).toList();
    final isPlainRir = RegExp(r'^\d+(-\d+)?$').hasMatch(rir.trim());
    final rirTarget = isPlainRir && rirNums.isNotEmpty ? rirNums.first : 0;
    final rirText = rir.trim() == '-' ? '' : rir.trim();

    // ── Descanso ──
    int rest;
    if (notesL.contains('2-3 min')) {
      rest = 150;
    } else if (notesL.contains('2 min')) {
      rest = 120;
    } else if (notesL.contains('60-90')) {
      rest = 75;
    } else if (kind == ExerciseKind.mobility) {
      rest = 30;
    } else if (kind == ExerciseKind.cardio) {
      rest = 0;
    } else {
      rest = _isCompound(n) ? 150 : 75;
    }

    return Exercise(
      dayId: dayId,
      name: name,
      muscleGroup: muscleFor(name, kind),
      targetSets: sets,
      repRangeMin: repMin,
      repRangeMax: repMax,
      rirTarget: rirTarget,
      notes: notes,
      orderIndex: order,
      restSeconds: rest,
      isCompound: kind == ExerciseKind.strength && _isCompound(n),
      kind: kind,
      repsText: repsText,
      rirText: rirText,
      isKeyLift: _keyLifts.contains(n),
      isOptional: notesL.contains('opcional') ||
          n.contains('opcional') ||
          notesL.startsWith('solo si'),
    );
  }

  static bool _isCompound(String n) => const [
        'press inclinado', 'press de pecho', 'press de hombro', 'dominadas',
        'jalón al pecho', 'remo', 'jalón agarre neutro', 'prensa',
        'sentadilla', 'peso muerto', 'hip thrust', 'hack squat',
      ].any(n.contains);

  /// Grupo muscular principal deducido del nombre.
  static String muscleFor(String name, String kind) {
    final n = name.toLowerCase();
    if (kind == ExerciseKind.cardio) return AppConstants.muscleCardio;
    if (kind == ExerciseKind.mobility) return AppConstants.muscleMobility;
    if (kind == ExerciseKind.jump) return AppConstants.musclePower;
    const rules = <(List<String>, String)>[
      (['tríceps', 'triceps'], AppConstants.muscleTriceps),
      (['bíceps', 'biceps', 'martillo'], AppConstants.muscleBiceps),
      (['crunch', 'rodillas', 'pallof', 'plancha', 'abdominal'], AppConstants.muscleCore),
      (['hombro', 'lateral', 'reverse pec', 'pájaros', 'pajaros', 'face pull'], AppConstants.muscleShoulders),
      (['press', 'aperturas', 'contractor', 'cruces'], AppConstants.muscleChest),
      (['dominadas', 'jalón', 'jalon', 'remo', 'pullover'], AppConstants.muscleBack),
      (['rumano', 'femoral', 'good morning', 'hiperextensi'], AppConstants.muscleHams),
      (['hip thrust', 'abducción', 'abduccion', 'glúteo', 'gluteo'], AppConstants.muscleGlutes),
      (['gemelo', 'tibial'], AppConstants.muscleCalves),
      (['sentadilla', 'prensa', 'cuádriceps', 'cuadriceps', 'hack', 'zancada', 'búlgara'], AppConstants.muscleQuads),
      (['aductor'], AppConstants.muscleLegs),
    ];
    for (final (keys, group) in rules) {
      if (keys.any(n.contains)) return group;
    }
    return AppConstants.muscleLegs;
  }
}

class PhaseSeed {
  final int from;
  final int to;
  final String name;
  final String rir;
  final double setFactor;
  final int? legSetsCap;
  final String guidance;
  const PhaseSeed(this.from, this.to, this.name,
      {this.rir = '', this.setFactor = 1.0, this.legSetsCap, this.guidance = ''});
}
