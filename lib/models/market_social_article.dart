enum Sentiment { bullish, bearish, neutral }

enum PostSource { rss, stocktwits }

class MarketSocialArticle {
  final String title;
  final String source;
  final String link;
  final String description;
  final DateTime? publishedAt;
  final Sentiment sentiment;
  final List<String> tickers;
  final PostSource postSource;
  // StockTwits-specific
  final String? avatarUrl;
  final String? username;
  final int? likes;

  const MarketSocialArticle({
    required this.title,
    required this.source,
    required this.link,
    this.description = '',
    this.publishedAt,
    this.sentiment = Sentiment.neutral,
    this.tickers = const [],
    this.postSource = PostSource.rss,
    this.avatarUrl,
    this.username,
    this.likes,
  });
}
