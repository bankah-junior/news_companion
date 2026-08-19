import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/notification_service.dart';
import 'services/economic_calendar_service.dart';
import 'services/news_service.dart';

const taskDailyDigest  = 'fx_daily_digest';
const taskNewsPoll     = 'fx_news_poll';

/// Top-level callback — must be a free function, not a method
@pragma('vm:entry-point')
void workmanagerDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sound     = prefs.getBool('notif_sound')     ?? true;
      final vibration = prefs.getBool('notif_vibration') ?? true;

      await NotificationService.instance.init();

      switch (taskName) {
        case taskDailyDigest:
          final enabled = prefs.getBool('notif_daily_digest') ?? true;
          if (!enabled) return true;
          final apifyToken = prefs.getString('cal_apify_token') ?? '';
          final customUrl  = prefs.getString('cal_custom_url')  ?? '';
          final events = await EconomicCalendarService()
              .fetchEvents(apifyToken: apifyToken, customUrl: customUrl);
          final today = DateTime.now();
          final todayEvents = events.where((e) {
            if (e.dateTime == null) return false;
            final d = e.dateTime!;
            return d.year == today.year &&
                d.month == today.month &&
                d.day == today.day;
          }).toList();
          final hour = prefs.getInt('notif_digest_hour') ?? 7;
          final min  = prefs.getInt('notif_digest_min')  ?? 0;
          await NotificationService.instance.scheduleDailyDigest(
            todayEvents: todayEvents,
            hour: hour,
            minute: min,
            sound: sound,
            vibration: vibration,
          );

        case taskNewsPoll:
          final enabled = prefs.getBool('notif_breaking_news') ?? true;
          if (!enabled) return true;
          final articles = await NewsService().fetchAll();
          // Only notify about articles published in the last poll window (15 min)
          final cutoff = DateTime.now().subtract(const Duration(minutes: 16));
          final fresh = articles.where((a) =>
              a.parsedDate != null && a.parsedDate!.isAfter(cutoff)).toList();
          for (final article in fresh.take(3)) {
            await NotificationService.instance.showBreakingNews(
                article, sound: sound, vibration: vibration);
          }
      }
    } catch (_) {
      // Never crash the background task
    }
    return true;
  });
}

Future<void> registerBackgroundTasks() async {
  await Workmanager().initialize(workmanagerDispatcher);

  // Daily digest — run once per day
  await Workmanager().registerPeriodicTask(
    taskDailyDigest,
    taskDailyDigest,
    frequency: const Duration(hours: 24),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
  );

  // Breaking news poll — every 15 minutes
  await Workmanager().registerPeriodicTask(
    taskNewsPoll,
    taskNewsPoll,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}
