import 'dart:math' as math;
import '../../domain/entities/day.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/phase.dart';
import '../../domain/entities/routine.dart';
import '../../domain/entities/set_log.dart';
import 'date_utils.dart';

/// Lo que toca hacer hoy en un ejercicio, ya ajustado a la fase.
class Prescription {
  final int sets;
  final String reps;
  final String rir;
  /// Avisos que cambian la prescripción (fase, voleibol…).
  final List<String> notes;
  /// true si la fase ha recortado series.
  final bool reduced;

  const Prescription({
    required this.sets,
    required this.reps,
    required this.rir,
    this.notes = const [],
    this.reduced = false,
  });

  String get label => '$sets × $reps · RIR $rir';
}

/// Sugerencia de doble progresión a partir de la última sesión.
class ProgressionHint {
  /// Peso con el que rellenar las series (null = sin referencia).
  final double? weight;
  final String text;
  /// true si toca subir peso.
  final bool increase;

  const ProgressionHint({this.weight, required this.text, this.increase = false});
}

class ProgramCalc {
  ProgramCalc._();

  /// Semana del programa para [date]: 0 antes de empezar, 1…N durante, >N
  /// al terminar.
  static int weekFor(Routine r, DateTime date) {
    final start = r.startDate;
    if (start == null) return 1;
    final s = DateTime(start.year, start.month, start.day);
    final d = DateTime(date.year, date.month, date.day);
    final days = d.difference(s).inDays;
    if (days < 0) return 0;
    return days ~/ 7 + 1;
  }

  static int currentWeek(Routine r) => weekFor(r, AppDateUtils.today());

  static Phase? phaseFor(Routine r, int week) {
    for (final p in r.phases) {
      if (p.contains(week)) return p;
    }
    return null;
  }

  /// Lunes de la semana [week] del programa.
  static DateTime mondayOfWeek(Routine r, int week) {
    final start = r.startDate ?? AppDateUtils.startOfWeek(AppDateUtils.today());
    final s = AppDateUtils.startOfWeek(DateTime(start.year, start.month, start.day));
    return s.add(Duration(days: (week - 1) * 7));
  }

  /// ¿Es semana de evaluación? La semana 0 se hace dentro de la semana 1.
  static bool isEvalWeek(Routine r, int week) =>
      r.evalWeeks.contains(week) || (week == 1 && r.evalWeeks.contains(0));

  static Day? dayForWeekday(Routine r, int weekday) {
    for (final d in r.days) {
      if (d.weekday == weekday) return d;
    }
    return null;
  }

  // ── Prescripción ──────────────────────────────────────────────────────────

  static Prescription prescribe(
    Exercise ex,
    Day day,
    Phase? phase, {
    bool intenseVolleyballYesterday = false,
  }) {
    var sets = ex.targetSets;
    var rir = ex.rirDisplay;
    final notes = <String>[];
    var reduced = false;

    if (phase != null) {
      if (phase.legSetsCap != null && day.isLegDay && ex.isStrength &&
          sets > phase.legSetsCap!) {
        sets = phase.legSetsCap!;
        reduced = true;
        notes.add('${phase.name}: ${phase.legSetsCap} series en pierna');
      }
      if (phase.setFactor < 1 && !ex.isCardio && !ex.isMobility) {
        final s = math.max(1, (ex.targetSets * phase.setFactor).round());
        if (s < sets) {
          sets = s;
          reduced = true;
          notes.add('${phase.name}: series recortadas');
        }
      }
      if (phase.rirOverride.isNotEmpty && ex.isStrength) {
        rir = phase.rirOverride;
      }
    }

    if (intenseVolleyballYesterday && ex.isJump) {
      final s = math.max(1, (sets / 2).floor());
      if (s < sets) {
        sets = s;
        reduced = true;
      }
      notes.add('Ayer pachanga intensa: reduce o quita los saltos según las piernas');
    }

    return Prescription(
      sets: sets,
      reps: ex.repRangeDisplay,
      rir: rir,
      notes: notes,
      reduced: reduced,
    );
  }

  // ── Doble progresión ──────────────────────────────────────────────────────

  static ProgressionHint? progression(
    Exercise ex,
    List<SetLog> lastSets, {
    Phase? phase,
  }) {
    if (!ex.isStrength) return null;
    final done = lastSets.where((s) => s.completed && s.repsDone > 0).toList();
    if (done.isEmpty) {
      return ProgressionHint(
        text: 'Primera vez: elige un peso que te deje RIR ${ex.rirDisplay}',
      );
    }
    final top = done.map((s) => s.weightKg).reduce(math.max);
    final atTop = done.where((s) => s.weightKg == top).toList();
    final minReps = atTop.map((s) => s.repsDone).reduce(math.min);
    final w = _fmtKg(top);

    final noIncrease = phase != null &&
        (phase.setFactor < 1 || phase.name.toLowerCase().startsWith('consolid'));
    if (noIncrease) {
      return ProgressionHint(
        weight: top,
        text: '${phase.name}: mantén $w kg, sin apurar',
      );
    }

    if (top > 0 && ex.repRangeMax > 0 && minReps >= ex.repRangeMax) {
      final next = top + _increment(ex, top);
      return ProgressionHint(
        weight: next,
        increase: true,
        text: 'Tope de reps con $w kg → sube a ${_fmtKg(next)} kg '
            'y vuelve a ${ex.repRangeMin} reps',
      );
    }
    final target = math.min(ex.repRangeMax, minReps + 1);
    return ProgressionHint(
      weight: top,
      text: top > 0
          ? 'Repite $w kg y busca $target+ reps en todas las series'
          : 'Busca $target+ reps en todas las series',
    );
  }

  static double _increment(Exercise ex, double current) {
    final n = ex.name.toLowerCase();
    if (n.contains('mancuerna') || n.contains('goblet') || n.contains('búlgara') ||
        n.contains('martillo')) {
      return 2;
    }
    if (current >= 80 && (n.contains('prensa') || n.contains('hack') ||
        n.contains('hip thrust'))) {
      return 5;
    }
    return 2.5;
  }

  static String _fmtKg(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}
