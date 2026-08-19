import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/calendar_filter_provider.dart';
import '../providers/calendar_source_provider.dart';
import '../providers/notification_prefs_provider.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final filter = context.watch<CalendarFilterProvider>();

    return Scaffold(
      appBar: AppBar(
          title: const Text('Settings',
              style: TextStyle(fontWeight: FontWeight.bold))),
      body: Consumer<CalendarSourceProvider>(
        builder: (context, source, _) => ListView(
        children: [
          // ── Appearance ────────────────────────────────────────────────────
          _SectionHeader('Appearance'),
          _ThemeTile(current: theme.mode, onChanged: theme.setMode),

          // ── Calendar Data Source ──────────────────────────────────────────
          _SectionHeader('Calendar Data Source'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'FX Companion tries sources in order: '
              'ForexFactory XML → Apify scraper → Custom URL. '
              'Configure fallback sources below.',
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
            ),
          ),
          _SourceStatusTile(source: source),
          _ApiTokenTile(
            label: 'Apify API Token',
            hint: 'Paste your Apify token (free tier: 25 events/run)',
            icon: Icons.cloud_outlined,
            value: source.apifyToken,
            onSave: source.setApifyToken,
            helpUrl: 'https://apify.com/scrapemint/forexfactory-economic-calendar',
          ),
          _ApiTokenTile(
            label: 'Custom API URL',
            hint: 'https://your-server.com/calendar.json',
            icon: Icons.dns_outlined,
            value: source.customUrl,
            onSave: source.setCustomUrl,
            helpUrl: 'https://github.com/AtaCanYmc/ForexFactoryScrapper',
          ),

          // ── Calendar Defaults ─────────────────────────────────────────────
          _SectionHeader('Calendar Defaults'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Impact', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: CalendarFilterProvider.allImpacts.map((impact) {
                    final selected = filter.impacts.contains(impact);
                    return FilterChip(
                      label: Text(impact[0].toUpperCase() + impact.substring(1)),
                      selected: selected,
                      showCheckmark: false,
                      onSelected: (_) => filter.toggleImpact(impact),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('Currencies', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: CalendarFilterProvider.allCountries.map((c) {
                    return FilterChip(
                      label: Text(c),
                      selected: filter.countries.contains(c),
                      showCheckmark: false,
                      onSelected: (_) => filter.toggleCountry(c),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.restart_alt),
            title: const Text('Reset calendar filters'),
            subtitle: const Text('Restore to High impact + USD'),
            onTap: () {
              filter.reset();
              ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Filters reset to defaults')));
            },
          ),

          // ── Notifications ─────────────────────────────────────────────
          _SectionHeader('Notifications'),
          _NotificationsSection(),

          // ── Notifications ─────────────────────────────────────────────
          _SectionHeader('Notifications'),
          _NotificationsSection(),

          // ── About ─────────────────────────────────────────────────────────
          _SectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('FX Companion'),
            subtitle: Text('v1.0.0 · Economic news & market feeds'),
          ),
          const ListTile(
            leading: Icon(Icons.source),
            title: Text('Data Sources'),
            subtitle: Text('ForexFactory · Reuters · MarketWatch · Investing.com · StockTwits'),
          ),
        ],
      ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(title.toUpperCase(),
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: Theme.of(context).colorScheme.primary)),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  final ThemeMode current;
  final ValueChanged<ThemeMode> onChanged;
  const _ThemeTile({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(
              value: ThemeMode.system,
              icon: Icon(Icons.brightness_auto),
              label: Text('System')),
          ButtonSegment(
              value: ThemeMode.light,
              icon: Icon(Icons.light_mode),
              label: Text('Light')),
          ButtonSegment(
              value: ThemeMode.dark,
              icon: Icon(Icons.dark_mode),
              label: Text('Dark')),
        ],
        selected: {current},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }
}


// ── Source Status ─────────────────────────────────────────────────────────────

class _SourceStatusTile extends StatelessWidget {
  final CalendarSourceProvider source;
  const _SourceStatusTile({required this.source});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final items = <({String label, String subtitle, IconData icon, Color color})>[
      (
        label: 'ForexFactory XML',
        subtitle: 'Always active · free · no auth',
        icon: Icons.check_circle,
        color: Colors.green.shade600,
      ),
      (
        label: 'Apify Scraper',
        subtitle: source.apifyToken.isNotEmpty ? 'Configured ✓' : 'Not configured',
        icon: source.apifyToken.isNotEmpty ? Icons.check_circle : Icons.radio_button_unchecked,
        color: source.apifyToken.isNotEmpty ? Colors.green.shade600 : cs.onSurface.withOpacity(0.35),
      ),
      (
        label: 'Custom URL',
        subtitle: source.customUrl.isNotEmpty ? source.customUrl : 'Not configured',
        icon: source.customUrl.isNotEmpty ? Icons.check_circle : Icons.radio_button_unchecked,
        color: source.customUrl.isNotEmpty ? Colors.green.shade600 : cs.onSurface.withOpacity(0.35),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            Icon(item.icon, size: 16, color: item.color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.label,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Text(item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: cs.onSurface.withOpacity(0.55))),
              ]),
            ),
          ]),
        )).toList(),
      ),
    );
  }
}

// ── API Token / URL input tile ────────────────────────────────────────────────

class _ApiTokenTile extends StatefulWidget {
  final String label;
  final String hint;
  final IconData icon;
  final String value;
  final Future<void> Function(String) onSave;
  final String helpUrl;

