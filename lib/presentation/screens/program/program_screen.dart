import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/program_calc.dart';
import '../../../domain/entities/day.dart';
import '../../../domain/entities/routine.dart';
import '../../providers/program_provider.dart';
import '../../widgets/common/ui.dart';
import '../stretch/stretch_screen.dart';
import 'day_editor_screen.dart';

class ProgramScreen extends ConsumerWidget {
  const ProgramScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(programProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Programa')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (p) => p == null
            ? const Center(child: Text('Sin programa'))
            : _Body(program: p),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final Routine program;
  const _Body({required this.program});

  @override
  Widget build(BuildContext context) {
    final week = ProgramCalc.currentWeek(program);
    final start = program.startDate;
    final end = start?.add(Duration(days: program.totalWeeks * 7 - 1));
    final days = [...program.days]
      ..sort((a, b) => (a.weekday ?? 9).compareTo(b.weekday ?? 9));

    return ListView(
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(program.name,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(program.description,
                  style: const TextStyle(fontSize: 13, color: Colors.white70)),
              const SizedBox(height: 8),
              Text(
                [
                  if (start != null && end != null)
                    '${AppDateUtils.formatMed(start)} → ${AppDateUtils.formatMed(end)}',
                  '${program.totalWeeks} semanas',
                  if (program.startWeight != null) 'inicio ${fmtNum(program.startWeight)} kg',
                  if (program.heightCm != null) '${fmtNum(program.heightCm)} cm',
                ].join(' · '),
                style: const TextStyle(fontSize: 12, color: AppTheme.darkMuted),
              ),
            ],
          ),
        ),

        const SectionHeader('Semana tipo', subtitle: 'Toca un día para ver y editar sus ejercicios'),
        for (var wd = 1; wd <= 7; wd++) _weekdayTile(context, wd, days),
        for (final d in days.where((d) => d.weekday == null)) _dayTile(context, d, null),

        const SectionHeader('Periodización'),
        for (final ph in program.phases)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ph.contains(week)
                  ? AppTheme.primary.withValues(alpha: 0.14)
                  : AppTheme.darkCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: ph.contains(week)
                      ? AppTheme.primary.withValues(alpha: 0.6)
                      : AppTheme.darkBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(ph.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(ph.weeksLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.darkMuted)),
                    ),
                    const Spacer(),
                    if (ph.contains(week))
                      const Text('AHORA',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (ph.rirOverride.isNotEmpty) 'RIR ${ph.rirOverride}',
                    if (ph.setFactor < 1) 'series ×${ph.setFactor}',
                    if (ph.legSetsCap != null) 'pierna máx. ${ph.legSetsCap} series',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12, color: AppTheme.secondary),
                ),
                const SizedBox(height: 4),
                for (final g in ph.guidanceLines)
                  Text('• $g',
                      style: const TextStyle(fontSize: 12, color: Colors.white70)),
              ],
            ),
          ),

        const SectionHeader('Estiramientos en casa',
            subtitle: 'Por la noche, fuera del entreno: no cuentan en la sesión'),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
          child: ListTile(
            leading: const Icon(Icons.self_improvement_rounded,
                color: AppTheme.secondary),
            title: const Text('Rutinas de estiramientos',
                style: TextStyle(fontSize: 14)),
            subtitle: const Text(
                'Se arma con los grupos de cada día · cadera y tobillos siempre',
                style: TextStyle(fontSize: 11, color: AppTheme.darkMuted)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const StretchScreen())),
          ),
        ),

        const SectionHeader('Nutrición y recuperación'),
        _table(const [
          ('Calorías', 'Mantenimiento o déficit ligero (según cintura y peso medio)'),
          ('Proteína', '140-160 g'),
          ('Grasas', '60-80 g'),
          ('Carbohidratos', 'El resto'),
          ('Creatina', '3-5 g/día'),
          ('Sueño', '7-9 h'),
          ('Pasos', '8.000-10.000 al día'),
          ('Cardio', 'Opcional: el jueves, caminar 30-45 min'),
        ]),

        const SectionHeader('Reglas del bloque'),
        _rule('1', 'No persigas el fallo en todo. La progresión sostenible manda.'),
        _rule('2', 'Sube volumen solo en hombro, espalda o pecho superior, y solo si vas sobrado 3-4 semanas.'),
        _rule('3', 'No cambies la rutina por una semana floja: mira tendencias de 4 semanas.'),
      ],
    );
  }

  Widget _weekdayTile(BuildContext context, int wd, List<Day> days) {
    final d = days.where((x) => x.weekday == wd).firstOrNull;
    return _dayTile(context, d, wd);
  }

  Widget _dayTile(BuildContext context, Day? d, int? wd) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: ListTile(
        onTap: d == null
            ? null
            : () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => DayEditorScreen(dayId: d.id!))),
        leading: SizedBox(
          width: 38,
          child: Text(wd == null ? '—' : AppDateUtils.weekdayShort(wd),
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: d == null ? AppTheme.darkMuted : AppTheme.gymColor)),
        ),
        title: Text(d?.name ?? 'Descanso',
            style: TextStyle(
                fontSize: 14, color: d == null ? AppTheme.darkMuted : Colors.white)),
        subtitle: d == null
            ? null
            : Text(
                [
                  if (d.durationText.isNotEmpty) d.durationText,
                  '${d.exercises.length} ejercicios',
                  if (d.isFlexible) 'voleibol lo sustituye',
                ].join(' · '),
                style: const TextStyle(fontSize: 11, color: AppTheme.darkMuted)),
        trailing: d == null ? null : const Icon(Icons.chevron_right_rounded),
      ),
    );
  }

  Widget _table(List<(String, String)> rows) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppTheme.darkCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.darkBorder),
        ),
        child: Column(
          children: [
            for (final (k, v) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(
                  children: [
                    SizedBox(
                        width: 110,
                        child: Text(k,
                            style: const TextStyle(
                                fontSize: 13, color: AppTheme.darkMuted))),
                    Expanded(
                        child: Text(v,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
          ],
        ),
      );

  Widget _rule(String n, String text) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: AppTheme.gymColor.withValues(alpha: 0.2),
              child: Text(n,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.gymColor)),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Text(text,
                    style: const TextStyle(fontSize: 13, color: Colors.white70))),
          ],
        ),
      );
}
