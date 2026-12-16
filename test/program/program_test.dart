import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:workout_tracker/core/constants/db_constants.dart';
import 'package:workout_tracker/core/utils/program_calc.dart';
import 'package:workout_tracker/data/database/database_helper.dart';
import 'package:workout_tracker/data/database/initial_data_seeder.dart';
import 'package:workout_tracker/data/database/program_importer.dart';
import 'package:workout_tracker/data/database/program_seeder.dart';
import 'package:workout_tracker/data/repositories/routine_repository_impl.dart';
import 'package:workout_tracker/data/repositories/stats_repository.dart';
import 'package:workout_tracker/data/repositories/tracking_repository.dart';
import 'package:workout_tracker/data/repositories/workout_repository_impl.dart';
import 'package:workout_tracker/domain/entities/exercise.dart';
import 'package:workout_tracker/domain/entities/set_log.dart';
import 'package:workout_tracker/domain/entities/tracking.dart';
import 'package:workout_tracker/domain/entities/workout_session.dart';

import '../fixtures/database_helper_v1.dart';

final csv = File('assets/program/toji_estetico.csv').readAsStringSync();
final monday = DateTime(2026, 12, 14);

Exercise parse(String name, int sets, String reps, String rir, [String notes = '']) =>
    ProgramImporter.parseExercise(
        dayId: 1, order: 1, name: name, sets: sets, reps: reps, rir: rir, notes: notes);

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Lectura del CSV', () {
    test('rango de reps y RIR', () {
      final e = parse('Press inclinado con mancuernas', 3, '6-10', '2');
      expect(e.kind, ExerciseKind.strength);
      expect((e.repRangeMin, e.repRangeMax, e.rirTarget), (6, 10, 2));
      expect(e.isKeyLift, isTrue);
    });

    test('saltos, unilaterales, cardio y movilidad', () {
      final jump = parse('Saltos de ataque', 3, '2', 'Máxima calidad');
      expect(jump.kind, ExerciseKind.jump);
      expect(jump.rirText, 'Máxima calidad');

      final bulg = parse('Sentadilla búlgara', 2, '8/pierna', '2');
      expect(bulg.repRangeMin, 8);
      expect(bulg.repsText, '8/pierna');

      final cinta = parse('Cinta inclinada', 1, '25-30 min', 'Moderada');
      expect(cinta.kind, ExerciseKind.cardio);

      final mob = parse('Movilidad de tobillos', 2, '10/lado', '-');
      expect(mob.kind, ExerciseKind.mobility);
    });

    test('descanso desde las notas', () {
      expect(parse('Hip thrust', 3, '8-10', '2', 'Descanso 2-3 min').restSeconds, 150);
      expect(parse('Curl martillo', 2, '10-15', '1-2', 'Descanso 60-90 s').restSeconds, 75);
    });
  });

  group('Programa importado', () {
    late RoutineRepositoryImpl routines;

    setUp(() async {
      await DatabaseHelper.instance.deleteDatabase();
      final db = await DatabaseHelper.instance.database;
      await InitialDataSeeder.seed(db);
      await db.transaction((t) => ProgramSeeder.importToji(t, csv, startDate: monday));
      routines = RoutineRepositoryImpl(DatabaseHelper.instance);
    });

    test('6 días con su día de la semana y 6 fases', () async {
      final p = (await routines.getActiveRoutine())!;
      expect(p.name, 'Toji · hipertrofia estética');
      expect(p.totalWeeks, 12);
      expect(p.evalWeeks, [0, 4, 8, 12]);
      expect(p.phases.length, 6);
      expect(p.days.map((d) => d.weekday).toSet(), {1, 2, 3, 5, 6});
      expect(ProgramCalc.dayForWeekday(p, 4), isNull, reason: 'jueves descanso');
      expect(ProgramCalc.dayForWeekday(p, 7), isNull, reason: 'domingo descanso');
      final legsA = ProgramCalc.dayForWeekday(p, 2)!;
      expect(legsA.isLegDay, isTrue);
      expect(legsA.exercises.first.name, 'Hack squat');
      final legsB = ProgramCalc.dayForWeekday(p, 5)!;
      expect(legsB.isLegDay, isTrue);
      expect(legsB.exercises[1].name, 'Peso muerto rumano con mancuernas');
      expect(legsB.exercises[1].rirTarget, 2);
      final all = [for (final d in p.days) ...d.exercises];
      expect(all.where((e) => e.isJump || e.isMobility), isEmpty, reason: 'sin saltos');
      expect(all.where((e) => e.isKeyLift).length, 8);
      expect(ProgramCalc.dayForWeekday(p, 1)!.exercises.length, greaterThanOrEqualTo(9));
    });

    test('semanas, fases y prescripción', () async {
      final p = (await routines.getActiveRoutine())!;
      expect(ProgramCalc.weekFor(p, monday.subtract(const Duration(days: 1))), 0);
      expect(ProgramCalc.weekFor(p, monday), 1);
      expect(ProgramCalc.weekFor(p, DateTime(2026, 12, 20)), 1);
      expect(ProgramCalc.weekFor(p, DateTime(2026, 12, 21)), 2);
      expect(ProgramCalc.weekFor(p, DateTime(2027, 1, 18)), 6);
      expect(ProgramCalc.isEvalWeek(p, 1), isTrue, reason: 'semana 0 en la 1');
      expect(ProgramCalc.isEvalWeek(p, 4), isTrue);
      expect(ProgramCalc.isEvalWeek(p, 5), isFalse);

      final legsA = ProgramCalc.dayForWeekday(p, 2)!;
      final prensa = legsA.exercises.firstWhere((e) => e.name == 'Prensa inclinada');
      // Semana 1: adaptación → pierna a 2 series y RIR 3-4
      final rx1 = ProgramCalc.prescribe(prensa, legsA, ProgramCalc.phaseFor(p, 1));
      expect((rx1.sets, rx1.rir, rx1.reduced), (2, '2-3', true));
      // Semana 3: progresión → volumen completo
      final rx3 = ProgramCalc.prescribe(prensa, legsA, ProgramCalc.phaseFor(p, 3));
      expect(rx3.sets, 3);
      // Semana 6: descarga
      final rx6 = ProgramCalc.prescribe(prensa, legsA, ProgramCalc.phaseFor(p, 6));
      expect(rx6.sets, lessThan(3));

      // Los saltos (de otros programas) se siguen recortando tras pachanga
      final saltos = parse('Saltos de ataque', 3, '2', 'Máxima calidad');
      final rxJ = ProgramCalc.prescribe(saltos, legsA, ProgramCalc.phaseFor(p, 3),
          intenseVolleyballYesterday: true);
      expect(rxJ.sets, lessThan(saltos.targetSets));
    });

    test('doble progresión', () async {
      final p = (await routines.getActiveRoutine())!;
      final push = ProgramCalc.dayForWeekday(p, 1)!;
      final press = push.exercises.first; // 6-10
      SetLog s(double w, int r) => SetLog(
          sessionId: 1, exerciseId: 1, setNumber: 1, weightKg: w, repsDone: r, completed: true);

      final up = ProgramCalc.progression(press, [s(24, 10), s(24, 10), s(24, 10)],
          phase: ProgramCalc.phaseFor(p, 3))!;
      expect(up.increase, isTrue);
      expect(up.weight, 26, reason: 'mancuernas suben de 2 en 2');

      final same = ProgramCalc.progression(press, [s(24, 10), s(24, 8)],
          phase: ProgramCalc.phaseFor(p, 3))!;
      expect(same.increase, isFalse);
      expect(same.weight, 24);

      final deload = ProgramCalc.progression(press, [s(24, 10), s(24, 10)],
          phase: ProgramCalc.phaseFor(p, 6))!;
      expect(deload.increase, isFalse, reason: 'en descarga no se sube');
    });

    test('una semana de uso: series, e1RM, volumen, saltos, cardio', () async {
      final p = (await routines.getActiveRoutine())!;
      final workouts = WorkoutRepositoryImpl(DatabaseHelper.instance);
      final stats = StatsRepository(DatabaseHelper.instance);
      final tracking = TrackingRepository(DatabaseHelper.instance);
      final push = ProgramCalc.dayForWeekday(p, 1)!;
      final press = push.exercises.first;

      Future<void> session(DateTime date, double w, int r) async {
        final id = await workouts.insertSession(WorkoutSession(
            dayId: push.id!, date: date, programWeek: ProgramCalc.weekFor(p, date)));
        for (var i = 1; i <= 3; i++) {
          await workouts.insertSetLog(SetLog(
              sessionId: id,
              exerciseId: press.id!,
              exerciseName: press.name,
              setNumber: i,
              weightKg: w,
              repsDone: r,
              rir: 2,
              completed: true));
        }
        final s = (await workouts.getSessionById(id))!;
        await workouts.updateSession(s.copyWith(completed: true, durationSeconds: 3600));
      }

      await session(DateTime(2026, 12, 14, 22, 40), 24, 8);
      // Domingo: antes no contaba en la semana (bug arreglado)
      await session(DateTime(2026, 12, 20, 22, 40), 26, 8);

      expect(await workouts.countSessionsInWeek(monday), 2);
      final e1 = await stats.e1rmHistory(press.name);
      expect(e1.length, 2);
      expect(e1.last.e1rm, closeTo(26 * (1 + 8 / 30), 0.01));
      final rec = await stats.records([press.name]);
      expect(rec.single.weight, 26);
      final vol = await stats.weeklySetsByMuscle(monday);
      expect(vol[press.muscleGroup], 6);

      // Sesión abierta (sin terminar) no cuenta
      await workouts.insertSession(WorkoutSession(dayId: push.id!, date: DateTime(2026, 12, 15)));
      expect(await workouts.countSessionsInWeek(monday), 2);
      expect((await workouts.getRecentSessions()).length, 2);

      await tracking.saveJumpTest(JumpTest(
          date: monday, programWeek: 1, standingReach: 232,
          cmjReach: 270, attackReach: 290, blockReach: 278));
      final j = (await tracking.getJumpTests()).single;
      expect(j.height(JumpType.cmj), 38);
      expect(j.height(JumpType.attack), 58);
      expect(j.height(JumpType.block), 46);

      await tracking.saveMetric(BodyMetric(date: monday, type: BodyMetricType.weight, value: 78.2));
      await tracking.saveMetric(BodyMetric(date: monday, type: BodyMetricType.weight, value: 78.0));
      expect((await tracking.getMetrics(BodyMetricType.weight)).single.value, 78.0,
          reason: 'un pesaje por día: el segundo reemplaza');

      await tracking.insertCardio(CardioLog(
          date: DateTime(2026, 12, 17), modality: CardioModality.volleyball,
          durationMin: 90, rpe: 8));
      expect(await stats.cardioDays(monday, DateTime(2026, 12, 20)), {'2026-12-17'});
    });
  });

  test('migración desde la app 1.0 conserva el historial', () async {
    await DatabaseHelper.instance.deleteDatabase();
    final v1 = await DatabaseHelperV1.instance.database;
    final now = DateTime(2026, 4, 20).toIso8601String();
    final r = await v1.insert(DbConstants.tableRoutines, {
      DbConstants.colRoutineName: 'Upper/Lower',
      DbConstants.colCreatedAt: now,
      DbConstants.colRoutineUpdatedAt: now,
    });
    final d = await v1.insert(DbConstants.tableDays,
        {DbConstants.colDayRoutineId: r, DbConstants.colDayName: 'Upper A'});
    final e = await v1.insert(DbConstants.tableExercises, {
      DbConstants.colExDayId: d,
      DbConstants.colExName: 'Press banca',
      DbConstants.colExMuscle: 'Pecho',
    });
    final s = await v1.insert(DbConstants.tableWorkoutSessions, {
      DbConstants.colSessDayId: d,
      DbConstants.colSessDate: DateTime(2026, 4, 21, 19).toIso8601String(),
      DbConstants.colSessCompleted: 1,
    });
    await v1.insert(DbConstants.tableSetLogs, {
      DbConstants.colSetSessionId: s,
      DbConstants.colSetExerciseId: e,
      DbConstants.colSetNumber: 1,
      DbConstants.colSetWeight: 60.0,
      DbConstants.colSetReps: 8,
      DbConstants.colSetCompleted: 1,
    });
    await DatabaseHelperV1.instance.close();

    final db = await DatabaseHelper.instance.database; // abre como v2
    expect(await db.getVersion(), 3);
    final log = (await db.query(DbConstants.tableSetLogs)).single;
    expect(log[DbConstants.colSetExName], 'Press banca');

    // Historial por nombre y tablas nuevas operativas
    final hist = await WorkoutRepositoryImpl(DatabaseHelper.instance)
        .getExerciseHistory('Press banca');
    expect(hist.length, 1);
    await db.transaction((t) => ProgramSeeder.importToji(t, csv, startDate: monday));
    final active = await RoutineRepositoryImpl(DatabaseHelper.instance).getActiveRoutine();
    expect(active!.name, 'Toji · hipertrofia estética');
    expect((await RoutineRepositoryImpl(DatabaseHelper.instance).getAllRoutines()).length, 2,
        reason: 'la rutina vieja se conserva, solo deja de estar activa');
    await TrackingRepository(DatabaseHelper.instance).saveJumpTest(
        JumpTest(date: monday, standingReach: 230, cmjReach: 268));
  });

  test('el programa nuevo conserva la fecha de inicio del anterior', () async {
    await DatabaseHelper.instance.deleteDatabase();
    final db = await DatabaseHelper.instance.database;
    await InitialDataSeeder.seed(db);
    // Programa viejo empezado el 14-dic
    await db.transaction((t) => ProgramSeeder.importToji(t, csv, startDate: monday));
    final start = await db.transaction(ProgramSeeder.activeStartDate);
    expect(start, monday);
    await db.transaction((t) => ProgramSeeder.importToji(t, csv, startDate: start!));
    final p = (await RoutineRepositoryImpl(DatabaseHelper.instance).getActiveRoutine())!;
    expect(ProgramCalc.weekFor(p, DateTime(2026, 12, 16)), 1);
    final lib = await db.query(DbConstants.tableExerciseLibrary,
        where: '${DbConstants.colLibName} = ?', whereArgs: ['Hiperextensión 45°']);
    expect(lib.length, 1, reason: 'alternativa al rumano en la biblioteca, sin duplicar');
  });

  tearDownAll(() => DatabaseHelper.instance.deleteDatabase());
}