  const _ApiTokenTile({
    required this.label,
    required this.hint,
    required this.icon,
    required this.value,
    required this.onSave,
    required this.helpUrl,
  });

  @override
  State<_ApiTokenTile> createState() => _ApiTokenTileState();
}

class _ApiTokenTileState extends State<_ApiTokenTile> {
  late final TextEditingController _ctrl;
  bool _obscure = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.onSave(_ctrl.text);
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${widget.label} saved')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(widget.icon, size: 15,
                color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 6),
            Text(widget.label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                obscureText: _obscure,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: const TextStyle(fontSize: 12),
                  isDense: true,
                  border: const OutlineInputBorder(),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  suffixIcon: IconButton(
                    icon: Icon(
                        _obscure ? Icons.visibility_off : Icons.visibility,
                        size: 18),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _saving
                ? const SizedBox(
                    width: 36, height: 36,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10)),
                    child: const Text('Save')),
          ]),
        ],
      ),
    );
  }
}


// ── Notifications Section ─────────────────────────────────────────────────────

class _NotificationsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationPrefsProvider>(
      builder: (context, prefs, _) {
        return Column(
          children: [
            // Permission request banner if needed
            _PermissionBanner(),

            // Global sound & vibration
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_outlined),
              title: const Text('Sound'),
              value: prefs.sound,
              onChanged: (v) async {
                await prefs.setSound(v);
                _rescheduleDigest(context, prefs);
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.vibration),
              title: const Text('Vibration'),
              value: prefs.vibration,
              onChanged: (v) async {
                await prefs.setVibration(v);
                _rescheduleDigest(context, prefs);
              },
            ),

            const Divider(indent: 16, endIndent: 16),

            // Pre-event alerts
            SwitchListTile(
              secondary: const Icon(Icons.alarm_outlined),
              title: const Text('Pre-Event Alerts'),
              subtitle: const Text('Notify before high-impact calendar events'),
              value: prefs.preEvent,
              onChanged: (v) => prefs.setPreEvent(v),
            ),
            if (prefs.preEvent)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(children: [
                  const Text('Alert me', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 12),
                  DropdownButton<int>(
                    value: prefs.preEventMins,
                    items: [5, 10, 15, 30, 60].map((m) => DropdownMenuItem(
                      value: m,
                      child: Text('$m min before'),
                    )).toList(),
                    onChanged: (v) => prefs.setPreEventMins(v!),
                  ),
                ]),
              ),

            const Divider(indent: 16, endIndent: 16),

            // Daily digest
            SwitchListTile(
              secondary: const Icon(Icons.today_outlined),
              title: const Text('Daily Digest'),
              subtitle: const Text('Morning summary of high-impact events'),
              value: prefs.dailyDigest,
              onChanged: (v) async {
                await prefs.setDailyDigest(v);
                if (v) {
                  _rescheduleDigest(context, prefs);
                } else {
                  await NotificationService.instance.cancelDailyDigest();
                }
              },
            ),
            if (prefs.dailyDigest)
              ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: const Text('Digest time'),
                trailing: Text(
                  _fmt(prefs.digestHour, prefs.digestMin),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600),
                ),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                        hour: prefs.digestHour, minute: prefs.digestMin),
                  );
                  if (picked != null) {
                    await prefs.setDigestTime(picked.hour, picked.minute);
                    _rescheduleDigest(context, prefs);
                  }
                },
              ),

            const Divider(indent: 16, endIndent: 16),

            // Breaking news
            SwitchListTile(
              secondary: const Icon(Icons.newspaper_outlined),
              title: const Text('Breaking News'),
              subtitle: const Text('Alerts for fresh financial news (every 15 min)'),
              value: prefs.breakingNews,
              onChanged: (v) => prefs.setBreakingNews(v),
            ),
          ],
        );
      },
    );
  }

  String _fmt(int hour, int min) {
    final suffix = hour < 12 ? 'AM' : 'PM';
    final h = hour % 12 == 0 ? 12 : hour % 12;
    return '$h:${min.toString().padLeft(2, '0')} $suffix';
  }

  void _rescheduleDigest(BuildContext context, NotificationPrefsProvider prefs) {
    // Fire-and-forget reschedule; calendar events will be fetched by workmanager
    NotificationService.instance.scheduleDailyDigest(
      todayEvents: [],
      hour: prefs.digestHour,
      minute: prefs.digestMin,
      sound: prefs.sound,
      vibration: prefs.vibration,
    );
  }
}

class _PermissionBanner extends StatefulWidget {
  @override
  State<_PermissionBanner> createState() => _PermissionBannerState();
}

class _PermissionBannerState extends State<_PermissionBanner> {
  bool _granted = true; // assume granted until checked

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    // On Android 13+ we need to check; treat false response as not granted
    final result = await NotificationService.instance.requestPermission();
    if (mounted) setState(() => _granted = result);
  }

  @override
  Widget build(BuildContext context) {
    if (_granted) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(children: [
        Icon(Icons.notifications_off_outlined, color: cs.onErrorContainer, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Notification permission required. Tap to enable.',
            style: TextStyle(fontSize: 12, color: cs.onErrorContainer),
          ),
        ),
        TextButton(
          onPressed: () async {
            final ok = await NotificationService.instance.requestPermission();
            if (mounted) setState(() => _granted = ok);
          },
          child: const Text('Enable'),
        ),
      ]),
    );
  }
}
