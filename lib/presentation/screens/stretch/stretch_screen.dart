import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../core/data/stretches.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/program_calc.dart';
import '../../../domain/entities/day.dart';
import '../../../domain/entities/routine.dart';
import '../../../domain/entities/tracking.dart';
import '../../providers/program_provider.dart';
import '../../providers/providers.dart';

/// Grupos que se estiran tras un día del programa.
List<String> groupsForDay(Day d) => {
      for (final e in d.exercises)
        if ((e.isStrength || e.isJump) && !e.isOptional) e.muscleGroup,
    }.toList();

/// Rutina de esta noche: la del día entrenado (o planificado) y, si es día
/// de descanso o de cardio, la general.
class TonightStretch {
  final StretchRoutine routine;
  final DailyLog daily;
  final Day? day;
  const TonightStretch(this.routine, this.daily, this.day);
}

final tonightStretchProvider = FutureProvider<TonightStretch>((ref) async {
  ref.watch(dataVersionProvider);
  final day = stretchDay();
  final program = await ref.watch(programProvider.future);
  final daily = await ref.read(trackingRepositoryProvider).getDaily(day);
  Day? d;
  if (program != null) {
    final sessions =
        await ref.read(workoutRepositoryProvider).getSessionsInRange(day, day);
    if (sessions.isNotEmpty) {
      d = program.days.where((x) => x.id == sessions.last.dayId).firstOrNull;
    }
    d ??= ProgramCalc.dayForWeekday(program, day.weekday);
  }
  final groups = d == null || d.isFlexible ? <String>[] : groupsForDay(d);
  final title = groups.isEmpty ? 'Rutina general' : 'Después de ${d!.name}';
  return TonightStretch(buildStretchRoutine(title, groups), daily, d);
});

class StretchScreen extends ConsumerStatefulWidget {
  const StretchScreen({super.key});

  @override
  ConsumerState<StretchScreen> createState() => _StretchScreenState();
}

class _StretchScreenState extends ConsumerState<StretchScreen> {
  /// null = la de esta noche; -1 = general; otro = id del día.
  int? _pick;

  StretchRoutine _routineFor(TonightStretch t, Routine? program) {
    if (_pick == null) return t.routine;
    if (_pick == -1) return buildStretchRoutine('Rutina general', const []);
    final d = program?.days.where((x) => x.id == _pick).firstOrNull;
    if (d == null) return t.routine;
    return buildStretchRoutine('Después de ${d.name}', groupsForDay(d));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(tonightStretchProvider);
    final program = ref.watch(programProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Estiramientos')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (t) {
          final r = _routineFor(t, program);
          final days = [
            ...?program?.days.where((d) => !d.isFlexible && groupsForDay(d).isNotEmpty)
          ]..sort((a, b) => (a.weekday ?? 9).compareTo(b.weekday ?? 9));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
            children: [
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _chip('Esta noche', _pick == null, () => setState(() => _pick = null)),
                    for (final d in days)
                      _chip(d.name, _pick == d.id, () => setState(() => _pick = d.id)),
                    _chip('General', _pick == -1, () => setState(() => _pick = -1)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _Header(routine: r, done: _pick == null && t.daily.stretchDone),
              const SizedBox(height: 8),
              for (var i = 0; i < r.stretches.length; i++)
                _StretchTile(index: i + 1, stretch: r.stretches[i]),
            ],
          );
        },
      ),
      bottomNavigationBar: async.whenOrNull(
        data: (t) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _markDone(t.daily, !t.daily.stretchDone),
                    child: Text(t.daily.stretchDone ? 'Desmarcar' : 'Ya lo hice'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: () async {
                      final r = _routineFor(t, program);
                      final finished = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                              builder: (_) => GuidedStretchScreen(routine: r)));
                      if (finished == true) await _markDone(t.daily, true);
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Empezar guiado'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _markDone(DailyLog d, bool done) async {
    await ref.read(trackingRepositoryProvider).saveDaily(d.copyWith(stretchDone: done));
    ref.dataChanged();
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(
          label: Text(label, style: const TextStyle(fontSize: 12)),
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      );
}

class _Header extends StatelessWidget {
  final StretchRoutine routine;
  final bool done;
  const _Header({required this.routine, required this.done});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(routine.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              if (done)
                const Icon(Icons.check_circle_rounded, color: AppTheme.cardioColor),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${routine.stretches.length} estiramientos · ${routine.durationLabel} · '
            'en casa, fuera del entreno',
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
          if (routine.groups.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final g in routine.groups)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.darkCard,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(g, style: const TextStyle(fontSize: 11)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Suave, sin rebotes y sin dolor. Respira lento y suelta un poco más en '
            'cada exhalación. Cadera y tobillos van siempre: horas sentado jugando y sentadillas.',
            style: TextStyle(fontSize: 12, color: AppTheme.darkMuted),
          ),
        ],
      ),
    );
  }
}

