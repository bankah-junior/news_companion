import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationPrefsProvider extends ChangeNotifier {
  static const _keys = (
    preEvent: 'notif_pre_event',
    preEventMins: 'notif_pre_event_mins',
    dailyDigest: 'notif_daily_digest',
    digestHour: 'notif_digest_hour',
    digestMin: 'notif_digest_min',
    breakingNews: 'notif_breaking_news',
    sound: 'notif_sound',
    vibration: 'notif_vibration',
  );

  bool _preEvent = true;
  int _preEventMins = 15; // minutes before event
  bool _dailyDigest = true;
  int _digestHour = 7;
  int _digestMin = 0;
  bool _breakingNews = true;
  bool _sound = true;
  bool _vibration = true;

  bool get preEvent => _preEvent;
  int get preEventMins => _preEventMins;
  bool get dailyDigest => _dailyDigest;
  int get digestHour => _digestHour;
  int get digestMin => _digestMin;
  bool get breakingNews => _breakingNews;
  bool get sound => _sound;
  bool get vibration => _vibration;

  NotificationPrefsProvider() {
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _preEvent = p.getBool(_keys.preEvent) ?? true;
    _preEventMins = p.getInt(_keys.preEventMins) ?? 15;
    _dailyDigest = p.getBool(_keys.dailyDigest) ?? true;
    _digestHour = p.getInt(_keys.digestHour) ?? 7;
    _digestMin = p.getInt(_keys.digestMin) ?? 0;
    _breakingNews = p.getBool(_keys.breakingNews) ?? true;
    _sound = p.getBool(_keys.sound) ?? true;
    _vibration = p.getBool(_keys.vibration) ?? true;
    notifyListeners();
  }

  Future<void> setPreEvent(bool v) => _set(() => _preEvent = v, _keys.preEvent, v);
  Future<void> setPreEventMins(int v) => _setInt(() => _preEventMins = v, _keys.preEventMins, v);
  Future<void> setDailyDigest(bool v) => _set(() => _dailyDigest = v, _keys.dailyDigest, v);
  Future<void> setDigestTime(int hour, int min) async {
    _digestHour = hour;
    _digestMin = min;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt(_keys.digestHour, hour);
    await p.setInt(_keys.digestMin, min);
  }
  Future<void> setBreakingNews(bool v) => _set(() => _breakingNews = v, _keys.breakingNews, v);
  Future<void> setSound(bool v) => _set(() => _sound = v, _keys.sound, v);
  Future<void> setVibration(bool v) => _set(() => _vibration = v, _keys.vibration, v);

  Future<void> _set(VoidCallback apply, String key, bool val) async {
    apply();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, val);
  }

  Future<void> _setInt(VoidCallback apply, String key, int val) async {
    apply();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt(key, val);
  }
}
