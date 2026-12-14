/// One currency the app knows about.
class Currency {
  const Currency({
    required this.code,
    required this.name,
    required this.symbol,
    required this.perUsd,
  });

  /// ISO code, e.g. "BDT".
  final String code;

  /// Display name, e.g. "Bangladeshi Taka".
  final String name;

  /// Short symbol shown in the round badge, e.g. "৳".
  final String symbol;

  /// How many units of this currency 1 US dollar buys (mock data).
  final double perUsd;

  /// True when [query] matches the code or the name (case-insensitive).
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return code.toLowerCase().contains(q) || name.toLowerCase().contains(q);
  }
}
