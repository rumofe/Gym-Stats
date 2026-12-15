import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/calculation_utils.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/program_calc.dart';
import '../../data/notifications/notification_service.dart';
import '../../data/repositories/stats_repository.dart';
import '../../data/repositories/tracking_repository.dart';
import '../../domain/entities/day.dart';
import '../../domain/entities/exercise.dart';
import '../../domain/entities/exercise_swap.dart';
import '../../domain/entities/phase.dart';
import '../../domain/entities/set_log.dart';
import '../../domain/entities/tracking.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/repositories/i_routine_repository.dart';
import '../../domain/repositories/i_workout_repository.dart';
import 'providers.dart';

// ── Estado ────────────────────────────────────────────────────────────────

/// Serie en edición. [logId] apunta a su fila en set_logs cuando está hecha.
class SetDraft {
  final double weightKg;
  final int reps;
  final int? rir;
  final int? pain;
  final String notes;
  final bool completed;
  final bool isPR;
  final int? logId;
  final int? restTaken;

  const SetDraft({
    this.weightKg = 0,
    this.reps = 0,
    this.rir,
    this.pain,
    this.notes = '',
    this.completed = false,
    this.isPR = false,
    this.logId,
    this.restTaken,
  });

  SetDraft copyWith({
    double? weightKg,
    int? reps,
    int? rir,
    bool clearRir = false,
    int? pain,
    bool clearPain = false,
    String? notes,
    bool? completed,
    bool? isPR,
    int? logId,
    bool clearLogId = false,
    int? restTaken,
  }) =>
      SetDraft(
        weightKg: weightKg ?? this.weightKg,
        reps: reps ?? this.reps,
        rir: clearRir ? null : (rir ?? this.rir),
        pain: clearPain ? null : (pain ?? this.pain),
        notes: notes ?? this.notes,
        completed: completed ?? this.completed,
        isPR: isPR ?? this.isPR,
        logId: clearLogId ? null : (logId ?? this.logId),
        restTaken: restTaken ?? this.restTaken,
      );
}

/// Datos del bloque de cardio dentro del entreno.
class CardioDraft {
  final String modality;
  final int minutes;
  final double? distanceKm;
  final int? avgHr;
  final int? rpe;
  final int? logId;

  const CardioDraft({
    required this.modality,
    required this.minutes,
    this.distanceKm,
    this.avgHr,
    this.rpe,
    this.logId,
  });

  bool get saved => logId != null;

  CardioDraft copyWith({
    String? modality,
    int? minutes,
    double? distanceKm,
    int? avgHr,
    int? rpe,
    int? logId,
  }) =>
      CardioDraft(
        modality: modality ?? this.modality,
        minutes: minutes ?? this.minutes,
        distanceKm: distanceKm ?? this.distanceKm,
        avgHr: avgHr ?? this.avgHr,
        rpe: rpe ?? this.rpe,
        logId: logId ?? this.logId,
      );
}

class ExerciseState {
  final Exercise exercise;
  final Prescription rx;
  final ProgressionHint? hint;
  final List<SetLog> lastSets;
  final List<SetDraft> sets;
  final bool skipped;
  final CardioDraft? cardio;
  final double bestE1rm;

  const ExerciseState({
    required this.exercise,
    required this.rx,
    this.hint,
    this.lastSets = const [],
    this.sets = const [],
    this.skipped = false,
    this.cardio,
    this.bestE1rm = 0,
  });

  bool get isDone {
    if (skipped) return true;
    if (exercise.isCardio) return cardio?.saved ?? false;
    return sets.isNotEmpty && sets.every((s) => s.completed);
  }

  int get completedSets => exercise.isCardio
      ? ((cardio?.saved ?? false) ? 1 : 0)
      : sets.where((s) => s.completed).length;

  int get totalSets => exercise.isCardio ? 1 : sets.length;

  bool get hasPR => sets.any((s) => s.isPR);

  ExerciseState copyWith({
    Exercise? exercise,
    List<SetDraft>? sets,
    bool? skipped,
    CardioDraft? cardio,
    double? bestE1rm,
  }) =>
      ExerciseState(
        exercise: exercise ?? this.exercise,
        rx: rx,
        hint: hint,
        lastSets: lastSets,
        sets: sets ?? this.sets,
        skipped: skipped ?? this.skipped,
        cardio: cardio ?? this.cardio,
        bestE1rm: bestE1rm ?? this.bestE1rm,
      );
}

