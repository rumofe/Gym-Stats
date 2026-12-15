import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../guide/exercise_help_sheet.dart';
import '../../../domain/entities/tracking.dart';
import '../../providers/active_workout_provider.dart';
import '../common/numeric_input.dart';
import '../common/ui.dart';
import 'set_row.dart';

/// Tarjeta de un ejercicio dentro del entreno activo.
class ExerciseCard extends StatelessWidget {
  final int index;
  /// Se puede arrastrar para cambiar el orden (dentro de SliverReorderableList).
  final bool reorderable;
  final ExerciseState state;
  final bool expanded;
  final VoidCallback onTapHeader;
  final void Function(int setIdx,
      {double? weight, int? reps, int? rir, bool clearRir}) onSetChanged;
  final void Function(int setIdx) onToggleSet;
  final void Function(int setIdx) onSetDetails;
  final VoidCallback onAddSet;
  final VoidCallback onRemoveSet;
  final VoidCallback onSwap;
  final VoidCallback onSkip;
  final VoidCallback onHistory;
  final ValueChanged<CardioDraft> onSaveCardio;

  const ExerciseCard({
    super.key,
    required this.index,
    this.reorderable = false,
    required this.state,
    required this.expanded,
    required this.onTapHeader,
    required this.onSetChanged,
    required this.onToggleSet,
    required this.onSetDetails,
    required this.onAddSet,
    required this.onRemoveSet,
    required this.onSwap,
    required this.onSkip,
    required this.onHistory,
    required this.onSaveCardio,
  });

  Widget _dragWrap(Widget child) => reorderable
      ? ReorderableDelayedDragStartListener(index: index, child: child)
      : child;

  Color get _kindColor {
    final ex = state.exercise;
    if (ex.isJump) return AppTheme.prColor;
    if (ex.isCardio) return AppTheme.cardioColor;
    if (ex.isMobility) return AppTheme.secondary;
    return AppTheme.gymColor;
  }

  @override
  Widget build(BuildContext context) {
    final ex = state.exercise;
    final done = state.isDone;
    final skipped = state.skipped;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expanded
              ? _kindColor.withValues(alpha: 0.6)
              : (done && !skipped
                  ? AppTheme.primary.withValues(alpha: 0.35)
                  : AppTheme.darkBorder),
          width: expanded ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          // ── Cabecera ── (mantener pulsado para arrastrar)
          _dragWrap(InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTapHeader,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Row(
                children: [
                  _Ring(
                    done: state.completedSets,
                    total: state.totalSets,
                    color: _kindColor,
                    skipped: skipped,
                    label: '${index + 1}',
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(ex.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: skipped ? Colors.white38 : Colors.white,
                                    decoration:
                                        skipped ? TextDecoration.lineThrough : null,
                                  )),
                            ),
                            if (state.hasPR) ...[
                              const SizedBox(width: 6),
                              const _Tag('PR', AppTheme.prColor),
                            ],
                            if (ex.isOptional) ...[
                              const SizedBox(width: 6),
                              const _Tag('opcional', AppTheme.darkMuted),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ex.isCardio
                              ? '${ex.repRangeDisplay} · ${ex.rirDisplay}'
                              : state.rx.label,
                          style: TextStyle(
                              fontSize: 12,
                              color: state.rx.reduced
                                  ? Colors.orangeAccent
                                  : AppTheme.darkMuted),
                        ),
                      ],
                    ),
                  ),
                  ExerciseHelpButton(name: ex.name, muscleGroup: ex.muscleGroup),
                  if (reorderable)
                    ReorderableDragStartListener(
                      index: index,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        child: Icon(Icons.drag_indicator_rounded,
                            color: AppTheme.darkMuted, size: 22),
                      ),
                    ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppTheme.darkMuted,
                  ),
                ],
              ),
            ),
          )),

          // ── Cuerpo ──
          if (expanded) _body(context),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final ex = state.exercise;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final n in state.rx.notes)
            _Line(Icons.info_outline_rounded, n, Colors.orangeAccent),
          if (state.hint != null)
            _Line(
                state.hint!.increase
                    ? Icons.trending_up_rounded
                    : Icons.flag_outlined,
                state.hint!.text,
                state.hint!.increase ? AppTheme.cardioColor : AppTheme.secondary),
          if (state.lastSets.isNotEmpty && !ex.isMobility)
            _Line(Icons.history_rounded, 'Última vez: ${_lastLabel()}',
                AppTheme.darkMuted),
          if (ex.notes.isNotEmpty)
            _Line(Icons.sticky_note_2_outlined, ex.notes, AppTheme.darkMuted),
          const SizedBox(height: 6),

          if (ex.isCardio)
            _CardioBlock(draft: state.cardio!, onSave: onSaveCardio)
          else ...[
            if (ex.isStrength)
              const Padding(
                padding: EdgeInsets.only(left: 40, right: 50, bottom: 2),
                child: Row(
                  children: [
                    Expanded(flex: 11, child: _ColLabel('kg')),
                    SizedBox(width: 4),
                    Expanded(flex: 9, child: _ColLabel('reps')),
                    SizedBox(width: 50),
                  ],
                ),
              ),
            for (var i = 0; i < state.sets.length; i++)
              SetRow(
                key: ValueKey('${ex.id}-$i'),
                index: i,
                exercise: ex,
                draft: state.sets[i],
                onChanged: ({weight, reps, rir, clearRir = false}) =>
                    onSetChanged(i,
                        weight: weight, reps: reps, rir: rir, clearRir: clearRir),
                onToggle: () => onToggleSet(i),
                onDetails: () => onSetDetails(i),
              ),
          ],

          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 0,
            children: [
              if (!ex.isCardio) ...[
                _Action(Icons.add_rounded, 'Serie', onAddSet),
                if (state.sets.isNotEmpty && !state.sets.last.completed)
                  _Action(Icons.remove_rounded, 'Serie', onRemoveSet),
              ],
              if (ex.isStrength) _Action(Icons.swap_horiz_rounded, 'Cambiar', onSwap),
              if (!ex.isMobility) _Action(Icons.query_stats_rounded, 'Historial', onHistory),
              _Action(
                  state.skipped ? Icons.undo_rounded : Icons.skip_next_rounded,
                  state.skipped ? 'Recuperar' : 'Saltar',
                  onSkip),
            ],
          ),
        ],
      ),
    );
  }

  String _lastLabel() {
    final ex = state.exercise;
    return state.lastSets.map((s) {
      if (ex.isJump) return '${s.repsDone}';
      final rir = s.rir != null ? ' @${s.rir}' : '';
      return '${fmtKg(s.weightKg)}×${s.repsDone}$rir';
    }).join(' · ');
  }
}

