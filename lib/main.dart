import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/database/database_helper.dart';
import 'data/database/initial_data_seeder.dart';
import 'data/database/program_seeder.dart';
import 'data/notifications/notification_service.dart';
import 'data/repositories/reminder_repository_impl.dart';
import 'presentation/providers/providers.dart';
import 'presentation/screens/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Formato de fechas en español
  await initializeDateFormatting('es_ES', null);

  // Bloquear orientación vertical en toda la app
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final prefs = await SharedPreferences.getInstance();

  // Primera ejecución: sembrar datos iniciales en la BD
  if (prefs.getBool(AppConstants.prefSeededDb) != true) {
    final db = await DatabaseHelper.instance.database;
    await InitialDataSeeder.seed(db);
    await prefs.setBool(AppConstants.prefSeededDb, true);
  }

  // Programa Toji estético (sustituye al de voleibol al actualizar a 2.2)
  await ProgramSeeder.ensureSeeded(prefs);
  await InitialDataSeeder.ensureStretchReminder(
      await DatabaseHelper.instance.database, prefs);

  // Inicializar servicio de notificaciones
  await NotificationService.instance.init();
  await NotificationService.instance.requestPermissions();
  // Reprogramar siempre: antes solo se programaban al tocar un recordatorio
  try {
    final reminders = ReminderRepositoryImpl(DatabaseHelper.instance);
    await NotificationService.instance.scheduleAll(
        await reminders.getAllReminders(),
        blacklist: await reminders.getBlacklistedMessages());
  } catch (_) {}

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const WorkoutTrackerApp(),
    ),
  );
}

class WorkoutTrackerApp extends ConsumerWidget {
  const WorkoutTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeProvider);
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const MainShell(),
    );
  }
}
