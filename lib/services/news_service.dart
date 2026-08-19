import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import '../models/news_article.dart';

class NewsService {
  static const _feeds = {
    'Reuters': 'https://feeds.reuters.com/reuters/businessNews',
    'MarketWatch': 'https://feeds.marketwatch.com/marketwatch/topstories/',
    'Investing.com': 'https://www.investing.com/rss/news.rss',
  };

  Future<List<NewsArticle>> fetchAll() async {
    final results = await Future.wait(
      _feeds.entries.map((e) => _fetchFeed(e.key, e.value)
          .catchError((_) => <NewsArticle>[])),
    );
    return results.expand((l) => l).toList()
      ..sort((a, b) {
        final da = a.parsedDate, db = b.parsedDate;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
  }

  Future<List<NewsArticle>> _fetchFeed(String source, String url) async {
    final response = await http.get(Uri.parse(url), headers: {'User-Agent': 'Mozilla/5.0'});
    if (response.statusCode != 200) return [];
    final doc = XmlDocument.parse(response.body);
    return doc.findAllElements('item').map((item) {
      final pubDate = _text(item, 'pubDate');
      return NewsArticle(
        title: _text(item, 'title'),
        source: source,
        link: _text(item, 'link'),
        pubDate: pubDate,
        description: _stripHtml(_text(item, 'description')),
        parsedDate: _parseRssDate(pubDate),
      );
    }).toList();
  }

  /// Parses RFC 822 date: "Thu, 11 Jun 2026 01:00:00 +0000"
  static DateTime? _parseRssDate(String s) {
    try {
      return DateTime.parse(s.trim());
    } catch (_) {}
    try {
      // fallback: manual RFC 822
      final months = {
        'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
        'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12
      };
      final parts = s.replaceAll(',', '').trim().split(RegExp(r'\s+'));
      // parts: [dow, dd, MMM, yyyy, HH:mm:ss, tz]
      if (parts.length < 5) return null;
      final day = int.parse(parts[1]);
      final month = months[parts[2]] ?? 1;
      final year = int.parse(parts[3]);
      final timeParts = parts[4].split(':');
      return DateTime.utc(year, month, day,
          int.parse(timeParts[0]), int.parse(timeParts[1]));
    } catch (_) {
      return null;
    }
  }

  String _text(XmlElement e, String tag) =>
      e.findElements(tag).firstOrNull?.innerText.trim() ?? '';

  String _stripHtml(String html) =>
      html.replaceAll(RegExp(r'<[^>]*>'), '').trim();
}