class ActiveWorkoutState {
  final int sessionId;
  final Day day;
  final int week;
  final Phase? phase;
  final bool resumed;
  final bool intenseVolleyballYesterday;
  final List<ExerciseState> exercises;
  final int? expandedIndex;
  final DateTime startTime;
  final DateTime? lastSetAt;
  final DateTime? restEndsAt;
  final int restTotal;
  final String? restNextLabel;
  final bool isFinished;

  const ActiveWorkoutState({
    required this.sessionId,
    required this.day,
    required this.week,
    required this.phase,
    required this.resumed,
    required this.intenseVolleyballYesterday,
    required this.exercises,
    required this.expandedIndex,
    required this.startTime,
    this.lastSetAt,
    this.restEndsAt,
    this.restTotal = 90,
    this.restNextLabel,
    this.isFinished = false,
  });

  Iterable<ExerciseState> get _counted =>
      exercises.where((e) => !e.skipped && !e.exercise.isOptional);

  int get completedSets => _counted.fold(0, (a, e) => a + e.completedSets);
  int get totalSets => _counted.fold(0, (a, e) => a + e.totalSets);
  double get progress => totalSets == 0 ? 0 : completedSets / totalSets;
  bool get allDone => _counted.every((e) => e.isDone);

  int get restRemaining {
    if (restEndsAt == null) return 0;
    return math.max(0, restEndsAt!.difference(DateTime.now()).inSeconds);
  }

  bool get restActive => restEndsAt != null && restRemaining > 0;

  double get volumeKg => exercises.fold(
      0,
      (a, e) => a +
          e.sets
              .where((s) => s.completed)
              .fold(0.0, (b, s) => b + s.weightKg * s.reps));

  List<String> get prExercises =>
      exercises.where((e) => e.hasPR).map((e) => e.exercise.name).toList();

  ActiveWorkoutState copyWith({
    Day? day,
    List<ExerciseState>? exercises,
    int? expandedIndex,
    bool clearExpanded = false,
    DateTime? lastSetAt,
    DateTime? restEndsAt,
    bool clearRest = false,
    int? restTotal,
    String? restNextLabel,
    bool? isFinished,
  }) =>
      ActiveWorkoutState(
        sessionId: sessionId,
        day: day ?? this.day,
        week: week,
        phase: phase,
        resumed: resumed,
        intenseVolleyballYesterday: intenseVolleyballYesterday,
        exercises: exercises ?? this.exercises,
        expandedIndex:
            clearExpanded ? null : (expandedIndex ?? this.expandedIndex),
        startTime: startTime,
        lastSetAt: lastSetAt ?? this.lastSetAt,
        restEndsAt: clearRest ? null : (restEndsAt ?? this.restEndsAt),
        restTotal: restTotal ?? this.restTotal,
        restNextLabel: clearRest ? null : (restNextLabel ?? this.restNextLabel),
        isFinished: isFinished ?? this.isFinished,
      );
}

class WorkoutSummary {
  final Duration duration;
  final int sets;
  final double volumeKg;
  final List<String> prs;
  const WorkoutSummary(this.duration, this.sets, this.volumeKg, this.prs);
}

// ── Notifier ──────────────────────────────────────────────────────────────

