import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/program_calc.dart';
import '../../domain/entities/day.dart';
import '../../domain/entities/phase.dart';
import '../../domain/entities/routine.dart';
import '../../domain/entities/tracking.dart';
import '../../domain/entities/workout_session.dart';
import 'providers.dart';

/// Programa activo (días, ejercicios y fases).
final programProvider = FutureProvider<Routine?>((ref) async {
  ref.watch(dataVersionProvider);
  return ref.watch(routineRepositoryProvider).getActiveRoutine();
});

enum DayStatus { done, today, missed, upcoming, rest }

class WeekDayStatus {
  final DateTime date;
  final Day? day;
  final DayStatus status;
  const WeekDayStatus(this.date, this.day, this.status);
}

class TodayState {
  final Routine program;
  final int week;
  final Phase? phase;
  final Day? today;
  final bool todayDone;
  final WorkoutSession? openSession;
  final Day? openSessionDay;
  final List<WeekDayStatus> weekStrip;
  final int doneThisWeek;
  final int plannedThisWeek;
  final int cardioMinutesThisWeek;
  /// Toca evaluar el salto (semana 0/4/8/12 sin test esa semana).
  final bool jumpEvalDue;
  final JumpTest? lastJump;
  final bool weighedToday;
  final double? weightAvg7d;
  final bool waistDue;
  final BodyMetric? waist;
  /// Primera cintura registrada (referencia del bloque).
  final double? waistStart;
  final bool monthlyMeasuresDue;
  /// Pachanga intensa ayer (condiciona los saltos de hoy).
  final bool intenseVolleyballYesterday;
  final DailyLog daily;

  const TodayState({
    required this.program,
    required this.week,
    required this.phase,
    required this.today,
    required this.todayDone,
    required this.openSession,
    required this.openSessionDay,
    required this.weekStrip,
    required this.doneThisWeek,
    required this.plannedThisWeek,
    required this.cardioMinutesThisWeek,
    required this.jumpEvalDue,
    required this.lastJump,
    required this.weighedToday,
    required this.weightAvg7d,
    required this.waistDue,
    this.waist,
    this.waistStart,
    required this.monthlyMeasuresDue,
    required this.intenseVolleyballYesterday,
    required this.daily,
  });

  bool get beforeStart => week == 0;
  bool get finished => week > program.totalWeeks;
}

final todayProvider = FutureProvider<TodayState?>((ref) async {
  ref.watch(dataVersionProvider);
  final program = await ref.watch(programProvider.future);
  if (program == null) return null;

  final stats = ref.read(statsRepositoryProvider);
  final tracking = ref.read(trackingRepositoryProvider);
  final workouts = ref.read(workoutRepositoryProvider);

  final today = AppDateUtils.today();
  final week = ProgramCalc.weekFor(program, today);
  final phase = ProgramCalc.phaseFor(program, week);
  final monday = AppDateUtils.startOfWeek(today);
  final sunday = monday.add(const Duration(days: 6));

  final trained = await stats.trainedDays(monday, sunday);
  final cardioDays = await stats.cardioDays(monday, sunday);
  final cardio = await tracking.getCardioInRange(monday, sunday);

  bool isDone(DateTime d, Day? day) {
    final iso = AppDateUtils.toIso(d);
    if (trained.contains(iso)) return true;
    return day != null && day.isFlexible && cardioDays.contains(iso);
  }

  final strip = <WeekDayStatus>[];
  var done = 0;
  var planned = 0;
  for (var i = 0; i < 7; i++) {
    final d = monday.add(Duration(days: i));
    final day = ProgramCalc.dayForWeekday(program, d.weekday);
    final isToday = AppDateUtils.isSameDay(d, today);
    DayStatus status;
    if (day == null) {
      status = DayStatus.rest;
    } else {
      planned++;
      if (isDone(d, day)) {
        status = DayStatus.done;
        done++;
      } else if (isToday) {
        status = DayStatus.today;
      } else if (d.isBefore(today)) {
        status = DayStatus.missed;
      } else {
        status = DayStatus.upcoming;
      }
    }
    strip.add(WeekDayStatus(d, day, status));
  }

  final todayDay = ProgramCalc.dayForWeekday(program, today.weekday);
  final open = await workouts.getOpenSession();
  Day? openDay;
  if (open != null) {
    openDay = program.days.where((d) => d.id == open.dayId).firstOrNull;
  }

  // Saltos
  final jumps = await tracking.getJumpTests();
  final lastJump = jumps.isEmpty ? null : jumps.last;
  final evalWeek = ProgramCalc.isEvalWeek(program, week);
  // Solo si el programa activo tiene saltos (el estético no los tiene)
  final hasJumps = program.days.any((d) => d.exercises.any((e) => e.isJump));
  bool jumpDue;
  if (!hasJumps) {
    jumpDue = false;
  } else if (jumps.isEmpty) {
    jumpDue = true; // evaluación inicial pendiente
  } else if (evalWeek) {
    final from = ProgramCalc.mondayOfWeek(program, week);
    jumpDue = !jumps.any((j) => !j.date.isBefore(from));
  } else {
    jumpDue = false;
  }

  // Peso y medidas
  final weights = await tracking.getMetrics(BodyMetricType.weight);
  final weighedToday =
      weights.isNotEmpty && AppDateUtils.isSameDay(weights.last.date, today);
  final last7 = weights
      .where((w) => today.difference(w.date).inDays < 7)
      .map((w) => w.value)
      .toList();
  final avg = last7.isEmpty ? null : last7.reduce((a, b) => a + b) / last7.length;
  final latest = await tracking.getLatestMetrics();
  final waist = latest[BodyMetricType.waist];
  final waistDue = waist == null || today.difference(waist.date).inDays >= 7;
  final waists = await tracking.getMetrics(BodyMetricType.waist);
  final chest = latest[BodyMetricType.chest];
  final monthlyDue = chest == null || today.difference(chest.date).inDays >= 28;

  // Voleibol de ayer
  final yesterday = today.subtract(const Duration(days: 1));
  final yCardio = await tracking.getCardioInRange(yesterday, yesterday);
  final intense = yCardio.any((c) => c.isIntenseVolleyball);

  final daily = await tracking.getDaily(today);

  return TodayState(
    program: program,
    week: week,
    phase: phase,
    today: todayDay,
    todayDone: todayDay != null && isDone(today, todayDay),
    openSession: open,
    openSessionDay: openDay,
    weekStrip: strip,
    doneThisWeek: done,
    plannedThisWeek: planned,
    cardioMinutesThisWeek: cardio.fold(0, (a, c) => a + c.durationMin),
    jumpEvalDue: jumpDue,
    lastJump: lastJump,
    weighedToday: weighedToday,
    weightAvg7d: avg,
    waistDue: waistDue,
    waist: waist,
    waistStart: waists.isEmpty ? null : waists.first.value,
    monthlyMeasuresDue: monthlyDue,
    intenseVolleyballYesterday: intense,
    daily: daily,
  );
});
