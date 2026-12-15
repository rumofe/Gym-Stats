import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/program_importer.dart';
import '../../../domain/entities/day.dart';
import '../../../domain/entities/exercise.dart';
import '../../../domain/entities/exercise_template.dart';
import '../../providers/providers.dart';
import '../../widgets/common/numeric_input.dart';
import '../../widgets/common/ui.dart';
import '../../widgets/guide/exercise_help_sheet.dart';
import '../progress/exercise_history_screen.dart';
import '../workout/active_workout_screen.dart';

final _dayProvider = FutureProvider.autoDispose.family<Day?, int>((ref, id) {
  ref.watch(dataVersionProvider);
  return ref.read(routineRepositoryProvider).getDayWithExercises(id);
});

/// Ver y editar los ejercicios de un día: tocar para editar, arrastrar para
/// reordenar, deslizar para borrar.
class DayEditorScreen extends ConsumerWidget {
  final int dayId;
  const DayEditorScreen({super.key, required this.dayId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_dayProvider(dayId));
    return Scaffold(
      appBar: AppBar(title: Text(async.value?.name ?? 'Día')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref, async.value),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ejercicio'),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (day) {
          if (day == null) return const Center(child: Text('Día borrado'));
          final ex = day.exercises;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            ActiveWorkoutScreen(dayId: day.id!, dayName: day.name)),
                  ).then((_) => ref.dataChanged()),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Entrenar este día'),
                ),
              ),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.only(bottom: 100),
                  itemCount: ex.length,
                  onReorder: (oldI, newI) async {
                    final list = [...ex];
                    if (newI > oldI) newI--;
                    final item = list.removeAt(oldI);
                    list.insert(newI, item);
                    await ref.read(routineRepositoryProvider).reorderExercises([
                      for (var i = 0; i < list.length; i++)
                        (id: list[i].id!, order: i + 1),
                    ]);
                    ref.dataChanged();
                  },
                  itemBuilder: (_, i) {
                    final e = ex[i];
                    return Dismissible(
                      key: ValueKey(e.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: AppTheme.errorColor.withValues(alpha: 0.3),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(Icons.delete_outline_rounded),
                      ),
                      confirmDismiss: (_) => showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          backgroundColor: AppTheme.darkCard,
                          title: Text('¿Quitar ${e.name}?'),
                          content: const Text(
                              'Se quita de la rutina. Su historial se conserva.'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('No')),
                            TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Quitar')),
                          ],
                        ),
                      ),
                      onDismissed: (_) async {
                        await ref.read(routineRepositoryProvider).deleteExercise(e.id!);
                        ref.dataChanged();
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                        child: ListTile(
                          onTap: () => showSheet(context, ExerciseEditSheet(exercise: e)),
                          leading: Icon(_icon(e), color: _color(e)),
                          title: Text(e.name, style: const TextStyle(fontSize: 14)),
                          subtitle: Text(
                            [
                              e.setsDisplay,
                              e.muscleGroup,
                              if (e.isKeyLift) 'récord',
                              if (e.isOptional) 'opcional',
                            ].join(' · '),
                            style: const TextStyle(
                                fontSize: 11, color: AppTheme.darkMuted),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ExerciseHelpButton(
                                  name: e.name, muscleGroup: e.muscleGroup),
                              if (!e.isMobility)
                                IconButton(
                                  icon: const Icon(Icons.query_stats_rounded, size: 20),
                                  onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => ExerciseHistoryScreen(
                                              exerciseName: e.name))),
                                ),
                              ReorderableDragStartListener(
                                index: i,
                                child: const Icon(Icons.drag_handle_rounded,
                                    color: AppTheme.darkMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static IconData _icon(Exercise e) => switch (e.kind) {
        ExerciseKind.jump => Icons.height_rounded,
        ExerciseKind.cardio => Icons.directions_run_rounded,
        ExerciseKind.mobility => Icons.self_improvement_rounded,
        _ => Icons.fitness_center_rounded,
      };

  static Color _color(Exercise e) => switch (e.kind) {
        ExerciseKind.jump => AppTheme.prColor,
        ExerciseKind.cardio => AppTheme.cardioColor,
        ExerciseKind.mobility => AppTheme.secondary,
        _ => AppTheme.gymColor,
      };

  Future<void> _add(BuildContext context, WidgetRef ref, Day? day) async {
    if (day == null) return;
    final templates = await ref.read(exerciseRepositoryProvider).getAllTemplates();
    if (!context.mounted) return;
    final picked = await showSheet<String>(context, _PickExerciseSheet(templates));
    if (picked == null || picked.trim().isEmpty || !context.mounted) return;
    final name = picked.trim();
    final tpl = templates.where((t) => t.name == name).firstOrNull;
    final kind = name.toLowerCase().startsWith('salto')
        ? ExerciseKind.jump
        : ExerciseKind.strength;
    final ex = Exercise(
      dayId: day.id!,
      name: name,
      muscleGroup: tpl?.muscleGroup ?? ProgramImporter.muscleFor(name, kind),
      targetSets: 3,
      repRangeMin: 8,
      repRangeMax: 12,
      rirTarget: 2,
      rirText: '2',
      restSeconds: (tpl?.isCompound ?? false) ? 150 : 75,
      isCompound: tpl?.isCompound ?? false,
      libraryId: tpl?.id,
      kind: kind,
      orderIndex: day.exercises.length + 1,
    );
    final id = await ref.read(routineRepositoryProvider).insertExercise(ex);
    ref.dataChanged();
    if (context.mounted) {
      showSheet(context, ExerciseEditSheet(exercise: ex.copyWith(id: id)));
    }
  }
}

class _PickExerciseSheet extends StatefulWidget {
  final List<ExerciseTemplate> templates;
  const _PickExerciseSheet(this.templates);
  @override
  State<_PickExerciseSheet> createState() => _PickExerciseSheetState();
}

class _PickExerciseSheetState extends State<_PickExerciseSheet> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.toLowerCase();
    final list = widget.templates
        .where((t) => q.isEmpty || t.name.toLowerCase().contains(q))
        .take(60)
        .toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: SheetScaffold(
        title: 'Añadir ejercicio',
        children: [
          TextField(
            controller: _q,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Buscar o escribir uno nuevo',
                isDense: true),
          ),
          const SizedBox(height: 8),
          if (_q.text.trim().isNotEmpty &&
              !widget.templates.any((t) => t.name.toLowerCase() == q))
            ListTile(
              leading: const Icon(Icons.add_circle_outline_rounded,
                  color: AppTheme.primary),
              title: Text('Crear «${_q.text.trim()}»'),
              onTap: () => Navigator.pop(context, _q.text.trim()),
            ),
          for (final t in list)
            ListTile(
              dense: true,
              title: Text(t.name),
              subtitle: Text(t.muscleGroup,
                  style: const TextStyle(color: AppTheme.darkMuted)),
              onTap: () => Navigator.pop(context, t.name),
            ),
        ],
      ),
    );
  }
}

