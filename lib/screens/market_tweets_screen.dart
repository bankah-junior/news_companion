import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/market_social_article.dart';
import '../services/market_social_service.dart';
import '../services/stocktwits_service.dart';

class MarketTweetsScreen extends StatefulWidget {
  const MarketTweetsScreen({super.key});
  @override
  State<MarketTweetsScreen> createState() => _MarketTweetsScreenState();
}

class _MarketTweetsScreenState extends State<MarketTweetsScreen> {
  final _stService = StockTwitsService();
  final _rssService = MarketSocialService();

  // Initialized at declaration — safe with IndexedStack which builds before initState
  final _trendingSymbols = StockTwitsService().fetchTrendingSymbols();
  final _rssFeed = MarketSocialService().fetchFeed();
  late Future<List<MarketSocialArticle>> _socialFeed =
      StockTwitsService().fetchTrendingStream();
  String? _activeSymbol;

  @override
  void initState() {
    super.initState();
  }

  void _loadSocial([String? symbol]) {
    _socialFeed = symbol != null
        ? _stService.fetchSymbolStream(symbol)
        : _stService.fetchTrendingStream();
  }

  void _selectSymbol(String? symbol) {
    setState(() {
      _activeSymbol = symbol;
      _socialFeed = symbol != null
          ? _stService.fetchSymbolStream(symbol)
          : _stService.fetchTrendingStream();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Markets', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() => _loadSocial(_activeSymbol)),
          ),
        ],
        bottom: const TabBar(
          tabs: [
            Tab(icon: Icon(Icons.show_chart), text: 'Social'),
            Tab(icon: Icon(Icons.newspaper_outlined), text: 'News'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          _SocialTab(
            trendingSymbolsFuture: _trendingSymbols,
            feedFuture: _socialFeed,
            activeSymbol: _activeSymbol,
            onSymbolTap: _selectSymbol,
          ),
          _RssTab(future: _rssFeed),
        ],
      ),
    ),
    );
  }
}

// ── Social Tab ────────────────────────────────────────────────────────────────

class _SocialTab extends StatelessWidget {
  final Future<List<String>> trendingSymbolsFuture;
  final Future<List<MarketSocialArticle>> feedFuture;
  final String? activeSymbol;
  final ValueChanged<String?> onSymbolTap;

  const _SocialTab({
    required this.trendingSymbolsFuture,
    required this.feedFuture,
    required this.activeSymbol,
    required this.onSymbolTap,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // Trending symbols row
        SliverToBoxAdapter(
          child: FutureBuilder<List<String>>(
            future: trendingSymbolsFuture,
            builder: (context, snap) {
              final symbols = snap.data ?? [];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Row(children: [
                      const Icon(Icons.local_fire_department,
                          size: 15, color: Colors.deepOrange),
                      const SizedBox(width: 5),
                      const Text('Trending on StockTwits',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      if (activeSymbol != null) ...[
                        const Spacer(),
                        GestureDetector(
                          onTap: () => onSymbolTap(null),
                          child: Text('All',
                              style: TextStyle(fontSize: 12,
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ]),
                  ),
                  if (snap.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: SizedBox(height: 32, child: Center(child: LinearProgressIndicator())),
                    )
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: Row(
                        children: symbols.map((sym) {
                          final active = activeSymbol == sym;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: _SymbolChip(
                              symbol: sym,
                              active: active,
                              onTap: () => onSymbolTap(active ? null : sym),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  const Divider(height: 1),
                ],
              );
            },
          ),
        ),
        // Posts feed
        FutureBuilder<List<MarketSocialArticle>>(
          future: feedFuture,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()));
            }
            if (snap.hasError || (snap.data?.isEmpty ?? true)) {
              return SliverFillRemaining(
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.forum_outlined, size: 48),
                    const SizedBox(height: 8),
                    Text(snap.hasError ? 'Failed to load feed' : 'No posts found'),
                  ]),
                ),
              );
            }
            final posts = snap.data!;
            return SliverPadding(
              padding: const EdgeInsets.only(top: 4, bottom: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _StockTwitCard(post: posts[i]),
                  childCount: posts.length,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// ── RSS News Tab ──────────────────────────────────────────────────────────────

class _RssTab extends StatelessWidget {
  final Future<List<MarketSocialArticle>> future;
  const _RssTab({required this.future});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<MarketSocialArticle>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _LoadingSkeleton();
        }
        if (snap.hasError || (snap.data?.isEmpty ?? true)) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.signal_wifi_off, size: 48),
              const SizedBox(height: 8),
              Text(snap.hasError ? '${snap.error}' : 'No articles found'),
            ]),
          );
        }
        final articles = snap.data!;
        // Extract trending topics for filtering
        final service = MarketSocialService();
        final trending = service.extractTrending(articles);
        return _RssFilteredList(articles: articles, trending: trending);
      },
    );
  }
}

