import 'package:currio/data/trend_data.dart';
import 'package:currio/main.dart';
import 'package:currio/models/currency_pair.dart';
import 'package:currio/models/trend_range.dart';
import 'package:currio/state/app_state.dart';
import 'package:currio/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('format', () {
    test('adds thousands separators', () {
      expect(formatNumber(12150), '12,150.00');
      expect(formatNumber(1234567.891, decimals: 1), '1,234,567.9');
      expect(formatCompact(6075), '6,075');
      expect(formatCompact(6075.5), '6,075.50');
    });

    test('formats rates, percents and times', () {
      expect(formatRate(121.5), '121.50');
      expect(formatRate(0.0082), '0.0082');
      expect(formatPercent(0.4), '+0.4%');
      expect(formatPercent(-0.3), '-0.3%');
      expect(formatTime(DateTime(2026, 1, 1, 14, 5)), '2:05 PM');
      expect(formatTime(DateTime(2026, 1, 1, 0, 9)), '12:09 AM');
    });
  });

  group('AppState', () {
    test('converts with the mock rates from the mockups', () {
      final state = AppState();
      expect(state.convertedAmount, closeTo(12150, 0.001)); // 100 USD
      expect(state.rate('EUR', 'BDT'), closeTo(132, 0.001));
      expect(state.rate('GBP', 'BDT'), closeTo(150, 0.001));
    });

    test('picking the other side swaps the currencies', () {
      final state = AppState()..setFrom('BDT');
      expect(state.fromCode, 'BDT');
      expect(state.toCode, 'USD');
    });

    test('clear and undo history', () {
      final state = AppState();
      final removed = state.clearHistory();
      expect(state.history, isEmpty);
      state.restoreHistory(removed);
      expect(state.history.length, removed.length);
    });
  });

  test('trend ends at the current rate and matches the weekly change', () {
    const pair = CurrencyPair('USD', 'BDT');
    final values = buildTrend(pair: pair, range: TrendRange.week, currentRate: 121.5);
    expect(values.length, TrendRange.week.points);
    expect(values.last, closeTo(121.5, 1e-9));
    expect(TrendStats.of(values).changePercent, closeTo(0.8, 1e-9));
  });

  testWidgets('Convert screen shows the default conversion', (tester) async {
    await tester.pumpWidget(const CurrioApp());
    expect(find.text('Convert in seconds'), findsOneWidget);
    expect(find.text('12,150.00'), findsOneWidget);
  });

  testWidgets('quick amount chip updates the result', (tester) async {
    await tester.pumpWidget(const CurrioApp());
    await tester.tap(find.text('500'));
    await tester.pump();
    expect(find.text('60,750.00'), findsOneWidget);
  });

  testWidgets('bottom nav opens History', (tester) async {
    await tester.pumpWidget(const CurrioApp());
    await tester.tap(find.text('History'));
    await tester.pump();
    expect(find.text('Clear all'), findsOneWidget);
  });
}
