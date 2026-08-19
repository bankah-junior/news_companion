class NewsArticle {
  final String title;
  final String source;
  final String link;
  final String pubDate;
  final String description;
  final DateTime? parsedDate;

  const NewsArticle({
    required this.title,
    required this.source,
    required this.link,
    required this.pubDate,
    this.description = '',
    this.parsedDate,
  });
}
