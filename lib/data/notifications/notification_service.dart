import 'dart:math';
import 'dart:ui' show Color;
import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../core/constants/app_constants.dart';
import '../../domain/entities/reminder.dart';
import 'message_pool.dart';

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _exact = false;

  // Los canales de Android fijan su sonido al crearse: para cambiar el tono
  // hay que crear canales nuevos y borrar los antiguos.
  static const _remindersChannel = AndroidNotificationChannel(
    'recordatorios_v2',
    'Recordatorios',
    description: 'Gym, pesaje, medidas y estiramientos',
    importance: Importance.max,
    sound: RawResourceAndroidNotificationSound('gym_chime'),
    playSound: true,
    enableVibration: true,
  );
  static final _restChannel = AndroidNotificationChannel(
    'descanso_v2',
    'Fin del descanso',
    description: 'Campana al terminar el descanso entre series',
    importance: Importance.max,
    sound: const RawResourceAndroidNotificationSound('rest_bell'),
    playSound: true,
    enableVibration: true,
    vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
    audioAttributesUsage: AudioAttributesUsage.alarm,
  );
  static const _oldChannels = [
    'reminders_gym', 'reminders_cardio', 'reminders_peso_corporal',
    'reminders_medidas', 'reminders_agua', 'reminders_descanso',
    'reminders_motivacional', 'rest_timer',
  ];
  static const restNotifId = 900001;
  static const _icon = 'ic_stat_gym';
  static const _accent = Color(0xFFFF6B35);

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    // El paquete timezone arranca en UTC: sin esto los recordatorios salían
    // una hora (o dos en verano) tarde. Se busca una zona cuyo desfase
    // coincida con el del móvil, empezando por Europe/Madrid.
    final offset = DateTime.now().timeZoneOffset;
    tz.Location loc = tz.UTC;
    for (final name in const ['Europe/Madrid', 'Europe/London', 'Atlantic/Canary']) {
      final l = tz.getLocation(name);
      if (Duration(milliseconds: tz.TZDateTime.now(l).timeZoneOffset.inMilliseconds) == offset) {
        loc = l;
        break;
      }
    }
    tz.setLocalLocation(loc);

    const androidSettings = AndroidInitializationSettings(_icon);
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(
          android: androidSettings, iOS: iosSettings),
    );
    final android = _android;
    if (android != null) {
      for (final id in _oldChannels) {
        await android.deleteNotificationChannel(id);
      }
      await android.createNotificationChannel(_remindersChannel);
      await android.createNotificationChannel(_restChannel);
      _exact = await android.canScheduleExactNotifications() ?? false;
    }
    _initialized = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  AndroidScheduleMode get _mode => _exact
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  /// ¿Puede el sistema dar los avisos a la hora exacta?
  bool get exactAlarms => _exact;

  // ── Permissions ───────────────────────────────────────────────────────────

  Future<bool> requestPermissions() async {
    final android = _android;
    final granted = await android?.requestNotificationsPermission() ?? false;
    if (android != null && !_exact) {
      // Android 12: permiso de alarmas exactas (en 13+ viene concedido)
      await android.requestExactAlarmsPermission();
      _exact = await android.canScheduleExactNotifications() ?? false;
    }
    return granted;
  }

  // ── Schedule ──────────────────────────────────────────────────────────────

  /// Schedules one weekly notification per active day for [reminder].
  /// [blacklist] is a list of messages the user has blocked.
  Future<void> scheduleReminder(
    Reminder reminder, {
    List<String> blacklist = const [],
  }) async {
    await cancelReminder(reminder.id!);
    if (!reminder.isActive) return;

    final messages = MessagePool.getFiltered(
      reminder.type,
      // If postponed 3+ times, force sarcastic
      reminder.postponeCount >= 3
          ? AppConstants.personalitySarcastic
          : reminder.personality,
      blacklist,
    );

    final timeParts = reminder.scheduledTime.split(':');
    final hour = int.parse(timeParts[0]);
    final minute = int.parse(timeParts[1]);

    for (var dayIndex = 0; dayIndex < 7; dayIndex++) {
      final bit = 1 << dayIndex; // Mon=1, Tue=2 ... Sun=64
      if (reminder.activeDaysBitmask & bit == 0) continue;

      final notifId = _notifId(reminder.id!, dayIndex);
      final message = messages[Random().nextInt(messages.length)];
      final title = _titleFor(reminder.type);

      final scheduledDate = _nextOccurrence(
        weekday: dayIndex + 1, // DateTime.monday=1
        hour: hour,
        minute: minute,
      );

      await _plugin.zonedSchedule(
        notifId,
        title,
        message,
        scheduledDate,
        _reminderDetails(),
        androidScheduleMode: _mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  Future<void> cancelReminder(int reminderId) async {
    for (var dayIndex = 0; dayIndex < 7; dayIndex++) {
      await _plugin.cancel(_notifId(reminderId, dayIndex));
    }
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  NotificationDetails _reminderDetails() => NotificationDetails(
        android: AndroidNotificationDetails(
          _remindersChannel.id,
          _remindersChannel.name,
          channelDescription: _remindersChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          sound: _remindersChannel.sound,
          icon: _icon,
          color: _accent,
          category: AndroidNotificationCategory.reminder,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

  NotificationDetails _restDetails() => NotificationDetails(
        android: AndroidNotificationDetails(
          _restChannel.id,
          _restChannel.name,
          channelDescription: _restChannel.description,
          importance: Importance.max,
          priority: Priority.max,
          sound: _restChannel.sound,
          vibrationPattern: _restChannel.vibrationPattern,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          category: AndroidNotificationCategory.alarm,
          visibility: NotificationVisibility.public,
          timeoutAfter: 60000,
          icon: _icon,
          color: _accent,
        ),
      );

  // ── Descanso ──────────────────────────────────────────────────────────────

  /// Programa la campana de fin de descanso en el sistema: suena aunque la
  /// app esté en segundo plano o el móvil bloqueado.
  Future<void> scheduleRestEnd(DateTime at, String next) async {
    if (!_initialized) return;
    await _plugin.cancel(restNotifId);
    await _plugin.zonedSchedule(
      restNotifId,
      'Descanso terminado',
      next == 'Fin' ? 'Última serie hecha: a terminar' : 'Siguiente: $next',
      tz.TZDateTime.from(at, tz.local),
      _restDetails(),
      androidScheduleMode: _mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelRestEnd() async {
    if (!_initialized) return;
    await _plugin.cancel(restNotifId);
  }

  /// Para comprobar en Ajustes que los tonos suenan.
  Future<void> test({required bool rest}) async {
    if (!_initialized) return;
    if (rest) {
      await scheduleRestEnd(
          DateTime.now().add(const Duration(seconds: 5)), 'Prueba de campana');
    } else {
      await _plugin.show(900002, '💪 Gym Stats', 'Así suenan los recordatorios',
          _reminderDetails());
    }
  }

  /// Reprograma todos los recordatorios (al abrir la app).
  Future<void> scheduleAll(List<Reminder> reminders,
      {List<String> blacklist = const []}) async {
    for (final r in reminders) {
      await scheduleReminder(r, blacklist: blacklist);
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  int _notifId(int reminderId, int dayIndex) =>
      AppConstants.notifBaseId + reminderId * 10 + dayIndex;

  tz.TZDateTime _nextOccurrence({
    required int weekday,
    required int hour,
    required int minute,
  }) {
    var now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
        tz.local, now.year, now.month, now.day, hour, minute);

    // Advance to the target weekday
    while (scheduled.weekday != weekday || scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  String _titleFor(String type) {
    switch (type) {
      case AppConstants.reminderGym:
        return '💪 Gym Stats';
      case AppConstants.reminderCardio:
        return '🏃 Cardio';
      case AppConstants.reminderWeigh:
        return '⚖️ Control de peso';
      case AppConstants.reminderMeasure:
        return '📏 Medidas';
      case AppConstants.reminderStretch:
        return '🧘 Estiramientos';
      default:
        return '🔥 Gym Stats';
    }
  }

}
