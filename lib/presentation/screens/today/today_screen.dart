import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/program_calc.dart';
import '../../../domain/entities/day.dart';
import '../../../domain/entities/tracking.dart';
import '../../providers/program_provider.dart';
import '../../providers/providers.dart';
import '../../widgets/common/cardio_log_sheet.dart';
import '../../widgets/common/numeric_input.dart';
import '../../widgets/common/ui.dart';
import '../body/jump_test_screen.dart';
import '../body/measure_sheet.dart';
import '../stretch/stretch_screen.dart';
import '../settings/settings_screen.dart';
import '../workout/active_workout_screen.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(todayProvider);
    return Scaffold(
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (s) {
            if (s == null) {
              return const Center(child: Text('No hay programa cargado'));
            }
            return RefreshIndicator(
              onRefresh: () async => ref.dataChanged(),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 40),
                children: [
                  _Header(s: s),
                  _WeekStrip(s: s),
                  const SizedBox(height: 12),
                  if (s.openSession != null && s.openSessionDay != null)
                    _pad(InfoBanner(
                      icon: Icons.play_circle_fill_rounded,
                      color: AppTheme.gymColor,
                      title: '${s.openSessionDay!.name} a medias',
                      body: 'Empezaste a las '
                          '${AppDateUtils.formatTime(s.openSession!.date)}. '
                          'Toca para retomarla.',
                      action: 'Retomar',
                      onTap: () => _start(context, ref, s.openSessionDay!),
                    )),
                  _TodayCard(s: s),
                  ..._alerts(context, ref, s),
                  const SectionHeader('Hábitos de hoy'),
                  _Habits(daily: s.daily),
                  const SectionHeader('Esta semana'),
                  _WeekKpis(s: s),
                  const SectionHeader('Otro día',
                      subtitle: 'Si cambias el orden de la semana'),
                  for (final d in s.program.days)
                    if (d.id != s.today?.id) _DayTile(day: d),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _alerts(BuildContext context, WidgetRef ref, TodayState s) {
    final out = <Widget>[];
    if (s.jumpEvalDue) {
      final initial = s.lastJump == null;
      out.add(_pad(InfoBanner(
        icon: Icons.height_rounded,
        color: AppTheme.prColor,
        title: initial
            ? 'Primera misión: medir el salto (semana 0)'
            : 'Semana ${s.week}: toca evaluar el salto',
        body: 'Salto parado, ataque y bloqueo. Mismo brazo, superficie y aproximación.',
        action: 'Medir',
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const JumpTestScreen())),
      )));
    }
    if (!s.weighedToday) out.add(_pad(const _QuickWeight()));
    if (s.waistDue) {
      out.add(_pad(InfoBanner(
        icon: Icons.straighten_rounded,
        title: 'Cintura semanal pendiente',
        body: 'Por la mañana, a la altura del ombligo, sin apretar. '
            'Si te pesas en la báscula del gym, apunta también el % de grasa.',
        action: 'Medir',
        onTap: () => showSheet(context, const MeasureSheet(monthly: false)),
      )));
    }
    // Cada 4 semanas: perímetros y fotos
    if (s.monthlyMeasuresDue) {
      out.add(_pad(InfoBanner(
        icon: Icons.photo_camera_front_rounded,
        color: AppTheme.secondary,
        title: 'Medidas y fotos del mes',
        body: 'Pecho, hombros, brazo, muslo y fotos con la misma luz y postura.',
        action: 'Medir',
        onTap: () => showSheet(context, const MeasureSheet(monthly: true)),
      )));
    }
    return out;
  }

  static Widget _pad(Widget w) =>
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: w);
}

Future<void> _start(BuildContext context, WidgetRef ref, Day day) async {
  await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => ActiveWorkoutScreen(dayId: day.id!, dayName: day.name),
    ),
  );
  ref.dataChanged();
}

// ── Cabecera ──────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final TodayState s;
  const _Header({required this.s});

  @override
  Widget build(BuildContext context) {
    final p = s.phase;
    String title;
    if (s.beforeStart) {
      title = 'Empieza el ${AppDateUtils.formatShort(s.program.startDate!)}';
    } else if (s.finished) {
      title = 'Bloque terminado';
    } else {
      title = 'Semana ${s.week} de ${s.program.totalWeeks}';
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.program.name.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.gymColor)),
                const SizedBox(height: 4),
                Text(title,
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(AppDateUtils.formatFull(DateTime.now()),
                    style: const TextStyle(
                        fontSize: 13, color: AppTheme.darkMuted)),
                if (p != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (p.setFactor < 1
                              ? Colors.orangeAccent
                              : AppTheme.primary)
                          .withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${p.name}${p.rirOverride.isNotEmpty ? ' · RIR ${p.rirOverride}' : ''}'
                      '${p.setFactor < 1 ? ' · menos series' : ''}',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.setFactor < 1
                              ? Colors.orangeAccent
                              : AppTheme.primary),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: AppTheme.darkMuted),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
    );
  }
}

