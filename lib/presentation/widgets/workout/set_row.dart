import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/exercise.dart';
import '../../providers/active_workout_provider.dart';
import '../common/numeric_input.dart';
import '../common/ui.dart';

/// Una serie. Fuerza: peso × reps · RIR. Saltos: reps. Movilidad: solo ✓.
/// Tocar el número abre notas y dolor.
class SetRow extends StatelessWidget {
  final int index;
  final Exercise exercise;
  final SetDraft draft;
  final String? previous;
  final void Function({double? weight, int? reps, int? rir, bool clearRir})
      onChanged;
  final VoidCallback onToggle;
  final VoidCallback onDetails;

  const SetRow({
    super.key,
    required this.index,
    required this.exercise,
    required this.draft,
    required this.onChanged,
    required this.onToggle,
    required this.onDetails,
    this.previous,
  });

  @override
  Widget build(BuildContext context) {
    final done = draft.completed;
    final pr = draft.isPR;
    final hasExtra = draft.notes.isNotEmpty || (draft.pain ?? 0) > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: done
            ? (pr
                ? AppTheme.prColor.withValues(alpha: 0.12)
                : AppTheme.primary.withValues(alpha: 0.10))
            : AppTheme.darkBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: done
              ? (pr
                  ? AppTheme.prColor.withValues(alpha: 0.6)
                  : AppTheme.primary.withValues(alpha: 0.35))
              : AppTheme.darkBorder,
        ),
      ),
      child: Row(
        children: [
          // Número (abre detalles)
          GestureDetector(
            onTap: onDetails,
            child: Container(
              width: 30,
              height: 34,
              decoration: BoxDecoration(
                color: done
                    ? AppTheme.primary.withValues(alpha: 0.2)
                    : AppTheme.darkBorder,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(pr ? 'PR' : '${index + 1}',
                      style: TextStyle(
                          fontSize: pr ? 10 : 13,
                          fontWeight: FontWeight.w800,
                          color: pr
                              ? AppTheme.prColor
                              : (done ? AppTheme.primary : AppTheme.darkMuted))),
                  if (hasExtra)
                    const Icon(Icons.circle, size: 4, color: AppTheme.secondary),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          ..._fields(),
          const SizedBox(width: 6),
          // Check
          GestureDetector(
            onTap: onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: done ? AppTheme.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: done ? AppTheme.primary : AppTheme.darkMuted,
                    width: 2),
              ),
              child: Icon(Icons.check_rounded,
                  size: 24,
                  color: done
                      ? Colors.white
                      : AppTheme.darkMuted.withValues(alpha: 0.45)),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _fields() {
    if (exercise.isStrength) {
      return [
        Expanded(
          flex: 11,
          child: NumericInput(
            value: draft.weightKg,
            step: _step,
            decimalPlaces: 1,
            compact: true,
            onChanged: (v) => onChanged(weight: v),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          flex: 9,
          child: NumericInput(
            value: draft.reps.toDouble(),
            step: 1,
            compact: true,
            onChanged: (v) => onChanged(reps: v.toInt()),
          ),
        ),
        const SizedBox(width: 4),
        _RirButton(
          value: draft.rir,
          onSelected: (v) =>
              v == null ? onChanged(clearRir: true) : onChanged(rir: v),
        ),
      ];
    }
    if (exercise.isJump) {
      return [
        Expanded(
          child: NumericInput(
            value: draft.reps.toDouble(),
            step: 1,
            compact: true,
            unit: 'saltos',
            onChanged: (v) => onChanged(reps: v.toInt()),
          ),
        ),
        const SizedBox(width: 6),
        const Text('máx. calidad',
            style: TextStyle(fontSize: 11, color: AppTheme.darkMuted)),
      ];
    }
    // Movilidad
    return [
      Expanded(
        child: Text(
          exercise.repRangeDisplay,
          style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
        ),
      ),
    ];
  }

  double get _step {
    final n = exercise.name.toLowerCase();
    if (n.contains('mancuerna') || n.contains('goblet') || n.contains('martillo')) {
      return 1;
    }
    return 2.5;
  }
}

class _RirButton extends StatelessWidget {
  final int? value;
  final ValueChanged<int?> onSelected;
  const _RirButton({required this.value, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'RIR',
      color: AppTheme.darkCard,
      onSelected: (v) => onSelected(v < 0 ? null : v),
      itemBuilder: (_) => [
        for (var i = 0; i <= 5; i++)
          PopupMenuItem(value: i, height: 40, child: Text('RIR $i')),
        const PopupMenuItem(value: -1, height: 40, child: Text('Sin RIR')),
      ],
      child: Container(
        width: 46,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: value == null
              ? AppTheme.darkBorder
              : AppTheme.secondary.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('RIR',
                style: TextStyle(fontSize: 8, color: AppTheme.darkMuted)),
            Text(value?.toString() ?? '–',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: value == null ? Colors.white38 : AppTheme.secondary)),
          ],
        ),
      ),
    );
  }
}

/// Hoja de detalles de una serie: RIR, dolor 0-10 y nota.
class SetDetailsSheet extends StatefulWidget {
  final String title;
  final SetDraft draft;
  final void Function({int? rir, bool clearRir, int? pain, bool clearPain, String? notes})
      onSave;

  const SetDetailsSheet(
      {super.key, required this.title, required this.draft, required this.onSave});

  @override
  State<SetDetailsSheet> createState() => _SetDetailsSheetState();
}

class _SetDetailsSheetState extends State<SetDetailsSheet> {
  late int? _rir = widget.draft.rir;
  late int? _pain = widget.draft.pain;
  late final _notes = TextEditingController(text: widget.draft.notes);

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: widget.title,
      footer: FilledButton(
        onPressed: () {
          widget.onSave(
            rir: _rir,
            clearRir: _rir == null,
            pain: _pain,
            clearPain: _pain == null,
            notes: _notes.text.trim(),
          );
          Navigator.pop(context);
        },
        child: const Text('Guardar'),
      ),
      children: [
        const FieldLabel('RIR (repeticiones en recámara)'),
        ScalePicker(
            min: 0, max: 5, value: _rir, onChanged: (v) => setState(() => _rir = v),
            color: AppTheme.secondary),
        const FieldLabel('Dolor (0 = nada, 10 = parar)'),
        ScalePicker(
            min: 0,
            max: 10,
            value: _pain,
            onChanged: (v) => setState(() => _pain = v),
            color: AppTheme.errorColor),
        const FieldLabel('Nota'),
        TextField(
          controller: _notes,
          maxLines: 2,
          decoration: const InputDecoration(
              hintText: 'Técnica, sensación, máquina usada…', isDense: true),
        ),
      ],
    );
  }
}
