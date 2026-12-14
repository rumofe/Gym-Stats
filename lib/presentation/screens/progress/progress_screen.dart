import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/program_calc.dart';
import '../../../data/repositories/stats_repository.dart';
import '../../../domain/entities/routine.dart';
import '../../../domain/entities/tracking.dart';
import '../../../domain/entities/workout_session.dart';
import '../../providers/program_provider.dart';
import '../../providers/providers.dart';
import '../../widgets/charts/charts.dart';
import '../../widgets/common/ui.dart';
import '../body/body_screen.dart';
import 'exercise_history_screen.dart';
import 'session_detail_screen.dart';

class ProgressData {
  final Routine program;
  final int week;
  final List<String> keyLifts;
  final List<RecordEntry> records;
  final List<JumpTest> jumps;
  final List<BodyMetric> weights;
  final List<BodyMetric> waist;
  final List<(int, int, int)> adherence; // semana, hechas, planificadas
  final List<(int, int)> cardioByWeek; // semana, minutos
  final List<WorkoutSession> sessions;
  final int totalSessions;

  const ProgressData({
    required this.program,
    required this.week,
    required this.keyLifts,
    required this.records,
    required this.jumps,
    required this.weights,
    required this.waist,
    required this.adherence,
    required this.cardioByWeek,
    required this.sessions,
    required this.totalSessions,
  });
}

final progressProvider = FutureProvider<ProgressData?>((ref) async {
  ref.watch(dataVersionProvider);
  final program = await ref.watch(programProvider.future);
  if (program == null) return null;
  final stats = ref.read(statsRepositoryProvider);
  final tracking = ref.read(trackingRepositoryProvider);
  final workouts = ref.read(workoutRepositoryProvider);

  final week = ProgramCalc.currentWeek(program).clamp(1, program.totalWeeks);
  final keyLifts = [
    for (final d in program.days)
      for (final e in d.exercises)
        if (e.isKeyLift) e.name,
  ];

  final planned = program.days.where((d) => d.weekday != null).toList();
  final adherence = <(int, int, int)>[];
  final cardio = <(int, int)>[];
  final from = math0(week);
  for (var w = from; w <= week; w++) {
    final mon = ProgramCalc.mondayOfWeek(program, w);
    final sun = mon.add(const Duration(days: 6));
    final trained = await stats.trainedDays(mon, sun);
    final cardioDays = await stats.cardioDays(mon, sun);
    var done = 0;
    for (final d in planned) {
      final date = mon.add(Duration(days: d.weekday! - 1));
      final iso = AppDateUtils.toIso(date);
      if (trained.contains(iso) || (d.isFlexible && cardioDays.contains(iso))) done++;
    }
    adherence.add((w, done, planned.length));
    final logs = await tracking.getCardioInRange(mon, sun);
    cardio.add((w, logs.fold(0, (a, c) => a + c.durationMin)));
  }

  return ProgressData(
    program: program,
    week: week,
    keyLifts: keyLifts,
    records: await stats.records(keyLifts),
    jumps: await tracking.getJumpTests(),
    weights: await tracking.getMetrics(BodyMetricType.weight),
    waist: await tracking.getMetrics(BodyMetricType.waist),
    adherence: adherence,
    cardioByWeek: cardio,
    sessions: await workouts.getRecentSessions(limit: 40),
    totalSessions: (await workouts.getRecentSessions(limit: 10000)).length,
  );
});

/// Últimas 8 semanas como mucho en las barras.
int math0(int week) => week - 7 < 1 ? 1 : week - 7;

final _selectedLiftProvider = StateProvider<String?>((_) => null);
final _volumeWeekProvider = StateProvider<int?>((_) => null);

final _e1rmProvider =
    FutureProvider.autoDispose.family<List<E1rmPoint>, String>((ref, name) {
  ref.watch(dataVersionProvider);
  return ref.read(statsRepositoryProvider).e1rmHistory(name);
});

