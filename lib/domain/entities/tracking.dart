import '../../core/constants/db_constants.dart';
import '../../core/utils/date_utils.dart';

// ════════════════════════════════════════════════════════════════════════════
// Saltos
// ════════════════════════════════════════════════════════════════════════════

/// Tipos de salto que se miden por separado (nunca un único campo «salto»).
enum JumpType {
  cmj('Salto vertical parado', 'CMJ'),
  attack('Salto de ataque', 'Ataque'),
  block('Salto de bloqueo', 'Bloqueo');

  final String label;
  final String short;
  const JumpType(this.label, this.short);
}

/// Una evaluación de salto: alcance de pie + mejor alcance de cada salto.
/// Altura = alcance saltando − alcance de pie.
class JumpTest {
  final int? id;
  final DateTime date;
  final int? programWeek;
  final double standingReach;
  final double? cmjReach;
  final double? attackReach;
  final double? blockReach;
  /// Intentos crudos: "cmj:270,268,271|attack:290,288|block:278".
  final String attempts;
  final int? rpe;
  final int? fatigue;
  final String method;
  final String notes;

  const JumpTest({
    this.id,
    required this.date,
    this.programWeek,
    required this.standingReach,
    this.cmjReach,
    this.attackReach,
    this.blockReach,
    this.attempts = '',
    this.rpe,
    this.fatigue,
    this.method = 'pared',
    this.notes = '',
  });

  double? reach(JumpType t) => switch (t) {
        JumpType.cmj => cmjReach,
        JumpType.attack => attackReach,
        JumpType.block => blockReach,
      };

  double? height(JumpType t) {
    final r = reach(t);
    return r == null ? null : r - standingReach;
  }

  /// Intentos por tipo, parseados de [attempts].
  Map<JumpType, List<double>> get attemptsByType {
    final out = <JumpType, List<double>>{};
    for (final chunk in attempts.split('|')) {
      final parts = chunk.split(':');
      if (parts.length != 2) continue;
      final type = JumpType.values.where((t) => t.name == parts[0]);
      if (type.isEmpty) continue;
      out[type.first] = parts[1]
          .split(',')
          .map((v) => double.tryParse(v))
          .whereType<double>()
          .toList();
    }
    return out;
  }

  static String encodeAttempts(Map<JumpType, List<double>> a) => a.entries
      .where((e) => e.value.isNotEmpty)
      .map((e) => '${e.key.name}:${e.value.map(_fmt).join(',')}')
      .join('|');

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  factory JumpTest.fromMap(Map<String, dynamic> m) => JumpTest(
        id: m[DbConstants.colId] as int?,
        date: DateTime.parse(m[DbConstants.colJtDate] as String),
        programWeek: m[DbConstants.colJtWeek] as int?,
        standingReach: (m[DbConstants.colJtStanding] as num).toDouble(),
        cmjReach: (m[DbConstants.colJtCmj] as num?)?.toDouble(),
        attackReach: (m[DbConstants.colJtAttack] as num?)?.toDouble(),
        blockReach: (m[DbConstants.colJtBlock] as num?)?.toDouble(),
        attempts: (m[DbConstants.colJtAttempts] as String?) ?? '',
        rpe: m[DbConstants.colJtRpe] as int?,
        fatigue: m[DbConstants.colJtFatigue] as int?,
        method: (m[DbConstants.colJtMethod] as String?) ?? 'pared',
        notes: (m[DbConstants.colJtNotes] as String?) ?? '',
      );

  Map<String, dynamic> toMap() => {
        if (id != null) DbConstants.colId: id,
        DbConstants.colJtDate: AppDateUtils.toIso(date),
        DbConstants.colJtWeek: programWeek,
        DbConstants.colJtStanding: standingReach,
        DbConstants.colJtCmj: cmjReach,
        DbConstants.colJtAttack: attackReach,
        DbConstants.colJtBlock: blockReach,
        DbConstants.colJtAttempts: attempts,
        DbConstants.colJtRpe: rpe,
        DbConstants.colJtFatigue: fatigue,
        DbConstants.colJtMethod: method,
        DbConstants.colJtNotes: notes,
      };
}

// ════════════════════════════════════════════════════════════════════════════
// Cuerpo
// ════════════════════════════════════════════════════════════════════════════

enum BodyMetricType {
  weight('Peso', 'kg', 1),
  waist('Cintura', 'cm', 7),
  chest('Pecho', 'cm', 28),
  shoulders('Hombros', 'cm', 28),
  arm('Brazo relajado', 'cm', 28),
  thigh('Muslo', 'cm', 28),
  /// Estimación de la báscula de bioimpedancia: solo para ver la tendencia.
  bodyFat('Grasa (báscula)', '%', 7);

  final String label;
  final String unit;
  /// Cada cuántos días toca medirlo.
  final int everyDays;
  const BodyMetricType(this.label, this.unit, this.everyDays);

  static BodyMetricType? byName(String n) =>
      BodyMetricType.values.where((t) => t.name == n).firstOrNull;
}

class BodyMetric {
  final int? id;
  final DateTime date;
  final BodyMetricType type;
  final double value;

  const BodyMetric({
    this.id,
    required this.date,
    required this.type,
    required this.value,
  });

