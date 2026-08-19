import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import '../models/market_social_article.dart';

class MarketSocialService {
  static const int sourceCount = 8;

  /// High-signal financial RSS feeds from influential sources that move markets
  static const _feeds = {
    'Bloomberg Opinion': 'https://feeds.bloomberg.com/markets/news.rss',
    'FT Markets': 'https://www.ft.com/markets?format=rss',
    'WSJ Markets': 'https://feeds.a.dj.com/rss/RSSMarketsMain.xml',
    'CNBC Markets': 'https://www.cnbc.com/id/20910258/device/rss/rss.html',
    'Seeking Alpha': 'https://seekingalpha.com/feed.xml',
    'Zero Hedge': 'https://feeds.feedburner.com/zerohedge/feed',
    'The Street': 'https://www.thestreet.com/rss/main.xml',
    'Barrons': 'https://www.barrons.com/xml/rss/3_7510.xml',
  };

  Future<List<MarketSocialArticle>> fetchFeed() async {
    final results = await Future.wait(
      _feeds.entries.map((e) => _fetchFeed(e.key, e.value)
          .catchError((_) => <MarketSocialArticle>[])),
    );
    return results.expand((l) => l).toList()
      ..sort((a, b) {
        final da = a.publishedAt, db = b.publishedAt;
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
  }

  /// Extract trending tickers + topics from a list of articles.
  /// Returns top-N as strings, mixing $TICKER mentions and hot keywords.
  List<String> extractTrending(List<MarketSocialArticle> articles) {
    final freq = <String, int>{};

    // Count $TICKER patterns from titles
    final tickerRe = RegExp(r'\$([A-Z]{1,5})\b');
    for (final a in articles) {
      for (final m in tickerRe.allMatches(a.title + ' ' + a.description)) {
        final t = m.group(1)!;
        freq['\$$t'] = (freq['\$$t'] ?? 0) + 3; // tickers weighted higher
      }
    }

    // Count high-value financial keywords
    const keywords = [
      'Fed', 'inflation', 'rate hike', 'recession', 'GDP', 'CPI', 'jobs',
      'earnings', 'rally', 'selloff', 'bull', 'bear', 'Treasury', 'yields',
      'oil', 'gold', 'crypto', 'Bitcoin', 'dollar', 'EUR/USD', 'S&P 500',
      'Nasdaq', 'Dow', 'FOMC', 'ECB', 'BOJ', 'tariffs', 'deficit',
    ];
    final allText = articles.map((a) => '${a.title} ${a.description}').join(' ');
    for (final kw in keywords) {
      final count = RegExp(kw, caseSensitive: false).allMatches(allText).length;
      if (count > 0) freq[kw] = (freq[kw] ?? 0) + count;
    }

    final sorted = freq.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(20).map((e) => e.key).toList();
  }

  Future<List<MarketSocialArticle>> _fetchFeed(String source, String url) async {
    final response = await http.get(Uri.parse(url), headers: {'User-Agent': 'Mozilla/5.0'});
    if (response.statusCode != 200) return [];
    final doc = XmlDocument.parse(response.body);
    return doc.findAllElements('item').take(15).map((item) {
      final title = _text(item, 'title');
      final desc = _stripHtml(_text(item, 'description'));
      return MarketSocialArticle(
        title: title,
        source: source,
        link: _text(item, 'link'),
        description: desc,
        publishedAt: _parseDate(_text(item, 'pubDate')),
        sentiment: _inferSentiment(title + ' ' + desc),
        tickers: _extractTickers(title + ' ' + desc),
      );
    }).toList();
  }

  Sentiment _inferSentiment(String text) {
    final t = text.toLowerCase();
    int bull = 0, bear = 0;
    for (final w in ['surge', 'rally', 'gain', 'rise', 'bull', 'up', 'high', 'growth', 'beat', 'strong']) {
      if (t.contains(w)) bull++;
    }
    for (final w in ['fall', 'drop', 'crash', 'decline', 'bear', 'down', 'loss', 'weak', 'miss', 'slump', 'recession']) {
      if (t.contains(w)) bear++;
    }
    if (bull > bear) return Sentiment.bullish;
    if (bear > bull) return Sentiment.bearish;
    return Sentiment.neutral;
  }

  List<String> _extractTickers(String text) {
    final re = RegExp(r'\$([A-Z]{1,5})\b');
    return re.allMatches(text).map((m) => '\$${m.group(1)}').toSet().toList();
  }

  DateTime? _parseDate(String s) {
    try { return DateTime.parse(s.trim()); } catch (_) {}
    try {
      final months = {'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
          'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12};
      final parts = s.replaceAll(',', '').trim().split(RegExp(r'\s+'));
      if (parts.length < 5) return null;
      final timeParts = parts[4].split(':');
      return DateTime.utc(int.parse(parts[3]), months[parts[2]] ?? 1,
          int.parse(parts[1]), int.parse(timeParts[0]), int.parse(timeParts[1]));
    } catch (_) { return null; }
  }

  String _text(XmlElement e, String tag) =>
      e.findElements(tag).firstOrNull?.innerText.trim() ?? '';

  String _stripHtml(String html) =>
      html.replaceAll(RegExp(r'<[^>]*>'), '').trim();
}
