import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/photo_storage.dart';
import '../../../domain/entities/tracking.dart';
import '../../providers/providers.dart';
import '../../widgets/charts/charts.dart';
import '../../widgets/common/numeric_input.dart';
import '../../widgets/common/ui.dart';
import 'jump_test_screen.dart';
import 'measure_sheet.dart';

class BodyData {
  final Map<BodyMetricType, List<BodyMetric>> metrics;
  final List<JumpTest> jumps;
  final List<BodyPhoto> photos;
  const BodyData(this.metrics, this.jumps, this.photos);
  List<BodyMetric> get weights => metrics[BodyMetricType.weight] ?? const [];
}

final bodyProvider = FutureProvider<BodyData>((ref) async {
  ref.watch(dataVersionProvider);
  final repo = ref.read(trackingRepositoryProvider);
  final metrics = {
    for (final t in BodyMetricType.values) t: await repo.getMetrics(t),
  };
  return BodyData(metrics, await repo.getJumpTests(), await repo.getPhotos());
});

/// Media móvil de 7 días (por fecha, no por número de pesajes).
List<(DateTime, double)> movingAverage(List<BodyMetric> w) {
  final out = <(DateTime, double)>[];
  for (final m in w) {
    final window = w.where((x) =>
        !x.date.isAfter(m.date) && m.date.difference(x.date).inDays < 7);
    final avg = window.fold<double>(0, (a, b) => a + b.value) / window.length;
    out.add((m.date, avg));
  }
  return out;
}

class BodyScreen extends ConsumerWidget {
  const BodyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(bodyProvider);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Cuerpo'),
          bottom: const TabBar(
            labelPadding: EdgeInsets.zero,
            tabs: [
              Tab(text: 'Peso'),
              Tab(text: 'Medidas'),
              Tab(text: 'Saltos'),
              Tab(text: 'Fotos'),
            ],
          ),
        ),
        body: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (d) => TabBarView(
            children: [
              _WeightTab(d),
              _MeasuresTab(d),
              _JumpsTab(d),
              _PhotosTab(d),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Peso ──────────────────────────────────────────────────────────────────────

class _WeightTab extends ConsumerWidget {
  final BodyData d;
  const _WeightTab(this.d);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = d.weights;
    final avg = movingAverage(w);
    final last = w.isEmpty ? null : w.last;
    final lastAvg = avg.isEmpty ? null : avg.last.$2;
    final weekAgo = avg.where((p) =>
        AppDateUtils.daysBetween(p.$1, AppDateUtils.today()) >= 7).lastOrNull;
    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Media 7 días',
                  value: lastAvg == null ? '—' : '${lastAvg.toStringAsFixed(1)} kg',
                  sub: weekAgo == null || lastAvg == null
                      ? 'la referencia buena'
                      : '${(lastAvg - weekAgo.$2) >= 0 ? '+' : ''}${(lastAvg - weekAgo.$2).toStringAsFixed(1)} kg en 7 días',
                  color: AppTheme.secondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  label: 'Último pesaje',
                  value: last == null ? '—' : '${fmtNum(last.value)} kg',
                  sub: last == null ? 'en ayunas' : AppDateUtils.formatMed(last.date),
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        ChartCard(
          title: 'Peso',
          subtitle: 'Puntos: pesajes · línea: media de 7 días',
          trailing: IconButton.filledTonal(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showSheet(context, const _WeightSheet()),
          ),
          child: TimeLineChart(
            unit: 'kg',
            empty: 'Pésate por la mañana, tras el baño y antes de desayunar.',
            series: [
              TimeSeries('Pesaje', Colors.white38,
                  [for (final m in w) (m.date, m.value)],
                  dashed: true),
              TimeSeries('Media 7 d', AppTheme.secondary, avg, showDots: false),
            ],
          ),
        ),
        const SectionHeader('Registros', subtitle: 'Mantén pulsado para borrar'),
        for (final m in w.reversed.take(60))
          ListTile(
            dense: true,
            title: Text('${fmtNum(m.value)} kg'),
            subtitle: Text(AppDateUtils.formatFull(m.date),
                style: const TextStyle(color: AppTheme.darkMuted)),
            onLongPress: () => _confirmDelete(context, ref, m),
          ),
      ],
    );
  }
}

