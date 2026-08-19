import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CalendarSourceProvider extends ChangeNotifier {
  static const _apifyTokenKey = 'cal_apify_token';
  static const _customUrlKey = 'cal_custom_url';

  String _apifyToken = '';
  String _customUrl = '';

  String get apifyToken => _apifyToken;
  String get customUrl => _customUrl;

  // Apify actor run endpoint — first 25 events free per run
  static const apifyActorUrl =
      'https://api.apify.com/v2/acts/scrapemint~forexfactory-economic-calendar/run-sync-get-dataset-items';

  CalendarSourceProvider() {
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _apifyToken = p.getString(_apifyTokenKey) ?? '';
    _customUrl = p.getString(_customUrlKey) ?? '';
    notifyListeners();
  }

  Future<void> setApifyToken(String token) async {
    _apifyToken = token.trim();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_apifyTokenKey, _apifyToken);
  }

  Future<void> setCustomUrl(String url) async {
    _customUrl = url.trim();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_customUrlKey, _customUrl);
  }
}
