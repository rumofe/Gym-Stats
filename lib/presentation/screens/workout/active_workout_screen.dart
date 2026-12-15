import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../providers/active_workout_provider.dart';
import '../../widgets/common/ui.dart';
import '../../widgets/workout/exercise_card.dart';
import '../../widgets/workout/exercise_swap_sheet.dart';
import '../../widgets/workout/rest_timer_widget.dart';
import '../../widgets/workout/set_row.dart';
import '../progress/exercise_history_screen.dart';

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  final int dayId;
  final String dayName;

  const ActiveWorkoutScreen({
    super.key,
    required this.dayId,
    required this.dayName,
  });

  @override
  ConsumerState<ActiveWorkoutScreen> createState() =>
      _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  bool _closing = false;

  ActiveWorkoutNotifier get _n => ref.read(activeWorkoutProvider.notifier);

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _n.init(widget.dayId));
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  // ── Acciones ──────────────────────────────────────────────────────────────

  Future<void> _onExit() async {
    final s = ref.read(activeWorkoutProvider).value;
    if (s == null) {
      Navigator.of(context).pop();
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.darkCard,
        title: const Text('¿Salir del entreno?'),
        content: const Text(
          'Lo que llevas ya está guardado. Puedes salir y retomarlo luego '
          'desde Hoy, terminarlo ahora o descartarlo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'discard'),
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Descartar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'pause'),
            child: const Text('Salir y seguir luego'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(context, 'finish'),
            child: const Text('Terminar'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'pause':
        _closing = true;
        Navigator.of(context).pop(true);
      case 'discard':
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: AppTheme.darkCard,
            title: const Text('¿Descartar el entreno?'),
            content: const Text(
              'Se borran todas las series de esta sesión. No se puede deshacer.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                  minimumSize: const Size(0, 40),
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Descartar'),
              ),
            ],
          ),
        );
        if (ok == true) await _n.abandon();
      case 'finish':
        await _onFinish();
    }
  }

  Future<void> _onFinish() async {
    final result = await showSheet<_FinishResult>(
      context,
      const _FinishSheet(),
    );
    if (result == null || !mounted) return;
    _closing = true; // el resumen se enseña antes de salir
    final summary = await _n.finish(
      feeling: result.feeling,
      fatigue: result.fatigue,
      notes: result.notes,
    );
    if (!mounted) return;
    if (summary != null) {
      await showDialog<void>(
        context: context,
        builder: (_) => _SummaryDialog(summary: summary),
      );
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  void _setDetails(ActiveWorkoutState s, int exIdx, int setIdx) {
    final es = s.exercises[exIdx];
    showSheet(
      context,
      SetDetailsSheet(
        title: '${es.exercise.name} · serie ${setIdx + 1}',
        draft: es.sets[setIdx],
        onSave: ({rir, clearRir = false, pain, clearPain = false, notes}) =>
            _n.updateSet(
              exIdx,
              setIdx,
              rir: rir,
              clearRir: clearRir,
              pain: pain,
              clearPain: clearPain,
              notes: notes,
            ),
      ),
    );
  }

  bool _orderHintShown = false;

  void _reorder(ActiveWorkoutState s, int from, int to) {
    HapticFeedback.mediumImpact();
    _n.reorder(from, to);
    if (_orderHintShown) return;
    _orderHintShown = true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Orden cambiado solo para hoy'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: 'Guardar en la rutina',
          onPressed: () => _n.saveOrderToRoutine(),
        ),
      ),
    );
  }

  void _swap(ActiveWorkoutState s, int exIdx) {
    showSheet(
      context,
      ExerciseSwapSheet(
        originalExercise: s.exercises[exIdx].exercise,
        onConfirm:
            ({
              required substituteLibraryId,
              required substituteName,
              required substituteMuscle,
              required permanent,
              required reason,
            }) => _n.swapExercise(
              exIdx: exIdx,
              substituteLibraryId: substituteLibraryId,
              substituteName: substituteName,
              substituteMuscle: substituteMuscle,
              permanent: permanent,
              reason: reason,
            ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(activeWorkoutProvider);

    ref.listen<AsyncValue<ActiveWorkoutState>>(activeWorkoutProvider, (
      _,
      next,
    ) {
      if (next.value?.isFinished == true && !_closing) {
        _closing = true;
        Navigator.of(context).pop(true);
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onExit();
      },
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        body: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppTheme.errorColor,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Error al cargar: $e',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Volver'),
                  ),
                ],
              ),
            ),
          ),
          data: (s) => _body(s),
        ),
        bottomNavigationBar: async.value?.restActive == true
            ? RestTimerBanner(
                remainingSeconds: async.value!.restRemaining,
                totalSeconds: async.value!.restTotal,
                nextLabel: async.value!.restNextLabel,
                onSkip: _n.skipRest,
                onAdjust: _n.adjustRest,
              )
            : null,
      ),
    );
  }

  Widget _body(ActiveWorkoutState s) {
    final phase = s.phase;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppTheme.darkBg,
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: _onExit,
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.day.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                children: [
                  _Chrono(start: s.startTime),
                  Flexible(
                    child: Text(
                      ' · S${s.week}${phase != null ? ' ${phase.name}' : ''} · '
                      '${s.completedSets}/${s.totalSets} series',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.darkMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton(
                onPressed: _onFinish,
                style: FilledButton.styleFrom(
                  backgroundColor: s.allDone
                      ? AppTheme.primary
                      : AppTheme.gymColor,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(s.allDone ? '¡Listo!' : 'Terminar'),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: s.progress,
              minHeight: 4,
              backgroundColor: AppTheme.darkBorder,
              valueColor: AlwaysStoppedAnimation(
                s.allDone ? AppTheme.primary : AppTheme.gymColor,
              ),
            ),
          ),
        ),
        if (s.resumed || phase != null || s.intenseVolleyballYesterday)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
              child: Column(
                children: [
                  if (s.resumed)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: InfoBanner(
                        icon: Icons.play_circle_outline_rounded,
                        title: 'Sesión retomada',
                        body:
                            'Sigues donde lo dejaste; las series hechas están guardadas.',
                      ),
                    ),
                  if (phase != null &&
                      (phase.rirOverride.isNotEmpty || phase.setFactor < 1))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: InfoBanner(
                        icon: Icons.tune_rounded,
                        color: Colors.orangeAccent,
                        title: '${phase.name} · ${phase.weeksLabel}',
                        body: phase.guidanceLines.take(2).join(' · '),
                      ),
                    ),
                  if (s.intenseVolleyballYesterday &&
                      s.exercises.any((e) => e.exercise.isJump))
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: InfoBanner(
                        icon: Icons.sports_volleyball_rounded,
                        color: AppTheme.prColor,
                        title: 'Ayer hubo pachanga intensa',
                        body:
                            'Saltos recortados. Si las piernas no están, sáltalos.',
                      ),
                    ),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.only(top: 4, bottom: 120),
          sliver: SliverReorderableList(
            itemCount: s.exercises.length,
            onReorder: (from, to) => _reorder(s, from, to),
            proxyDecorator: (child, i, anim) => Material(
              color: Colors.transparent,
              elevation: 10,
              shadowColor: Colors.black,
              borderRadius: BorderRadius.circular(16),
              child: child,
            ),
            itemBuilder: (ctx, i) {
              final es = s.exercises[i];
              return ExerciseCard(
                key: ValueKey(es.exercise.id),
                index: i,
                reorderable: s.exercises.length > 1,
                state: es,
                expanded: s.expandedIndex == i,
                onTapHeader: () => _n.expand(s.expandedIndex == i ? null : i),
                onSetChanged: (setIdx, {weight, reps, rir, clearRir = false}) =>
                    _n.updateSet(
                      i,
                      setIdx,
                      weight: weight,
                      reps: reps,
                      rir: rir,
                      clearRir: clearRir,
                    ),
                onToggleSet: (setIdx) => _n.toggleSet(i, setIdx),
                onSetDetails: (setIdx) => _setDetails(s, i, setIdx),
                onAddSet: () => _n.addSet(i),
                onRemoveSet: () => _n.removeSet(i),
                onSwap: () => _swap(s, i),
                onSkip: () => _n.toggleSkip(i),
                onHistory: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ExerciseHistoryScreen(exerciseName: es.exercise.name),
                  ),
                ),
                onSaveCardio: (d) => _n.saveCardio(i, d),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Cronómetro de la sesión con su propio tic (no repinta toda la lista).
class _Chrono extends StatefulWidget {
  final DateTime start;
  const _Chrono({required this.start});
  @override
  State<_Chrono> createState() => _ChronoState();
}

class _ChronoState extends State<_Chrono> {
  late final Timer _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    AppDateUtils.formatChrono(
      DateTime.now().difference(widget.start).inSeconds,
    ),
    style: const TextStyle(
      fontSize: 12,
      color: AppTheme.darkMuted,
      fontWeight: FontWeight.w600,
      fontFeatures: [FontFeature.tabularFigures()],
    ),
  );
}

// ── Terminar ──────────────────────────────────────────────────────────────────

class _FinishResult {
  final int? feeling;
  final int? fatigue;
  final String notes;
  const _FinishResult(this.feeling, this.fatigue, this.notes);
}

class _FinishSheet extends StatefulWidget {
  const _FinishSheet();
  @override
  State<_FinishSheet> createState() => _FinishSheetState();
}

class _FinishSheetState extends State<_FinishSheet> {
  int? _feeling;
  int? _fatigue;
  final _notes = TextEditingController();

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Terminar entrenamiento',
      footer: FilledButton(
        onPressed: () => Navigator.pop(
          context,
          _FinishResult(_feeling, _fatigue, _notes.text.trim()),
        ),
        child: const Text('Guardar sesión'),
      ),
      children: [
        const FieldLabel('¿Qué tal ha ido?'),
        ScalePicker(
          min: 1,
          max: 5,
          value: _feeling,
          labels: const ['😵', '😓', '😐', '💪', '🔥'],
          onChanged: (v) => setState(() => _feeling = v),
        ),
        const FieldLabel('Fatiga al terminar (1 fresco · 5 reventado)'),
        ScalePicker(
          min: 1,
          max: 5,
          value: _fatigue,
          color: Colors.orangeAccent,
          onChanged: (v) => setState(() => _fatigue = v),
        ),
        const FieldLabel('Notas'),
        TextField(
          controller: _notes,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'Molestias, máquinas ocupadas, sensaciones…',
            isDense: true,
          ),
        ),
      ],
    );
  }
}

class _SummaryDialog extends StatelessWidget {
  final WorkoutSummary summary;
  const _SummaryDialog({required this.summary});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.darkCard,
      title: const Text('Sesión guardada'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Duración: ${AppDateUtils.formatDuration(summary.duration.inSeconds)}',
          ),
          Text('Series: ${summary.sets}'),
          if (summary.volumeKg > 0)
            Text('Volumen: ${summary.volumeKg.toStringAsFixed(0)} kg'),
          if (summary.prs.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Récords (e1RM)',
              style: TextStyle(
                color: AppTheme.prColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            for (final p in summary.prs) Text('• $p'),
          ],
        ],
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
