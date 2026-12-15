import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_tracker/core/constants/app_constants.dart';
import 'package:workout_tracker/core/data/exercise_guides.dart';
import 'package:workout_tracker/core/data/stretches.dart';

void main() {
  group('Estiramientos', () {
    test('día de push: pecho, hombro y tríceps + cadera y tobillo', () {
      final r = buildStretchRoutine('Push', [
        AppConstants.muscleChest,
        AppConstants.muscleShoulders,
        AppConstants.muscleTriceps,
        AppConstants.muscleCore,
      ]);
      final ids = r.stretches.map((s) => s.id).toList();
      expect(ids, containsAll(['pecho_puerta', 'triceps_cabeza', 'flexor_cadera', 'soleo_pared']));
      expect(ids.last, 'piernas_pared');
      expect(ids.toSet().length, ids.length, reason: 'sin repetidos');
      expect(r.totalSeconds, inInclusiveRange(5 * 60, 16 * 60));
    });

    test('sin grupos (descanso o cardio) → rutina general', () {
      final r = buildStretchRoutine('General', [AppConstants.muscleCardio]);
      expect(r.stretches.length, greaterThanOrEqualTo(10));
    });

    test('los de madrugada cuentan para el día del entreno', () {
      expect(stretchDay(DateTime(2026, 12, 15, 0, 20)), DateTime(2026, 12, 14));
      expect(stretchDay(DateTime(2026, 12, 15, 21, 0)), DateTime(2026, 12, 15));
    });
  });

  test('todos los ejercicios del programa tienen ficha de técnica', () {
    final raw = File('assets/program/volleyball_toji.csv')
        .readAsStringSync()
        .replaceFirst('\uFEFF', '');
    final rows = const CsvToListConverter(eol: '\n', shouldParseNumbers: false)
        .convert(raw.replaceAll('\r\n', '\n'))
        .skip(1)
        .where((r) => r.length > 3);
    final names = {for (final r in rows) r[3] as String};
    expect(names.length, 48);
    final missing = [
      for (final n in names)
        if (guideFor(n, AppConstants.muscleChest).generic) n
    ];
    expect(missing, isEmpty);
    for (final n in names) {
      final g = guideFor(n, '');
      expect(g.primary, isNotEmpty, reason: n);
      expect(g.steps, isNotEmpty, reason: n);
    }
  });

  test('ejercicio sin ficha → genérica con los músculos del grupo', () {
    final g = guideFor('Máquina rara inventada', AppConstants.muscleHams);
    expect(g.generic, isTrue);
    expect(g.primary, isNotEmpty);
  });
}
