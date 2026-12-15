import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/data/exercise_guides.dart';
import '../../../core/theme/app_theme.dart';
import '../common/ui.dart';
import 'muscle_map.dart';

/// Abre la ficha de técnica de un ejercicio.
Future<void> showExerciseHelp(BuildContext context, String name, String muscleGroup) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (_, controller) =>
            _HelpBody(name: name, muscleGroup: muscleGroup, controller: controller),
      ),
    );

/// Botón «?» de los ejercicios.
class ExerciseHelpButton extends StatelessWidget {
  final String name;
  final String muscleGroup;
  final double size;
  const ExerciseHelpButton(
      {super.key, required this.name, required this.muscleGroup, this.size = 20});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Cómo se hace',
        visualDensity: VisualDensity.compact,
        icon: Icon(Icons.help_outline_rounded, size: size, color: AppTheme.secondary),
        onPressed: () => showExerciseHelp(context, name, muscleGroup),
      );
}

class _HelpBody extends StatelessWidget {
  final String name;
  final String muscleGroup;
  final ScrollController controller;
  const _HelpBody(
      {required this.name, required this.muscleGroup, required this.controller});

  @override
  Widget build(BuildContext context) {
    final g = guideFor(name, muscleGroup);
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: AppTheme.darkBorder, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(height: 14),
        Text(name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.darkCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.darkBorder),
          ),
          child: Column(
            children: [
              MuscleMap(primary: g.primary, secondary: g.secondary, height: 210),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in g.primary) _MusChip(musLabels[m]!, true),
                  for (final m in g.secondary) _MusChip(musLabels[m]!, false),
                ],
              ),
            ],
          ),
        ),
        const FieldLabel('Colocación'),
        Text(g.setup, style: const TextStyle(fontSize: 14, color: Colors.white70, height: 1.4)),
        const FieldLabel('Ejecución'),
        for (var i = 0; i < g.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: AppTheme.gymColor.withValues(alpha: 0.2),
                  child: Text('${i + 1}',
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.gymColor)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(g.steps[i],
                      style: const TextStyle(fontSize: 14, height: 1.4)),
                ),
              ],
            ),
          ),
        if (g.cues.isNotEmpty) ...[
          const FieldLabel('Claves'),
          for (final c in g.cues)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('✓ $c',
                  style: const TextStyle(fontSize: 14, color: AppTheme.cardioColor)),
            ),
        ],
        if (g.mistake.isNotEmpty) ...[
          const FieldLabel('Error típico'),
          Text('✗ ${g.mistake}',
              style: const TextStyle(fontSize: 14, color: AppTheme.errorColor, height: 1.4)),
        ],
        const SizedBox(height: 20),
        FilledButton.tonalIcon(
          onPressed: () => _openVideo(context, g.videoQuery ?? name),
          icon: const Icon(Icons.play_circle_outline_rounded),
          label: const Text('Ver vídeo de la técnica'),
        ),
        const SizedBox(height: 6),
        const Text(
          'Abre YouTube con la búsqueda del ejercicio.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: AppTheme.darkMuted),
        ),
      ],
    );
  }

  Future<void> _openVideo(BuildContext context, String query) async {
    final uri = Uri.https('www.youtube.com', '/results',
        {'search_query': 'como hacer $query técnica'});
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir YouTube')));
    }
  }
}

class _MusChip extends StatelessWidget {
  final String label;
  final bool primary;
  const _MusChip(this.label, this.primary);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.gymColor.withValues(alpha: primary ? 0.9 : 0.25),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: primary ? FontWeight.w700 : FontWeight.w500,
                color: primary ? Colors.black : Colors.white)),
      );
}
