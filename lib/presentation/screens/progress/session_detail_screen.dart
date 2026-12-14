import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/set_log.dart';
import '../../../domain/entities/tracking.dart';
import '../../../domain/entities/workout_session.dart';
import '../../providers/program_provider.dart';
import '../../providers/providers.dart';
import '../../widgets/common/ui.dart';
import 'exercise_history_screen.dart';

final _sessionProvider = FutureProvider.autoDispose
    .family<(WorkoutSession?, List<CardioLog>), int>((ref, id) async {
  ref.watch(dataVersionProvider);
  final s = await ref.read(workoutRepositoryProvider).getSessionWithLogs(id);
  if (s == null) return (null, <CardioLog>[]);
  final day = DateTime(s.date.year, s.date.month, s.date.day);
  final cardio = (await ref.read(trackingRepositoryProvider).getCardioInRange(day, day))
      .where((c) => c.sessionId == id)
      .toList();
  return (s, cardio);
});

class SessionDetailScreen extends ConsumerWidget {
  final int sessionId;
  const SessionDetailScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_sessionProvider(sessionId));
    final program = ref.watch(programProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sesión'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (data) {
          final (s, cardio) = data;
          if (s == null) return const Center(child: Text('Sesión borrada'));
          final day = program?.days.where((d) => d.id == s.dayId).firstOrNull;
          final byExercise = <String, List<SetLog>>{};
          for (final l in s.setLogs.where((l) => l.completed)) {
            byExercise.putIfAbsent(l.exerciseName, () => []).add(l);
          }
          final volume = s.setLogs
              .where((l) => l.completed)
              .fold<double>(0, (a, l) => a + l.weightKg * l.repsDone);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              Text(day?.name ?? 'Sesión',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                '${AppDateUtils.formatFull(s.date)} · ${AppDateUtils.formatTime(s.date)}'
                '${s.programWeek != null ? ' · semana ${s.programWeek}' : ''}',
                style: const TextStyle(color: AppTheme.darkMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'Duración',
                      value: s.durationSeconds == null
                          ? '—'
                          : AppDateUtils.formatDuration(s.durationSeconds!),
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: 'Series',
                      value: '${s.setLogs.where((l) => l.completed).length}',
                      color: AppTheme.gymColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatTile(
                      label: 'Volumen',
                      value: '${volume.toStringAsFixed(0)} kg',
                      color: AppTheme.secondary,
                    ),
                  ),
                ],
              ),
              if (s.feeling != null || s.fatigue != null || s.notes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  [
                    if (s.feeling != null) 'Sensación ${s.feeling}/5',
                    if (s.fatigue != null) 'Fatiga ${s.fatigue}/5',
                    if (s.notes.isNotEmpty) s.notes,
                  ].join(' · '),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
              const SizedBox(height: 8),
              for (final e in byExercise.entries)
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                ExerciseHistoryScreen(exerciseName: e.key))),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.key,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          for (final l in e.value)
                            Text(
                              '${l.setNumber}. '
                              '${l.weightKg > 0 ? '${fmtKg(l.weightKg)} kg × ' : ''}${l.repsDone} reps'
                              '${l.rir != null ? ' · RIR ${l.rir}' : ''}'
                              '${l.restTaken != null ? ' · descanso ${AppDateUtils.formatDuration(l.restTaken!)}' : ''}'
                              '${(l.pain ?? 0) > 0 ? ' · dolor ${l.pain}' : ''}'
                              '${l.notes.isNotEmpty ? ' · ${l.notes}' : ''}',
                              style: const TextStyle(fontSize: 13, color: Colors.white70),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              for (final c in cardio)
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: const Icon(Icons.directions_run_rounded,
                        color: AppTheme.cardioColor),
                    title: Text('${c.modality} · ${c.durationMin} min'),
                    subtitle: Text(
                      [
                        if (c.distanceKm != null) '${fmtNum(c.distanceKm)} km',
                        if (c.avgHr != null) '${c.avgHr} ppm',
                        if (c.rpe != null) 'RPE ${c.rpe}',
                      ].join(' · '),
                      style: const TextStyle(color: AppTheme.darkMuted),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.darkCard,
        title: const Text('¿Borrar la sesión?'),
        content: const Text('Se borran sus series y su cardio. No se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Borrar')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(trackingRepositoryProvider).deleteCardioForSession(sessionId);
    await ref.read(workoutRepositoryProvider).deleteSession(sessionId);
    ref.dataChanged();
    if (context.mounted) Navigator.pop(context);
  }
}
