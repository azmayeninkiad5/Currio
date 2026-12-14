import 'package:flutter/foundation.dart';

/// A "from → to" pair such as USD to BDT.
@immutable
class CurrencyPair {
  const CurrencyPair(this.from, this.to);

  final String from;
  final String to;

  /// Stable id used as a map key, e.g. "USD-BDT".
  String get key => '$from-$to';

  CurrencyPair get reversed => CurrencyPair(to, from);

  // Two pairs are equal when both codes match. This lets us use
  // `list.contains(pair)` and `list.indexOf(pair)`.
  @override
  bool operator ==(Object other) =>
      other is CurrencyPair && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => key;
}