class _RssFilteredList extends StatefulWidget {
  final List<MarketSocialArticle> articles;
  final List<String> trending;
  const _RssFilteredList({required this.articles, required this.trending});
  @override
  State<_RssFilteredList> createState() => _RssFilteredListState();
}

class _RssFilteredListState extends State<_RssFilteredList> {
  String? _activeTopic;

  List<MarketSocialArticle> get _filtered => _activeTopic == null
      ? widget.articles
      : widget.articles
          .where((a) =>
              a.title.contains(_activeTopic!) ||
              a.description.contains(_activeTopic!) ||
              a.tickers.contains(_activeTopic!))
          .toList();

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(children: [
                const Icon(Icons.local_fire_department, size: 15, color: Colors.deepOrange),
                const SizedBox(width: 5),
                const Text('Hot Topics',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                if (_activeTopic != null) ...[
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _activeTopic = null),
                    child: Text('Clear',
                        style: TextStyle(fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ]),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Row(
                children: widget.trending.map((t) {
                  final isTicker = t.startsWith('\$');
                  final active = _activeTopic == t;
                  final color = isTicker
                      ? const Color(0xFF00897B)
                      : Theme.of(context).colorScheme.primary;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _activeTopic = active ? null : t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: active ? color : color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: color.withOpacity(0.4)),
                        ),
                        child: Text(t,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active ? Colors.white : color)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 1),
          ]),
        ),
        SliverPadding(
          padding: const EdgeInsets.only(top: 4, bottom: 16),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) => _RssCard(
                article: filtered[i],
                onOpen: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => _WebViewPage(url: filtered[i].link))),
              ),
              childCount: filtered.length,
            ),
          ),
        ),
      ],
    );
  }
}

// ── StockTwit Card ────────────────────────────────────────────────────────────

class _StockTwitCard extends StatelessWidget {
  final MarketSocialArticle post;
  const _StockTwitCard({required this.post});

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => _WebViewPage(url: post.link))),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              CircleAvatar(
                radius: 20,
                backgroundColor: cs.primaryContainer,
                backgroundImage: post.avatarUrl != null
                    ? NetworkImage(post.avatarUrl!)
                    : null,
                child: post.avatarUrl == null
                    ? Text(
                        (post.username ?? 'S')[0].toUpperCase(),
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: cs.onPrimaryContainer),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text('@${post.username ?? 'stocktwits'}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      const Spacer(),
                      Text(_timeAgo(post.publishedAt),
                          style: TextStyle(
                              fontSize: 11,
                              color: cs.onSurface.withOpacity(0.45))),
                      const SizedBox(width: 6),
                      _SentimentBadge(sentiment: post.sentiment),
                    ]),
                    const SizedBox(height: 6),
                    Text(post.title,
                        style: const TextStyle(fontSize: 14, height: 1.4)),
                    if (post.tickers.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        children: post.tickers.take(5).map((t) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00897B).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                    color: const Color(0xFF00897B).withOpacity(0.4)),
                              ),
                              child: Text(t,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF00897B))),
                            )).toList(),
                      ),
                    ],
                    if (post.likes != null && post.likes! > 0) ...[
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(Icons.favorite_border,
                            size: 13, color: cs.onSurface.withOpacity(0.4)),
                        const SizedBox(width: 3),
                        Text('${post.likes}',
                            style: TextStyle(
                                fontSize: 11,
                                color: cs.onSurface.withOpacity(0.45))),
                      ]),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── RSS Card ──────────────────────────────────────────────────────────────────