/// Editar la prescripción de un ejercicio de la rutina.
class ExerciseEditSheet extends ConsumerStatefulWidget {
  final Exercise exercise;
  const ExerciseEditSheet({super.key, required this.exercise});

  @override
  ConsumerState<ExerciseEditSheet> createState() => _ExerciseEditSheetState();
}

class _ExerciseEditSheetState extends ConsumerState<ExerciseEditSheet> {
  late Exercise _e = widget.exercise;
  late final _name = TextEditingController(text: widget.exercise.name);
  late final _repsText = TextEditingController(text: widget.exercise.repsText);
  late final _rir = TextEditingController(text: widget.exercise.rirText);
  late final _notes = TextEditingController(text: widget.exercise.notes);

  @override
  void dispose() {
    _name.dispose();
    _repsText.dispose();
    _rir.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Editar ejercicio',
      footer: FilledButton(onPressed: _save, child: const Text('Guardar')),
      children: [
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Nombre', isDense: true),
        ),
        const Text(
          'Si cambias el nombre, el historial anterior queda con el nombre viejo.',
          style: TextStyle(fontSize: 11, color: AppTheme.darkMuted),
        ),
        const FieldLabel('Tipo'),
        Wrap(
          spacing: 6,
          children: [
            for (final k in ExerciseKind.all)
              ChoiceChip(
                label: Text(ExerciseKind.labels[k]!),
                selected: _e.kind == k,
                onSelected: (_) => setState(() => _e = _e.copyWith(kind: k)),
              ),
          ],
        ),
        const FieldLabel('Grupo muscular'),
        DropdownButtonFormField<String>(
          initialValue: AppConstants.allMuscleGroups.contains(_e.muscleGroup)
              ? _e.muscleGroup
              : AppConstants.muscleLegs,
          dropdownColor: AppTheme.darkCard,
          decoration: const InputDecoration(isDense: true),
          items: [
            for (final m in AppConstants.allMuscleGroups)
              DropdownMenuItem(value: m, child: Text(m)),
          ],
          onChanged: (v) => setState(() => _e = _e.copyWith(muscleGroup: v)),
        ),
        _stepperRow('Series', _e.targetSets.toDouble(), 1, 1, 10,
            (v) => _e = _e.copyWith(targetSets: v.toInt())),
        _stepperRow('Reps mín.', _e.repRangeMin.toDouble(), 1, 0, 100,
            (v) => _e = _e.copyWith(repRangeMin: v.toInt())),
        _stepperRow('Reps máx.', _e.repRangeMax.toDouble(), 1, 0, 100,
            (v) => _e = _e.copyWith(repRangeMax: v.toInt())),
        const SizedBox(height: 10),
        TextField(
          controller: _repsText,
          decoration: const InputDecoration(
              labelText: 'Texto de reps (opcional)',
              hintText: '8/pierna, 12/lado, 25-30 min',
              isDense: true),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _rir,
          decoration: const InputDecoration(
              labelText: 'RIR / intensidad',
              hintText: '2, 1-2, Máxima calidad, RPE 4-5/10',
              isDense: true),
        ),
        _stepperRow('Descanso (s)', _e.restSeconds.toDouble(), 15, 0, 600,
            (v) => _e = _e.copyWith(restSeconds: v.toInt())),
        const SizedBox(height: 10),
        TextField(
          controller: _notes,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Notas', isDense: true),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Seguir récord (e1RM)'),
          value: _e.isKeyLift,
          onChanged: (v) => setState(() => _e = _e.copyWith(isKeyLift: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Opcional'),
          subtitle: const Text('No cuenta para el progreso de la sesión'),
          value: _e.isOptional,
          onChanged: (v) => setState(() => _e = _e.copyWith(isOptional: v)),
        ),
      ],
    );
  }

  Widget _stepperRow(String label, double value, double step, double min,
          double max, void Function(double) apply) =>
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            Expanded(
                child: Text(label, style: const TextStyle(color: Colors.white70))),
            SizedBox(
              width: 150,
              child: NumericInput(
                value: value,
                step: step,
                min: min,
                max: max,
                onChanged: (v) => setState(() => apply(v)),
              ),
            ),
          ],
        ),
      );

  Future<void> _save() async {
    final rirText = _rir.text.trim();
    final m = RegExp(r'^\d+').firstMatch(rirText);
    final updated = _e.copyWith(
      name: _name.text.trim().isEmpty ? _e.name : _name.text.trim(),
      repsText: _repsText.text.trim(),
      rirText: rirText,
      rirTarget: m == null ? 0 : int.parse(m[0]!),
      notes: _notes.text.trim(),
      repRangeMax: _e.repRangeMax < _e.repRangeMin ? _e.repRangeMin : _e.repRangeMax,
    );
    await ref.read(routineRepositoryProvider).updateExercise(updated);
    ref.dataChanged();
    if (mounted) Navigator.pop(context);
  }
}
