import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/economic_event.dart';
import '../models/news_article.dart';

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();

  // Channel IDs
  static const _chCalendar = 'calendar_alerts';
  static const _chDigest   = 'daily_digest';
  static const _chNews     = 'breaking_news';

  // Notification IDs
  static const _idDigest = 1000;
  static const _idNewsBase = 2000;

  Future<void> init() async {
    tz_data.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // Create Android channels
    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(AndroidNotificationChannel(
      _chCalendar, 'Calendar Alerts',
      description: 'Alerts before high-impact economic events',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 200, 100, 200]),
    ));
    await androidPlugin?.createNotificationChannel(AndroidNotificationChannel(
      _chDigest, 'Daily Digest',
      description: "Morning summary of today's high-impact events",
      importance: Importance.defaultImportance,
      playSound: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 300]),
    ));
    await androidPlugin?.createNotificationChannel(AndroidNotificationChannel(
      _chNews, 'Breaking News',
      description: 'Breaking financial news alerts',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 100, 50, 100, 50, 100]),
    ));
  }

  Future<bool> requestPermission() async {
    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    return await androidPlugin?.requestNotificationsPermission() ?? false;
  }

  // ── Pre-event alert ───────────────────────────────────────────────────────

  Future<void> scheduleEventAlert(
    EconomicEvent event, {
    required int minutesBefore,
    required bool sound,
    required bool vibration,
  }) async {
    if (event.dateTime == null) return;

    // Parse time from event.time string e.g. "06-11-2026 8:30am"
    final scheduledTime = _parseEventDateTime(event);
    if (scheduledTime == null) return;

    final alertTime = scheduledTime.subtract(Duration(minutes: minutesBefore));
    if (alertTime.isBefore(DateTime.now())) return;

    final id = event.title.hashCode.abs() % 9000 + 100;

    await _plugin.zonedSchedule(
      id,
      '⚠️ ${event.currency} ${event.title} in ${minutesBefore}min',
      'Forecast: ${event.forecast.isNotEmpty ? event.forecast : 'N/A'}'
      '  |  Previous: ${event.previous.isNotEmpty ? event.previous : 'N/A'}',
      tz.TZDateTime.from(alertTime, tz.local),
      _details(_chCalendar, sound: sound, vibration: vibration,
          vibPattern: Int64List.fromList([0, 200, 100, 200])),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: null,
    );
  }

  Future<void> cancelEventAlert(EconomicEvent event) async {
    final id = event.title.hashCode.abs() % 9000 + 100;
    await _plugin.cancel(id);
  }

  // ── Daily digest ──────────────────────────────────────────────────────────

  Future<void> scheduleDailyDigest({
    required List<EconomicEvent> todayEvents,
    required int hour,
    required int minute,
    required bool sound,
    required bool vibration,
  }) async {
    await _plugin.cancel(_idDigest);

    final highImpact = todayEvents
        .where((e) => e.impact.toLowerCase() == 'high')
        .toList();

    if (highImpact.isEmpty) return;

    final lines = highImpact.take(5)
        .map((e) => '🔴 ${e.currency} — ${e.title}')
        .join('\n');

    final now = DateTime.now();
    var scheduled = DateTime(now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      _idDigest,
      'Today\'s High-Impact Events (${highImpact.length})',
      lines,
      tz.TZDateTime.from(scheduled, tz.local),
      _details(_chDigest,
          sound: sound, vibration: vibration,
          vibPattern: Int64List.fromList([0, 300]),
          styleInfo: BigTextStyleInformation(lines)),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
    );
  }

  Future<void> cancelDailyDigest() => _plugin.cancel(_idDigest);

  // ── Breaking news ─────────────────────────────────────────────────────────

  Future<void> showBreakingNews(
    NewsArticle article, {
    required bool sound,
    required bool vibration,
  }) async {
    final id = _idNewsBase + article.title.hashCode.abs() % 1000;
    await _plugin.show(
      id,
      '🚨 ${article.title}',
      '${article.source} · ${_timeAgo(article.parsedDate)}',
      _details(_chNews,
          sound: sound, vibration: vibration,
          vibPattern: Int64List.fromList([0, 100, 50, 100, 50, 100])),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  NotificationDetails _details(
    String channelId, {
    required bool sound,
    required bool vibration,
    Int64List? vibPattern,
    StyleInformation? styleInfo,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelId,
        importance: Importance.high,
        priority: Priority.high,
        playSound: sound,
        enableVibration: vibration,
        vibrationPattern: vibration ? vibPattern : null,
        styleInformation: styleInfo,
      ),
      iOS: DarwinNotificationDetails(presentSound: sound),
    );
  }

  DateTime? _parseEventDateTime(EconomicEvent event) {
    try {
      // event.time = "MM-dd-yyyy HH:mmam/pm"  e.g. "06-11-2026 8:30am"
      final parts = event.time.split(' ');
      if (parts.length < 2) return null;
      final dateParts = parts[0].split('-');
      if (dateParts.length != 3) return null;
      final timeStr = parts[1].toLowerCase();
      final isPm = timeStr.endsWith('pm');
      final timeParts = timeStr.replaceAll(RegExp(r'[apm]'), '').split(':');
      var hour = int.parse(timeParts[0]);
      final min = timeParts.length > 1 ? int.parse(timeParts[1]) : 0;
      if (isPm && hour != 12) hour += 12;
      if (!isPm && hour == 12) hour = 0;
      return DateTime(
        int.parse(dateParts[2]), int.parse(dateParts[0]), int.parse(dateParts[1]),
        hour, min,
      );
    } catch (_) {
      return null;
    }
  }

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}
