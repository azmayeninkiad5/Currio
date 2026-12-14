// Generates believable (but fake) chart data for the Rate trend screen.
//
// The same pair and range always produce the same line, because the random
// generator is seeded from the pair and range names.

import 'dart:math' as math;

import '../models/currency_pair.dart';
import '../models/trend_range.dart';
import '../utils/format.dart';
import 'mock_data.dart';

/// Percent change of [pair] over [range].
double changeFor(CurrencyPair pair, TrendRange range) {
  final direct = _knownChange(pair.key, range);
  if (direct != null) return direct;

  // If we know USD→BDT, then BDT→USD moves the opposite way.
  final reverse = _knownChange(pair.reversed.key, range);
  if (reverse != null) return (1 / (1 + reverse / 100) - 1) * 100;

  final random = math.Random(_seed('${pair.key}-${range.label}-change'));
  return (random.nextDouble() * 2 - 1) * range.volatility;
}

double? _knownChange(String key, TrendRange range) {
  final fixed = kRangeChange['$key-${range.label}'];
  if (fixed != null) return fixed;
  if (range == TrendRange.day) return kDailyChange[key];
  return null;
}

/// Chart values, oldest first. The last value is always [currentRate] and
/// the first is chosen so the overall change matches [changeFor].
List<double> buildTrend({
  required CurrencyPair pair,
  required TrendRange range,
  required double currentRate,
}) {
  final n = range.points;
  final change = changeFor(pair, range);
  final start = currentRate / (1 + change / 100);
  final random = math.Random(_seed('${pair.key}-${range.label}'));

  // A random walk: each step moves a little up or down.
  final walk = <double>[0];
  for (var i = 1; i < n; i++) {
    walk.add(walk.last + (random.nextDouble() * 2 - 1));
  }

  // Bend the walk so it starts and ends at 0 (a "bridge"), then add it on
  // top of a straight line from `start` to `currentRate`.
  final wiggle = currentRate * range.volatility / 100 / math.sqrt(n);
  return List.generate(n, (i) {
    final t = i / (n - 1);
    final straight = start + (currentRate - start) * t;
    final bridge = walk[i] - walk.last * t;
    return straight + bridge * wiggle;
  });
}

/// High, low, average and change for a list of chart values.
class TrendStats {
  const TrendStats({
    required this.high,
    required this.low,
    required this.average,
    required this.changePercent,
  });

  factory TrendStats.of(List<double> values) {
    final sum = values.reduce((a, b) => a + b);
    return TrendStats(
      high: values.reduce(math.max),
      low: values.reduce(math.min),
      average: sum / values.length,
      changePercent: (values.last - values.first) / values.first * 100,
    );
  }

  final double high;
  final double low;
  final double average;
  final double changePercent;
}

/// Labels under the chart, oldest on the left.
List<String> axisLabels(TrendRange range, DateTime now) {
  String hour(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:00';
  String weekday(DateTime t) => kWeekdayShort[t.weekday - 1];
  String date(DateTime t) => '${t.day} ${kMonthShort[t.month - 1]}';
  String month(int monthsAgo) =>
      kMonthShort[DateTime(now.year, now.month - monthsAgo).month - 1];

  return switch (range) {
    TrendRange.day => [
        for (var h = 24; h >= 0; h -= 4)
          h == 0 ? 'Now' : hour(now.subtract(Duration(hours: h))),
      ],
    TrendRange.week => [
        for (var d = 6; d >= 0; d--)
          weekday(DateTime(now.year, now.month, now.day - d)),
      ],
    TrendRange.month => [
        for (final d in const [30, 23, 15, 8, 0])
          date(DateTime(now.year, now.month, now.day - d)),
      ],
    TrendRange.sixMonths => [for (var m = 5; m >= 0; m--) month(m)],
    TrendRange.year => [for (var m = 12; m >= 0; m -= 2) month(m)],
  };
}

/// Turns a string into a stable number for seeding the random generator.
int _seed(String text) =>
    text.codeUnits.fold(17, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);
