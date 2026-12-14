import 'package:flutter/material.dart';

import '../models/currency.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'currency_badge.dart';

/// The "[$] USD ⌄" button inside the converter cards.
class CurrencyPill extends StatelessWidget {
  const CurrencyPill({
    super.key,
    required this.currency,
    required this.tone,
    required this.onTap,
  });

  final Currency currency;
  final BadgeTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Change currency, now ${currency.name}',
      excludeSemantics: true,
      child: Material(
        color: AppColors.surfaceRaised,
        clipBehavior: Clip.antiAlias,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CurrencyBadge(symbol: currency.symbol, tone: tone, size: 34),
                const SizedBox(width: 8),
                Text(currency.code, style: AppText.title),
                const SizedBox(width: 4),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