// ── Semana L-D ────────────────────────────────────────────────────────────────

class _WeekStrip extends StatelessWidget {
  final TodayState s;
  const _WeekStrip({required this.s});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final d in s.weekStrip)
            Expanded(
              child: Column(
                children: [
                  Text(AppDateUtils.weekdayShort(d.date.weekday)[0],
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: d.status == DayStatus.today
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: d.status == DayStatus.today
                              ? Colors.white
                              : AppTheme.darkMuted)),
                  const SizedBox(height: 6),
                  _dot(d),
                  const SizedBox(height: 4),
                  Text(_short(d.day),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: const TextStyle(
                          fontSize: 9, color: AppTheme.darkMuted)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _short(Day? d) {
    if (d == null) return 'Libre';
    final n = d.name.toLowerCase();
    if (n.startsWith('push')) return 'Push';
    if (n.startsWith('pull')) return 'Pull';
    if (n.startsWith('legs a')) return 'Legs A';
    if (n.startsWith('legs b')) return 'Legs B';
    if (n.startsWith('upper')) return 'Upper';
    if (n.contains('cardio')) return 'Cardio';
    return d.name.split(' ').first;
  }

  Widget _dot(WeekDayStatus d) {
    final (Color bg, Color border, Widget? child) = switch (d.status) {
      DayStatus.done => (
          AppTheme.primary,
          AppTheme.primary,
          const Icon(Icons.check_rounded, size: 16, color: Colors.white)
        ),
      DayStatus.today => (
          AppTheme.gymColor.withValues(alpha: 0.25),
          AppTheme.gymColor,
          null
        ),
      DayStatus.missed => (
          AppTheme.errorColor.withValues(alpha: 0.12),
          AppTheme.errorColor.withValues(alpha: 0.5),
          const Icon(Icons.close_rounded, size: 14, color: AppTheme.errorColor)
        ),
      DayStatus.upcoming => (Colors.transparent, AppTheme.darkBorder, null),
      DayStatus.rest => (
          Colors.transparent,
          Colors.transparent,
          const Icon(Icons.bedtime_outlined, size: 14, color: AppTheme.darkMuted)
        ),
    };
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
      ),
      child: Center(child: child),
    );
  }
}

// ── Sesión de hoy ─────────────────────────────────────────────────────────────

class _TodayCard extends ConsumerWidget {
  final TodayState s;
  const _TodayCard({required this.s});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = s.today;
    if (day == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: _shell(
          color: AppTheme.secondary,
          tag: 'HOY',
          title: 'Descanso',
          subtitle: 'Recupera. Si te apetece moverte, que sea suave.',
          actions: [
            OutlinedButton.icon(
              onPressed: () => showSheet(context,
                  const CardioLogSheet(initialModality: CardioModality.treadmill)),
              icon: const Icon(Icons.directions_walk_rounded),
              label: const Text('Registrar actividad'),
            ),
          ],
        ),
      );
    }

    final strength = day.exercises.where((e) => e.isStrength).length;
    final sets = day.exercises
        .where((e) => !e.isOptional && !e.isCardio)
        .fold<int>(0, (a, e) => a + ProgramCalc.prescribe(e, day, s.phase).sets);
    final subtitle = [
      if (day.durationText.isNotEmpty) day.durationText,
      '${day.exercises.length} ejercicios',
      if (strength > 0) '$sets series',
    ].join(' · ');

    final actions = <Widget>[];
    if (s.todayDone) {
      actions.add(OutlinedButton.icon(
        onPressed: () => _start(context, ref, day),
        icon: const Icon(Icons.replay_rounded),
        label: const Text('Otra sesión'),
      ));
    } else if (day.isFlexible) {
      actions.addAll([
        FilledButton.icon(
          onPressed: () => _start(context, ref, day),
          icon: const Icon(Icons.directions_run_rounded),
          label: const Text('Cardio + movilidad'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => showSheet(context, const CardioLogSheet()),
          icon: const Icon(Icons.sports_volleyball_rounded),
          label: const Text('Hoy juego voleibol'),
        ),
      ]);
    } else {
      actions.add(FilledButton.icon(
        onPressed: () => _start(context, ref, day),
        icon: const Icon(Icons.play_arrow_rounded, size: 22),
        label: const Text('Empezar entrenamiento'),
      ));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: _shell(
        color: s.todayDone ? AppTheme.primary : AppTheme.gymColor,
        tag: s.todayDone ? 'HECHO ✓' : 'HOY TOCA',
        title: day.name,
        subtitle: subtitle,
        extra: [
          if (day.isFlexible && !s.todayDone)
            const Text('Si juegas, el partido sustituye al cardio: no hagas las dos cosas.',
                style: TextStyle(fontSize: 12, color: Colors.white70)),
          if (s.intenseVolleyballYesterday &&
              day.exercises.any((e) => e.isJump))
            const Text('Ayer pachanga intensa: los saltos vienen recortados.',
                style: TextStyle(fontSize: 12, color: AppTheme.prColor)),
        ],
        actions: actions,
      ),
    );
  }

  Widget _shell({
    required Color color,
    required String tag,
    required String title,
    required String subtitle,
    List<Widget> extra = const [],
    List<Widget> actions = const [],
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.08)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(tag,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: color,
                      letterSpacing: 1.2)),
            ),
          ),
          const SizedBox(height: 10),
          Text(title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(subtitle,
              style: const TextStyle(fontSize: 13, color: AppTheme.darkMuted)),
          for (final e in extra) ...[const SizedBox(height: 6), e],
          if (actions.isNotEmpty) const SizedBox(height: 16),
          ...actions,
        ],
      ),
    );
  }
}