final _volumeProvider =
    FutureProvider.autoDispose.family<Map<String, int>, DateTime>((ref, monday) {
  ref.watch(dataVersionProvider);
  return ref.read(statsRepositoryProvider).weeklySetsByMuscle(monday);
});

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(progressProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Progreso')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (d) => d == null
            ? const Center(child: Text('Sin programa'))
            : RefreshIndicator(
                onRefresh: () async => ref.dataChanged(),
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 40),
                  children: [
                    _Kpis(d),
                    _E1rmCard(d),
                    _RecordsCard(d),
                    _JumpCard(d),
                    _WeightWaistCard(d),
                    _VolumeCard(d),
                    _AdherenceCard(d),
                    _CardioCard(d),
                    const SectionHeader('Sesiones'),
                    for (final s in d.sessions) _SessionTile(d.program, s),
                    if (d.sessions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('Aún no hay sesiones terminadas',
                              style: TextStyle(color: AppTheme.darkMuted)),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

// ── KPIs ──────────────────────────────────────────────────────────────────────

class _Kpis extends StatelessWidget {
  final ProgressData d;
  const _Kpis(this.d);

  @override
  Widget build(BuildContext context) {
    final avg = movingAverage(d.weights);
    final w = avg.isEmpty ? null : avg.last.$2;
    final start = d.program.startWeight;
    final firstJ = d.jumps.isEmpty ? null : d.jumps.first;
    final lastJ = d.jumps.isEmpty ? null : d.jumps.last;
    final cmj = lastJ?.height(JumpType.cmj);
    String? jumpSub;
    if (firstJ != null && lastJ != null && !identical(firstJ, lastJ)) {
      final a = firstJ.height(JumpType.cmj);
      if (a != null && cmj != null) {
        jumpSub = '${cmj - a >= 0 ? '+' : ''}${fmtNum(cmj - a)} cm desde el inicio';
      }
    }
    final done = d.adherence.fold<int>(0, (a, e) => a + e.$2);
    final planned = d.adherence.fold<int>(0, (a, e) => a + e.$3);
    final evals = d.jumps
        .map((j) => j.programWeek)
        .whereType<int>()
        .toSet()
        .length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: StatGrid(
        children: [
          StatTile(
            label: 'Peso (media 7 d)',
            value: w == null ? '${fmtNum(start)} kg' : '${w.toStringAsFixed(1)} kg',
            sub: w == null || start == null
                ? 'inicial · objetivo mantenimiento'
                : '${(w - start) >= 0 ? '+' : ''}${(w - start).toStringAsFixed(1)} kg vs ${fmtNum(start)}',
            color: AppTheme.secondary,
            icon: Icons.monitor_weight_outlined,
          ),
          StatTile(
            label: 'Salto vertical',
            value: cmj == null ? 'Pendiente' : '${fmtNum(cmj)} cm',
            sub: jumpSub ?? (cmj == null ? 'evaluación inicial' : 'primera marca'),
            color: AppTheme.prColor,
            icon: Icons.height_rounded,
          ),
          StatTile(
            label: 'Adherencia',
            value: planned == 0 ? '—' : '${(100 * done / planned).round()} %',
            sub: '$done de $planned días · ${d.totalSessions} sesiones',
            color: AppTheme.gymColor,
            icon: Icons.event_available_rounded,
          ),
          StatTile(
            label: 'Evaluaciones',
            value: '$evals/${d.program.evalWeeks.length}',
            sub: 'semanas ${d.program.evalWeeks.join(', ')}',
            color: AppTheme.primary,
            icon: Icons.fact_check_outlined,
          ),
        ],
      ),
    );
  }
}

// ── e1RM ──────────────────────────────────────────────────────────────────────

class _E1rmCard extends ConsumerWidget {
  final ProgressData d;
  const _E1rmCard(this.d);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (d.keyLifts.isEmpty) return const SizedBox.shrink();
    final sel = ref.watch(_selectedLiftProvider) ?? d.keyLifts.first;
    final data = ref.watch(_e1rmProvider(sel));
    return ChartCard(
      title: 'e1RM por ejercicio',
      subtitle: 'Tendencia de fuerza, no marca real',
      trailing: IconButton(
        icon: const Icon(Icons.open_in_new_rounded, size: 18),
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => ExerciseHistoryScreen(exerciseName: sel))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final n in d.keyLifts)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(n, style: const TextStyle(fontSize: 11)),
                      visualDensity: VisualDensity.compact,
                      selected: n == sel,
                      onSelected: (_) =>
                          ref.read(_selectedLiftProvider.notifier).state = n,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          data.when(
            loading: () => const SizedBox(
                height: 120, child: Center(child: CircularProgressIndicator())),
            error: (e, _) => Text('$e'),
            data: (pts) => TimeLineChart(
              unit: 'kg',
              empty: 'Registra $sel para ver su progresión',
              series: [
                TimeSeries('e1RM', AppTheme.gymColor,
                    [for (final p in pts) (p.date, p.e1rm)]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordsCard extends StatelessWidget {
  final ProgressData d;
  const _RecordsCard(this.d);

  @override
  Widget build(BuildContext context) {
    final byName = {for (final r in d.records) r.exercise: r};
    return ChartCard(
      title: 'Récords',
      subtitle: 'Mejor serie de cada ejercicio clave',
      child: Column(
        children: [
          for (final n in d.keyLifts)
            InkWell(
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ExerciseHistoryScreen(exerciseName: n))),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                        child: Text(n,
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis)),
                    if (byName[n] == null)
                      const Text('—', style: TextStyle(color: AppTheme.darkMuted))
                    else ...[
                      Text('${fmtKg(byName[n]!.weight)}×${byName[n]!.reps}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 64,
                        child: Text(byName[n]!.e1rm.toStringAsFixed(1),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                                fontSize: 12, color: AppTheme.gymColor)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Saltos ────────────────────────────────────────────────────────────────────

class _JumpCard extends StatelessWidget {
  final ProgressData d;
  const _JumpCard(this.d);

  @override
  Widget build(BuildContext context) {
    return ChartCard(
      title: 'Salto: parado, ataque y bloqueo',
      subtitle: 'cm de salto (alcance − alcance de pie)',
      child: Column(
        children: [
          TimeLineChart(
            unit: 'cm',
            empty: 'La primera evaluación es la semana 0',
            series: [
              for (final t in JumpType.values)
                TimeSeries(t.short, jumpColors[t]!, [
                  for (final j in d.jumps)
                    if (j.height(t) != null) (j.date, j.height(t)!)
                ]),
            ],
          ),
          const SizedBox(height: 8),
          ChartLegend([for (final t in JumpType.values) (t.short, jumpColors[t]!)]),
        ],
      ),
    );
  }
}

// ── Peso y cintura ────────────────────────────────────────────────────────────

class _WeightWaistCard extends StatelessWidget {
  final ProgressData d;
  const _WeightWaistCard(this.d);

  @override
  Widget build(BuildContext context) {
    final avg = movingAverage(d.weights);
    return ChartCard(
      title: 'Peso medio y cintura',
      subtitle: 'Peso estable + cintura estable = recomposición',
      child: Column(
        children: [
          TimeLineChart(
            unit: 'kg',
            height: 160,
            targetY: d.program.startWeight,
            empty: 'Sin pesajes',
            series: [TimeSeries('Peso medio', AppTheme.secondary, avg, showDots: false)],
          ),
          const SizedBox(height: 12),
          TimeLineChart(
            unit: 'cm',
            height: 120,
            empty: 'Sin medidas de cintura',
            series: [
              TimeSeries('Cintura', AppTheme.gymColor,
                  [for (final m in d.waist) (m.date, m.value)]),
            ],
          ),
          const SizedBox(height: 8),
          const ChartLegend([
            ('Peso medio 7 d (línea discontinua: inicial)', AppTheme.secondary),
            ('Cintura', AppTheme.gymColor),
          ]),
        ],
      ),
    );
  }
}

// ── Volumen semanal ───────────────────────────────────────────────────────────

class _VolumeCard extends ConsumerWidget {
  final ProgressData d;
  const _VolumeCard(this.d);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final week = ref.watch(_volumeWeekProvider) ?? d.week;
    final monday = ProgramCalc.mondayOfWeek(d.program, week);
    final async = ref.watch(_volumeProvider(monday));
    return ChartCard(
      title: 'Series por grupo muscular',
      subtitle: 'Semana $week · series de fuerza completadas',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: week > 1
                ? () => ref.read(_volumeWeekProvider.notifier).state = week - 1
                : null,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: week < d.week
                ? () => ref.read(_volumeWeekProvider.notifier).state = week + 1
                : null,
          ),
        ],
      ),
      child: async.when(
        loading: () => const SizedBox(height: 80),
        error: (e, _) => Text('$e'),
        data: (m) {
          final items = [
            for (final g in AppConstants.volumeMuscleGroups)
              if ((m[g] ?? 0) > 0) (g, (m[g] ?? 0).toDouble()),
          ]..sort((a, b) => b.$2.compareTo(a.$2));
          return HBarList(items: items);
        },
      ),
    );
  }
}

// ── Adherencia y cardio ───────────────────────────────────────────────────────

class _AdherenceCard extends StatelessWidget {
  final ProgressData d;
  const _AdherenceCard(this.d);

  @override
  Widget build(BuildContext context) {
    return ChartCard(
      title: 'Adherencia',
      subtitle: 'Días hechos de los planificados, por semana',
      child: ColumnBars(
        items: [
          for (final (w, done, planned) in d.adherence)
            ('S$w', planned == 0 ? 0 : 100 * done / planned),
        ],
        maxValue: 100,
        color: AppTheme.gymColor,
        valueLabel: (v) => '${v.round()}%',
        highlightIndex: d.adherence.length - 1,
      ),
    );
  }
}

class _CardioCard extends StatelessWidget {
  final ProgressData d;
  const _CardioCard(this.d);

  @override
  Widget build(BuildContext context) {
    final maxV = d.cardioByWeek.fold<int>(50, (a, e) => e.$2 > a ? e.$2 : a);
    return ChartCard(
      title: 'Cardio semanal',
      subtitle: 'Minutos (incluye voleibol) · línea: objetivo 45',
      child: ColumnBars(
        items: [for (final (w, m) in d.cardioByWeek) ('S$w', m.toDouble())],
        maxValue: maxV.toDouble(),
        target: 45,
        color: AppTheme.cardioColor,
        highlightIndex: d.cardioByWeek.length - 1,
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final Routine program;
  final WorkoutSession s;
  const _SessionTile(this.program, this.s);

  @override
  Widget build(BuildContext context) {
    final day = program.days.where((d) => d.id == s.dayId).firstOrNull;
    const emojis = ['😵', '😓', '😐', '💪', '🔥'];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: ListTile(
        dense: true,
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => SessionDetailScreen(sessionId: s.id!))),
        title: Text(day?.name ?? 'Sesión', style: const TextStyle(fontSize: 14)),
        subtitle: Text(
          '${AppDateUtils.formatMed(s.date)}'
          '${s.programWeek != null ? ' · S${s.programWeek}' : ''}'
          '${s.durationSeconds != null ? ' · ${AppDateUtils.formatDuration(s.durationSeconds!)}' : ''}',
          style: const TextStyle(fontSize: 12, color: AppTheme.darkMuted),
        ),
        trailing: s.feeling == null
            ? const Icon(Icons.chevron_right_rounded)
            : Text(emojis[(s.feeling! - 1).clamp(0, 4)],
                style: const TextStyle(fontSize: 20)),
      ),
    );
  }
}