class ActiveWorkoutNotifier
    extends StateNotifier<AsyncValue<ActiveWorkoutState>> {
  final Ref _ref;
  final IWorkoutRepository _workoutRepo;
  final IRoutineRepository _routineRepo;
  final TrackingRepository _tracking;
  final StatsRepository _stats;

  Timer? _ticker;
  bool _restNotified = false;

  ActiveWorkoutNotifier(this._ref, this._workoutRepo, this._routineRepo,
      this._tracking, this._stats)
      : super(const AsyncValue.loading());

  ActiveWorkoutState? get _s => state.value;
  void _set(ActiveWorkoutState s) => state = AsyncValue.data(s);

  // ── Inicialización (nuevo o reanudar) ──────────────────────────────────

  Future<void> init(int dayId) async {
    state = const AsyncValue.loading();
    try {
      final program = await _routineRepo.getActiveRoutine();
      final day = await _routineRepo.getDayWithExercises(dayId);
      if (day == null) throw Exception('Día no encontrado');

      final today = AppDateUtils.today();
      final week = program == null ? 1 : ProgramCalc.weekFor(program, today);
      final phase = program == null ? null : ProgramCalc.phaseFor(program, week);
      final yesterday = today.subtract(const Duration(days: 1));
      final intense = (await _tracking.getCardioInRange(yesterday, yesterday))
          .any((c) => c.isIntenseVolleyball);

      // ¿Hay una sesión a medias de este día? → reanudar
      final open = await _workoutRepo.getOpenSession(dayId: dayId);
      final int sessionId;
      final DateTime startTime;
      List<SetLog> existing = const [];
      List<CardioLog> existingCardio = const [];
      if (open != null) {
        sessionId = open.id!;
        startTime = open.date;
        existing = await _workoutRepo.getLogsForSession(sessionId);
        existingCardio = (await _tracking.getCardioInRange(today, today))
            .where((c) => c.sessionId == sessionId)
            .toList();
      } else {
        startTime = DateTime.now();
        sessionId = await _workoutRepo.insertSession(WorkoutSession(
          dayId: dayId,
          date: startTime,
          programWeek: week,
        ));
      }

      final exercises = <ExerciseState>[];
      for (final ex in day.exercises) {
        if (ex.id == null) continue;
        final rx = ProgramCalc.prescribe(ex, day, phase,
            intenseVolleyballYesterday: intense);
        final last = ex.isStrength || ex.isJump
            ? await _workoutRepo.getLastSessionSets(ex.name,
                excludeSessionId: sessionId)
            : <SetLog>[];
        final hint = ProgramCalc.progression(ex, last, phase: phase);
        double best = 0;
        if (ex.isStrength) {
          final hist = await _stats.e1rmHistory(ex.name);
          for (final p in hist) {
            best = math.max(best, p.e1rm);
          }
        }

        final logged = existing.where((l) => l.exerciseId == ex.id).toList();
        final count = math.max(rx.sets,
            logged.isEmpty ? 0 : logged.map((l) => l.setNumber).reduce(math.max));
        final sets = List.generate(count, (i) {
          final log = logged.where((l) => l.setNumber == i + 1).firstOrNull;
          if (log != null && log.completed) {
            return SetDraft(
              weightKg: log.weightKg,
              reps: log.repsDone,
              rir: log.rir,
              pain: log.pain,
              notes: log.notes,
              completed: true,
              logId: log.id,
              restTaken: log.restTaken,
            );
          }
          final prev = i < last.length ? last[i] : (last.isNotEmpty ? last.last : null);
          return SetDraft(
            weightKg: ex.isStrength ? (hint?.weight ?? prev?.weightKg ?? 0) : 0,
            reps: prev?.repsDone ?? (ex.repRangeMin > 0 ? ex.repRangeMin : 0),
          );
        });

        CardioDraft? cardio;
        if (ex.isCardio) {
          final saved = existingCardio.firstOrNull;
          cardio = saved != null
              ? CardioDraft(
                  modality: saved.modality,
                  minutes: saved.durationMin,
                  distanceKm: saved.distanceKm,
                  avgHr: saved.avgHr,
                  rpe: saved.rpe,
                  logId: saved.id,
                )
              : CardioDraft(
                  modality: _guessModality(ex.name),
                  minutes: ex.repRangeMax > 0 ? ex.repRangeMax : 20,
                );
        }

        exercises.add(ExerciseState(
          exercise: ex,
          rx: rx,
          hint: hint,
          lastSets: last,
          sets: sets,
          cardio: cardio,
          bestE1rm: best,
        ));
      }

      final firstPending = exercises.indexWhere((e) => !e.isDone);
      final lastDone = existing
          .where((l) => l.completed && l.loggedAt != null)
          .map((l) => l.loggedAt!)
          .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

      _set(ActiveWorkoutState(
        sessionId: sessionId,
        day: day,
        week: week,
        phase: phase,
        resumed: open != null,
        intenseVolleyballYesterday: intense,
        exercises: exercises,
        expandedIndex: firstPending == -1 ? null : firstPending,
        startTime: startTime,
        lastSetAt: lastDone,
      ));
      _startTicker();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  static String _guessModality(String name) {
    final n = name.toLowerCase();
    if (n.contains('cinta')) return CardioModality.treadmill;
    if (n.contains('bici')) return CardioModality.bike;
    return CardioModality.bike;
  }

  // ── Edición ────────────────────────────────────────────────────────────

  void expand(int? index) {
    final s = _s;
    if (s == null) return;
    _set(s.copyWith(expandedIndex: index, clearExpanded: index == null));
  }

  Future<void> updateSet(int exIdx, int setIdx,
      {double? weight,
      int? reps,
      int? rir,
      bool clearRir = false,
      int? pain,
      bool clearPain = false,
      String? notes}) async {
    final s = _s;
    if (s == null) return;
    final es = s.exercises[exIdx];
    final sets = [...es.sets];
    final updated = sets[setIdx].copyWith(
      weightKg: weight,
      reps: reps,
      rir: rir,
      clearRir: clearRir,
      pain: pain,
      clearPain: clearPain,
      notes: notes,
    );
    sets[setIdx] = updated;
    _set(_replace(s, exIdx, es.copyWith(sets: sets)));
    // Si la serie ya estaba guardada, persistir el cambio
    if (updated.completed && updated.logId != null) {
      await _workoutRepo.updateSetLog(_toLog(s, es.exercise, setIdx, updated));
    }
  }

  Future<void> toggleSet(int exIdx, int setIdx) async {
    final s = _s;
    if (s == null) return;
    final es = s.exercises[exIdx];
    final draft = es.sets[setIdx];
    final sets = [...es.sets];

    if (draft.completed) {
      // Desmarcar: borrar la fila, no duplicarla
      if (draft.logId != null) await _workoutRepo.deleteSetLog(draft.logId!);
      sets[setIdx] = draft.copyWith(completed: false, isPR: false, clearLogId: true);
      _set(_replace(s, exIdx, es.copyWith(sets: sets)).copyWith(clearRest: true));
      return;
    }

    final now = DateTime.now();
    final rest = s.lastSetAt == null ? null : now.difference(s.lastSetAt!).inSeconds;

    var isPR = false;
    var best = es.bestE1rm;
    if (es.exercise.isStrength && draft.weightKg > 0 && draft.reps > 0) {
      final e = CalculationUtils.estimate1RM(draft.weightKg, draft.reps);
      // Solo cuenta como PR si ya había histórico con el que comparar
      isPR = es.bestE1rm > 0 && e > es.bestE1rm + 0.01;
      best = math.max(best, e);
    }
    HapticFeedback.mediumImpact();
    if (isPR) HapticFeedback.heavyImpact();

    var done = draft.copyWith(completed: true, isPR: isPR, restTaken: rest);
    final id = await _workoutRepo.insertSetLog(
        _toLog(s, es.exercise, setIdx, done, loggedAt: now));
    done = done.copyWith(logId: id);
    sets[setIdx] = done;

    // Arrastrar peso/reps a la siguiente serie pendiente
    if (setIdx + 1 < sets.length && !sets[setIdx + 1].completed) {
      sets[setIdx + 1] = sets[setIdx + 1].copyWith(
        weightKg: done.weightKg,
        reps: sets[setIdx + 1].reps == 0 ? done.reps : null,
      );
    }

    var next = _replace(s, exIdx, es.copyWith(sets: sets, bestE1rm: best))
        .copyWith(lastSetAt: now);

    // Descanso y siguiente ejercicio
    final exerciseDone = sets.every((x) => x.completed);
    String nextLabel = es.exercise.name;
    if (exerciseDone) {
      final nextIdx = _nextPending(next, exIdx);
      next = nextIdx == null
          ? next.copyWith(clearExpanded: true)
          : next.copyWith(expandedIndex: nextIdx);
      nextLabel = nextIdx == null ? 'Fin' : next.exercises[nextIdx].exercise.name;
    }
    final restSecs = es.exercise.restSeconds;
    if (restSecs > 0 && !(exerciseDone && _nextPending(next, exIdx) == null)) {
      _restNotified = false;
      next = next.copyWith(
        restEndsAt: now.add(Duration(seconds: restSecs)),
        restTotal: restSecs,
        restNextLabel: nextLabel,
      );
      NotificationService.instance
          .scheduleRestEnd(next.restEndsAt!, nextLabel);
    }
    _set(next);
  }

  void addSet(int exIdx) {
    final s = _s;
    if (s == null) return;
    final es = s.exercises[exIdx];
    final last = es.sets.isNotEmpty ? es.sets.last : const SetDraft();
    _set(_replace(s, exIdx, es.copyWith(sets: [
      ...es.sets,
      SetDraft(weightKg: last.weightKg, reps: last.reps),
    ])));
  }

  void removeSet(int exIdx) {
    final s = _s;
    if (s == null) return;
    final es = s.exercises[exIdx];
    if (es.sets.isEmpty || es.sets.last.completed) return;
    _set(_replace(s, exIdx,
        es.copyWith(sets: es.sets.sublist(0, es.sets.length - 1))));
  }

  void toggleSkip(int exIdx) {
    final s = _s;
    if (s == null) return;
    final es = s.exercises[exIdx];
    var next = _replace(s, exIdx, es.copyWith(skipped: !es.skipped));
    if (!es.skipped) {
      final n = _nextPending(next, exIdx);
      next = n == null ? next.copyWith(clearExpanded: true) : next.copyWith(expandedIndex: n);
    }
    _set(next);
  }

  Future<void> saveCardio(int exIdx, CardioDraft draft) async {
    final s = _s;
    if (s == null) return;
    final es = s.exercises[exIdx];
    final log = CardioLog(
      id: draft.logId,
      date: DateTime.now(),
      modality: draft.modality,
      durationMin: draft.minutes,
      distanceKm: draft.distanceKm,
      avgHr: draft.avgHr,
      rpe: draft.rpe,
      sessionId: s.sessionId,
    );
    if (draft.logId != null) await _tracking.deleteCardio(draft.logId!);
    final id = await _tracking.insertCardio(log);
    var next = _replace(s, exIdx, es.copyWith(cardio: draft.copyWith(logId: id)));
    final n = _nextPending(next, exIdx);
    next = n == null ? next.copyWith(clearExpanded: true) : next.copyWith(expandedIndex: n);
    _set(next);
  }

  // ── Swap ───────────────────────────────────────────────────────────────

  Future<void> swapExercise({
    required int exIdx,
    required int substituteLibraryId,
    required String substituteName,
    required String substituteMuscle,
    required bool permanent,
    required String reason,
  }) async {
    final s = _s;
    if (s == null) return;
    final es = s.exercises[exIdx];
    final newEx = es.exercise.copyWith(
      name: substituteName,
      muscleGroup: substituteMuscle,
      libraryId: substituteLibraryId,
      isKeyLift: false,
    );
    if (permanent) await _routineRepo.updateExercise(newEx);
    await _workoutRepo.insertExerciseSwap(ExerciseSwap(
      originalExerciseId: es.exercise.id!,
      substituteExerciseId: substituteLibraryId,
      sessionId: s.sessionId,
      date: DateTime.now(),
      reason: reason,
      isPermanent: permanent,
    ));
    final last = await _workoutRepo.getLastSessionSets(substituteName,
        excludeSessionId: s.sessionId);
    final hint = ProgramCalc.progression(newEx, last, phase: s.phase);
    final sets = es.sets
        .map((d) => d.completed
            ? d
            : d.copyWith(weightKg: hint?.weight ?? (last.isNotEmpty ? last.first.weightKg : 0)))
        .toList();
    final replaced = ExerciseState(
      exercise: newEx,
      rx: es.rx,
      hint: hint,
      lastSets: last,
      sets: sets,
      cardio: es.cardio,
    );
    _set(_replace(s, exIdx, replaced));
  }

  // ── Orden (máquina ocupada) ────────────────────────────────────────────

  /// Mueve un ejercicio dentro de la sesión de hoy. [newIndex] es la
  /// posición antes de quitarlo (como en ReorderableListView).
  void reorder(int oldIndex, int newIndex) {
    final s = _s;
    if (s == null) return;
    if (newIndex > oldIndex) newIndex--;
    if (newIndex == oldIndex) return;
    final expandedId =
        s.expandedIndex == null ? null : s.exercises[s.expandedIndex!].exercise.id;
    final list = [...s.exercises];
    list.insert(newIndex, list.removeAt(oldIndex));
    final exp = expandedId == null
        ? -1
        : list.indexWhere((e) => e.exercise.id == expandedId);
    _set(s.copyWith(
        exercises: list,
        expandedIndex: exp < 0 ? null : exp,
        clearExpanded: exp < 0));
  }

  /// Guarda el orden actual como orden de la rutina para este día.
  Future<void> saveOrderToRoutine() async {
    final s = _s;
    if (s == null) return;
    await _routineRepo.reorderExercises([
      for (var i = 0; i < s.exercises.length; i++)
        (id: s.exercises[i].exercise.id!, order: i + 1),
    ]);
    _ref.dataChanged();
  }

  // ── Descanso ───────────────────────────────────────────────────────────

  void skipRest() {
    final s = _s;
    if (s == null) return;
    NotificationService.instance.cancelRestEnd();
    _set(s.copyWith(clearRest: true));
  }

  void adjustRest(int deltaSeconds) {
    final s = _s;
    if (s == null || s.restEndsAt == null) return;
    final ends = s.restEndsAt!.add(Duration(seconds: deltaSeconds));
    if (!ends.isAfter(DateTime.now())) {
      NotificationService.instance.cancelRestEnd();
      _set(s.copyWith(clearRest: true));
      return;
    }
    NotificationService.instance.scheduleRestEnd(ends, s.restNextLabel ?? '');
    _set(s.copyWith(
        restEndsAt: ends, restTotal: math.max(s.restTotal + deltaSeconds, 1)));
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = _s;
      if (s == null || s.restEndsAt == null) return;
      if (s.restRemaining <= 0) {
        if (!_restNotified) {
          _restNotified = true;
          // La campana la da la notificación programada al empezar el descanso
          HapticFeedback.heavyImpact();
        }
        _set(s.copyWith(clearRest: true));
      } else {
        _set(s.copyWith()); // repinta la cuenta atrás
      }
    });
  }

  // ── Terminar ───────────────────────────────────────────────────────────

  Future<WorkoutSummary?> finish(
      {int? feeling, int? fatigue, String notes = ''}) async {
    final s = _s;
    if (s == null) return null;
    _ticker?.cancel();
    NotificationService.instance.cancelRestEnd();
    final duration = DateTime.now().difference(s.startTime);
    await _workoutRepo.updateSession(WorkoutSession(
      id: s.sessionId,
      dayId: s.day.id!,
      date: s.startTime,
      durationSeconds: duration.inSeconds,
      notes: notes,
      feeling: feeling,
      fatigue: fatigue,
      completed: true,
      programWeek: s.week,
    ));
    _set(s.copyWith(isFinished: true, clearRest: true));
    _ref.dataChanged();
    return WorkoutSummary(duration, s.completedSets, s.volumeKg, s.prExercises);
  }

  Future<void> abandon() async {
    final s = _s;
    if (s == null) return;
    _ticker?.cancel();
    NotificationService.instance.cancelRestEnd();
    await _tracking.deleteCardioForSession(s.sessionId);
    await _workoutRepo.deleteSession(s.sessionId);
    _set(s.copyWith(isFinished: true, clearRest: true));
    _ref.dataChanged();
  }

  // ── Helpers ────────────────────────────────────────────────────────────

  ActiveWorkoutState _replace(
      ActiveWorkoutState s, int idx, ExerciseState es) {
    final list = [...s.exercises];
    list[idx] = es;
    return s.copyWith(exercises: list);
  }

  int? _nextPending(ActiveWorkoutState s, int from) {
    for (var i = 1; i <= s.exercises.length; i++) {
      final j = (from + i) % s.exercises.length;
      if (!s.exercises[j].isDone && !s.exercises[j].exercise.isOptional) return j;
    }
    return null;
  }

  SetLog _toLog(ActiveWorkoutState s, Exercise ex, int idx, SetDraft d,
          {DateTime? loggedAt}) =>
      SetLog(
        id: d.logId,
        sessionId: s.sessionId,
        exerciseId: ex.id!,
        exerciseName: ex.name,
        setNumber: idx + 1,
        weightKg: d.weightKg,
        repsDone: d.reps,
        rir: d.rir,
        pain: d.pain,
        notes: d.notes,
        completed: true,
        restTaken: d.restTaken,
        loggedAt: loggedAt ?? DateTime.now(),
      );

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

// ── Provider ──────────────────────────────────────────────────────────────

final activeWorkoutProvider = StateNotifierProvider.autoDispose<
    ActiveWorkoutNotifier, AsyncValue<ActiveWorkoutState>>(
  (ref) => ActiveWorkoutNotifier(
    ref,
    ref.watch(workoutRepositoryProvider),
    ref.watch(routineRepositoryProvider),
    ref.watch(trackingRepositoryProvider),
    ref.watch(statsRepositoryProvider),
  ),
);
