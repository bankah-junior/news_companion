import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/market_social_article.dart';

class StockTwitsService {
  static const _base = 'https://api.stocktwits.com/api/2';
  static const _headers = {'User-Agent': 'Mozilla/5.0'};

  /// Returns list of trending ticker symbols e.g. ['AAPL', 'TSLA', ...]
  Future<List<String>> fetchTrendingSymbols() async {
    try {
      final res = await http
          .get(Uri.parse('$_base/trending/symbols.json'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      final symbols = data['symbols'] as List? ?? [];
      return symbols.map((s) => s['symbol'] as String).toList();
    } catch (_) {
      return [];
    }
  }

  /// Returns trending posts (global stream)
  Future<List<MarketSocialArticle>> fetchTrendingStream() async {
    try {
      final res = await http
          .get(Uri.parse('$_base/streams/trending.json'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      return _parseMessages(data['messages'] ?? []);
    } catch (_) {
      return [];
    }
  }

  /// Returns posts for a specific symbol e.g. 'AAPL'
  Future<List<MarketSocialArticle>> fetchSymbolStream(String symbol) async {
    try {
      final res = await http
          .get(Uri.parse('$_base/streams/symbol/$symbol.json'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      return _parseMessages(data['messages'] ?? []);
    } catch (_) {
      return [];
    }
  }

  List<MarketSocialArticle> _parseMessages(List<dynamic> messages) {
    return messages.map((m) {
      final user = m['user'] as Map? ?? {};
      final entities = m['entities'] as Map? ?? {};
      final sentimentRaw = m['entities']?['sentiment']?['basic'] as String?;
      final sentiment = switch (sentimentRaw?.toLowerCase()) {
        'bullish' => Sentiment.bullish,
        'bearish' => Sentiment.bearish,
        _ => Sentiment.neutral,
      };
      final symbolsList = (entities['symbols'] as List? ?? [])
          .map((s) => '\$${s['symbol']}')
          .cast<String>()
          .toList();
      return MarketSocialArticle(
        title: m['body'] as String? ?? '',
        source: user['username'] as String? ?? 'StockTwits',
        link: 'https://stocktwits.com/${user['username']}/message/${m['id']}',
        publishedAt: DateTime.tryParse(m['created_at'] as String? ?? ''),
        sentiment: sentiment,
        tickers: symbolsList,
        postSource: PostSource.stocktwits,
        avatarUrl: user['avatar_url'] as String?,
        username: user['username'] as String?,
        likes: (m['likes'] as Map?)?['total'] as int?,
      );
    }).toList();
  }
}
