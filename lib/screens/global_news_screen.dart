import 'package:flutter/material.dart';
import '../models/news_article.dart';
import '../providers/calendar_filter_provider.dart';
import '../services/news_service.dart';
import 'news_detail_screen.dart';

class GlobalNewsScreen extends StatefulWidget {
  const GlobalNewsScreen({super.key});
  @override
  State<GlobalNewsScreen> createState() => _GlobalNewsScreenState();
}

class _GlobalNewsScreenState extends State<GlobalNewsScreen> {
  late Future<List<NewsArticle>> _future;
  DateRangeFilter _dateRange = DateRangeFilter.today;

  @override
  void initState() {
    super.initState();
    _future = NewsService().fetchAll();
  }

  List<NewsArticle> _filtered(List<NewsArticle> all) =>
      all.where((a) => _dateRange.matches(a.parsedDate)).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Global News', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _future = NewsService().fetchAll()),
          ),
        ],
      ),
      body: Column(
        children: [
          // Date filter
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: DateRangeFilter.values.map((range) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(range.label),
                      selected: _dateRange == range,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _dateRange = range),
                    ),
                  )).toList(),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<NewsArticle>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.signal_wifi_off, size: 48),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => setState(() => _future = NewsService().fetchAll()),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                final articles = _filtered(snapshot.data ?? []);
                if (articles.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.inbox_outlined, size: 48,
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3)),
                        const SizedBox(height: 12),
                        const Text('No articles for this period'),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: articles.length,
                  itemBuilder: (_, i) => _NewsCard(article: articles[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── News Card ─────────────────────────────────────────────────────────────────

class _NewsCard extends StatelessWidget {
  final NewsArticle article;
  const _NewsCard({required this.article});

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Color _sourceColor() => switch (article.source) {
        'Reuters' => const Color(0xFFFF8000),
        'Bloomberg' || 'MarketWatch' => const Color(0xFF1565C0),
        _ => Colors.blueGrey,
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sourceColor = _sourceColor();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => NewsDetailScreen(article: article)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row: source badge + time
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: sourceColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: sourceColor.withOpacity(0.35)),
                    ),
                    child: Text(article.source,
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700, color: sourceColor)),
                  ),
                  const Spacer(),
                  if (article.parsedDate != null) ...[
                    Icon(Icons.schedule, size: 12, color: cs.onSurface.withOpacity(0.45)),
                    const SizedBox(width: 3),
                    Text(_timeAgo(article.parsedDate),
                        style: TextStyle(fontSize: 11, color: cs.onSurface.withOpacity(0.5))),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              // Title
              Text(article.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.3)),
              // Description
              if (article.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(article.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13,
                        color: cs.onSurface.withOpacity(0.65),
                        height: 1.4)),
              ],
              const SizedBox(height: 10),
              // Footer: read more cue
              Row(
                children: [
                  Text('Read article',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: cs.primary)),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward, size: 13, color: cs.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
