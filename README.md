# FX Companion

A cross-platform Flutter app that keeps forex and financial market traders informed. It aggregates an economic calendar, global financial news, and StockTwits market social posts into a single, clean interface — with push notifications so you never miss a high-impact event.

---

## Features

### Economic Calendar
- Fetches ForexFactory event data via a free XML feed (no authentication required)
- Falls back automatically to an Apify scraper or a self-hosted custom URL if the primary feed is unavailable
- Filter events by impact level (High / Medium / Low) and currency (USD, EUR, GBP, JPY, CHF, CAD, AUD, NZD)
- Filter by date range: Today, This Week, Last Week, or All
- Displays actual, forecast, and previous values per event with colour-coded impact indicators
- Paginated list (25 events per page)

### Global News
- Aggregates RSS feeds from Reuters, MarketWatch, and Investing.com in parallel
- Sorts articles by publication date, newest first
- Filter by date range (Today, This Week, Last Week, All)
- Opens full articles in an in-app WebView

### Markets Tab
- **Social feed**: Trending StockTwits posts with bullish/bearish/neutral sentiment badges, ticker tags, and like counts
- **Symbol filter**: Tap any trending symbol to filter the feed to that ticker
- **Market news**: RSS feed from financial publishers (Bloomberg Opinion, FT Markets, WSJ Markets, CNBC, Seeking Alpha, Zero Hedge) with hot-topic filtering and in-app WebView

### Push Notifications
- **Pre-event alerts**: Notifies before high-impact calendar events at a configurable lead time (5, 10, 15, 30, or 60 minutes)
- **Daily digest**: Morning summary of the day's high-impact events, scheduled at a time you choose
- **Breaking news**: Background polling for fresh financial news (every 15 minutes via WorkManager)
- Separate Android notification channels for each alert type
- Configurable sound and vibration per channel

### Settings
- System / Light / Dark theme toggle
- Calendar data source configuration (Apify token, custom URL) with status indicators
- Default impact and currency filter preferences
- Full notification preference controls with an in-app permission banner

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter 3.x (Dart ≥ 3.8) |
| State management | Provider |
| HTTP | `http` package |
| Feed parsing | `xml` package (RSS/XML), `dart:convert` (JSON) |
| Notifications | `flutter_local_notifications` + `timezone` |
| Background tasks | `workmanager` |
| Persistence | `shared_preferences` |
| In-app browser | `webview_flutter` |
| Platforms | Android, iOS, Web, Windows, macOS, Linux |

---

## Project Structure

```
news_companion/
├── lib/
│   ├── main.dart                        # App entry point, provider setup
│   ├── background_tasks.dart            # WorkManager task registration
│   ├── models/
│   │   ├── economic_event.dart          # Economic calendar event model
│   │   ├── news_article.dart            # News article model
│   │   └── market_social_article.dart   # StockTwits / RSS social post model
│   ├── providers/
│   │   ├── theme_provider.dart          # Light / dark / system theme
│   │   ├── calendar_filter_provider.dart # Impact, currency, date range filters
│   │   ├── calendar_source_provider.dart # Apify token, custom URL (persisted)
│   │   └── notification_prefs_provider.dart # Notification preferences (persisted)
│   ├── screens/
│   │   ├── economic_calendar_screen.dart
│   │   ├── global_news_screen.dart
│   │   ├── market_tweets_screen.dart
│   │   ├── news_detail_screen.dart
│   │   └── settings_screen.dart
│   ├── services/
│   │   ├── economic_calendar_service.dart # ForexFactory XML → Apify → custom fallback chain
│   │   ├── news_service.dart              # Parallel RSS fetch + date sort
│   │   ├── market_social_service.dart     # Market RSS aggregator + topic extractor
│   │   ├── stocktwits_service.dart        # StockTwits API (trending, symbol streams)
│   │   └── notification_service.dart      # Notification scheduling + channels
│   └── theme/
│       └── app_theme.dart               # Light and dark MaterialTheme definitions
├── assets/
│   └── icons/                           # App icon assets
├── pubspec.yaml
└── analysis_options.yaml
```

---

## Getting Started

### Prerequisites

- Flutter SDK ≥ 3.8 ([install guide](https://docs.flutter.dev/get-started/install))
- Dart SDK ≥ 3.8 (bundled with Flutter)
- An Android or iOS device / emulator, or a supported desktop target

### Install and run

```bash
git clone <repository-url>
cd news_companion
flutter pub get
flutter run
```

### Build for release

```bash
# Android APK
flutter build apk --release

# iOS (requires macOS + Xcode)
flutter build ios --release

# Web
flutter build web --release
```

---

## Calendar Data Sources

The economic calendar tries three sources in order, using the first one that returns data:

| Priority | Source | Auth required | Notes |
|---|---|---|---|
| 1 | ForexFactory XML (`faireconomy.media`) | None | Free, fetches this week + last week |
| 2 | Apify ForexFactory scraper | Apify API token | Free tier: ~25 events per run |
| 3 | Custom self-hosted API | None (configurable) | Must return a JSON array matching the expected schema |

Configure fallback sources in **Settings → Calendar Data Source**.

For the custom URL, the endpoint must return a JSON array where each object has the following fields:

```json
{
  "date": "2026-06-11",
  "time": "8:30am",
  "currency": "USD",
  "impact": "High",
  "title": "CPI m/m",
  "forecast": "0.3%",
  "previous": "0.4%",
  "actual": ""
}
```

---

## Notification Setup

On Android 13 and above, the app requests notification permission on first launch. If permission is denied, a banner appears in **Settings → Notifications** with a direct enable button.

Three notification channels are created on Android:

| Channel | Purpose | Default importance |
|---|---|---|
| `calendar_alerts` | Pre-event alerts | High |
| `daily_digest` | Morning event summary | Default |
| `breaking_news` | Fresh news alerts | High |

Background polling for breaking news uses WorkManager with a 15-minute minimum interval (the platform-enforced minimum).

---

## News Sources

| Screen | Source |
|---|---|
| Global News | Reuters Business, MarketWatch Top Stories, Investing.com |
| Markets → News | Bloomberg Opinion, FT Markets, WSJ Markets, CNBC Markets, Zero Hedge, Seeking Alpha |
| Markets → Social | StockTwits (trending stream + per-symbol stream) |

---

## License

MIT License © 2025 Anthony Bekoe Bankah
