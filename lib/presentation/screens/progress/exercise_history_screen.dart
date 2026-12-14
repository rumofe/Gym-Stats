import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/repositories/stats_repository.dart';
import '../../../domain/repositories/i_workout_repository.dart';
import '../../providers/providers.dart';
import '../../widgets/charts/charts.dart';
import '../../widgets/common/ui.dart';

final _historyProvider = FutureProvider.autoDispose.family<
    (List<ExerciseHistoryEntry>, List<E1rmPoint>), String>((ref, name) async {
  ref.watch(dataVersionProvider);
  final h = await ref.read(workoutRepositoryProvider).getExerciseHistory(name, limit: 100);
  final e = await ref.read(statsRepositoryProvider).e1rmHistory(name);
  return (h, e);
});

/// Historial de un ejercicio: e1RM por sesión, récord y todas las series.
class ExerciseHistoryScreen extends ConsumerWidget {
  final String exerciseName;
  const ExerciseHistoryScreen({super.key, required this.exerciseName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_historyProvider(exerciseName));
    return Scaffold(
      appBar: AppBar(title: Text(exerciseName, overflow: TextOverflow.ellipsis)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (data) {
          final (history, e1rm) = data;
          if (history.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Todavía no has registrado este ejercicio.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.darkMuted)),
              ),
            );
          }
          final best = e1rm.isEmpty
              ? null
              : e1rm.reduce((a, b) => a.e1rm >= b.e1rm ? a : b);
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              if (best != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'Mejor serie',
                          value: '${fmtKg(best.weight)}×${best.reps}',
                          sub: AppDateUtils.formatMed(best.date),
                          color: AppTheme.prColor,
                          icon: Icons.emoji_events_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(
                          label: 'e1RM récord',
                          value: '${best.e1rm.toStringAsFixed(1)} kg',
                          sub: 'Epley, solo tendencia',
                          color: AppTheme.gymColor,
                          icon: Icons.trending_up_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              if (e1rm.isNotEmpty)
                ChartCard(
                  title: 'e1RM por sesión',
                  subtitle: 'Mejor serie de cada día · peso × (1 + reps/30)',
                  child: TimeLineChart(
                    unit: 'kg',
                    series: [
                      TimeSeries('e1RM', AppTheme.gymColor,
                          [for (final p in e1rm) (p.date, p.e1rm)]),
                    ],
                  ),
                ),
              const SectionHeader('Sesiones'),
              for (final h in history) _SessionTile(h),
            ],
          );
        },
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final ExerciseHistoryEntry entry;
  const _SessionTile(this.entry);

  @override
  Widget build(BuildContext context) {
    final sets = entry.sets;
    final vol = sets.fold<double>(0, (a, s) => a + s.weightKg * s.repsDone);
    final bestE = sets
        .map((s) => CalculationUtils.estimate1RM(s.weightKg, s.repsDone))
        .fold<double>(0, (a, b) => a > b ? a : b);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(AppDateUtils.formatMed(entry.session.date),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                if (entry.session.programWeek != null) ...[
                  const SizedBox(width: 8),
                  Text('S${entry.session.programWeek}',
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.darkMuted)),
                ],
                const Spacer(),
                if (vol > 0)
                  Text('${vol.toStringAsFixed(0)} kg · e1RM ${bestE.toStringAsFixed(1)}',
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.darkMuted)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in sets)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.darkBorder,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      s.weightKg > 0
                          ? '${fmtKg(s.weightKg)}×${s.repsDone}${s.rir != null ? ' @${s.rir}' : ''}'
                          : '${s.repsDone} reps',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
            if (sets.any((s) => s.notes.isNotEmpty || (s.pain ?? 0) > 0))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  sets
                      .where((s) => s.notes.isNotEmpty || (s.pain ?? 0) > 0)
                      .map((s) =>
                          'S${s.setNumber}: ${s.notes}${(s.pain ?? 0) > 0 ? ' (dolor ${s.pain})' : ''}')
                      .join('\n'),
                  style: const TextStyle(fontSize: 11, color: AppTheme.darkMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