Future<void> _confirmDelete(BuildContext context, WidgetRef ref, BodyMetric m) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppTheme.darkCard,
      title: Text('¿Borrar ${m.type.label.toLowerCase()}?'),
      content: Text('${fmtNum(m.value)} ${m.type.unit} del ${AppDateUtils.formatMed(m.date)}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Borrar')),
      ],
    ),
  );
  if (ok == true && m.id != null) {
    await ref.read(trackingRepositoryProvider).deleteMetric(m.id!);
    ref.dataChanged();
  }
}

class _WeightSheet extends ConsumerStatefulWidget {
  const _WeightSheet();
  @override
  ConsumerState<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends ConsumerState<_WeightSheet> {
  DateTime _date = AppDateUtils.today();
  double _v = 78;

  @override
  void initState() {
    super.initState();
    final w = ref.read(bodyProvider).value?.weights;
    if (w != null && w.isNotEmpty) _v = w.last.value;
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Añadir peso',
      footer: FilledButton(
        onPressed: () async {
          await ref.read(trackingRepositoryProvider).saveMetric(
              BodyMetric(date: _date, type: BodyMetricType.weight, value: _v));
          ref.dataChanged();
          if (context.mounted) Navigator.pop(context);
        },
        child: const Text('Guardar'),
      ),
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2025),
                lastDate: AppDateUtils.today());
            if (d != null) setState(() => _date = d);
          },
          icon: const Icon(Icons.event_rounded, size: 18),
          label: Text(AppDateUtils.formatMed(_date)),
        ),
        const SizedBox(height: 14),
        Center(
          child: SizedBox(
            width: 220,
            child: NumericInput(
              value: _v,
              step: 0.1,
              decimalPlaces: 1,
              min: 30,
              max: 200,
              unit: 'kg',
              onChanged: (v) => setState(() => _v = v),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Medidas ───────────────────────────────────────────────────────────────────

class _MeasuresTab extends ConsumerWidget {
  final BodyData d;
  const _MeasuresTab(this.d);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = AppDateUtils.today();
    final types = BodyMetricType.values.where((t) => t != BodyMetricType.weight);
    final waist = d.metrics[BodyMetricType.waist] ?? const [];
    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () =>
                      showSheet(context, const MeasureSheet(monthly: false)),
                  icon: const Icon(Icons.straighten_rounded),
                  label: const Text('Cintura'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () =>
                      showSheet(context, const MeasureSheet(monthly: true)),
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: const Text('Mensual'),
                ),
              ),
            ],
          ),
        ),
        ChartCard(
          title: 'Cintura',
          subtitle: 'Semanal · junto con el peso medio dice si ganas músculo o grasa',
          child: TimeLineChart(
            unit: 'cm',
            series: [
              TimeSeries('Cintura', AppTheme.gymColor,
                  [for (final m in waist) (m.date, m.value)]),
            ],
          ),
        ),
        const SectionHeader('Perímetros'),
        for (final t in types) _metricTile(context, ref, t, today),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Text(
            'No se registra % de grasa: las básculas domésticas no son fiables. '
            'Cintura + peso medio + fotos dicen más.',
            style: TextStyle(fontSize: 12, color: AppTheme.darkMuted),
          ),
        ),
      ],
    );
  }

  Widget _metricTile(
      BuildContext context, WidgetRef ref, BodyMetricType t, DateTime today) {
    final list = d.metrics[t] ?? const [];
    final last = list.isEmpty ? null : list.last;
    final first = list.isEmpty ? null : list.first;
    final due = last == null || today.difference(last.date).inDays >= t.everyDays;
    final delta = last != null && first != null && list.length > 1
        ? last.value - first.value
        : null;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: ExpansionTile(
        shape: const Border(),
        title: Text(t.label, style: const TextStyle(fontSize: 14)),
        subtitle: Text(
          last == null
              ? 'Sin medir · cada ${t.everyDays == 7 ? 'semana' : '4 semanas'}'
              : '${AppDateUtils.formatShort(last.date)}'
                  '${delta != null ? ' · ${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} ${t.unit} desde el inicio' : ''}',
          style: TextStyle(
              fontSize: 11, color: due ? Colors.orangeAccent : AppTheme.darkMuted),
        ),
        trailing: Text(last == null ? '—' : '${fmtNum(last.value)} ${t.unit}',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        children: [
          for (final m in list.reversed)
            ListTile(
              dense: true,
              title: Text('${fmtNum(m.value)} ${t.unit}'),
              trailing: Text(AppDateUtils.formatMed(m.date),
                  style: const TextStyle(color: AppTheme.darkMuted, fontSize: 12)),
              onLongPress: () => _confirmDelete(context, ref, m),
            ),
        ],
      ),
    );
  }
}

