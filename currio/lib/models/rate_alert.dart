import 'package:flutter/foundation.dart';

/// "Notify me when 1 USD reaches 123.00".
@immutable
class RateAlert {
  const RateAlert({required this.target, required this.enabled});

  final double target;
  final bool enabled;

  RateAlert copyWith({double? target, bool? enabled}) => RateAlert(
        target: target ?? this.target,
        enabled: enabled ?? this.enabled,
      );
}
