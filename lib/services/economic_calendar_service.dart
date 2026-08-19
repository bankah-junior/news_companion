import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import '../models/economic_event.dart';

class EconomicCalendarService {
  static const _thisWeekUrl =
      'https://nfs.faireconomy.media/ff_calendar_thisweek.xml';
  static const _lastWeekUrl =
      'https://nfs.faireconomy.media/ff_calendar_lastweek.xml';

  /// Fetch with fallback chain:
  /// 1. faireconomy.media XML (free, no auth)
  /// 2. Apify scraper JSON (free 25 events/run, needs token)
  /// 3. Custom self-hosted URL (user-provided)
  Future<List<EconomicEvent>> fetchEvents({
    String apifyToken = '',
    String customUrl = '',
  }) async {
    // Source 1: faireconomy XML (this week + last week merged)
    final xmlResults = await Future.wait([
      _fetchXml(_thisWeekUrl),
      _fetchXml(_lastWeekUrl),
    ]);
    final xmlEvents = xmlResults.expand((l) => l).toList();
    if (xmlEvents.isNotEmpty) return _dedup(xmlEvents);

    // Source 2: Apify JSON
    if (apifyToken.isNotEmpty) {
      final apifyEvents = await _fetchApify(apifyToken);
      if (apifyEvents.isNotEmpty) return _dedup(apifyEvents);
    }

    // Source 3: Custom URL (self-hosted Flask/JSON API)
    if (customUrl.isNotEmpty) {
      final customEvents = await _fetchCustom(customUrl);
      if (customEvents.isNotEmpty) return _dedup(customEvents);
    }

    return [];
  }

  // ── Source 1: faireconomy XML ───────────────────────────────────────────────

  Future<List<EconomicEvent>> _fetchXml(String url) async {
    try {
      final res = await http
          .get(Uri.parse(url), headers: {'User-Agent': 'Mozilla/5.0'})
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final doc = XmlDocument.parse(res.body);
      return doc.findAllElements('event').map((e) {
        final dateStr = _text(e, 'date'); // "MM-dd-yyyy"
        return EconomicEvent(
          time: '$dateStr ${_text(e, 'time')}',
          currency: _text(e, 'country'),
          impact: _text(e, 'impact'),
          title: _text(e, 'title'),
          forecast: _text(e, 'forecast'),
          previous: _text(e, 'previous'),
          actual: _text(e, 'actual'),
          dateTime: _parseMDY(dateStr),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  // ── Source 2: Apify JSON ────────────────────────────────────────────────────

  Future<List<EconomicEvent>> _fetchApify(String token) async {
    try {
      final uri = Uri.parse(
        'https://api.apify.com/v2/acts/scrapemint~forexfactory-economic-calendar'
        '/run-sync-get-dataset-items?token=$token&format=json',
      );
      final res = await http
          .post(uri, headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 30)); // Apify runs take longer
      if (res.statusCode != 200 && res.statusCode != 201) return [];
      final list = jsonDecode(res.body) as List;
      return list.map((item) {
        final dateStr = item['date'] as String? ?? '';
        return EconomicEvent(
          time: '$dateStr ${item['time'] ?? ''}',
          currency: item['currency'] as String? ?? '',
          impact: item['impact'] as String? ?? '',
          title: item['name'] as String? ?? item['title'] as String? ?? '',
          forecast: item['forecast'] as String? ?? '',
          previous: item['previous'] as String? ?? '',
          actual: item['actual'] as String? ?? '',
          dateTime: DateTime.tryParse(dateStr),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  // ── Source 3: Custom / self-hosted JSON API ─────────────────────────────────
  // Expects JSON array of objects with keys: date, time, currency, impact,
  // title, forecast, previous, actual

  Future<List<EconomicEvent>> _fetchCustom(String url) async {
    try {
      final res = await http
          .get(Uri.parse(url), headers: {'User-Agent': 'Mozilla/5.0'})
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return [];
      final list = jsonDecode(res.body) as List;
      return list.map((item) {
        final dateStr = item['date'] as String? ?? '';
        return EconomicEvent(
          time: '$dateStr ${item['time'] ?? ''}',
          currency: item['currency'] as String? ?? '',
          impact: item['impact'] as String? ?? '',
          title: item['title'] as String? ?? item['name'] as String? ?? '',
          forecast: item['forecast'] as String? ?? '',
          previous: item['previous'] as String? ?? '',
          actual: item['actual'] as String? ?? '',
          dateTime: DateTime.tryParse(dateStr),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  List<EconomicEvent> _dedup(List<EconomicEvent> events) {
    final seen = <String>{};
    return events
        .where((e) => seen.add('${e.currency}|${e.time}|${e.title}'))
        .toList()
      ..sort((a, b) {
        final da = a.dateTime, db = b.dateTime;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });
  }

  /// Parses "MM-dd-yyyy"
  DateTime? _parseMDY(String s) {
    try {
      final p = s.split('-');
      if (p.length != 3) return null;
      return DateTime(int.parse(p[2]), int.parse(p[0]), int.parse(p[1]));
    } catch (_) {
      return null;
    }
  }

  String _text(XmlElement e, String tag) =>
      e.findElements(tag).firstOrNull?.innerText.trim() ?? '';
}