// ── Peso rápido ───────────────────────────────────────────────────────────────

class _QuickWeight extends ConsumerStatefulWidget {
  const _QuickWeight();
  @override
  ConsumerState<_QuickWeight> createState() => _QuickWeightState();
}

class _QuickWeightState extends ConsumerState<_QuickWeight> {
  double? _value;

  @override
  void initState() {
    super.initState();
    ref.read(trackingRepositoryProvider).getMetrics(BodyMetricType.weight).then((w) {
      if (!mounted) return;
      final s = ref.read(todayProvider).value;
      setState(() => _value = w.isNotEmpty ? w.last.value : (s?.program.startWeight ?? 78));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppTheme.darkCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.darkBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.monitor_weight_outlined, color: AppTheme.secondary),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Peso de hoy\nen ayunas, tras el baño',
                style: TextStyle(fontSize: 12, color: Colors.white70)),
          ),
          if (_value != null)
            SizedBox(
              width: 140,
              child: NumericInput(
                value: _value!,
                step: 0.1,
                decimalPlaces: 1,
                min: 30,
                max: 200,
                compact: true,
                unit: 'kg',
                onChanged: (v) => setState(() => _value = v),
              ),
            ),
          const SizedBox(width: 6),
          IconButton.filled(
            onPressed: _value == null
                ? null
                : () async {
                    await ref.read(trackingRepositoryProvider).saveMetric(
                        BodyMetric(
                            date: AppDateUtils.today(),
                            type: BodyMetricType.weight,
                            value: _value!));
                    ref.dataChanged();
                  },
            icon: const Icon(Icons.check_rounded),
          ),
        ],
      ),
    );
  }
}

// ── Hábitos ───────────────────────────────────────────────────────────────────

class _Habits extends ConsumerWidget {
  final DailyLog daily;
  const _Habits({required this.daily});

