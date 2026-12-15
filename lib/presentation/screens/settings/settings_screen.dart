import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/database/program_seeder.dart';
import '../../../data/notifications/notification_service.dart';
import '../../providers/program_provider.dart';
import '../../providers/providers.dart';
import '../../widgets/common/ui.dart';
import '../reminders/reminders_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(programProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        children: [
          const SectionHeader('Programa'),
          if (p != null) ...[
            ListTile(
              leading: const Icon(Icons.event_rounded),
              title: const Text('Fecha de inicio'),
              subtitle: Text(p.startDate == null
                  ? 'Sin fecha'
                  : '${AppDateUtils.formatFull(p.startDate!)} · semana 1'),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: p.startDate ?? AppDateUtils.today(),
                  firstDate: DateTime(2025),
                  lastDate: DateTime(2030),
                  helpText: 'Lunes en que empieza la semana 1',
                );
                if (d == null) return;
                await ref
                    .read(routineRepositoryProvider)
                    .updateRoutine(p.copyWith(startDate: AppDateUtils.startOfWeek(d)));
                ref.dataChanged();
              },
            ),
            ListTile(
              leading: const Icon(Icons.monitor_weight_outlined),
              title: const Text('Peso y altura iniciales'),
              subtitle: Text('${fmtNum(p.startWeight)} kg · ${fmtNum(p.heightCm)} cm'),
              onTap: () async {
                final w = TextEditingController(text: fmtNum(p.startWeight));
                final h = TextEditingController(text: fmtNum(p.heightCm));
                final ok = await showSheet<bool>(
                  context,
                  SheetScaffold(
                    title: 'Datos iniciales',
                    footer: Builder(
                      builder: (c) => FilledButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Guardar'),
                      ),
                    ),
                    children: [
                      NumberField(controller: w, label: 'Peso inicial', suffix: 'kg'),
                      const SizedBox(height: 10),
                      NumberField(controller: h, label: 'Altura', suffix: 'cm'),
                    ],
                  ),
                );
                if (ok != true) return;
                await ref.read(routineRepositoryProvider).updateRoutine(p.copyWith(
                      startWeight: parseNum(w.text),
                      heightCm: parseNum(h.text),
                    ));
                ref.dataChanged();
              },
            ),
            ListTile(
              leading: const Icon(Icons.restart_alt_rounded),
              title: const Text('Restaurar la rutina original'),
              subtitle: const Text(
                  'Vuelve a cargar el CSV del programa. El historial no se toca.'),
              onTap: () => _restore(context, ref, p.startDate),
            ),
          ],
          const SectionHeader('Avisos'),
          ListTile(
            leading: const Icon(Icons.notifications_rounded),
            title: const Text('Recordatorios'),
            subtitle: const Text('Gym, pesaje, medidas, estiramientos…'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const RemindersScreen())),
          ),
          ListTile(
            leading: const Icon(Icons.notifications_active_rounded),
            title: const Text('Probar tono de recordatorio'),
            onTap: () => NotificationService.instance.test(rest: false),
          ),
          ListTile(
            leading: const Icon(Icons.alarm_rounded),
            title: const Text('Probar campana de descanso'),
            subtitle: const Text('Suena en 5 s: bloquea el móvil para comprobarlo'),
            onTap: () {
              NotificationService.instance.test(rest: true);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Bloquea el móvil: la campana suena en 5 s')));
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              NotificationService.instance.exactAlarms
                  ? 'Avisos a la hora exacta: activados. Si aun así alguno no '
                      'llega, quita Gym Stats del ahorro de batería del móvil.'
                  : 'El móvil no permite avisos exactos: pueden llegar con '
                      'retraso. Actívalo en Ajustes del sistema › Apps › Gym '
                      'Stats › Alarmas y recordatorios.',
              style: const TextStyle(fontSize: 12, color: AppTheme.darkMuted),
            ),
          ),
          const SectionHeader('Acerca de'),
          const ListTile(
            leading: Icon(Icons.info_outline_rounded),
            title: Text('${AppConstants.appName} ${AppConstants.appVersion}'),
            subtitle: Text('Todo se guarda en el móvil, sin cuentas ni nube.'),
          ),
        ],
      ),
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref, DateTime? start) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.darkCard,
        title: const Text('¿Restaurar la rutina?'),
        content: const Text(
            'Se crea de nuevo el programa con los ejercicios del CSV original y '
            'pasa a ser el activo. Tus cambios en la rutina se pierden; las '
            'sesiones, saltos y medidas se conservan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restaurar')),
        ],
      ),
    );
    if (ok != true) return;
    final csv = await rootBundle.loadString(ProgramSeeder.csvAsset);
    final db = await ref.read(databaseHelperProvider).database;
    await db.transaction((txn) => ProgramSeeder.importToji(txn, csv,
        startDate: start ?? AppDateUtils.startOfWeek(AppDateUtils.today())));
    ref.dataChanged();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Rutina restaurada')));
    }
  }
}