  factory BodyMetric.fromMap(Map<String, dynamic> m) => BodyMetric(
        id: m[DbConstants.colId] as int?,
        date: AppDateUtils.fromIso(m[DbConstants.colBmDate] as String),
        type: BodyMetricType.byName(m[DbConstants.colBmType] as String) ??
            BodyMetricType.weight,
        value: (m[DbConstants.colBmValue] as num).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        if (id != null) DbConstants.colId: id,
        DbConstants.colBmDate: AppDateUtils.toIso(date),
        DbConstants.colBmType: type.name,
        DbConstants.colBmValue: value,
      };
}

class BodyPhoto {
  final int? id;
  final DateTime date;
  /// frente | lado | espalda
  final String pose;
  final String path;

  const BodyPhoto({
    this.id,
    required this.date,
    required this.pose,
    required this.path,
  });

  static const poses = ['frente', 'lado', 'espalda'];

  factory BodyPhoto.fromMap(Map<String, dynamic> m) => BodyPhoto(
        id: m[DbConstants.colId] as int?,
        date: AppDateUtils.fromIso(m[DbConstants.colBpDate] as String),
        pose: m[DbConstants.colBpPose] as String,
        path: m[DbConstants.colBpPath] as String,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) DbConstants.colId: id,
        DbConstants.colBpDate: AppDateUtils.toIso(date),
        DbConstants.colBpPose: pose,
        DbConstants.colBpPath: path,
      };
}

// ════════════════════════════════════════════════════════════════════════════
// Cardio y voleibol
// ════════════════════════════════════════════════════════════════════════════

class CardioModality {
  CardioModality._();
  static const bike = 'Bicicleta';
  static const treadmill = 'Cinta inclinada';
  static const run = 'Carrera';
  static const elliptical = 'Elíptica';
  static const volleyball = 'Voleibol';
  static const other = 'Otro';
  static const all = [treadmill, bike, elliptical, run, volleyball, other];
}

class CardioLog {
  final int? id;
  final DateTime date;
  final String modality;
  final int durationMin;
  final double? distanceKm;
  final int? avgHr;
  /// Intensidad percibida 1-10.
  final int? rpe;
  final String notes;
  final int? sessionId;

  const CardioLog({
    this.id,
    required this.date,
    required this.modality,
    required this.durationMin,
    this.distanceKm,
    this.avgHr,
    this.rpe,
    this.notes = '',
    this.sessionId,
  });

  bool get isVolleyball => modality == CardioModality.volleyball;
  /// Pachanga intensa: condiciona los saltos del día siguiente.
  bool get isIntenseVolleyball => isVolleyball && (rpe ?? 0) >= 7;

  factory CardioLog.fromMap(Map<String, dynamic> m) => CardioLog(
        id: m[DbConstants.colId] as int?,
        date: DateTime.parse(m[DbConstants.colClDate] as String),
        modality: m[DbConstants.colClModality] as String,
        durationMin: m[DbConstants.colClDuration] as int,
        distanceKm: (m[DbConstants.colClDistance] as num?)?.toDouble(),
        avgHr: m[DbConstants.colClAvgHr] as int?,
        rpe: m[DbConstants.colClRpe] as int?,
        notes: (m[DbConstants.colClNotes] as String?) ?? '',
        sessionId: m[DbConstants.colClSessionId] as int?,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) DbConstants.colId: id,
        DbConstants.colClDate: date.toIso8601String(),
        DbConstants.colClModality: modality,
        DbConstants.colClDuration: durationMin,
        DbConstants.colClDistance: distanceKm,
        DbConstants.colClAvgHr: avgHr,
        DbConstants.colClRpe: rpe,
        DbConstants.colClNotes: notes,
        DbConstants.colClSessionId: sessionId,
      };
}

// ════════════════════════════════════════════════════════════════════════════
// Hábitos diarios
// ════════════════════════════════════════════════════════════════════════════

class DailyLog {
  final DateTime date;
  final double? sleepHours;
  final bool proteinOk;
  final bool creatineOk;
  final bool stretchDone;

  const DailyLog({
    required this.date,
    this.sleepHours,
    this.proteinOk = false,
    this.creatineOk = false,
    this.stretchDone = false,
  });

  DailyLog copyWith(
          {double? sleepHours, bool? proteinOk, bool? creatineOk, bool? stretchDone}) =>
      DailyLog(
        date: date,
        sleepHours: sleepHours ?? this.sleepHours,
        proteinOk: proteinOk ?? this.proteinOk,
        creatineOk: creatineOk ?? this.creatineOk,
        stretchDone: stretchDone ?? this.stretchDone,
      );

  factory DailyLog.fromMap(Map<String, dynamic> m) => DailyLog(
        date: AppDateUtils.fromIso(m[DbConstants.colDlDate] as String),
        sleepHours: (m[DbConstants.colDlSleep] as num?)?.toDouble(),
        proteinOk: ((m[DbConstants.colDlProtein] as int?) ?? 0) == 1,
        creatineOk: ((m[DbConstants.colDlCreatine] as int?) ?? 0) == 1,
        stretchDone: ((m[DbConstants.colDlStretch] as int?) ?? 0) == 1,
      );

  Map<String, dynamic> toMap() => {
        DbConstants.colDlDate: AppDateUtils.toIso(date),
        DbConstants.colDlSleep: sleepHours,
        DbConstants.colDlProtein: proteinOk ? 1 : 0,
        DbConstants.colDlCreatine: creatineOk ? 1 : 0,
        DbConstants.colDlStretch: stretchDone ? 1 : 0,
      };
}