  Future<void> _save(WidgetRef ref, DailyLog d) async {
    await ref.read(trackingRepositoryProvider).saveDaily(d);
    ref.dataChanged();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _HabitChip(
              icon: Icons.science_outlined,
              label: 'Creatina',
              sub: '3-5 g',
              on: daily.creatineOk,
              onTap: () => _save(ref, daily.copyWith(creatineOk: !daily.creatineOk)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _HabitChip(
              icon: Icons.egg_alt_outlined,
              label: 'Proteína',
              sub: '140-170 g',
              on: daily.proteinOk,
              onTap: () => _save(ref, daily.copyWith(proteinOk: !daily.proteinOk)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _HabitChip(
              icon: Icons.bedtime_outlined,
              label: daily.sleepHours == null
                  ? 'Sueño'
                  : '${fmtNum(daily.sleepHours)} h',
              sub: '7-9 h',
              on: (daily.sleepHours ?? 0) >= 7,
              onTap: () async {
                final h = await showSheet<double>(
                    context, _SleepSheet(initial: daily.sleepHours ?? 7.5));
                if (h != null) await _save(ref, daily.copyWith(sleepHours: h));
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Consumer(builder: (context, ref, _) {
              final t = ref.watch(tonightStretchProvider).value;
              return _HabitChip(
                icon: Icons.self_improvement_rounded,
                label: 'Estirar',
                sub: t?.routine.durationLabel ?? 'en casa',
                on: t?.daily.stretchDone ?? false,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const StretchScreen())),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _HabitChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final bool on;
  final VoidCallback onTap;
  const _HabitChip(
      {required this.icon,
      required this.label,
      required this.sub,
      required this.on,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = on ? AppTheme.cardioColor : AppTheme.darkMuted;
    return Material(
      color: on ? AppTheme.cardioColor.withValues(alpha: 0.15) : AppTheme.darkCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: on
                    ? AppTheme.cardioColor.withValues(alpha: 0.5)
                    : AppTheme.darkBorder),
          ),
          child: Column(
            children: [
              Icon(on ? Icons.check_circle_rounded : icon, color: c, size: 22),
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: on ? Colors.white : Colors.white70)),
              Text(sub,
                  style: const TextStyle(fontSize: 10, color: AppTheme.darkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SleepSheet extends StatefulWidget {
  final double initial;
  const _SleepSheet({required this.initial});
  @override
  State<_SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends State<_SleepSheet> {
  late double _h = widget.initial;
  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: 'Horas de sueño',
      footer: FilledButton(
        onPressed: () => Navigator.pop(context, _h),
        child: const Text('Guardar'),
      ),
      children: [
        Center(
          child: SizedBox(
            width: 200,
            child: NumericInput(
              value: _h,
              step: 0.5,
              decimalPlaces: 1,
              max: 16,
              unit: 'h',
              onChanged: (v) => setState(() => _h = v),
            ),
          ),
        ),
      ],
    );
  }
}

// ── KPIs de la semana ─────────────────────────────────────────────────────────

class _WeekKpis extends StatelessWidget {
  final TodayState s;
  const _WeekKpis({required this.s});

  @override
  Widget build(BuildContext context) {
    final start = s.program.startWeight;
    final avg = s.weightAvg7d;
    String? diff;
    if (avg != null && start != null) {
      final d = avg - start;
      diff = '${d >= 0 ? '+' : ''}${d.toStringAsFixed(1)} kg vs inicio';
    }
    final waist = s.waist;
    String? waistDiff;
    if (waist != null && s.waistStart != null && waist.value != s.waistStart) {
      final d = waist.value - s.waistStart!;
      waistDiff = '${d >= 0 ? '+' : ''}${d.toStringAsFixed(1)} cm vs inicio';
    } else if (waist != null) {
      waistDiff = AppDateUtils.formatShort(waist.date);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: StatGrid(
        children: [
          StatTile(
            label: 'Sesiones',
            value: '${s.doneThisWeek}/${s.plannedThisWeek}',
            sub: 'gimnasio',
            icon: Icons.fitness_center_rounded,
            color: AppTheme.gymColor,
          ),
          StatTile(
            label: 'Cardio',
            value: '${s.cardioMinutesThisWeek} min',
            sub: 'opcional · prioriza los pasos',
            icon: Icons.favorite_outline_rounded,
            color: s.cardioMinutesThisWeek > 0
                ? AppTheme.cardioColor
                : AppTheme.darkMuted,
          ),
          StatTile(
            label: 'Peso medio 7 días',
            value: avg == null ? '—' : '${avg.toStringAsFixed(1)} kg',
            sub: diff ?? 'pésate 4-7 días/semana',
            icon: Icons.monitor_weight_outlined,
            color: AppTheme.secondary,
          ),
          StatTile(
            label: 'Cintura',
            value: waist == null ? 'Pendiente' : '${fmtNum(waist.value)} cm',
            sub: waistDiff ?? 'mídela cada semana',
            icon: Icons.straighten_rounded,
            color: AppTheme.prColor,
          ),
        ],
      ),
    );
  }
}

class _DayTile extends ConsumerWidget {
  final Day day;
  const _DayTile({required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: ListTile(
        onTap: () => _start(context, ref, day),
        dense: true,
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: AppTheme.darkBorder,
          child: Text(
              day.weekday == null ? '·' : AppDateUtils.weekdayShort(day.weekday!)[0],
              style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ),
        title: Text(day.name, style: const TextStyle(fontSize: 14)),
        subtitle: Text('${day.exercises.length} ejercicios',
            style: const TextStyle(fontSize: 11, color: AppTheme.darkMuted)),
        trailing: const Icon(Icons.play_arrow_rounded, color: AppTheme.darkMuted),
      ),
    );
  }
}
