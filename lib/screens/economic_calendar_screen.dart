import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/economic_event.dart';
import '../providers/calendar_filter_provider.dart';
import '../providers/calendar_source_provider.dart';
import '../services/economic_calendar_service.dart';

class EconomicCalendarScreen extends StatefulWidget {
  const EconomicCalendarScreen({super.key});
  @override
  State<EconomicCalendarScreen> createState() => _EconomicCalendarScreenState();
}

class _EconomicCalendarScreenState extends State<EconomicCalendarScreen> {
  static const _pageSize = 25;
  final _service = EconomicCalendarService();
  Future<List<EconomicEvent>>? _future;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    // Defer fetch until first build so we can read the source provider
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  void _refresh() {
    if (!mounted) return;
    final src = context.read<CalendarSourceProvider>();
    setState(() {
      _future = _service.fetchEvents(
        apifyToken: src.apifyToken,
        customUrl: src.customUrl,
      );
      _page = 0;
    });
  }

  List<EconomicEvent> _filtered(List<EconomicEvent> all, CalendarFilterProvider f) =>
      all.where((e) =>
          f.impacts.contains(e.impact.toLowerCase()) &&
          f.countries.contains(e.currency.toUpperCase()) &&
          f.dateRange.matches(e.dateTime)).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Economic Calendar',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh)],
      ),
      body: Consumer<CalendarFilterProvider>(
        builder: (context, filter, _) => Column(
          children: [
            _DateRangeBar(filter: filter, onChanged: (_) => setState(() => _page = 0)),
            _FilterBar(filter: filter),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<List<EconomicEvent>>(
                future: _future,
                builder: (context, snapshot) {
                  if (_future == null || snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) return _ErrorView(onRetry: _refresh, error: snapshot.error);
                  final filtered = _filtered(snapshot.data ?? [], filter);
                  if (filtered.isEmpty) {
                    return const Center(child: Text('No events match the current filters'));
                  }
                  final totalPages = (filtered.length / _pageSize).ceil();
                  final page = _page.clamp(0, totalPages - 1);
                  final pageItems = filtered.skip(page * _pageSize).take(_pageSize).toList();
                  return Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: pageItems.length,
                          itemBuilder: (_, i) => _EventCard(event: pageItems[i]),
                        ),
                      ),
                      if (totalPages > 1)
                        _Pagination(
                          page: page,
                          totalPages: totalPages,
                          onChanged: (p) => setState(() => _page = p),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Date Range Bar ────────────────────────────────────────────────────────────

class _DateRangeBar extends StatelessWidget {
  final CalendarFilterProvider filter;
  final ValueChanged<DateRangeFilter> onChanged;
  const _DateRangeBar({required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: DateRangeFilter.values.map((range) {
          final selected = filter.dateRange == range;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(range.label),
              selected: selected,
              showCheckmark: false,
              onSelected: (_) {
                filter.setDateRange(range);
                onChanged(range);
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Impact + Currency Filter Bar ──────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final CalendarFilterProvider filter;
  const _FilterBar({required this.filter});

  Color _impactColor(String impact) => switch (impact) {
        'high' => Colors.red.shade600,
        'medium' => Colors.orange.shade600,
        _ => Colors.green.shade600,
      };

  IconData _impactIcon(String impact) => switch (impact) {
        'high' => Icons.keyboard_double_arrow_up,
        'medium' => Icons.remove,
        _ => Icons.keyboard_double_arrow_down,
      };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          const Text('Impact:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          ...CalendarFilterProvider.allImpacts.map((impact) {
            final selected = filter.impacts.contains(impact);
            final color = _impactColor(impact);
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                label: Text(impact[0].toUpperCase() + impact.substring(1)),
                selected: selected,
                onSelected: (_) => filter.toggleImpact(impact),
                selectedColor: color,
                showCheckmark: false,
                avatar: Icon(_impactIcon(impact), size: 14,
                    color: selected ? Colors.white : color),
                labelStyle: TextStyle(fontSize: 12,
                    color: selected ? Colors.white : null),
              ),
            );
          }),
          const SizedBox(width: 12),
          const Text('Currency:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          ...CalendarFilterProvider.allCountries.map((c) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(c, style: const TextStyle(fontSize: 12)),
                  selected: filter.countries.contains(c),
                  onSelected: (_) => filter.toggleCountry(c),
                  showCheckmark: false,
                ),
              )),
        ],
      ),
    );
  }
}

// ── Event Card ────────────────────────────────────────────────────────────────

class _EventCard extends StatelessWidget {
  final EconomicEvent event;
  const _EventCard({required this.event});

  Color _impactColor() => switch (event.impact.toLowerCase()) {
        'high' => Colors.red.shade600,
        'medium' => Colors.orange.shade600,
        _ => Colors.green.shade600,
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final impactColor = _impactColor();
    return Card(
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: impactColor,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Tag(label: event.currency, color: cs.primaryContainer,
                            textColor: cs.onPrimaryContainer),
                        const SizedBox(width: 6),
                        _Tag(label: event.impact.toUpperCase(),
                            color: impactColor.withOpacity(0.15),
                            textColor: impactColor),
                        const Spacer(),
                        Text(event.time,
                            style: TextStyle(fontSize: 11,
                                color: cs.onSurface.withOpacity(0.55))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(event.title,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    if (event.forecast.isNotEmpty || event.previous.isNotEmpty ||
                        event.actual.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (event.actual.isNotEmpty)
                            _Stat(label: 'Actual', value: event.actual,
                                valueColor: cs.primary),
                          if (event.forecast.isNotEmpty)
                            _Stat(label: 'Forecast', value: event.forecast),
                          if (event.previous.isNotEmpty)
                            _Stat(label: 'Previous', value: event.previous,
                                valueColor: cs.onSurface.withOpacity(0.55)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  const _Tag({required this.label, required this.color, required this.textColor});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        child: Text(label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textColor)),
      );
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _Stat({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(fontSize: 10,
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))),
            Text(value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                    color: valueColor)),
          ],
        ),
      );
}

// ── Pagination ────────────────────────────────────────────────────────────────

class _Pagination extends StatelessWidget {
  final int page;
  final int totalPages;
  final ValueChanged<int> onChanged;
  const _Pagination({required this.page, required this.totalPages, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: page > 0 ? () => onChanged(page - 1) : null,
            ),
            Text('${page + 1} / $totalPages',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: page < totalPages - 1 ? () => onChanged(page + 1) : null,
            ),
          ],
        ),
      );
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;
  final Object? error;
  const _ErrorView({required this.onRetry, this.error});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.signal_wifi_off, size: 48),
            const SizedBox(height: 12),
            const Text('Failed to load calendar data'),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                child: Text('$error',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5))),
              ),
            const SizedBox(height: 8),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
}