class _RssCard extends StatelessWidget {
  final MarketSocialArticle article;
  final VoidCallback onOpen;
  const _RssCard({required this.article, required this.onOpen});

  String _timeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  Color _sourceColor() {
    const colors = {
      'Bloomberg Opinion': Color(0xFF1565C0),
      'FT Markets': Color(0xFFF7C02C),
      'WSJ Markets': Color(0xFF1A1A1A),
      'CNBC Markets': Color(0xFF005594),
      'Zero Hedge': Color(0xFFCC0000),
      'Seeking Alpha': Color(0xFF1A9B5C),
    };
    return colors[article.source] ?? Colors.blueGrey;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = _sourceColor();
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(article.source,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(_timeAgo(article.publishedAt),
                  style: TextStyle(
                      fontSize: 11, color: cs.onSurface.withOpacity(0.45))),
              const SizedBox(width: 8),
              _SentimentBadge(sentiment: article.sentiment),
            ]),
            const SizedBox(height: 8),
            Text(article.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 14, height: 1.3)),
            if (article.description.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(article.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withOpacity(0.6),
                      height: 1.4)),
            ],
            if (article.tickers.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                children: article.tickers.take(4).map((t) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00897B).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                            color: const Color(0xFF00897B).withOpacity(0.4)),
                      ),
                      child: Text(t,
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF00897B))),
                    )).toList(),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

// ── Shared Widgets ────────────────────────────────────────────────────────────

class _SymbolChip extends StatelessWidget {
  final String symbol;
  final bool active;
  final VoidCallback onTap;
  const _SymbolChip({required this.symbol, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF00897B);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? color : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.show_chart, size: 12, color: active ? Colors.white : color),
          const SizedBox(width: 4),
          Text('\$$symbol',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : color)),
        ]),
      ),
    );
  }
}

class _SentimentBadge extends StatelessWidget {
  final Sentiment sentiment;
  const _SentimentBadge({required this.sentiment});

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (sentiment) {
      Sentiment.bullish => ('Bull', Colors.green.shade600, Icons.trending_up),
      Sentiment.bearish => ('Bear', Colors.red.shade600, Icons.trending_down),
      Sentiment.neutral => ('Neutral', Colors.grey.shade500, Icons.trending_flat),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 10, color: color),
        const SizedBox(width: 2),
        Text(label,
            style: TextStyle(
                fontSize: 10, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();
  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.onSurface.withOpacity(0.08);
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 5,
      itemBuilder: (_, __) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 8, height: 8,
                  decoration: BoxDecoration(color: base, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Container(width: 80, height: 12,
                  decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(4))),
            ]),
            const SizedBox(height: 10),
            Container(width: double.infinity, height: 14,
                decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 6),
            Container(width: 200, height: 14,
                decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(4))),
          ]),
        ),
      ),
    );
  }
}

// ── WebView Page ──────────────────────────────────────────────────────────────

class _WebViewPage extends StatefulWidget {
  final String url;
  const _WebViewPage({required this.url});
  @override
  State<_WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<_WebViewPage> {
  late final WebViewController _controller;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => setState(() => _loading = false),
        onPageStarted: (_) => setState(() => _loading = true),
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(Uri.parse(widget.url).host,
              style: const TextStyle(fontSize: 14)),
          actions: [
            IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => _controller.reload()),
          ],
        ),
        body: Stack(children: [
          WebViewWidget(controller: _controller),
          if (_loading) const LinearProgressIndicator(),
        ]),
      );
}
