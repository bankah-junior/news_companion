class EconomicEvent {
  final String time;
  final String currency;
  final String impact;
  final String title;
  final String forecast;
  final String previous;
  final String actual;
  final DateTime? dateTime;

  const EconomicEvent({
    required this.time,
    required this.currency,
    required this.impact,
    required this.title,
    this.forecast = '',
    this.previous = '',
    this.actual = '',
    this.dateTime,
  });
}
