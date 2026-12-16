import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/photo_storage.dart';
import '../../../domain/entities/tracking.dart';
import '../../providers/providers.dart';
import '../../widgets/common/ui.dart';

/// Medidas del día. Semanal: cintura. Mensual: todos los perímetros + fotos.
class MeasureSheet extends ConsumerStatefulWidget {
  final bool monthly;
  const MeasureSheet({super.key, required this.monthly});

  @override
  ConsumerState<MeasureSheet> createState() => _MeasureSheetState();
}

class _MeasureSheetState extends ConsumerState<MeasureSheet> {
  late final List<BodyMetricType> _types = widget.monthly
      ? const [
          BodyMetricType.waist,
          BodyMetricType.chest,
          BodyMetricType.shoulders,
          BodyMetricType.arm,
          BodyMetricType.thigh,
          BodyMetricType.bodyFat,
        ]
      : const [BodyMetricType.waist, BodyMetricType.bodyFat];
  late final Map<BodyMetricType, TextEditingController> _ctrls = {
    for (final t in _types) t: TextEditingController(),
  };
  Map<BodyMetricType, BodyMetric> _last = {};
  DateTime _date = AppDateUtils.today();
  int _photos = 0;

  @override
  void initState() {
    super.initState();
    ref.read(trackingRepositoryProvider).getLatestMetrics().then((m) {
      if (mounted) setState(() => _last = m);
    });
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: widget.monthly ? 'Medidas del mes' : 'Medida semanal',
      footer: FilledButton(onPressed: _save, child: const Text('Guardar')),
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: _date,
              firstDate: DateTime(2025),
              lastDate: AppDateUtils.today(),
            );
            if (d != null) setState(() => _date = d);
          },
          icon: const Icon(Icons.event_rounded, size: 18),
          label: Text(AppDateUtils.formatMed(_date)),
        ),
        const SizedBox(height: 8),
        for (final t in _types)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: NumberField(
              controller: _ctrls[t]!,
              label: t.label,
              suffix: t.unit,
              hint: _last[t] == null
                  ? null
                  : 'Última: ${fmtNum(_last[t]!.value)} (${AppDateUtils.formatShort(_last[t]!.date)})',
            ),
          ),
        if (widget.monthly) ...[
          const SizedBox(height: 16),
          const Text(
            'Fotos: misma luz, distancia y postura. Frente, lado y espalda.',
            style: TextStyle(fontSize: 12, color: AppTheme.darkMuted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final pose in BodyPhoto.poses)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: OutlinedButton(
                      onPressed: () => _addPhoto(pose),
                      child: Text(pose, style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                ),
            ],
          ),
          if (_photos > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('$_photos foto(s) guardada(s)',
                  style: const TextStyle(
                      fontSize: 12, color: AppTheme.cardioColor)),
            ),
        ],
      ],
    );
  }

  Future<void> _addPhoto(String pose) async {
    final path = await PhotoStorage.pick(camera: true, pose: pose);
    if (path == null) return;
    await ref
        .read(trackingRepositoryProvider)
        .insertPhoto(BodyPhoto(date: _date, pose: pose, path: path));
    setState(() => _photos++);
    ref.dataChanged();
  }

  Future<void> _save() async {
    final repo = ref.read(trackingRepositoryProvider);
    for (final e in _ctrls.entries) {
      final v = parseNum(e.value.text);
      if (v != null && v > 0) {
        await repo.saveMetric(BodyMetric(date: _date, type: e.key, value: v));
      }
    }
    ref.dataChanged();
    if (mounted) Navigator.pop(context, true);
  }
}