class _StretchTile extends StatelessWidget {
  final int index;
  final Stretch stretch;
  const _StretchTile({required this.index, required this.stretch});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: ExpansionTile(
        shape: const Border(),
        leading: CircleAvatar(
          radius: 14,
          backgroundColor: AppTheme.secondary.withValues(alpha: 0.18),
          child: Text('$index',
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.secondary)),
        ),
        title: Text(stretch.name, style: const TextStyle(fontSize: 14)),
        subtitle: Text(
          [stretch.holdLabel, ...stretch.groups.take(2)].join(' · '),
          style: const TextStyle(fontSize: 11, color: AppTheme.darkMuted),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(stretch.how,
              style: const TextStyle(fontSize: 13, color: Colors.white70, height: 1.35)),
          const SizedBox(height: 6),
          Text('💡 ${stretch.cue}',
              style: const TextStyle(fontSize: 12, color: AppTheme.secondary)),
        ],
      ),
    );
  }
}

// ── Modo guiado ──────────────────────────────────────────────────────────────

class _Step {
  final Stretch stretch;
  final String? side; // 'Lado derecho' / 'Lado izquierdo'
  const _Step(this.stretch, this.side);
}

class GuidedStretchScreen extends StatefulWidget {
  final StretchRoutine routine;
  const GuidedStretchScreen({super.key, required this.routine});

  @override
  State<GuidedStretchScreen> createState() => _GuidedStretchScreenState();
}

class _GuidedStretchScreenState extends State<GuidedStretchScreen> {
  static const _prep = 5;
  late final List<_Step> _steps = [
    for (final s in widget.routine.stretches)
      if (s.perSide) ...[
        _Step(s, 'Lado derecho'),
        _Step(s, 'Lado izquierdo'),
      ] else
        _Step(s, null),
  ];
  int _i = 0;
  late int _left = _prep;
  bool _preparing = true;
  bool _paused = false;
  int _holdTotal = 1;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _t?.cancel();
    WakelockPlus.disable().catchError((_) {});
    super.dispose();
  }

  void _tick() {
    if (_paused || !mounted) return;
    setState(() => _left--);
    if (_left > 0) {
      if (_left <= 3) HapticFeedback.selectionClick();
      return;
    }
    if (_preparing) {
      HapticFeedback.mediumImpact();
      setState(() {
        _preparing = false;
        _left = _holdTotal = _steps[_i].stretch.seconds;
      });
    } else {
      HapticFeedback.heavyImpact();
      _next();
    }
  }

  void _next() {
    if (_i + 1 >= _steps.length) {
      _t?.cancel();
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _i++;
      // Cambiar de lado del mismo estiramiento: 3 s; ejercicio nuevo: 5 s
      final sameStretch = _steps[_i].stretch.id == _steps[_i - 1].stretch.id;
      _preparing = true;
      _left = sameStretch ? 3 : _prep;
    });
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_i];
    final progress = _preparing ? 0.0 : (1 - _left / _holdTotal).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(
        title: Text('${_i + 1} de ${_steps.length}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Terminar'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (_i + (_preparing ? 0 : progress)) / _steps.length,
                minHeight: 4,
                backgroundColor: AppTheme.darkBorder,
                valueColor: const AlwaysStoppedAnimation(AppTheme.secondary),
              ),
              const Spacer(),
              Text(
                _preparing ? 'PREPÁRATE' : (step.side ?? 'MANTÉN').toUpperCase(),
                style: TextStyle(
                    fontSize: 13,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                    color: _preparing ? Colors.orangeAccent : AppTheme.secondary),
              ),
              const SizedBox(height: 8),
              Text(step.stretch.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              if (_preparing && step.side != null)
                Text(step.side!,
                    style: const TextStyle(fontSize: 14, color: Colors.white70)),
              const SizedBox(height: 28),
              SizedBox(
                width: 200,
                height: 200,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: _preparing ? 1 : 1 - progress,
                      strokeWidth: 10,
                      backgroundColor: AppTheme.darkBorder,
                      valueColor: AlwaysStoppedAnimation(
                          _preparing ? Colors.orangeAccent : AppTheme.secondary),
                    ),
                    Center(
                      child: Text('$_left',
                          style: const TextStyle(
                              fontSize: 64,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()])),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Text(step.stretch.how,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.4)),
              const SizedBox(height: 8),
              Text('💡 ${step.stretch.cue}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppTheme.secondary)),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    iconSize: 30,
                    onPressed: () => setState(() {
                      _left += 15;
                      if (!_preparing) _holdTotal += 15;
                    }),
                    icon: const Icon(Icons.more_time_rounded),
                    tooltip: '+15 s',
                  ),
                  const SizedBox(width: 20),
                  IconButton.filled(
                    iconSize: 40,
                    onPressed: () => setState(() => _paused = !_paused),
                    icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                  ),
                  const SizedBox(width: 20),
                  IconButton.filledTonal(
                    iconSize: 30,
                    onPressed: _next,
                    icon: const Icon(Icons.skip_next_rounded),
                    tooltip: 'Siguiente',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Texto corto para «Hoy»: qué toca estirar esta noche.
String stretchSummary(TonightStretch t) =>
    '${t.routine.groups.isEmpty ? 'General' : t.routine.groups.take(3).join(', ')}'
    ' · ${t.routine.durationLabel}';

/// Fecha que se muestra (los de madrugada cuentan para el día anterior).
String stretchDateLabel() => AppDateUtils.formatMed(stretchDay());
