// Recorre la app con datos reales: las 4 pestañas, el detalle de un día y
// una sesión de entrenamiento. Detecta overflows y excepciones de render.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:workout_tracker/core/utils/date_utils.dart';
import 'package:workout_tracker/data/database/database_helper.dart';
import 'package:workout_tracker/data/database/initial_data_seeder.dart';
import 'package:workout_tracker/data/database/program_seeder.dart';
import 'package:workout_tracker/data/repositories/tracking_repository.dart';
import 'package:workout_tracker/data/repositories/workout_repository_impl.dart';
import 'package:workout_tracker/domain/entities/set_log.dart';
import 'package:workout_tracker/domain/entities/tracking.dart';
import 'package:workout_tracker/domain/entities/workout_session.dart';
import 'package:workout_tracker/main.dart';
import 'package:workout_tracker/presentation/providers/providers.dart';
import 'package:workout_tracker/presentation/widgets/workout/rest_timer_widget.dart';
import 'package:workout_tracker/presentation/widgets/guide/exercise_help_sheet.dart';
import 'package:workout_tracker/presentation/widgets/guide/muscle_map.dart';
import 'package:workout_tracker/presentation/screens/today/today_screen.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('es_ES', null);
  });

  tearDownAll(() => DatabaseHelper.instance.deleteDatabase());

  Future<void> settle(WidgetTester tester) async {

    for (var i = 0; i < 60; i++) {
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 40)));
      await tester.pump(const Duration(milliseconds: 50));
      if (i > 3 && find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
    await tester.pump(const Duration(milliseconds: 500)); // animaciones
  }

  testWidgets('recorrido completo de la app', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({'is_dark_mode': true});
    final prefs = await SharedPreferences.getInstance();

    await tester.runAsync(() async {
      await DatabaseHelper.instance.deleteDatabase();
      final db = await DatabaseHelper.instance.database;
      await InitialDataSeeder.seed(db);
      final csv = File('assets/program/toji_estetico.csv').readAsStringSync();
      final monday = AppDateUtils.startOfWeek(AppDateUtils.today());
      // Programa empezado hace 3 semanas para tener historial
      await db.transaction((t) => ProgramSeeder.importToji(t, csv,
          startDate: monday.subtract(const Duration(days: 21))));

      final workouts = WorkoutRepositoryImpl(DatabaseHelper.instance);
      final tracking = TrackingRepository(DatabaseHelper.instance);
      final dayRow = (await db.query('days', where: 'weekday = 1')).single;
      final exRow = (await db.query('exercises',
              where: 'day_id = ?', whereArgs: [dayRow['id']], orderBy: 'order_index'))
          .first;
      for (var w = 0; w < 3; w++) {
        final date = monday.subtract(Duration(days: 21 - w * 7, hours: -22));
        final id = await workouts.insertSession(WorkoutSession(
            dayId: dayRow['id'] as int, date: date, programWeek: w + 1));
        for (var s = 1; s <= 3; s++) {
          await workouts.insertSetLog(SetLog(
              sessionId: id,
              exerciseId: exRow['id'] as int,
              exerciseName: exRow['name'] as String,
              setNumber: s,
              weightKg: 22.0 + 2 * w,
              repsDone: 8 + s % 2,
              rir: 2,
              completed: true));
        }
        final sess = (await workouts.getSessionById(id))!;
        await workouts.updateSession(
            sess.copyWith(completed: true, durationSeconds: 4800, feeling: 4));
        await tracking.saveMetric(BodyMetric(
            date: date, type: BodyMetricType.weight, value: 78.4 - w * 0.2));
        await tracking.saveMetric(
            BodyMetric(date: date, type: BodyMetricType.waist, value: 81 - w * 0.3));
        await tracking.insertCardio(CardioLog(
            date: date.add(const Duration(days: 3)),
            modality: CardioModality.volleyball,
            durationMin: 90,
            rpe: 7));
      }
      await tracking.saveJumpTest(JumpTest(
          date: monday.subtract(const Duration(days: 21)),
          programWeek: 1,
          standingReach: 232,
          cmjReach: 270,
          attackReach: 290,
          blockReach: 278));
    });

    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const WorkoutTrackerApp(),
    ));
    await settle(tester);

    // Hoy
    expect(find.textContaining('Semana 4'), findsWidgets);
    expect(find.text('TOJI · HIPERTROFIA ESTÉTICA'), findsOneWidget);
    expect(find.text('Empezar entrenamiento'), findsOneWidget);

    // Programa
    await tester.tap(find.text('Programa'));
    await settle(tester);
    expect(find.text('Semana tipo'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Reglas del bloque'), 400,
        scrollable: find.byType(Scrollable).last);
    await settle(tester);
    expect(find.text('140-160 g'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 4000));
    await settle(tester);
    await tester.tap(find.text('Push + abdomen'));
    await settle(tester);
    expect(find.text('Press inclinado con mancuernas'), findsOneWidget);
    await tester.tap(find.text('Press inclinado con mancuernas'));
    await settle(tester);
    expect(find.text('Editar ejercicio'), findsOneWidget);
    Navigator.of(tester.element(find.text('Editar ejercicio'))).pop();
    await settle(tester);
    await tester.pageBack();
    await settle(tester);

    // Progreso
    await tester.tap(find.text('Progreso'));
    await settle(tester);
    expect(find.text('e1RM por ejercicio'), findsOneWidget);
    await tester.drag(find.text('e1RM por ejercicio'), const Offset(0, -3000));
    await settle(tester);

    // Cuerpo: las 4 pestañas
    await tester.tap(find.text('Cuerpo'));
    await settle(tester);
    expect(find.text('Media 7 días'), findsOneWidget);
    for (final tab in ['Medidas', 'Saltos', 'Fotos']) {
      await tester.tap(find.widgetWithText(Tab, tab));
      await settle(tester);
    }
    await tester.tap(find.widgetWithText(Tab, 'Saltos'));
    await settle(tester);
    expect(find.text('38 cm'), findsWidgets, reason: 'salto parado 270 − 232');
    await tester.tap(find.text('Nueva evaluación'));
    await settle(tester);
    expect(find.text('Evaluación de salto'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    // Entrenar: vuelve a Programa → día → Entrenar
    await tester.tap(find.text('Programa'));
    await settle(tester);
    await tester.tap(find.text('Pull'));
    await settle(tester);
    await tester.tap(find.text('Entrenar este día'));
    await settle(tester);
    expect(find.textContaining('Dominadas'), findsWidgets);

    // «?» de un ejercicio: ficha con diagrama y explicación
    await tester.tap(find.byType(ExerciseHelpButton).first);
    await settle(tester);
    expect(find.text('Colocación'), findsOneWidget);
    expect(find.byType(MuscleMap), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Ver vídeo de la técnica'), 200,
        scrollable: find
            .descendant(
                of: find.byType(DraggableScrollableSheet),
                matching: find.byType(Scrollable))
            .first);
    await settle(tester);
    expect(find.text('Ver vídeo de la técnica'), findsOneWidget);
    expect(find.text('Error típico'), findsOneWidget);
    Navigator.of(tester.element(find.text('Ver vídeo de la técnica'))).pop();
    await settle(tester);

    // Arrastrar el 2.º ejercicio (Remo) por encima del 1.º (Dominadas)
    final remo = find.text('Remo con pecho apoyado');
    final handle = find.byIcon(Icons.drag_indicator_rounded).at(1);
    final g = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 12; i++) {
      await g.moveBy(const Offset(0, -60));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await settle(tester);
    expect(tester.getTopLeft(remo).dy,
        lessThan(tester.getTopLeft(find.text('Dominadas o jalón al pecho')).dy));
    expect(find.text('Orden cambiado solo para hoy'), findsOneWidget);
    expect(find.text('Guardar en la rutina'), findsOneWidget);

    // Completar la primera serie
    await tester.tap(find.byIcon(Icons.check_rounded).first);
    await settle(tester);
    expect(find.byType(RestTimerBanner), findsOneWidget, reason: 'temporizador de descanso');
    expect(find.text('+15'), findsOneWidget);

    // Saltar descanso y terminar
    await tester.tap(find.descendant(
        of: find.byType(RestTimerBanner), matching: find.text('Saltar')));
    await settle(tester);
    expect(find.byType(RestTimerBanner), findsNothing);
    await tester.tap(find.text('Terminar').first);
    await settle(tester);
    expect(find.text('Terminar entrenamiento'), findsOneWidget);
    await tester.tap(find.text('Guardar sesión'));
    await settle(tester);
    expect(find.text('Sesión guardada'), findsOneWidget);
    expect(find.text('Series: 1'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await settle(tester);

    // La sesión aparece en Progreso con su serie guardada
    final saved = await tester.runAsync(() async {
      final db = await DatabaseHelper.instance.database;
      return db.rawQuery('SELECT ws.completed, ws.program_week, sl.exercise_name '
          'FROM workout_sessions ws JOIN set_logs sl ON sl.session_id = ws.id '
          'WHERE ws.id = (SELECT MAX(id) FROM workout_sessions)');
    });
    expect(saved!.single['completed'], 1);
    expect(saved.single['program_week'], 4);
    expect(saved.single['exercise_name'], contains('Dominadas'));

    // Estiramientos de la noche desde «Hoy»
    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.text('Hoy'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Estirar'), 200,
        scrollable: find
            .descendant(of: find.byType(TodayScreen), matching: find.byType(Scrollable))
            .first);
    await settle(tester);
    await tester.tap(find.text('Estirar'));
    await settle(tester);
    // Antes de las 5:00 cuenta para el día anterior: no fijar el día
    expect(find.textContaining('Después de'), findsWidgets);
    expect(find.textContaining('fuera del entreno'), findsOneWidget);
    await tester.tap(find.text('Empezar guiado'));
    await settle(tester);
    expect(find.text('PREPÁRATE'), findsOneWidget);
    await tester.tap(find.text('Terminar'));
    await settle(tester);
    expect(find.text('Desmarcar'), findsOneWidget, reason: 'marcado como hecho');
    await tester.pageBack();
    await settle(tester);

    // Desmontar para cancelar temporizadores
    await settle(tester);
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
    // sqflite deja un temporizador de aviso de 10 s por consulta
    await tester.pump(const Duration(seconds: 11));
  });
}
