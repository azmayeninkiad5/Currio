/// The time ranges on the Rate trend screen (1D, 1W, 1M, 6M, 1Y).
///
/// Dart enums can carry data. Each range knows its button label, the text
/// used in the change chip, how many chart points to draw, and how much
/// the mock data should wiggle.
enum TrendRange {
  day('1D', 'today', 25, 0.3),
  week('1W', 'this week', 7, 0.6),
  month('1M', 'this month', 31, 1.5),
  sixMonths('6M', 'in 6 months', 27, 4.0),
  year('1Y', 'this year', 53, 7.0);

  const TrendRange(this.label, this.periodText, this.points, this.volatility);

  final String label;
  final String periodText;
  final int points;

  /// Rough size of the random movement in percent (mock data only).
  final double volatility;
}
