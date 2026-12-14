import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Color style of a [CurrencyBadge].
enum BadgeTone {
  /// White circle, dark symbol. Used for the "from" currency.
  light,

  /// Yellow circle, dark symbol. Used for the "to" currency and selections.
  accent,

  /// Green circle, white symbol. Used in plain lists.
  muted,
}

/// A round badge with a currency symbol inside ($, €, ৳…).
class CurrencyBadge extends StatelessWidget {
  const CurrencyBadge({
    super.key,
    required this.symbol,
    this.tone = BadgeTone.muted,
    this.size = 40,
    this.ringColor,
  });

  final String symbol;
  final BadgeTone tone;
  final double size;

  /// Optional 2px ring, used when two badges overlap.
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    // A Dart 3 switch expression that returns a record (two colors at once).
    final (background, foreground) = switch (tone) {
      BadgeTone.light => (AppColors.textPrimary, AppColors.onAccent),
      BadgeTone.accent => (AppColors.accent, AppColors.onAccent),
      BadgeTone.muted => (AppColors.surfaceRaised, AppColors.textPrimary),
    };
    final ring = ringColor;

    final isAccent = tone == BadgeTone.accent;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.2),
      decoration: BoxDecoration(
        gradient: isAccent
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.accentLight, AppColors.accentDeep],
              )
            : null,
        color: isAccent ? null : background,
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring, width: 2),
        boxShadow: isAccent
            ? [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      // scaleDown keeps wide symbols like "A$" inside the circle.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          symbol,
          style: AppText.title.copyWith(
            fontSize: size * 0.45,
            fontWeight: FontWeight.w800,
            color: foreground,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Two overlapping badges for a currency pair (white "from", yellow "to").
class PairAvatar extends StatelessWidget {
  const PairAvatar({
    super.key,
    required this.fromSymbol,
    required this.toSymbol,
    this.size = 36,
    this.backgroundColor = AppColors.surface,
  });

  final String fromSymbol;
  final String toSymbol;
  final double size;

  /// Color behind the avatar, used for the ring that separates the circles.
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.5 + 2,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CurrencyBadge(symbol: fromSymbol, tone: BadgeTone.light, size: size),
          Positioned(
            left: size * 0.5 - 2,
            top: -2,
            child: CurrencyBadge(
              symbol: toSymbol,
              tone: BadgeTone.accent,
              size: size + 4,
              ringColor: backgroundColor,
            ),
          ),
        ],
      ),
    );
  }
}
