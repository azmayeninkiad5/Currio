// Sample data for the course project.
//
// IMPORTANT: these rates are made up to match the mockups. They are not
// real market data. A good exercise is to replace `mockRate` with a call to
// a real exchange-rate API.

import '../models/conversion.dart';
import '../models/currency.dart';
import '../models/currency_pair.dart';
import '../models/rate_alert.dart';

/// All currencies, in the order the Select currency screen shows them.
/// `perUsd` = how many units 1 USD buys. EUR and GBP are written as
/// divisions so that 1 EUR = 132.00 BDT and 1 GBP = 150.00 BDT exactly.
const List<Currency> kCurrencies = [
  Currency(code: 'USD', name: 'US Dollar', symbol: r'$', perUsd: 1),
  Currency(code: 'EUR', name: 'Euro', symbol: '€', perUsd: 121.5 / 132),
  Currency(code: 'GBP', name: 'British Pound', symbol: '£', perUsd: 121.5 / 150),
  Currency(code: 'BDT', name: 'Bangladeshi Taka', symbol: '৳', perUsd: 121.5),
  Currency(code: 'INR', name: 'Indian Rupee', symbol: '₹', perUsd: 83),
  Currency(code: 'JPY', name: 'Japanese Yen', symbol: '¥', perUsd: 152.3),
  Currency(code: 'AUD', name: 'Australian Dollar', symbol: r'A$', perUsd: 1.53),
  Currency(code: 'CAD', name: 'Canadian Dollar', symbol: r'C$', perUsd: 1.37),
  Currency(code: 'SGD', name: 'Singapore Dollar', symbol: r'S$', perUsd: 1.34),
  Currency(code: 'AED', name: 'UAE Dirham', symbol: 'Dh', perUsd: 3.6725),
  Currency(code: 'SAR', name: 'Saudi Riyal', symbol: 'SR', perUsd: 3.75),
  Currency(code: 'MYR', name: 'Malaysian Ringgit', symbol: 'RM', perUsd: 4.68),
  Currency(code: 'CHF', name: 'Swiss Franc', symbol: 'Fr', perUsd: 0.88),
];

/// Quick lookup by code: kCurrencyByCode['BDT'].
final Map<String, Currency> kCurrencyByCode = {
  for (final c in kCurrencies) c.code: c,
};

/// How many [to] units 1 [from] buys.
double mockRate(String from, String to) =>
    kCurrencyByCode[to]!.perUsd / kCurrencyByCode[from]!.perUsd;

/// Percent change over the last day, shown on Favorites (from the mockup).
/// Pairs not listed here get a generated value.
const Map<String, double> kDailyChange = {
  'USD-BDT': 0.4,
  'EUR-BDT': 0.2,
  'GBP-BDT': -0.3,
};

/// Fixed changes for a pair and range, keyed "FROM-TO-RANGE".
const Map<String, double> kRangeChange = {
  'USD-BDT-1W': 0.8,
};

const List<CurrencyPair> kSeedFavorites = [
  CurrencyPair('USD', 'BDT'),
  CurrencyPair('EUR', 'BDT'),
  CurrencyPair('GBP', 'BDT'),
];

const List<String> kSeedRecentCodes = ['USD', 'BDT', 'EUR'];

const Map<String, RateAlert> kSeedAlerts = {
  'USD-BDT': RateAlert(target: 123.00, enabled: true),
};

/// The five conversions shown on the History mockup, dated today and
/// yesterday relative to [now].
List<Conversion> buildSeedHistory(DateTime now) {
  DateTime at(int daysAgo, int hour, int minute) =>
      DateTime(now.year, now.month, now.day - daysAgo, hour, minute);

  Conversion make(int id, double amount, String from, String to, DateTime time,
          {bool saved = false}) =>
      Conversion(
        id: id,
        from: from,
        to: to,
        amount: amount,
        rate: mockRate(from, to),
        time: time,
        saved: saved,
      );

  return [
    make(1, 100, 'USD', 'BDT', at(0, 10, 42), saved: true),
    make(2, 50, 'USD', 'BDT', at(0, 9, 15)),
    make(3, 200, 'EUR', 'BDT', at(0, 8, 50)),
    make(4, 75, 'GBP', 'BDT', at(1, 18, 30)),
    make(5, 20, 'USD', 'INR', at(1, 14, 5)),
  ];
}
