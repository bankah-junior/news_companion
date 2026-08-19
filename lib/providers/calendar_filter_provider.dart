import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DateRangeFilter { today, yesterday, thisWeek, all }

extension DateRangeFilterLabel on DateRangeFilter {
  String get label => switch (this) {
        DateRangeFilter.today => 'Today',
        DateRangeFilter.yesterday => 'Yesterday',
        DateRangeFilter.thisWeek => 'This Week',
        DateRangeFilter.all => 'All',
      };

  bool matches(DateTime? dt) {
    if (dt == null) return this == DateRangeFilter.all;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Convert to local time before stripping time component
    final local = dt.toLocal();
    final d = DateTime(local.year, local.month, local.day);
    return switch (this) {
      DateRangeFilter.today => d == today,
      DateRangeFilter.yesterday => d == today.subtract(const Duration(days: 1)),
      DateRangeFilter.thisWeek =>
        !d.isBefore(today.subtract(Duration(days: today.weekday - 1))) &&
            !d.isAfter(today),
      DateRangeFilter.all => true,
    };
  }
}

class CalendarFilterProvider extends ChangeNotifier {
  static const _impactKey = 'filter_impacts';
  static const _countryKey = 'filter_countries';
  static const _dateRangeKey = 'filter_date_range';

  Set<String> _impacts = {'high'};
  Set<String> _countries = {'USD'};
  DateRangeFilter _dateRange = DateRangeFilter.thisWeek;

  Set<String> get impacts => _impacts;
  Set<String> get countries => _countries;
  DateRangeFilter get dateRange => _dateRange;

  static const allImpacts = ['high', 'medium', 'low'];
  static const allCountries = ['USD', 'EUR', 'GBP', 'JPY', 'AUD', 'CAD', 'CHF', 'CNY', 'NZD'];

  CalendarFilterProvider() {
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _impacts = Set<String>.from(p.getStringList(_impactKey) ?? ['high']);
    _countries = Set<String>.from(p.getStringList(_countryKey) ?? ['USD']);
    final stored = p.getString(_dateRangeKey);
    _dateRange = DateRangeFilter.values.firstWhere(
      (e) => e.name == stored,
      orElse: () => DateRangeFilter.thisWeek,
    );
    notifyListeners();
  }

  Future<void> toggleImpact(String impact) async {
    if (_impacts.contains(impact)) {
      if (_impacts.length == 1) return;
      _impacts = {..._impacts}..remove(impact);
    } else {
      _impacts = {..._impacts, impact};
    }
    notifyListeners();
    _save();
  }

  Future<void> toggleCountry(String country) async {
    if (_countries.contains(country)) {
      if (_countries.length == 1) return;
      _countries = {..._countries}..remove(country);
    } else {
      _countries = {..._countries, country};
    }
    notifyListeners();
    _save();
  }

  Future<void> setDateRange(DateRangeFilter range) async {
    _dateRange = range;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_dateRangeKey, range.name);
  }

  Future<void> reset() async {
    _impacts = {'high'};
    _countries = {'USD'};
    _dateRange = DateRangeFilter.thisWeek;
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_impactKey, _impacts.toList());
    await p.setStringList(_countryKey, _countries.toList());
  }
}