class _CardioBlock extends StatefulWidget {
  final CardioDraft draft;
  final ValueChanged<CardioDraft> onSave;
  const _CardioBlock({required this.draft, required this.onSave});

  @override
  State<_CardioBlock> createState() => _CardioBlockState();
}

class _CardioBlockState extends State<_CardioBlock> {
  late CardioDraft _d = widget.draft;
  late final _dist =
      TextEditingController(text: widget.draft.distanceKm?.toString() ?? '');
  late final _hr =
      TextEditingController(text: widget.draft.avgHr?.toString() ?? '');

  @override
  void dispose() {
    _dist.dispose();
    _hr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mods = CardioModality.all.where((m) => m != CardioModality.volleyball);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final m in mods)
              ChoiceChip(
                label: Text(m, style: const TextStyle(fontSize: 12)),
                selected: _d.modality == m,
                onSelected: (_) => setState(() => _d = _d.copyWith(modality: m)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text('Minutos', style: TextStyle(color: AppTheme.darkMuted)),
            const Spacer(),
            SizedBox(
              width: 150,
              child: NumericInput(
                value: _d.minutes.toDouble(),
                step: 5,
                max: 300,
                onChanged: (v) => setState(() => _d = _d.copyWith(minutes: v.toInt())),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
                child: NumberField(controller: _dist, label: 'Distancia', suffix: 'km')),
            const SizedBox(width: 10),
            Expanded(
                child: NumberField(
                    controller: _hr, label: 'FC media', suffix: 'ppm', decimal: false)),
          ],
        ),
        const FieldLabel('Intensidad percibida (RPE)'),
        ScalePicker(
          min: 1,
          max: 10,
          value: _d.rpe,
          color: AppTheme.cardioColor,
          onChanged: (v) => setState(() => _d = CardioDraft(
                modality: _d.modality,
                minutes: _d.minutes,
                distanceKm: _d.distanceKm,
                avgHr: _d.avgHr,
                rpe: v,
                logId: _d.logId,
              )),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor:
                  _d.saved ? AppTheme.darkBorder : AppTheme.cardioColor),
          onPressed: () => widget.onSave(CardioDraft(
            modality: _d.modality,
            minutes: _d.minutes,
            distanceKm: parseNum(_dist.text),
            avgHr: parseNum(_hr.text)?.round(),
            rpe: _d.rpe,
            logId: _d.logId,
          )),
          icon: Icon(_d.saved ? Icons.check_rounded : Icons.save_rounded),
          label: Text(_d.saved ? 'Guardado · actualizar' : 'Guardar cardio'),
        ),
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  final int done;
  final int total;
  final Color color;
  final bool skipped;
  final String label;
  const _Ring(
      {required this.done,
      required this.total,
      required this.color,
      required this.skipped,
      required this.label});

  @override
  Widget build(BuildContext context) {
    final complete = total > 0 && done >= total;
    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: total == 0 ? 0 : done / total,
            strokeWidth: 3,
            backgroundColor: AppTheme.darkBorder,
            valueColor: AlwaysStoppedAnimation(
                skipped ? AppTheme.darkMuted : (complete ? AppTheme.primary : color)),
          ),
          if (complete && !skipped)
            const Icon(Icons.check_rounded, size: 18, color: AppTheme.primary)
          else
            Text(skipped ? '–' : '$done/$total',
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70)),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;
  const _Tag(this.text, this.color);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 10, fontWeight: FontWeight.w800, color: color)),
      );
}

class _Line extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _Line(this.icon, this.text, this.color);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Expanded(
                child: Text(text, style: TextStyle(fontSize: 12, color: color))),
          ],
        ),
      );
}

class _ColLabel extends StatelessWidget {
  final String text;
  const _ColLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 10, color: AppTheme.darkMuted));
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Action(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white70,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 36),
          textStyle: const TextStyle(fontSize: 12),
        ),
        icon: Icon(icon, size: 16),
        label: Text(label),
      );
}