// ── Saltos ────────────────────────────────────────────────────────────────────

const jumpColors = {
  JumpType.cmj: AppTheme.prColor,
  JumpType.attack: AppTheme.gymColor,
  JumpType.block: AppTheme.secondary,
};

class _JumpsTab extends ConsumerWidget {
  final BodyData d;
  const _JumpsTab(this.d);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jumps = d.jumps;
    final first = jumps.isEmpty ? null : jumps.first;
    final last = jumps.isEmpty ? null : jumps.last;
    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: FilledButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const JumpTestScreen())),
            icon: const Icon(Icons.add_rounded),
            label: Text(jumps.isEmpty ? 'Evaluación inicial' : 'Nueva evaluación'),
          ),
        ),
        if (last != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                for (final t in JumpType.values) ...[
                  Expanded(
                    child: StatTile(
                      label: t.short,
                      value: last.height(t) == null
                          ? '—'
                          : '${fmtNum(last.height(t))} cm',
                      sub: _delta(first, last, t),
                      color: jumpColors[t]!,
                    ),
                  ),
                  if (t != JumpType.block) const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ChartCard(
          title: 'Altura de salto',
          subtitle: 'Alcance saltando − alcance de pie · semanas 0, 4, 8 y 12',
          child: Column(
            children: [
              TimeLineChart(
                unit: 'cm',
                empty: 'Sin evaluaciones todavía.\nLa primera es la semana 0.',
                series: [
                  for (final t in JumpType.values)
                    TimeSeries(t.short, jumpColors[t]!, [
                      for (final j in jumps)
                        if (j.height(t) != null) (j.date, j.height(t)!)
                    ]),
                ],
              ),
              const SizedBox(height: 8),
              ChartLegend([
                for (final t in JumpType.values) (t.label, jumpColors[t]!)
              ]),
            ],
          ),
        ),
        const SectionHeader('Evaluaciones'),
        for (final j in jumps.reversed)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
            child: ListTile(
              title: Text(
                '${AppDateUtils.formatMed(j.date)}'
                '${j.programWeek != null ? ' · semana ${j.programWeek}' : ''}',
                style: const TextStyle(fontSize: 14),
              ),
              subtitle: Text(
                [
                  for (final t in JumpType.values)
                    if (j.height(t) != null)
                      '${t.short} ${fmtNum(j.height(t))} (${fmtNum(j.reach(t))})',
                  'de pie ${fmtNum(j.standingReach)}',
                  j.method,
                ].join(' · '),
                style: const TextStyle(fontSize: 12, color: AppTheme.darkMuted),
              ),
              onLongPress: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: AppTheme.darkCard,
                    title: const Text('¿Borrar evaluación?'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('No')),
                      TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Borrar')),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(trackingRepositoryProvider).deleteJumpTest(j.id!);
                  ref.dataChanged();
                }
              },
            ),
          ),
      ],
    );
  }

  String? _delta(JumpTest? first, JumpTest last, JumpType t) {
    if (first == null || identical(first, last)) return 'inicial';
    final a = first.height(t);
    final b = last.height(t);
    if (a == null || b == null) return null;
    final d = b - a;
    return '${d >= 0 ? '+' : ''}${fmtNum(d)} cm';
  }
}

// ── Fotos ─────────────────────────────────────────────────────────────────────

class _PhotosTab extends ConsumerStatefulWidget {
  final BodyData d;
  const _PhotosTab(this.d);
  @override
  ConsumerState<_PhotosTab> createState() => _PhotosTabState();
}

