import 'package:flutter/foundation.dart';

/// One saved conversion in History, e.g. 100 USD → 12,150 BDT.
@immutable
class Conversion {
  const Conversion({
    required this.id,
    required this.from,
    required this.to,
    required this.amount,
    required this.rate,
    required this.time,
    this.saved = false,
  });

  final int id;
  final String from;
  final String to;
  final double amount;

  /// The rate at the moment of converting (rates change, history does not).
  final double rate;
  final DateTime time;

  /// Starred by the user.
  final bool saved;

  double get result => amount * rate;

  /// Models are immutable, so "changing" one means making a copy.
  Conversion copyWith({int? id, bool? saved}) => Conversion(
        id: id ?? this.id,
        from: from,
        to: to,
        amount: amount,
        rate: rate,
        time: time,
        saved: saved ?? this.saved,
      );
}
