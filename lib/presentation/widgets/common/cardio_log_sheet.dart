import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/tracking.dart';
import '../../providers/providers.dart';
import 'numeric_input.dart';
import 'ui.dart';

/// Registrar cardio suelto o una pachanga de voleibol.
class CardioLogSheet extends ConsumerStatefulWidget {
  final String initialModality;
  final DateTime? date;
  const CardioLogSheet(
      {super.key, this.initialModality = CardioModality.volleyball, this.date});

  @override
  ConsumerState<CardioLogSheet> createState() => _CardioLogSheetState();
}

class _CardioLogSheetState extends ConsumerState<CardioLogSheet> {
  late String _modality = widget.initialModality;
  late int _minutes = _modality == CardioModality.volleyball ? 90 : 30;
  int? _rpe;
  final _dist = TextEditingController();
  final _hr = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    _dist.dispose();
    _hr.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _isVolley => _modality == CardioModality.volleyball;

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: _isVolley ? 'Voleibol' : 'Registrar cardio',
      footer: FilledButton(
        style: FilledButton.styleFrom(backgroundColor: AppTheme.cardioColor),
        onPressed: _save,
        child: const Text('Guardar'),
      ),
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final m in CardioModality.all)
              ChoiceChip(
                label: Text(m, style: const TextStyle(fontSize: 12)),
                selected: _modality == m,
                onSelected: (_) => setState(() => _modality = m),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text('Minutos', style: TextStyle(color: AppTheme.darkMuted)),
            const Spacer(),
            SizedBox(
              width: 160,
              child: NumericInput(
                value: _minutes.toDouble(),
                step: 5,
                max: 400,
                onChanged: (v) => setState(() => _minutes = v.toInt()),
              ),
            ),
          ],
        ),
        if (!_isVolley) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                  child: NumberField(
                      controller: _dist, label: 'Distancia', suffix: 'km')),
              const SizedBox(width: 10),
              Expanded(
                  child: NumberField(
                      controller: _hr,
                      label: 'FC media',
                      suffix: 'ppm',
                      decimal: false)),
            ],
          ),
        ],
        FieldLabel(_isVolley
            ? 'Intensidad (7+ = pachanga intensa: recorta los saltos de mañana)'
            : 'Intensidad percibida (RPE)'),
        ScalePicker(
          min: 1,
          max: 10,
          value: _rpe,
          color: AppTheme.cardioColor,
          onChanged: (v) => setState(() => _rpe = v),
        ),
        const FieldLabel('Notas'),
        TextField(
          controller: _notes,
          decoration: const InputDecoration(isDense: true, hintText: 'Opcional'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final now = DateTime.now();
    final d = widget.date;
    await ref.read(trackingRepositoryProvider).insertCardio(CardioLog(
          date: d == null ? now : DateTime(d.year, d.month, d.day, now.hour, now.minute),
          modality: _modality,
          durationMin: _minutes,
          distanceKm: parseNum(_dist.text),
          avgHr: parseNum(_hr.text)?.round(),
          rpe: _rpe,
          notes: _notes.text.trim(),
        ));
    ref.dataChanged();
    if (mounted) Navigator.pop(context, true);
  }
}