class _PhotosTabState extends ConsumerState<_PhotosTab> {
  String? _compareA;
  String? _compareB;

  @override
  Widget build(BuildContext context) {
    final photos = widget.d.photos;
    final byDate = <String, List<BodyPhoto>>{};
    for (final p in photos) {
      byDate.putIfAbsent(AppDateUtils.toIso(p.date), () => []).add(p);
    }
    final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _add(camera: true),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Cámara'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _add(camera: false),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Galería'),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: Text(
            'Cada 4 semanas. Misma luz, distancia, postura y hora. '
            'Las fotos se quedan dentro de la app.',
            style: TextStyle(fontSize: 12, color: AppTheme.darkMuted),
          ),
        ),
        if (dates.length >= 2) _compare(byDate, dates),
        for (final date in dates) ...[
          SectionHeader(AppDateUtils.formatMed(AppDateUtils.fromIso(date))),
          SizedBox(
            height: 180,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final p in byDate[date]!)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _Thumb(
                      photo: p,
                      onDelete: () async {
                        await ref.read(trackingRepositoryProvider).deletePhoto(p.id!);
                        await PhotoStorage.delete(p.path);
                        ref.dataChanged();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (dates.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(
                child: Text('Sin fotos todavía',
                    style: TextStyle(color: AppTheme.darkMuted))),
          ),
      ],
    );
  }

  Widget _compare(Map<String, List<BodyPhoto>> byDate, List<String> dates) {
    final a = _compareA ?? dates.last;
    final b = _compareB ?? dates.first;
    BodyPhoto? pick(String d, String pose) =>
        byDate[d]!.where((p) => p.pose == pose).firstOrNull;
    final poses = BodyPhoto.poses
        .where((pose) => pick(a, pose) != null || pick(b, pose) != null);
    return ChartCard(
      title: 'Comparar',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _dateDrop(dates, a, (v) => setState(() => _compareA = v))),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.arrow_forward_rounded, size: 16),
              ),
              Expanded(child: _dateDrop(dates, b, (v) => setState(() => _compareB = v))),
            ],
          ),
          const SizedBox(height: 10),
          for (final pose in poses)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(child: _comparePic(pick(a, pose))),
                  const SizedBox(width: 6),
                  Expanded(child: _comparePic(pick(b, pose))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _dateDrop(List<String> dates, String value, ValueChanged<String?> onChanged) =>
      DropdownButton<String>(
        value: value,
        isExpanded: true,
        dropdownColor: AppTheme.darkCard,
        underline: const SizedBox(),
        items: [
          for (final d in dates)
            DropdownMenuItem(
                value: d,
                child: Text(AppDateUtils.formatMed(AppDateUtils.fromIso(d)),
                    style: const TextStyle(fontSize: 13))),
        ],
        onChanged: onChanged,
      );

  Widget _comparePic(BodyPhoto? p) => AspectRatio(
        aspectRatio: 3 / 4,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: p == null
              ? Container(color: AppTheme.darkBorder)
              : Image.file(File(p.path), fit: BoxFit.cover),
        ),
      );

  Future<void> _add({required bool camera}) async {
    final pose = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final p in BodyPhoto.poses)
              ListTile(
                title: Text(p),
                onTap: () => Navigator.pop(context, p),
              ),
          ],
        ),
      ),
    );
    if (pose == null) return;
    final path = await PhotoStorage.pick(camera: camera, pose: pose);
    if (path == null) return;
    await ref.read(trackingRepositoryProvider).insertPhoto(
        BodyPhoto(date: AppDateUtils.today(), pose: pose, path: path));
    ref.dataChanged();
  }
}

class _Thumb extends StatelessWidget {
  final BodyPhoto photo;
  final VoidCallback onDelete;
  const _Thumb({required this.photo, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              backgroundColor: Colors.black,
              title: Text('${photo.pose} · ${AppDateUtils.formatMed(photo.date)}'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () {
                    onDelete();
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
            body: InteractiveViewer(
              child: Center(child: Image.file(File(photo.path))),
            ),
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Image.file(File(photo.path),
                width: 130, height: 180, fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                    width: 130, height: 180, color: AppTheme.darkBorder)),
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                child: Text(photo.pose, style: const TextStyle(fontSize: 11)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
